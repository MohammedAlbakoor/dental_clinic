import 'dart:ui';

import 'package:dental_clinic/core/localization/app_localizations.dart';
import 'package:dental_clinic/features/visits/data/models/visit_tooth_model.dart';
import 'package:dental_clinic/features/visits/presentation/widgets/visit_tooth_labels.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'Arabic tooth workflow labels prefer service names and hide raw codes',
    () {
      final l10n = lookupAppLocalizations(const Locale('ar'));
      const tooth = VisitToothModel(
        toothNumber: '14',
        surface: 'occlusal',
        treatmentCode: 'root_canal',
        treatmentLabel: 'معالجة عصب',
        serviceId: 42,
        serviceUuid: '00000000-0000-4000-8000-000000000042',
        serviceName: 'تاج زيركون',
        proposedUnitPrice: 650,
      );

      final description = visitInvoiceDescription(
        l10n,
        treatmentCode: tooth.treatmentCode,
        serviceName: tooth.serviceName,
        treatmentDone: null,
        diagnosis: null,
        fallback: 'علاج سن ${tooth.toothNumber}',
      );

      expect(description, 'تاج زيركون');
      expect(description, isNot(contains('root_canal')));
      expect(description, isNot(contains(tooth.serviceUuid!)));
      expect(visitSurfaceLabel(l10n, tooth.surface), 'إطباقي');
      expect(visitTreatmentCodeLabel(l10n, tooth.treatmentCode), 'معالجة عصب');
      expect(tooth.proposedUnitPrice, 650);
    },
  );

  test(
    'legacy service payload keeps readable label when no catalog service exists',
    () {
      final l10n = lookupAppLocalizations(const Locale('ar'));
      final tooth = VisitToothModel.fromJson(const {
        'tooth_number': '16',
        'surface': 'mesial',
        'treatment_code': 'custom_legacy_treatment',
        'treatment_label': 'Custom Legacy Treatment',
        'proposed_unit_price': 120,
      });

      expect(tooth.serviceId, isNull);
      expect(tooth.treatmentLabel, 'Custom Legacy Treatment');
      expect(visitSurfaceLabel(l10n, tooth.surface), 'أنسي');
      expect(
        visitTreatmentCodeLabel(l10n, tooth.treatmentCode),
        'Custom legacy treatment',
      );
    },
  );
}
