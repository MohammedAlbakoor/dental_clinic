import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/routing/app_navigation.dart';
import '../../core/routing/route_names.dart';
import '../../core/routing/route_permission_matrix.dart';
import '../../features/auth/presentation/controllers/auth_controller.dart';
import 'app_topbar.dart';

class AppSidebar extends ConsumerStatefulWidget {
  const AppSidebar({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<AppSidebar> createState() => _AppSidebarState();
}

class _AppSidebarState extends ConsumerState<AppSidebar> {
  bool _paneOpen = true;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final currentPath = GoRouterState.of(context).uri.path;
    final auth = ref.watch(authControllerProvider);
    final visibleDestinations = _visibleDestinations(
      appNavigationDestinations,
      auth,
    );
    final mainDestinations = visibleDestinations
        .where((destination) => !destination.footer)
        .toList();
    final footerDestinations = visibleDestinations
        .where((destination) => destination.footer)
        .toList();
    final navigableDestinations = [
      ..._flattenNavigableDestinations(mainDestinations, auth),
      ..._flattenNavigableDestinations(footerDestinations, auth),
    ];
    final selectedIndex = _selectedIndexFor(currentPath, navigableDestinations);
    final mainItems = mainDestinations
        .map((destination) => _paneItem(destination, l10n, currentPath, auth))
        .toList();
    final footerItems = footerDestinations
        .map((destination) => _paneItem(destination, l10n, currentPath, auth))
        .toList();
    final hasVisibleNavigation = mainItems.isNotEmpty || footerItems.isNotEmpty;

    return NavigationView(
      titleBar: AppTopBar(
        navigationOpen: _paneOpen,
        onToggleNavigation: () => setState(() => _paneOpen = !_paneOpen),
      ),
      pane: NavigationPane(
        selected: selectedIndex,
        displayMode: _paneOpen
            ? PaneDisplayMode.expanded
            : PaneDisplayMode.compact,
        toggleButton: null,
        toggleable: false,
        size: const NavigationPaneSize(compactWidth: 52, openWidth: 244),
        header: _paneOpen
            ? SizedBox(
                height: 68,
                child: Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(12, 10, 12, 12),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      l10n.appTitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      strutStyle: const StrutStyle(
                        fontSize: 22,
                        height: 1.35,
                        forceStrutHeight: true,
                      ),
                      style: FluentTheme.of(
                        context,
                      ).typography.subtitle?.copyWith(height: 1.35),
                    ),
                  ),
                ),
              )
            : const SizedBox(height: 8),
        items: mainItems,
        footerItems: footerItems,
        onChanged: (index) {
          if (index < 0 || index >= navigableDestinations.length) {
            return;
          }

          final destination = navigableDestinations[index];
          if (destination.path != currentPath) {
            context.go(destination.path);
          }
        },
      ),
      paneBodyBuilder: (item, body) => hasVisibleNavigation
          ? widget.child
          : _NoPermissionsView(
              onLogout: () async {
                await ref.read(authControllerProvider.notifier).logout();
                if (context.mounted) {
                  context.go(RoutePaths.login);
                }
              },
            ),
    );
  }

  NavigationPaneItem _paneItem(
    AppNavigationDestination destination,
    AppLocalizations l10n,
    String currentPath,
    AuthState auth,
  ) {
    if (destination.children.isNotEmpty) {
      return PaneItemExpander(
        key: ValueKey(destination.name),
        icon: Icon(destination.icon),
        title: Text(destination.label(l10n)),
        body: _canNavigate(destination, auth) ? const SizedBox.shrink() : null,
        initiallyExpanded:
            _matchesDestination(currentPath, destination) ||
            destination.children.any(
              (child) => _matchesDestination(currentPath, child),
            ),
        items: destination.children
            .map((child) => _paneItem(child, l10n, currentPath, auth))
            .toList(),
      );
    }

    return PaneItem(
      key: ValueKey(destination.name),
      icon: Icon(destination.icon),
      title: Text(destination.label(l10n)),
      body: const SizedBox.shrink(),
    );
  }

  int? _selectedIndexFor(
    String currentPath,
    List<AppNavigationDestination> navigableDestinations,
  ) {
    if (navigableDestinations.isEmpty) {
      return null;
    }

    final exactIndex = navigableDestinations.indexWhere(
      (destination) => destination.path == currentPath,
    );
    if (exactIndex >= 0) {
      return exactIndex;
    }

    final aliasIndex = navigableDestinations.indexWhere(
      (destination) => _matchesDestination(currentPath, destination),
    );
    return aliasIndex < 0 ? null : aliasIndex;
  }

  List<AppNavigationDestination> _visibleDestinations(
    List<AppNavigationDestination> destinations,
    AuthState auth,
  ) {
    return destinations
        .map((destination) {
          final visibleChildren = _visibleDestinations(
            destination.children,
            auth,
          );
          if (!_canNavigate(destination, auth) && visibleChildren.isEmpty) {
            return null;
          }

          return AppNavigationDestination(
            name: destination.name,
            path: destination.path,
            icon: destination.icon,
            label: destination.label,
            children: visibleChildren,
            selectedPathPatterns: destination.selectedPathPatterns,
            footer: destination.footer,
          );
        })
        .whereType<AppNavigationDestination>()
        .toList();
  }

  List<AppNavigationDestination> _flattenNavigableDestinations(
    List<AppNavigationDestination> destinations,
    AuthState auth,
  ) {
    final flattened = <AppNavigationDestination>[];
    for (final destination in destinations) {
      if (_canNavigate(destination, auth)) {
        flattened.add(destination);
      }
      flattened.addAll(
        _flattenNavigableDestinations(destination.children, auth),
      );
    }
    return flattened;
  }

  bool _canNavigate(AppNavigationDestination destination, AuthState auth) {
    final requirement = routePermissionForName(destination.name);
    return requirement == null || requirement.isSatisfiedBy(auth.hasPermission);
  }

  bool _matchesDestination(
    String currentPath,
    AppNavigationDestination destination,
  ) {
    if (destination.path == currentPath) {
      return true;
    }

    return destination.selectedPathPatterns.any(
      (pattern) => RoutePermissionRequirement(
        routeName: destination.name,
        pathPattern: pattern,
      ).matchesPath(currentPath),
    );
  }
}

class _NoPermissionsView extends StatelessWidget {
  const _NoPermissionsView({required this.onLogout});

  final Future<void> Function() onLogout;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = FluentTheme.of(context);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: theme.accentColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  FluentIcons.permissions,
                  color: theme.accentColor,
                  size: 30,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                l10n.noVisiblePermissionsTitle,
                textAlign: TextAlign.center,
                style: theme.typography.subtitle,
              ),
              const SizedBox(height: 8),
              Text(
                l10n.noVisiblePermissionsMessage,
                textAlign: TextAlign.center,
                style: theme.typography.body?.copyWith(
                  color: theme.resources.textFillColorSecondary,
                ),
              ),
              const SizedBox(height: 20),
              FilledButton(onPressed: onLogout, child: Text(l10n.logout)),
            ],
          ),
        ),
      ),
    );
  }
}
