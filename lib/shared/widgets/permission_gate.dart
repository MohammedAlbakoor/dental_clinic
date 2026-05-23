import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/presentation/controllers/auth_controller.dart';

class PermissionGate extends ConsumerWidget {
  const PermissionGate({
    this.permission,
    this.allowed,
    required this.child,
    this.fallback = const SizedBox.shrink(),
    super.key,
  }) : assert(
         permission != null || allowed != null,
         'Either permission or allowed must be provided.',
       );

  final String? permission;
  final bool? allowed;
  final Widget child;
  final Widget fallback;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final explicitAllowed = allowed;
    final requiredPermission = permission;

    final canShow =
        explicitAllowed ??
        (requiredPermission == null
            ? false
            : ref
                  .watch(authControllerProvider)
                  .hasPermission(requiredPermission));

    return canShow ? child : fallback;
  }
}
