import 'dart:math' as math;

import 'package:fluent_ui/fluent_ui.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/localization/generated/app_localizations_en.g.dart';
import '../../../../shared/utils/display_name.dart';
import '../../data/models/dental_chart_item_model.dart';

const dentalChartSurfaces = [
  'occlusal',
  'mesial',
  'distal',
  'buccal',
  'lingual',
  'cervical',
  'root',
];

class ToothDefinition {
  const ToothDefinition({
    required this.number,
    required this.name,
    required this.rect,
    required this.upper,
  });

  final String number;
  final String name;
  final Rect rect;
  final bool upper;
}

class ToothSurfaceRegion {
  const ToothSurfaceRegion({
    required this.toothNumber,
    required this.surface,
    required this.path,
  });

  final String toothNumber;
  final String surface;
  final Path path;
}

class ToothSurfaceSelection {
  const ToothSurfaceSelection({
    required this.toothNumber,
    required this.surface,
  });

  final String toothNumber;
  final String surface;
}

class OdontogramChart extends StatefulWidget {
  const OdontogramChart({
    required this.items,
    required this.selectedTeeth,
    required this.dentitionType,
    required this.onToothPressed,
    this.selectedSurface,
    this.onSurfacePressed,
    super.key,
  });

  final List<DentalChartItemModel> items;
  final Set<String> selectedTeeth;
  final String dentitionType;
  final ValueChanged<String> onToothPressed;
  final ToothSurfaceSelection? selectedSurface;
  final ValueChanged<ToothSurfaceSelection>? onSurfacePressed;

  @override
  State<OdontogramChart> createState() => _OdontogramChartState();
}

class _OdontogramChartState extends State<OdontogramChart>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;
  final _horizontalController = ScrollController();
  String? _hoveredTooth;
  String? _hoveredSurface;
  Offset? _hoverPosition;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _horizontalController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : 760.0;
        final height = constraints.maxHeight.isFinite
            ? constraints.maxHeight
            : 440.0;
        final size = Size(math.max(width, 320), math.max(height, 280));
        final teeth = _layoutTeeth(size, widget.dentitionType, l10n);
        final itemsByTooth = _itemsByTooth(widget.items);

        return MouseRegion(
          onHover: (event) {
            final chartPosition = _chartPosition(event.localPosition);
            final tooth = _toothAt(teeth, chartPosition);
            setState(() {
              _hoveredTooth = tooth?.number;
              _hoveredSurface = tooth == null
                  ? null
                  : _surfaceAt(tooth, chartPosition);
              _hoverPosition = chartPosition;
            });
          },
          onExit: (_) => setState(() {
            _hoveredTooth = null;
            _hoveredSurface = null;
            _hoverPosition = null;
          }),
          child: GestureDetector(
            onTapDown: (details) {
              final chartPosition = _chartPosition(details.localPosition);
              final tooth = _toothAt(teeth, chartPosition);
              if (tooth == null) return;

              final surface = _surfaceAt(tooth, chartPosition);
              final selection = ToothSurfaceSelection(
                toothNumber: tooth.number,
                surface: surface,
              );
              if (widget.onSurfacePressed == null) {
                widget.onToothPressed(tooth.number);
              } else {
                widget.onSurfacePressed!(selection);
              }
            },
            child: SingleChildScrollView(
              controller: _horizontalController,
              scrollDirection: Axis.horizontal,
              child: SizedBox(
                width: size.width,
                height: size.height,
                child: Stack(
                  children: [
                    AnimatedBuilder(
                      animation: _pulseController,
                      builder: (context, _) {
                        return CustomPaint(
                          size: size,
                          painter: _OdontogramPainter(
                            teeth: teeth,
                            itemsByTooth: itemsByTooth,
                            selectedTeeth: widget.selectedTeeth,
                            selectedSurface: widget.selectedSurface,
                            hoveredTooth: _hoveredTooth,
                            hoveredSurface: _hoveredSurface,
                            pulse: _pulseController.value,
                            theme: FluentTheme.of(context),
                          ),
                        );
                      },
                    ),
                    if (_hoveredTooth != null && _hoverPosition != null)
                      Positioned(
                        left: math.min(
                          _hoverPosition!.dx + 18,
                          size.width - 270,
                        ),
                        top: _hoverPosition!.dy < size.height / 2
                            ? math.min(
                                _hoverPosition!.dy + 24,
                                size.height / 2 - 8,
                              )
                            : math.max(
                                _hoverPosition!.dy - 168,
                                size.height / 2 + 8,
                              ),
                        child: IgnorePointer(
                          child: _ToothTooltip(
                            tooth: teeth.firstWhere(
                              (tooth) => tooth.number == _hoveredTooth,
                            ),
                            surface: _hoveredSurface,
                            items: itemsByTooth[_hoveredTooth] ?? const [],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  ToothDefinition? _toothAt(List<ToothDefinition> teeth, Offset position) {
    final hits = teeth.where((tooth) => _toothContains(tooth, position));
    if (hits.isEmpty) return null;
    return hits.reduce((closest, tooth) {
      final closestDistance = (closest.rect.center - position).distance;
      final toothDistance = (tooth.rect.center - position).distance;
      return toothDistance < closestDistance ? tooth : closest;
    });
  }

  Offset _chartPosition(Offset localPosition) {
    if (!_horizontalController.hasClients) return localPosition;
    return Offset(
      localPosition.dx + _horizontalController.offset,
      localPosition.dy,
    );
  }
}

class _ToothTooltip extends StatelessWidget {
  const _ToothTooltip({
    required this.tooth,
    required this.items,
    required this.surface,
  });

  final ToothDefinition tooth;
  final List<DentalChartItemModel> items;
  final String? surface;

  @override
  Widget build(BuildContext context) {
    final surfaceItem = surface == null ? null : _surfaceItem(items, surface!);
    final current = surfaceItem ?? _dominantItem(items);
    final theme = FluentTheme.of(context);
    final linkedCount = items.fold<int>(
      0,
      (sum, item) => sum + item.linkedCounts.total,
    );
    final l10n =
        Localizations.of<AppLocalizations>(context, AppLocalizations) ??
        AppLocalizationsEn();

    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.cardColor,
        border: Border.all(color: theme.resources.cardStrokeColorDefault),
        borderRadius: BorderRadius.circular(6),
        boxShadow: kElevationToShadow[4],
      ),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: SizedBox(
          width: 230,
          child: DefaultTextStyle(
            style: theme.typography.caption ?? const TextStyle(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${tooth.number} - ${tooth.name}',
                  style: theme.typography.bodyStrong,
                ),
                const SizedBox(height: 4),
                Text(
                  '${l10n.surface}: ${dentalChartSurfaceLabel(l10n, surface)}',
                ),
                Text(
                  current == null
                      ? l10n.healthyNoRecords
                      : dentalChartConditionLabel(
                          l10n,
                          current.conditionCode,
                          current.conditionLabel,
                        ),
                ),
                Text(
                  '${l10n.status}: ${dentalChartStatusLabel(l10n, current?.status)}',
                ),
                Text(
                  '${l10n.severity}: ${dentalChartSeverityLabel(l10n, current?.severity)}',
                ),
                Text(
                  '${l10n.updated}: ${current?.updatedAt?.toLocal().toString().split(' ').first ?? '-'}',
                ),
                Text(
                  '${l10n.doctor}: ${displayNamedReference(l10n.doctor, current?.doctorId, current?.doctorName)}',
                ),
                Text('${l10n.linkedRecords}: $linkedCount'),
                if (items.any((item) => item.hasConflict))
                  Text(l10n.syncConflictRequiresReview),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _OdontogramPainter extends CustomPainter {
  _OdontogramPainter({
    required this.teeth,
    required this.itemsByTooth,
    required this.selectedTeeth,
    required this.theme,
    required this.pulse,
    this.selectedSurface,
    this.hoveredTooth,
    this.hoveredSurface,
  });

  final List<ToothDefinition> teeth;
  final Map<String, List<DentalChartItemModel>> itemsByTooth;
  final Set<String> selectedTeeth;
  final ToothSurfaceSelection? selectedSurface;
  final String? hoveredTooth;
  final String? hoveredSurface;
  final FluentThemeData theme;
  final double pulse;

  @override
  void paint(Canvas canvas, Size size) {
    _drawJawGuide(canvas, size);

    for (final tooth in teeth) {
      final items = itemsByTooth[tooth.number] ?? const [];
      _drawTooth(canvas, tooth, items);
    }
  }

  void _drawJawGuide(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = theme.resources.cardStrokeColorDefault.withValues(alpha: 0.8);
    final center = Offset(size.width / 2, size.height / 2);
    final offset = size.height * 0.24;
    final guideHeight = math.min(112.0, size.height * 0.24);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(center.dx, center.dy - offset),
        width: size.width * 0.86,
        height: guideHeight,
      ),
      paint,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(center.dx, center.dy + offset),
        width: size.width * 0.86,
        height: guideHeight,
      ),
      paint,
    );
  }

  void _drawTooth(
    Canvas canvas,
    ToothDefinition tooth,
    List<DentalChartItemModel> items,
  ) {
    final selected = selectedTeeth.contains(tooth.number);
    final hovered = hoveredTooth == tooth.number;
    final pending = items.any((item) => item.hasPendingSync);
    final conflict = items.any((item) => item.hasConflict);
    final rect = tooth.rect.inflate(
      selected
          ? 3 + pulse * 2
          : hovered
          ? 2
          : 0,
    );
    final regions = _surfaceRegions(tooth, rect);
    final selectedRegion = selectedSurface?.toothNumber == tooth.number
        ? selectedSurface?.surface
        : null;
    final hoveredRegion = hovered ? hoveredSurface : null;

    for (final region in regions.where((region) => region.surface == 'root')) {
      _drawSurface(canvas, region, items, selectedRegion, hoveredRegion);
    }

    final crown = _crownOutline(rect);
    canvas.drawPath(
      crown,
      Paint()
        ..style = PaintingStyle.fill
        ..color = theme.resources.controlFillColorDefault.withValues(
          alpha: 0.36,
        ),
    );

    for (final region in regions.where((region) => region.surface != 'root')) {
      _drawSurface(canvas, region, items, selectedRegion, hoveredRegion);
    }

    canvas.drawPath(
      crown,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = selected ? 2.6 : 1.3
        ..color = selected
            ? theme.accentColor
            : hovered
            ? theme.accentColor.light
            : theme.resources.cardStrokeColorDefault,
    );

    final textPainter = TextPainter(
      text: TextSpan(
        text: tooth.number,
        style: TextStyle(
          color: theme.resources.textFillColorPrimary,
          fontSize: 10.5,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    textPainter.paint(
      canvas,
      Offset(
        rect.center.dx - textPainter.width / 2,
        rect.center.dy - textPainter.height / 2,
      ),
    );

    if (pending || conflict) {
      canvas.drawCircle(
        rect.topRight + const Offset(-2, 2),
        5,
        Paint()
          ..color = conflict ? Colors.red : Colors.orange
          ..style = PaintingStyle.fill,
      );
    }
  }

  void _drawSurface(
    Canvas canvas,
    ToothSurfaceRegion region,
    List<DentalChartItemModel> items,
    String? selectedRegion,
    String? hoveredRegion,
  ) {
    final item = _surfaceItem(items, region.surface);
    final selected = selectedRegion == region.surface;
    final hovered = hoveredRegion == region.surface;
    final paint = Paint()
      ..style = PaintingStyle.fill
      ..color = item == null
          ? theme.resources.controlFillColorDefault.withValues(alpha: 0.42)
          : _hexColor(item.color).withValues(alpha: 0.78);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = selected
          ? 2.6
          : hovered
          ? 1.9
          : 0.8
      ..color = selected
          ? theme.accentColor
          : hovered
          ? theme.accentColor.light
          : theme.resources.cardStrokeColorDefault.withValues(alpha: 0.7);

    canvas.drawPath(region.path, paint);
    canvas.drawPath(region.path, stroke);
  }

  @override
  bool shouldRepaint(covariant _OdontogramPainter oldDelegate) {
    return oldDelegate.itemsByTooth != itemsByTooth ||
        oldDelegate.selectedTeeth != selectedTeeth ||
        oldDelegate.selectedSurface?.toothNumber !=
            selectedSurface?.toothNumber ||
        oldDelegate.selectedSurface?.surface != selectedSurface?.surface ||
        oldDelegate.hoveredTooth != hoveredTooth ||
        oldDelegate.hoveredSurface != hoveredSurface ||
        oldDelegate.pulse != pulse ||
        oldDelegate.theme != theme;
  }
}

Path _crownOutline(Rect rect) {
  final w = rect.width;
  final h = rect.height;
  final left = rect.left;
  final right = rect.right;
  final top = rect.top;
  final bottom = rect.bottom;

  return Path()
    ..moveTo(left + w * 0.22, top + h * 0.04)
    ..quadraticBezierTo(left + w * 0.06, top + h * 0.22, left, top + h * 0.48)
    ..quadraticBezierTo(
      left + w * 0.03,
      bottom - h * 0.12,
      left + w * 0.28,
      bottom - h * 0.02,
    )
    ..lineTo(right - w * 0.28, bottom - h * 0.02)
    ..quadraticBezierTo(
      right - w * 0.03,
      bottom - h * 0.12,
      right,
      top + h * 0.48,
    )
    ..quadraticBezierTo(
      right - w * 0.06,
      top + h * 0.22,
      right - w * 0.22,
      top + h * 0.04,
    )
    ..quadraticBezierTo(
      rect.center.dx,
      top - h * 0.04,
      left + w * 0.22,
      top + h * 0.04,
    )
    ..close();
}

Map<String, List<DentalChartItemModel>> _itemsByTooth(
  List<DentalChartItemModel> items,
) {
  final map = <String, List<DentalChartItemModel>>{};
  for (final item in items) {
    map.putIfAbsent(item.toothNumber, () => []).add(item);
  }
  for (final entry in map.entries) {
    entry.value.sort((a, b) {
      final severity = _severityRank(b).compareTo(_severityRank(a));
      if (severity != 0) return severity;
      return (b.updatedAt ?? DateTime(0)).compareTo(a.updatedAt ?? DateTime(0));
    });
  }
  return map;
}

DentalChartItemModel? _dominantItem(List<DentalChartItemModel> items) {
  if (items.isEmpty) return null;
  return items.first;
}

DentalChartItemModel? _surfaceItem(
  List<DentalChartItemModel> items,
  String surface,
) {
  for (final item in items) {
    if (_surfacesForItem(item).contains(surface)) {
      return item;
    }
  }
  return null;
}

Set<String> _surfacesForItem(DentalChartItemModel item) {
  final surfaces = <String>{};
  for (final surface in item.surfaces) {
    if (surface.surface.isNotEmpty) {
      surfaces.add(surface.surface);
    }
  }
  if (item.surface != null && item.surface!.isNotEmpty) {
    surfaces.add(item.surface!);
  }
  return surfaces.isEmpty ? dentalChartSurfaces.toSet() : surfaces;
}

int _severityRank(DentalChartItemModel item) {
  if (item.hasConflict) return 100;
  return switch (item.severity) {
    'urgent' => 80,
    'high' => 60,
    'medium' => 40,
    'low' => 20,
    _ => 0,
  };
}

Color _hexColor(String hex) {
  final normalized = hex.replaceFirst('#', '');
  final value = int.tryParse(normalized, radix: 16) ?? 0x64748b;
  return Color(0xff000000 | value);
}

bool _toothContains(ToothDefinition tooth, Offset position) {
  return _surfaceRegions(
    tooth,
    tooth.rect,
  ).any((region) => region.path.contains(position));
}

String _surfaceAt(ToothDefinition tooth, Offset position) {
  final regions = _surfaceRegions(tooth, tooth.rect);
  for (final surface in ['root', 'cervical', 'occlusal']) {
    for (final region in regions.where((region) => region.surface == surface)) {
      if (region.path.contains(position)) {
        return region.surface;
      }
    }
  }
  for (final region in regions) {
    if (region.path.contains(position)) {
      return region.surface;
    }
  }
  return 'occlusal';
}

List<ToothSurfaceRegion> _surfaceRegions(ToothDefinition tooth, Rect rect) {
  final crown = rect.deflate(1);
  final left = crown.left;
  final right = crown.right;
  final top = crown.top;
  final bottom = crown.bottom;
  final cx = crown.center.dx;
  final cy = crown.center.dy;
  final w = crown.width;
  final h = crown.height;

  Path path(List<Offset> points) {
    final result = Path()..moveTo(points.first.dx, points.first.dy);
    for (final point in points.skip(1)) {
      result.lineTo(point.dx, point.dy);
    }
    return result..close();
  }

  final crownTop = tooth.upper ? top + h * 0.08 : top + h * 0.02;
  final crownBottom = tooth.upper ? bottom - h * 0.02 : bottom - h * 0.08;
  final shoulderTop = tooth.upper ? top + h * 0.24 : top + h * 0.18;
  final shoulderBottom = tooth.upper ? bottom - h * 0.18 : bottom - h * 0.24;

  final buccal = path([
    Offset(left + w * 0.10, crownTop),
    Offset(right - w * 0.10, crownTop),
    Offset(right - w * 0.26, shoulderTop),
    Offset(left + w * 0.26, shoulderTop),
  ]);
  final lingual = path([
    Offset(left + w * 0.26, shoulderBottom),
    Offset(right - w * 0.26, shoulderBottom),
    Offset(right - w * 0.10, crownBottom),
    Offset(left + w * 0.10, crownBottom),
  ]);
  final mesial = path([
    Offset(left + w * 0.10, crownTop),
    Offset(left + w * 0.26, shoulderTop),
    Offset(left + w * 0.26, shoulderBottom),
    Offset(left + w * 0.10, crownBottom),
    Offset(left, cy),
  ]);
  final distal = path([
    Offset(right - w * 0.26, shoulderTop),
    Offset(right - w * 0.10, crownTop),
    Offset(right, cy),
    Offset(right - w * 0.10, crownBottom),
    Offset(right - w * 0.26, shoulderBottom),
  ]);
  final occlusal = Path()
    ..addRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(cx, cy),
          width: w * 0.52,
          height: h * 0.44,
        ),
        const Radius.circular(5),
      ),
    );
  final cervical = Path()
    ..addRRect(
      RRect.fromRectAndRadius(
        tooth.upper
            ? Rect.fromLTRB(
                left + w * 0.16,
                top - 2,
                right - w * 0.16,
                top + h * 0.18,
              )
            : Rect.fromLTRB(
                left + w * 0.16,
                bottom - h * 0.18,
                right - w * 0.16,
                bottom + 2,
              ),
        const Radius.circular(5),
      ),
    );
  final rootLength = h * 0.24;
  final rootFork = h * 0.10;
  final rootWidth = _isMolar(tooth.number) ? w * 0.20 : w * 0.27;
  final root = Path();
  if (tooth.upper) {
    root
      ..moveTo(left + w * 0.22, top + h * 0.04)
      ..lineTo(cx - rootWidth, top - rootLength)
      ..lineTo(cx, top - rootFork)
      ..lineTo(cx + rootWidth, top - rootLength)
      ..lineTo(right - w * 0.22, top + h * 0.04)
      ..close();
  } else {
    root
      ..moveTo(left + w * 0.22, bottom - h * 0.04)
      ..lineTo(cx - rootWidth, bottom + rootLength)
      ..lineTo(cx, bottom + rootFork)
      ..lineTo(cx + rootWidth, bottom + rootLength)
      ..lineTo(right - w * 0.22, bottom - h * 0.04)
      ..close();
  }

  return [
    ToothSurfaceRegion(toothNumber: tooth.number, surface: 'root', path: root),
    ToothSurfaceRegion(
      toothNumber: tooth.number,
      surface: 'buccal',
      path: buccal,
    ),
    ToothSurfaceRegion(
      toothNumber: tooth.number,
      surface: 'lingual',
      path: lingual,
    ),
    ToothSurfaceRegion(
      toothNumber: tooth.number,
      surface: 'mesial',
      path: mesial,
    ),
    ToothSurfaceRegion(
      toothNumber: tooth.number,
      surface: 'distal',
      path: distal,
    ),
    ToothSurfaceRegion(
      toothNumber: tooth.number,
      surface: 'occlusal',
      path: occlusal,
    ),
    ToothSurfaceRegion(
      toothNumber: tooth.number,
      surface: 'cervical',
      path: cervical,
    ),
  ];
}

List<ToothDefinition> _layoutTeeth(
  Size size,
  String dentitionType,
  AppLocalizations l10n,
) {
  final mixed = dentitionType == 'mixed';
  final deciduous = dentitionType == 'deciduous';
  final quadrants = mixed
      ? const [
          ['63', '64', '65', '26'],
          ['16', '55', '54', '53', '12', '11'],
          ['31', '32', '73', '74', '75', '36'],
          ['46', '85', '84', '83', '42', '41'],
        ]
      : deciduous
      ? const [
          ['61', '62', '63', '64', '65'],
          ['55', '54', '53', '52', '51'],
          ['71', '72', '73', '74', '75'],
          ['85', '84', '83', '82', '81'],
        ]
      : const [
          ['21', '22', '23', '24', '25', '26', '27', '28'],
          ['18', '17', '16', '15', '14', '13', '12', '11'],
          ['31', '32', '33', '34', '35', '36', '37', '38'],
          ['48', '47', '46', '45', '44', '43', '42', '41'],
        ];

  final baseToothWidth = deciduous
      ? 30.0
      : mixed
      ? 28.0
      : 27.0;
  final baseToothHeight = deciduous ? 38.0 : 40.0;
  final baseGap = deciduous
      ? 8.0
      : mixed
      ? 7.0
      : 6.0;
  final baseCenterGap = deciduous ? 34.0 : 42.0;
  final maxQuadrantLength = math.max(quadrants[0].length, quadrants[1].length);
  final preferredGroupWidth =
      maxQuadrantLength * baseToothWidth + (maxQuadrantLength - 1) * baseGap;
  final preferredTotalWidth = preferredGroupWidth * 2 + baseCenterGap;
  final widthScale = ((size.width - 36) / preferredTotalWidth).clamp(0.58, 1.0);
  final heightScale = ((size.height - 52) / 270).clamp(0.58, 1.0);
  final scale = math.min(widthScale, heightScale);
  final toothWidth = baseToothWidth * scale;
  final toothHeight = baseToothHeight * scale;
  final gap = baseGap * scale;
  final centerGap = baseCenterGap * scale;
  final groupWidth =
      math.max(quadrants[0].length, quadrants[1].length) * toothWidth +
      (math.max(quadrants[0].length, quadrants[1].length) - 1) * gap;
  final totalWidth = groupWidth * 2 + centerGap;
  final startX = math.max(18.0, (size.width - totalWidth) / 2);
  final leftX = startX;
  final rightX = startX + groupWidth + centerGap;
  final rootClearance = toothHeight * 0.26;
  final upperY = math.max(rootClearance + 16, size.height * 0.22);
  final lowerLimit = size.height - toothHeight - rootClearance - 18;
  final lowerMinimum = upperY + toothHeight + 72 * scale;
  final lowerY = math.min(
    lowerLimit,
    math.max(lowerMinimum, size.height * 0.66),
  );
  final curve = 9 * scale;

  List<ToothDefinition> group(
    List<String> numbers, {
    required bool upper,
    required double x,
    required double y,
    required bool curveDown,
  }) {
    return [
      for (var i = 0; i < numbers.length; i++)
        ToothDefinition(
          number: numbers[i],
          name: _toothName(l10n, numbers[i]),
          upper: upper,
          rect: Rect.fromLTWH(
            x + i * (toothWidth + gap),
            y +
                (curveDown ? 1 : -1) *
                    math.sin(i / math.max(numbers.length - 1, 1) * math.pi) *
                    curve,
            toothWidth,
            toothHeight,
          ),
        ),
    ];
  }

  return [
    ...group(quadrants[0], upper: true, x: leftX, y: upperY, curveDown: true),
    ...group(quadrants[1], upper: true, x: rightX, y: upperY, curveDown: true),
    ...group(quadrants[2], upper: false, x: leftX, y: lowerY, curveDown: false),
    ...group(
      quadrants[3],
      upper: false,
      x: rightX,
      y: lowerY,
      curveDown: false,
    ),
  ];
}

bool _isMolar(String number) {
  final digit = int.tryParse(number.substring(1)) ?? 0;
  return digit >= 4;
}

String _toothName(AppLocalizations l10n, String number) {
  final quadrant = int.tryParse(number.substring(0, 1)) ?? 0;
  final digit = int.tryParse(number.substring(1)) ?? 0;
  final primary = quadrant >= 5;
  final ar = l10n.localeName == 'ar';
  if (primary) {
    return switch (digit) {
      1 => ar ? 'ثنية لبنية' : 'Primary central incisor',
      2 => ar ? 'رباعية لبنية' : 'Primary lateral incisor',
      3 => ar ? 'ناب لبني' : 'Primary canine',
      4 => ar ? 'رحى أولى لبنية' : 'Primary first molar',
      5 => ar ? 'رحى ثانية لبنية' : 'Primary second molar',
      _ => ar ? 'سن لبني' : 'Primary tooth',
    };
  }
  return switch (digit) {
    1 => ar ? 'ثنية' : 'Central incisor',
    2 => ar ? 'رباعية' : 'Lateral incisor',
    3 => ar ? 'ناب' : 'Canine',
    4 => ar ? 'ضاحك أول' : 'First premolar',
    5 => ar ? 'ضاحك ثان' : 'Second premolar',
    6 => ar ? 'رحى أولى' : 'First molar',
    7 => ar ? 'رحى ثانية' : 'Second molar',
    8 => ar ? 'رحى ثالثة' : 'Third molar',
    _ => ar ? 'سن' : 'Tooth',
  };
}

String dentalChartSurfaceLabel(AppLocalizations l10n, String? surface) {
  if (surface == null || surface.isEmpty) return '-';
  final ar = l10n.localeName == 'ar';
  return switch (surface) {
    'occlusal' => ar ? 'إطباقي' : 'Occlusal',
    'mesial' => ar ? 'أنسي' : 'Mesial',
    'distal' => ar ? 'وحشي' : 'Distal',
    'buccal' => ar ? 'دهليزي' : 'Buccal',
    'lingual' => ar ? 'لساني' : 'Lingual',
    'cervical' => ar ? 'عنقي' : 'Cervical',
    'root' => ar ? 'الجذر' : 'Root',
    'whole tooth' => ar ? 'كامل السن' : 'Whole tooth',
    _ => surface,
  };
}

String dentalChartStatusLabel(AppLocalizations l10n, String? status) {
  final ar = l10n.localeName == 'ar';
  if (status == null || status.isEmpty) {
    return ar ? 'مفتوح' : 'Open';
  }
  return switch (status) {
    'current' => ar ? 'مفتوح' : 'Open',
    'planned' => ar ? 'ضمن خطة علاج' : 'In treatment plan',
    'in_progress' => l10n.inProgress,
    'completed' => ar ? 'تم علاجه' : 'Treated',
    'follow_up' => ar ? 'يحتاج متابعة' : 'Needs follow-up',
    'cancelled' => l10n.cancelled,
    'historical' => l10n.historical,
    _ => status,
  };
}

String dentalChartSeverityLabel(AppLocalizations l10n, String? severity) {
  if (severity == null || severity.isEmpty) return '-';
  final ar = l10n.localeName == 'ar';
  return switch (severity) {
    'low' => ar ? 'خفيفة' : 'Low',
    'medium' => ar ? 'متوسطة' : 'Medium',
    'high' => ar ? 'شديدة' : 'High',
    'urgent' => ar ? 'عاجلة' : 'Urgent',
    _ => severity,
  };
}

String dentalChartConditionLabel(
  AppLocalizations l10n,
  String? code,
  String? fallback,
) {
  if (code == null || code.isEmpty) return fallback ?? '-';
  if (l10n.localeName != 'ar') return fallback ?? _sentenceCase(code);
  return _diagnosisLabelsAr[code] ?? fallback ?? _sentenceCase(code);
}

String _sentenceCase(String value) {
  final spaced = value.replaceAll('_', ' ');
  if (spaced.isEmpty) return value;
  return spaced[0].toUpperCase() + spaced.substring(1);
}

const _diagnosisLabelsAr = {
  'healthy': 'سليم',
  'caries': 'نخر',
  'deep_caries': 'نخر عميق',
  'temporary_filling': 'حشوة مؤقتة',
  'filling': 'حشوة',
  'root_canal': 'معالجة عصب',
  'pulpitis': 'التهاب لب',
  'crown': 'تاج',
  'veneer': 'قشرة',
  'bridge': 'جسر',
  'implant': 'زرعة',
  'extraction': 'قلع',
  'missing': 'مفقود',
  'fracture': 'كسر',
  'sensitivity': 'حساسية',
  'gingivitis': 'التهاب لثة',
  'periodontal_pocket': 'جيب لثوي',
  'abscess': 'خراج',
  'orthodontic': 'تقويم',
  'tartar_cleaning': 'تنظيف جير',
  'whitening': 'تبييض',
  'retreatment_needed': 'بحاجة لإعادة معالجة',
  'follow_up': 'متابعة',
};
