import 'package:fluent_ui/fluent_ui.dart';

import '../../core/theme/app_radii.dart';
import '../../core/theme/app_spacing.dart';

class SkeletonLoader extends StatefulWidget {
  const SkeletonLoader({
    this.width,
    this.height = 14,
    this.borderRadius = AppRadii.sm,
    super.key,
  });

  const SkeletonLoader.line({
    this.width,
    this.height = 14,
    this.borderRadius = AppRadii.sm,
    super.key,
  });

  const SkeletonLoader.block({
    this.width,
    this.height = 96,
    this.borderRadius = AppRadii.md,
    super.key,
  });

  final double? width;
  final double height;
  final double borderRadius;

  @override
  State<SkeletonLoader> createState() => _SkeletonLoaderState();

  static Widget list({int rows = 5}) {
    return Column(
      children: [
        for (var index = 0; index < rows; index++) ...[
          const SkeletonLoader.block(height: 44),
          if (index != rows - 1) const SizedBox(height: AppSpacing.sm),
        ],
      ],
    );
  }
}

class _SkeletonLoaderState extends State<SkeletonLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = FluentTheme.of(context);
    final base = theme.resources.controlFillColorDefault;
    final highlight = theme.resources.controlFillColorSecondary;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.borderRadius),
            gradient: LinearGradient(
              begin: AlignmentDirectional.centerStart,
              end: AlignmentDirectional.centerEnd,
              colors: [base, highlight, base],
              stops: [
                (_controller.value - 0.35).clamp(0.0, 1.0),
                _controller.value,
                (_controller.value + 0.35).clamp(0.0, 1.0),
              ],
            ),
          ),
        );
      },
    );
  }
}
