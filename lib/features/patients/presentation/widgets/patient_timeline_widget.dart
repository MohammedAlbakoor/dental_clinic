import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/app_empty_state.dart';
import '../providers/patients_providers.dart';

class PatientTimelineWidget extends ConsumerWidget {
  const PatientTimelineWidget({required this.patientUuid, super.key});

  final String patientUuid;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final timeline = ref.watch(patientTimelineProvider(patientUuid));

    return timeline.when(
      loading: () => const Center(child: ProgressRing()),
      error: (error, _) => InfoBar(
        title: Text(l10n.operationFailed),
        content: Text(error.toString()),
        severity: InfoBarSeverity.error,
      ),
      data: (items) {
        if (items.isEmpty) {
          return AppEmptyState(
            title: l10n.noTimelineTitle,
            message: l10n.noTimelineMessage,
            icon: FluentIcons.timeline,
          );
        }

        return ListView.separated(
          shrinkWrap: true,
          itemCount: items.length,
          separatorBuilder: (context, index) =>
              const SizedBox(height: AppSpacing.sm),
          itemBuilder: (context, index) {
            final item = items[index];
            return ListTile(
              leading: const Icon(FluentIcons.circle_fill),
              title: Text(item.title),
              subtitle: Text(item.occurredAt?.toLocal().toString() ?? ''),
            );
          },
        );
      },
    );
  }
}
