import 'package:fluent_ui/fluent_ui.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';

class VisitTeethMiniOdontogram extends StatefulWidget {
  const VisitTeethMiniOdontogram({
    required this.selectedTeeth,
    required this.onChanged,
    this.enabled = true,
    super.key,
  });

  final Set<String> selectedTeeth;
  final ValueChanged<Set<String>> onChanged;
  final bool enabled;

  @override
  State<VisitTeethMiniOdontogram> createState() =>
      _VisitTeethMiniOdontogramState();
}

class _VisitTeethMiniOdontogramState extends State<VisitTeethMiniOdontogram> {
  String? _hoveredTooth;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = FluentTheme.of(context);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.resources.subtleFillColorTertiary,
        border: Border.all(color: theme.resources.cardStrokeColorDefault),
        borderRadius: BorderRadius.circular(AppRadii.md),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(FluentIcons.medical, size: 16, color: theme.accentColor),
                const SizedBox(width: AppSpacing.xs),
                Text(l10n.selectTeeth, style: theme.typography.bodyStrong),
                const Spacer(),
                Text(
                  '${widget.selectedTeeth.length} ${l10n.selected}',
                  style: theme.typography.caption,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              textDirection: TextDirection.ltr,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _JawSegment(
                    teeth: _upperLeftTeeth,
                    selected: widget.selectedTeeth,
                    hovered: _hoveredTooth,
                    enabled: widget.enabled,
                    onHover: (tooth) => setState(() => _hoveredTooth = tooth),
                    onPressed: _toggle,
                  ),
                ),
                const SizedBox(width: AppSpacing.xl),
                Expanded(
                  child: _JawSegment(
                    teeth: _upperRightTeeth,
                    selected: widget.selectedTeeth,
                    hovered: _hoveredTooth,
                    enabled: widget.enabled,
                    onHover: (tooth) => setState(() => _hoveredTooth = tooth),
                    onPressed: _toggle,
                    alignEnd: true,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Container(height: 1, color: theme.resources.cardStrokeColorDefault),
            const SizedBox(height: AppSpacing.sm),
            Row(
              textDirection: TextDirection.ltr,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _JawSegment(
                    teeth: _lowerLeftTeeth,
                    selected: widget.selectedTeeth,
                    hovered: _hoveredTooth,
                    enabled: widget.enabled,
                    onHover: (tooth) => setState(() => _hoveredTooth = tooth),
                    onPressed: _toggle,
                  ),
                ),
                const SizedBox(width: AppSpacing.xl),
                Expanded(
                  child: _JawSegment(
                    teeth: _lowerRightTeeth,
                    selected: widget.selectedTeeth,
                    hovered: _hoveredTooth,
                    enabled: widget.enabled,
                    onHover: (tooth) => setState(() => _hoveredTooth = tooth),
                    onPressed: _toggle,
                    alignEnd: true,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _toggle(String tooth) {
    if (!widget.enabled) return;
    final next = {...widget.selectedTeeth};
    if (!next.add(tooth)) {
      next.remove(tooth);
    }
    widget.onChanged(next);
  }
}

class _JawSegment extends StatelessWidget {
  const _JawSegment({
    required this.teeth,
    required this.selected,
    required this.hovered,
    required this.enabled,
    required this.onHover,
    required this.onPressed,
    this.alignEnd = false,
  });

  final List<String> teeth;
  final Set<String> selected;
  final String? hovered;
  final bool enabled;
  final ValueChanged<String?> onHover;
  final ValueChanged<String> onPressed;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: alignEnd
          ? AlignmentDirectional.centerEnd
          : AlignmentDirectional.centerStart,
      child: Wrap(
        spacing: AppSpacing.xxs,
        runSpacing: AppSpacing.xxs,
        children: [
          for (final tooth in teeth)
            _ToothButton(
              tooth: tooth,
              selected: selected.contains(tooth),
              hovered: hovered == tooth,
              enabled: enabled,
              onHover: onHover,
              onPressed: () => onPressed(tooth),
            ),
        ],
      ),
    );
  }
}

class _ToothButton extends StatelessWidget {
  const _ToothButton({
    required this.tooth,
    required this.selected,
    required this.hovered,
    required this.enabled,
    required this.onHover,
    required this.onPressed,
  });

  final String tooth;
  final bool selected;
  final bool hovered;
  final bool enabled;
  final ValueChanged<String?> onHover;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = FluentTheme.of(context);
    final background = selected
        ? theme.accentColor
        : hovered
        ? theme.accentColor.lightest.withValues(alpha: 0.35)
        : theme.cardColor;
    final foreground = selected
        ? Colors.white
        : theme.resources.textFillColorPrimary;

    return MouseRegion(
      onEnter: enabled ? (_) => onHover(tooth) : null,
      onExit: enabled ? (_) => onHover(null) : null,
      cursor: enabled ? SystemMouseCursors.click : MouseCursor.defer,
      child: GestureDetector(
        onTap: enabled ? onPressed : null,
        child: AnimatedContainer(
          duration: theme.fastAnimationDuration,
          curve: theme.animationCurve,
          width: 38,
          height: 34,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: background,
            border: Border.all(
              color: selected
                  ? theme.accentColor.dark
                  : theme.resources.cardStrokeColorDefault,
              width: selected ? 1.6 : 1,
            ),
            borderRadius: BorderRadius.circular(AppRadii.sm),
          ),
          child: Text(
            tooth,
            style: theme.typography.caption?.copyWith(
              color: foreground,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}

const _upperLeftTeeth = ['28', '27', '26', '25', '24', '23', '22', '21'];
const _upperRightTeeth = ['11', '12', '13', '14', '15', '16', '17', '18'];
const _lowerLeftTeeth = ['38', '37', '36', '35', '34', '33', '32', '31'];
const _lowerRightTeeth = ['41', '42', '43', '44', '45', '46', '47', '48'];
