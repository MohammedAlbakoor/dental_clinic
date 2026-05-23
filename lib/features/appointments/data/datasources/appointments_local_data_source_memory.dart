import '../models/appointment_filters.dart';
import '../models/appointment_model.dart';

class AppointmentsLocalDataSource {
  final Map<String, AppointmentModel> _appointments = {};

  Future<List<AppointmentModel>> list(AppointmentFilters filters) async {
    return _filter(_appointments.values.toList(), filters, waitingList: false);
  }

  Future<List<AppointmentModel>> waitingList(AppointmentFilters filters) async {
    return _filter(_appointments.values.toList(), filters, waitingList: true);
  }

  Future<AppointmentModel?> get(String uuid) async => _appointments[uuid];

  Future<void> upsertAppointments(List<AppointmentModel> appointments) async {
    for (final appointment in appointments) {
      _appointments[appointment.uuid] = appointment;
    }
  }

  Future<void> upsertAppointment(AppointmentModel appointment) async {
    _appointments[appointment.uuid] = appointment;
  }

  Future<AppointmentModel> createPending(AppointmentModel appointment) async {
    final local = appointment.copyWith(
      syncStatus: AppointmentSyncStatus.pendingCreate,
      updatedAt: DateTime.now(),
    );
    _appointments[local.uuid] = local;
    return local;
  }

  Future<AppointmentModel> updatePending(AppointmentModel appointment) async {
    final local = appointment.copyWith(
      syncStatus: AppointmentSyncStatus.pendingUpdate,
      updatedAt: DateTime.now(),
    );
    _appointments[local.uuid] = local;
    return local;
  }

  Future<AppointmentModel> markConflict(
    AppointmentModel appointment,
    Map<String, dynamic> serverItem,
  ) async {
    final local = appointment.copyWith(
      syncStatus: AppointmentSyncStatus.conflict,
      serverConflict: serverItem,
      updatedAt: DateTime.now(),
    );
    _appointments[local.uuid] = local;
    return local;
  }

  Future<void> deletePending(AppointmentModel appointment) async {
    _appointments[appointment.uuid] = appointment.copyWith(
      syncStatus: AppointmentSyncStatus.pendingDelete,
      updatedAt: DateTime.now(),
    );
  }

  Future<void> delete(String uuid) async {
    _appointments.remove(uuid);
  }

  Future<bool> hasConflict(
    AppointmentModel appointment, {
    String? exceptUuid,
  }) async {
    return _appointments.values.any(
      (item) =>
          item.uuid != exceptUuid &&
          !item.isWaitingList &&
          !appointment.isWaitingList &&
          _blockingStatuses.contains(item.status) &&
          item.startAt.isBefore(appointment.endAt) &&
          item.endAt.isAfter(appointment.startAt) &&
          (item.doctorId == appointment.doctorId ||
              (appointment.chairId != null &&
                  item.chairId == appointment.chairId)),
    );
  }

  List<AppointmentModel> _filter(
    List<AppointmentModel> appointments,
    AppointmentFilters filters, {
    required bool waitingList,
  }) {
    final rows = appointments.where((appointment) {
      final matchesWaiting = appointment.isWaitingList == waitingList;
      final matchesDoctor =
          filters.doctorId == null || appointment.doctorId == filters.doctorId;
      final matchesChair =
          filters.chairId == null || appointment.chairId == filters.chairId;
      final matchesBranch =
          filters.branchId == null || appointment.branchId == filters.branchId;
      final matchesPatient =
          filters.patientUuid == null ||
          appointment.patientUuid == filters.patientUuid;
      final matchesStatus =
          filters.status == null || appointment.status == filters.status;
      final matchesRange =
          !filters.includeDateRange ||
          (appointment.endAt.isAfter(filters.rangeStart) &&
              appointment.startAt.isBefore(filters.rangeEnd));

      return matchesRange &&
          matchesWaiting &&
          matchesDoctor &&
          matchesChair &&
          matchesBranch &&
          matchesPatient &&
          matchesStatus;
    }).toList();

    rows.sort((a, b) => a.startAt.compareTo(b.startAt));
    return rows;
  }
}

const _blockingStatuses = {
  'new',
  'confirmed',
  'arrived',
  'postponed',
  'in_treatment',
};
