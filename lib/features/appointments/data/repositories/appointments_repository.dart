import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/api/api_exception.dart';
import '../../../../core/database/database.dart';
import '../../../../core/network/connectivity_service.dart';
import '../../../../core/sync/sync_conflict_store.dart';
import '../datasources/appointments_local_data_source.dart';
import '../datasources/appointments_remote_data_source.dart';
import '../models/appointment_financial_summary_model.dart';
import '../models/appointment_filters.dart';
import '../models/appointment_model.dart';
import '../models/calendar_availability_model.dart';

class AppointmentsRepository {
  AppointmentsRepository({
    required AppointmentsRemoteDataSource remote,
    required AppointmentsLocalDataSource local,
    required ConnectivityService connectivity,
    SyncConflictStore? conflictStore,
  }) : _remote = remote,
       _local = local,
       _connectivity = connectivity,
       _conflictStore = conflictStore ?? SyncConflictStore();

  final AppointmentsRemoteDataSource _remote;
  final AppointmentsLocalDataSource _local;
  final ConnectivityService _connectivity;
  final SyncConflictStore _conflictStore;
  static const _uuid = Uuid();

  Future<List<AppointmentModel>> list(AppointmentFilters filters) async {
    if (await _isOnline()) {
      final appointments = await _remote.list(filters);
      await _local.upsertAppointments(appointments);
      return appointments;
    }

    return _local.list(filters);
  }

  Future<List<AppointmentModel>> waitingList(AppointmentFilters filters) async {
    if (await _isOnline()) {
      final appointments = await _remote.waitingList(filters);
      await _local.upsertAppointments(appointments);
      return appointments;
    }

    return _local.waitingList(filters);
  }

  Future<AppointmentModel?> get(String uuid) async {
    if (await _isOnline()) {
      final appointment = await _remote.get(uuid);
      await _local.upsertAppointment(appointment);
      return appointment;
    }

    return _local.get(uuid);
  }

  Future<AppointmentFinancialSummaryModel?> financialSummary(
    String uuid,
  ) async {
    if (await _isOnline()) {
      return _remote.financialSummary(uuid);
    }

    return null;
  }

  Future<AppointmentModel> create(AppointmentModel appointment) async {
    final normalized = appointment.copyWith(
      uuid: appointment.uuid.isEmpty ? _uuid.v4() : appointment.uuid,
      updatedAt: DateTime.now(),
    );

    if (await _isOnline()) {
      final saved = await _remote.create(normalized);
      await _local.upsertAppointment(saved);
      return saved;
    }

    await _assertLocalConflict(normalized);
    return _local.createPending(normalized);
  }

  Future<AppointmentModel> update(AppointmentModel appointment) async {
    final normalized = appointment.copyWith(updatedAt: DateTime.now());

    if (await _isOnline()) {
      try {
        final saved = await _remote.update(normalized);
        await _local.upsertAppointment(saved);
        return saved;
      } on ApiException catch (error) {
        final conflict = _serverConflict(error);
        if (error.statusCode == 409 && conflict != null) {
          final local = await _local.markConflict(normalized, conflict);
          await _recordConflict(local, conflict, operation: 'update');
          return local;
        }
        rethrow;
      }
    }

    await _assertLocalConflict(normalized, exceptUuid: normalized.uuid);
    return _local.updatePending(normalized);
  }

  Future<void> delete(AppointmentModel appointment) async {
    if (await _isOnline()) {
      await _remote.delete(appointment);
      await _local.delete(appointment.uuid);
      return;
    }

    await _local.deletePending(appointment);
  }

  Future<AppointmentModel> confirm(AppointmentModel appointment) async {
    if (await _isOnline()) {
      final saved = await _remote.confirm(appointment);
      await _local.upsertAppointment(saved);
      return saved;
    }

    return _local.updatePending(
      appointment.copyWith(
        status: 'confirmed',
        confirmationStatus: 'confirmed',
        updatedAt: DateTime.now(),
      ),
    );
  }

  Future<AppointmentModel> cancel(
    AppointmentModel appointment, {
    String? notes,
  }) async {
    if (await _isOnline()) {
      final saved = await _remote.cancel(appointment, notes: notes);
      await _local.upsertAppointment(saved);
      return saved;
    }

    return _local.updatePending(
      appointment.copyWith(
        status: 'cancelled',
        confirmationStatus: 'declined',
        notes: notes ?? appointment.notes,
        updatedAt: DateTime.now(),
      ),
    );
  }

  Future<AppointmentModel> reschedule(
    AppointmentModel appointment, {
    required DateTime startAt,
    required DateTime endAt,
    int? doctorId,
    String? doctorUuid,
    int? chairId,
    int? branchId,
    String? notes,
  }) async {
    final local = appointment.copyWith(
      startAt: startAt,
      endAt: endAt,
      doctorId: doctorId ?? appointment.doctorId,
      doctorUuid: doctorUuid ?? appointment.doctorUuid,
      chairId: chairId ?? appointment.chairId,
      branchId: branchId ?? appointment.branchId,
      status: 'postponed',
      notes: notes ?? appointment.notes,
      updatedAt: DateTime.now(),
    );

    if (await _isOnline()) {
      try {
        final saved = await _remote.reschedule(
          appointment,
          startAt: startAt,
          endAt: endAt,
          doctorId: local.doctorId,
          doctorUuid: local.doctorUuid,
          chairId: local.chairId,
          branchId: local.branchId,
          notes: notes,
        );
        await _local.upsertAppointment(saved);
        return saved;
      } on ApiException catch (error) {
        final conflict = _serverConflict(error);
        if (error.statusCode == 409 && conflict != null) {
          final conflicted = await _local.markConflict(local, conflict);
          await _recordConflict(conflicted, conflict, operation: 'update');
          return conflicted;
        }
        rethrow;
      }
    }

    await _assertLocalConflict(local, exceptUuid: local.uuid);
    return _local.updatePending(local);
  }

  Future<CalendarAvailabilityModel> availability(
    AppointmentFilters filters,
  ) async {
    if (await _isOnline()) {
      return _remote.availability(filters);
    }

    return CalendarAvailabilityModel.empty();
  }

  Future<bool> hasLocalConflict(
    AppointmentModel appointment, {
    String? exceptUuid,
  }) {
    return _local.hasConflict(appointment, exceptUuid: exceptUuid);
  }

  Future<void> _assertLocalConflict(
    AppointmentModel appointment, {
    String? exceptUuid,
  }) async {
    if (await _local.hasConflict(appointment, exceptUuid: exceptUuid)) {
      throw const ApiException(
        message: 'Appointment conflicts with an existing local booking.',
        statusCode: 409,
      );
    }
  }

  Future<bool> _isOnline() async {
    try {
      final current = await _connectivity.current();
      return current.isOnline &&
          !current.results.contains(ConnectivityResult.none);
    } catch (_) {
      return false;
    }
  }

  Map<String, dynamic>? _serverConflict(ApiException error) {
    final errors = error.errors;
    if (errors is Map<String, dynamic>) {
      final item = errors['server_item'];
      if (item is Map<String, dynamic>) {
        return item;
      }
    }

    return null;
  }

  Future<void> _recordConflict(
    AppointmentModel local,
    Map<String, dynamic> server, {
    required String operation,
  }) {
    return _conflictStore.recordRepositoryConflict(
      entityTable: DatabaseTables.appointments,
      entityUuid: local.uuid,
      operation: operation,
      localPayload: local.toJson(),
      serverPayload: server,
      localVersion: local.syncVersion,
      note: 'Appointment update received a server sync conflict.',
    );
  }
}
