enum GlobalSearchModule {
  patients,
  appointments,
  visits,
  invoices,
  treatmentPlans,
}

class GlobalSearchResult {
  const GlobalSearchResult({
    required this.module,
    required this.uuid,
    required this.title,
    required this.subtitle,
    required this.route,
  });

  final GlobalSearchModule module;
  final String uuid;
  final String title;
  final String subtitle;
  final String route;

  factory GlobalSearchResult.fromJson(Map<String, dynamic> json) {
    return GlobalSearchResult(
      module: _moduleFromJson(json['module']),
      uuid: json['uuid']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      subtitle: json['subtitle']?.toString() ?? '',
      route: json['route']?.toString() ?? '',
    );
  }
}

GlobalSearchModule _moduleFromJson(Object? value) {
  return switch (value?.toString()) {
    'patients' => GlobalSearchModule.patients,
    'appointments' => GlobalSearchModule.appointments,
    'visits' => GlobalSearchModule.visits,
    'invoices' => GlobalSearchModule.invoices,
    'treatment_plans' || 'treatmentPlans' => GlobalSearchModule.treatmentPlans,
    _ => GlobalSearchModule.patients,
  };
}
