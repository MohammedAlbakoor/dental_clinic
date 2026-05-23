import 'package:dental_clinic/core/permissions/permission_keys.dart';
import 'package:dental_clinic/core/routing/app_navigation.dart';
import 'package:dental_clinic/core/routing/route_names.dart';
import 'package:dental_clinic/core/routing/route_permission_matrix.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('all navigation destinations have centralized permission rules', () {
    for (final destination in _allNavigationDestinations()) {
      final requirement = routePermissionForName(destination.name);
      expect(
        requirement,
        isNotNull,
        reason: '${destination.name} must be covered by routePermissionMatrix',
      );
      expect(
        requirement!.anyOf.length + requirement.allOf.length,
        greaterThan(0),
        reason: '${destination.name} must require at least one permission',
      );
    }
  });

  test('detail route paths resolve to their module permissions', () {
    expect(
      routePermissionForPath(RoutePaths.patientProfile('patient-1'))?.allOf,
      contains(PermissionKeys.patientsView),
    );
    expect(
      routePermissionForPath(RoutePaths.visitDetails('visit-1'))?.allOf,
      contains(PermissionKeys.visitsView),
    );
    expect(
      routePermissionForPath(RoutePaths.invoiceDetails('invoice-1'))?.allOf,
      contains(PermissionKeys.financeView),
    );
    expect(
      routePermissionForPath(RoutePaths.inventoryItemDetails('item-1'))?.allOf,
      contains(PermissionKeys.inventoryView),
    );
  });

  test('lab works follows the page-level patients plus chart requirement', () {
    final requirement = routePermissionForName(RouteNames.labWorks);

    expect(requirement?.allOf, contains(PermissionKeys.patientsView));
    expect(requirement?.allOf, contains(PermissionKeys.dentalChartView));
    expect(
      requirement?.isSatisfiedBy(
        (permission) => permission == PermissionKeys.dentalChartView,
      ),
      isFalse,
    );
    expect(
      requirement?.isSatisfiedBy(
        {PermissionKeys.patientsView, PermissionKeys.dentalChartView}.contains,
      ),
      isTrue,
    );
  });

  test('hidden pages are discoverable from parent navigation destinations', () {
    final parentPatterns = {
      for (final destination in appNavigationDestinations)
        destination.name: destination.selectedPathPatterns,
    };
    final childDestinations = {
      for (final destination in appNavigationDestinations)
        destination.name: destination.children.map((child) => child.name),
    };

    expect(
      parentPatterns[RouteNames.accounting],
      containsAll([
        RoutePaths.expenses,
        RoutePaths.cashboxes,
        RoutePaths.bankAccounts,
        RoutePaths.financialReports,
      ]),
    );
    expect(
      parentPatterns[RouteNames.employees],
      containsAll([RoutePaths.attendance, RoutePaths.payroll]),
    );
    expect(
      parentPatterns[RouteNames.doctors],
      contains(RoutePaths.commissions),
    );
    expect(
      childDestinations[RouteNames.accounting],
      containsAll([
        RouteNames.expenses,
        RouteNames.cashboxes,
        RouteNames.bankAccounts,
        RouteNames.financialReports,
      ]),
    );
    expect(
      childDestinations[RouteNames.employees],
      containsAll([RouteNames.attendance, RouteNames.payroll]),
    );
    expect(
      childDestinations[RouteNames.doctors],
      contains(RouteNames.commissions),
    );
  });

  test('dashboard is protected by any existing major module permission', () {
    final requirement = routePermissionForName(RouteNames.dashboard);

    expect(requirement?.anyOf, contains(PermissionKeys.patientsView));
    expect(requirement?.anyOf, contains(PermissionKeys.financeView));
    expect(
      requirement?.isSatisfiedBy(
        (permission) => permission == PermissionKeys.patientsView,
      ),
      isTrue,
    );
    expect(requirement?.isSatisfiedBy((_) => false), isFalse);
  });

  test('route matrix only references known permission keys', () {
    for (final requirement in routePermissionMatrix) {
      expect(
        PermissionKeys.all,
        containsAll(requirement.allOf),
        reason: '${requirement.routeName} has an unknown allOf permission',
      );
      expect(
        PermissionKeys.all,
        containsAll(requirement.anyOf),
        reason: '${requirement.routeName} has an unknown anyOf permission',
      );
    }
  });

  test('financial reports route requires report/profit permissions', () {
    final requirement = routePermissionForName(RouteNames.financialReports);

    expect(requirement?.anyOf, contains(PermissionKeys.financeReportsView));
    expect(requirement?.anyOf, contains(PermissionKeys.financeProfitView));
    expect(
      requirement?.isSatisfiedBy(
        (permission) => permission == PermissionKeys.financeView,
      ),
      isFalse,
    );
  });

  test('public auth routes are intentionally outside permission matrix', () {
    expect(isPublicRoutePath(RoutePaths.login), isTrue);
    expect(isPublicRoutePath(RoutePaths.forgotPassword), isTrue);
    expect(
      isPublicRoutePath(RoutePaths.resetPasswordPath('token-123')),
      isTrue,
    );
    expect(routePermissionForPath(RoutePaths.login), isNull);
    expect(routePermissionForPath(RoutePaths.forgotPassword), isNull);
  });
}

Iterable<AppNavigationDestination> _allNavigationDestinations([
  Iterable<AppNavigationDestination>? destinations,
]) sync* {
  for (final destination in destinations ?? appNavigationDestinations) {
    yield destination;
    yield* _allNavigationDestinations(destination.children);
  }
}
