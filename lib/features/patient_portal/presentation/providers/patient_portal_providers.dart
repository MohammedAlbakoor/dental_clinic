import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/api/api_client.dart';
import '../../data/models/patient_portal_model.dart';
import '../../data/repositories/patient_portal_repository.dart';

final patientPortalRepositoryProvider = Provider<PatientPortalRepository>((
  ref,
) {
  return PatientPortalRepository(ref.watch(apiClientProvider));
});

final patientPortalProvider = FutureProvider.family<PatientPortalModel, String>(
  (ref, token) {
    return ref.watch(patientPortalRepositoryProvider).portal(token);
  },
);
