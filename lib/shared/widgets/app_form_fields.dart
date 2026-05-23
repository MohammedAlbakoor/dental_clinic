import 'dart:async';

import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_spacing.dart';

class AppTextField extends StatelessWidget {
  const AppTextField({
    required this.label,
    this.controller,
    this.initialValue,
    this.placeholder,
    this.validator,
    this.onChanged,
    this.enabled = true,
    this.prefix,
    this.suffix,
    this.keyboardType,
    this.inputFormatters,
    this.maxLines = 1,
    super.key,
  });

  final String label;
  final TextEditingController? controller;
  final String? initialValue;
  final String? placeholder;
  final FormFieldValidator<String>? validator;
  final ValueChanged<String>? onChanged;
  final bool enabled;
  final Widget? prefix;
  final Widget? suffix;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final int? maxLines;

  @override
  Widget build(BuildContext context) {
    return InfoLabel(
      label: label,
      child: TextFormBox(
        controller: controller,
        initialValue: initialValue,
        placeholder: placeholder,
        validator: validator,
        onChanged: onChanged,
        enabled: enabled,
        prefix: prefix,
        suffix: suffix,
        keyboardType: keyboardType,
        inputFormatters: inputFormatters,
        maxLines: maxLines,
      ),
    );
  }
}

class AppPasswordField extends StatelessWidget {
  const AppPasswordField({
    required this.label,
    this.controller,
    this.placeholder,
    this.validator,
    this.enabled = true,
    super.key,
  });

  final String label;
  final TextEditingController? controller;
  final String? placeholder;
  final FormFieldValidator<String>? validator;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return InfoLabel(
      label: label,
      child: PasswordFormBox(
        controller: controller,
        placeholder: placeholder,
        validator: validator,
        enabled: enabled,
      ),
    );
  }
}

class AppDropdownField<T> extends StatelessWidget {
  const AppDropdownField({
    required this.label,
    required this.items,
    required this.itemLabel,
    this.value,
    this.placeholder,
    this.onChanged,
    this.enabled = true,
    super.key,
  });

  final String label;
  final List<T> items;
  final String Function(T item) itemLabel;
  final T? value;
  final String? placeholder;
  final ValueChanged<T?>? onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return InfoLabel(
      label: label,
      child: ComboBox<T>(
        value: value,
        isExpanded: true,
        placeholder: placeholder == null ? null : Text(placeholder!),
        items: [
          for (final item in items)
            ComboBoxItem<T>(value: item, child: Text(itemLabel(item))),
        ],
        onChanged: enabled ? onChanged : null,
      ),
    );
  }
}

class AppSelectorField<T> extends StatefulWidget {
  const AppSelectorField({
    required this.label,
    required this.items,
    required this.itemValue,
    required this.itemLabel,
    required this.onChanged,
    this.onItemSelected,
    this.value,
    this.search,
    this.placeholder,
    this.validator,
    this.enabled = true,
    this.filterLocally = true,
    super.key,
  });

  final String label;
  final List<T> items;
  final String Function(T item) itemValue;
  final String Function(T item) itemLabel;
  final String? value;
  final Future<List<T>> Function(String query)? search;
  final ValueChanged<T?>? onItemSelected;
  final String? placeholder;
  final FormFieldValidator<String>? validator;
  final ValueChanged<String?> onChanged;
  final bool enabled;
  final bool filterLocally;

  @override
  State<AppSelectorField<T>> createState() => _AppSelectorFieldState<T>();
}

class _AppSelectorFieldState<T> extends State<AppSelectorField<T>> {
  late final TextEditingController _controller;
  Timer? _searchDebounce;
  late List<T> _items;
  int _searchToken = 0;

  @override
  void initState() {
    super.initState();
    _items = widget.items;
    _controller = TextEditingController(text: _displayValue());
    if (widget.search != null) {
      scheduleMicrotask(() => _runSearch(''));
    }
  }

  @override
  void didUpdateWidget(covariant AppSelectorField<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.items != widget.items) {
      _items = _mergeItems(_items, widget.items);
    }
    final display = _displayValue();
    if (_controller.text != display && !_controller.selection.isValid) {
      _controller.text = display;
    } else if (oldWidget.value != widget.value ||
        oldWidget.items.length != widget.items.length) {
      _controller.text = display;
    }
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FormField<String>(
      initialValue: widget.value,
      validator: widget.validator,
      builder: (field) {
        return InfoLabel(
          label: widget.label,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AutoSuggestBox<T>(
                controller: _controller,
                enabled: widget.enabled,
                placeholder: widget.placeholder,
                items: _suggestions(_controller.text),
                sorter: (_, items) => items,
                onChanged: (value, reason) {
                  if (widget.search != null &&
                      reason == TextChangedReason.userInput) {
                    _queueSearch(value);
                  }
                  if (reason == TextChangedReason.cleared ||
                      value.trim().isEmpty) {
                    field.didChange(null);
                    widget.onChanged(null);
                    widget.onItemSelected?.call(null);
                  }
                },
                onSelected: (item) {
                  final selected = item.value;
                  if (selected == null) return;
                  final value = widget.itemValue(selected);
                  _controller.text = widget.itemLabel(selected);
                  field.didChange(value);
                  widget.onChanged(value);
                  widget.onItemSelected?.call(selected);
                },
              ),
              if (field.hasError) ...[
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  field.errorText!,
                  style: FluentTheme.of(
                    context,
                  ).typography.caption?.copyWith(color: Colors.red),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  List<AutoSuggestBoxItem<T>> _suggestions(String query) {
    final normalized = query.trim().toLowerCase();
    final matches = _items.where((item) {
      if (!widget.filterLocally) return true;
      if (normalized.isEmpty) return true;
      return widget.itemLabel(item).toLowerCase().contains(normalized) ||
          widget.itemValue(item).toLowerCase().contains(normalized);
    });

    return [
      for (final item in matches)
        AutoSuggestBoxItem<T>(
          value: item,
          label: widget.itemLabel(item),
          child: Text(
            widget.itemLabel(item),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
    ];
  }

  String _displayValue() {
    final value = widget.value;
    if (value == null || value.isEmpty) return '';
    for (final item in _items) {
      if (widget.itemValue(item) == value) {
        return widget.itemLabel(item);
      }
    }
    return value;
  }

  void _queueSearch(String query) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 250), () {
      _runSearch(query);
    });
  }

  Future<void> _runSearch(String query) async {
    final search = widget.search;
    if (search == null) return;
    final token = ++_searchToken;
    final List<T> items;
    try {
      items = await search(query);
    } catch (_) {
      return;
    }
    if (!mounted || token != _searchToken) return;
    setState(() {
      _items = _mergeItems(widget.items, items);
      final display = _displayValue();
      if (widget.value != null &&
          widget.value!.isNotEmpty &&
          display != widget.value &&
          _controller.text == widget.value) {
        _controller.text = display;
      }
    });
  }

  List<T> _mergeItems(List<T> first, List<T> second) {
    final byValue = <String, T>{};
    for (final item in first) {
      byValue[widget.itemValue(item)] = item;
    }
    for (final item in second) {
      byValue[widget.itemValue(item)] = item;
    }
    return byValue.values.toList();
  }
}

class AppCheckboxField extends StatelessWidget {
  const AppCheckboxField({
    required this.label,
    required this.checked,
    required this.onChanged,
    this.description,
    super.key,
  });

  final String label;
  final bool checked;
  final ValueChanged<bool>? onChanged;
  final String? description;

  @override
  Widget build(BuildContext context) {
    final theme = FluentTheme.of(context);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Checkbox(
          checked: checked,
          onChanged: onChanged == null
              ? null
              : (value) => onChanged?.call(value ?? false),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label),
              if (description != null) ...[
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  description!,
                  style: theme.typography.caption?.copyWith(
                    color: theme.resources.textFillColorSecondary,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
