import 'package:fluent_ui/fluent_ui.dart';

class AppDatePickerField extends StatelessWidget {
  const AppDatePickerField({
    required this.label,
    required this.selected,
    this.onChanged,
    this.startDate,
    this.endDate,
    super.key,
  });

  final String label;
  final DateTime? selected;
  final ValueChanged<DateTime>? onChanged;
  final DateTime? startDate;
  final DateTime? endDate;

  @override
  Widget build(BuildContext context) {
    return InfoLabel(
      label: label,
      child: DatePicker(
        selected: selected,
        onChanged: onChanged,
        startDate: startDate,
        endDate: endDate,
        locale: Localizations.localeOf(context),
      ),
    );
  }
}

class AppTimePickerField extends StatelessWidget {
  const AppTimePickerField({
    required this.label,
    required this.selected,
    this.onChanged,
    this.use24Hour = true,
    this.minuteIncrement = 5,
    super.key,
  });

  final String label;
  final DateTime? selected;
  final ValueChanged<DateTime>? onChanged;
  final bool use24Hour;
  final int minuteIncrement;

  @override
  Widget build(BuildContext context) {
    return InfoLabel(
      label: label,
      child: TimePicker(
        selected: selected,
        onChanged: onChanged,
        hourFormat: use24Hour ? HourFormat.HH : HourFormat.h,
        minuteIncrement: minuteIncrement,
        locale: Localizations.localeOf(context),
      ),
    );
  }
}
