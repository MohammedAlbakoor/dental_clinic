import '../permissions/permission_keys.dart';
import 'route_names.dart';

typedef PermissionChecker = bool Function(String permission);

class RoutePermissionRequirement {
  const RoutePermissionRequirement({
    required this.routeName,
    required this.pathPattern,
    this.anyOf = const {},
    this.allOf = const {},
  });

  final String routeName;
  final String pathPattern;
  final Set<String> anyOf;
  final Set<String> allOf;

  bool isSatisfiedBy(PermissionChecker hasPermission) {
    final hasAllRequired = allOf.every(hasPermission);
    final hasAnyRequired = anyOf.isEmpty || anyOf.any(hasPermission);
    return hasAllRequired && hasAnyRequired;
  }

  bool matchesPath(String path) {
    final routeSegments = _segments(pathPattern);
    final pathSegments = _segments(path);
    if (routeSegments.length != pathSegments.length) {
      return false;
    }

    for (var index = 0; index < routeSegments.length; index += 1) {
      final routeSegment = routeSegments[index];
      if (routeSegment.startsWith(':')) {
        continue;
      }
      if (routeSegment != pathSegments[index]) {
        return false;
      }
    }

    return true;
  }
}

const routePermissionMatrix = <RoutePermissionRequirement>[
  RoutePermissionRequirement(
    routeName: RouteNames.dashboard,
    pathPattern: RoutePaths.dashboard,
    anyOf: _dashboardPermissions,
  ),
  RoutePermissionRequirement(
    routeName: RouteNames.patients,
    pathPattern: RoutePaths.patients,
    allOf: {PermissionKeys.patientsView},
  ),
  RoutePermissionRequirement(
    routeName: RouteNames.patientProfile,
    pathPattern: RoutePaths.patientProfileTemplate,
    allOf: {PermissionKeys.patientsView},
  ),
  RoutePermissionRequirement(
    routeName: RouteNames.appointments,
    pathPattern: RoutePaths.appointments,
    allOf: {PermissionKeys.appointmentsView},
  ),
  RoutePermissionRequirement(
    routeName: RouteNames.visits,
    pathPattern: RoutePaths.visits,
    allOf: {PermissionKeys.visitsView},
  ),
  RoutePermissionRequirement(
    routeName: RouteNames.visitDetails,
    pathPattern: RoutePaths.visitDetailsTemplate,
    allOf: {PermissionKeys.visitsView},
  ),
  RoutePermissionRequirement(
    routeName: RouteNames.dentalChart,
    pathPattern: RoutePaths.dentalChart,
    allOf: {PermissionKeys.dentalChartView},
  ),
  RoutePermissionRequirement(
    routeName: RouteNames.labWorks,
    pathPattern: RoutePaths.labWorks,
    allOf: {PermissionKeys.patientsView, PermissionKeys.dentalChartView},
  ),
  RoutePermissionRequirement(
    routeName: RouteNames.treatmentPlans,
    pathPattern: RoutePaths.treatmentPlans,
    allOf: {PermissionKeys.treatmentPlansView},
  ),
  RoutePermissionRequirement(
    routeName: RouteNames.accounting,
    pathPattern: RoutePaths.accounting,
    allOf: {PermissionKeys.financeView},
  ),
  RoutePermissionRequirement(
    routeName: RouteNames.invoices,
    pathPattern: RoutePaths.invoices,
    allOf: {PermissionKeys.financeView},
  ),
  RoutePermissionRequirement(
    routeName: RouteNames.invoiceDetails,
    pathPattern: RoutePaths.invoiceDetailsTemplate,
    allOf: {PermissionKeys.financeView},
  ),
  RoutePermissionRequirement(
    routeName: RouteNames.payments,
    pathPattern: RoutePaths.payments,
    allOf: {PermissionKeys.financeView},
  ),
  RoutePermissionRequirement(
    routeName: RouteNames.serviceCatalog,
    pathPattern: RoutePaths.serviceCatalog,
    allOf: {PermissionKeys.financeView},
  ),
  RoutePermissionRequirement(
    routeName: RouteNames.expenses,
    pathPattern: RoutePaths.expenses,
    allOf: {PermissionKeys.financeView},
  ),
  RoutePermissionRequirement(
    routeName: RouteNames.cashboxes,
    pathPattern: RoutePaths.cashboxes,
    allOf: {PermissionKeys.financeView},
  ),
  RoutePermissionRequirement(
    routeName: RouteNames.bankAccounts,
    pathPattern: RoutePaths.bankAccounts,
    allOf: {PermissionKeys.financeView},
  ),
  RoutePermissionRequirement(
    routeName: RouteNames.financialReports,
    pathPattern: RoutePaths.financialReports,
    anyOf: {
      PermissionKeys.financeReportsView,
      PermissionKeys.financeProfitView,
    },
  ),
  RoutePermissionRequirement(
    routeName: RouteNames.inventory,
    pathPattern: RoutePaths.inventory,
    allOf: {PermissionKeys.inventoryView},
  ),
  RoutePermissionRequirement(
    routeName: RouteNames.inventoryList,
    pathPattern: RoutePaths.inventoryList,
    allOf: {PermissionKeys.inventoryView},
  ),
  RoutePermissionRequirement(
    routeName: RouteNames.inventoryItemDetails,
    pathPattern: RoutePaths.inventoryItemDetailsTemplate,
    allOf: {PermissionKeys.inventoryView},
  ),
  RoutePermissionRequirement(
    routeName: RouteNames.purchases,
    pathPattern: RoutePaths.purchases,
    allOf: {PermissionKeys.purchasesView},
  ),
  RoutePermissionRequirement(
    routeName: RouteNames.purchaseDetails,
    pathPattern: RoutePaths.purchaseDetailsTemplate,
    allOf: {PermissionKeys.purchasesView},
  ),
  RoutePermissionRequirement(
    routeName: RouteNames.suppliers,
    pathPattern: RoutePaths.suppliers,
    allOf: {PermissionKeys.suppliersView},
  ),
  RoutePermissionRequirement(
    routeName: RouteNames.supplierDetails,
    pathPattern: RoutePaths.supplierDetailsTemplate,
    allOf: {PermissionKeys.suppliersView},
  ),
  RoutePermissionRequirement(
    routeName: RouteNames.assets,
    pathPattern: RoutePaths.assets,
    allOf: {PermissionKeys.assetsView},
  ),
  RoutePermissionRequirement(
    routeName: RouteNames.assetDetails,
    pathPattern: RoutePaths.assetDetailsTemplate,
    allOf: {PermissionKeys.assetsView},
  ),
  RoutePermissionRequirement(
    routeName: RouteNames.doctors,
    pathPattern: RoutePaths.doctors,
    allOf: {PermissionKeys.doctorsView},
  ),
  RoutePermissionRequirement(
    routeName: RouteNames.doctorDetails,
    pathPattern: RoutePaths.doctorDetailsTemplate,
    allOf: {PermissionKeys.doctorsView},
  ),
  RoutePermissionRequirement(
    routeName: RouteNames.employees,
    pathPattern: RoutePaths.employees,
    allOf: {PermissionKeys.employeesView},
  ),
  RoutePermissionRequirement(
    routeName: RouteNames.employeeDetails,
    pathPattern: RoutePaths.employeeDetailsTemplate,
    allOf: {PermissionKeys.employeesView},
  ),
  RoutePermissionRequirement(
    routeName: RouteNames.attendance,
    pathPattern: RoutePaths.attendance,
    allOf: {PermissionKeys.employeesView},
  ),
  RoutePermissionRequirement(
    routeName: RouteNames.employeeLeaves,
    pathPattern: RoutePaths.employeeLeaves,
    allOf: {PermissionKeys.employeeLeavesView},
  ),
  RoutePermissionRequirement(
    routeName: RouteNames.payroll,
    pathPattern: RoutePaths.payroll,
    allOf: {PermissionKeys.payrollView},
  ),
  RoutePermissionRequirement(
    routeName: RouteNames.commissions,
    pathPattern: RoutePaths.commissions,
    allOf: {PermissionKeys.commissionsView},
  ),
  RoutePermissionRequirement(
    routeName: RouteNames.reports,
    pathPattern: RoutePaths.reports,
    allOf: {PermissionKeys.reportsView},
  ),
  RoutePermissionRequirement(
    routeName: RouteNames.settings,
    pathPattern: RoutePaths.settings,
    allOf: {PermissionKeys.settingsView},
  ),
  RoutePermissionRequirement(
    routeName: RouteNames.notifications,
    pathPattern: RoutePaths.notifications,
    allOf: {PermissionKeys.notificationsView},
  ),
  RoutePermissionRequirement(
    routeName: RouteNames.syncConflicts,
    pathPattern: RoutePaths.syncConflicts,
    allOf: {PermissionKeys.syncManage},
  ),
  RoutePermissionRequirement(
    routeName: RouteNames.userManagement,
    pathPattern: RoutePaths.userManagement,
    allOf: {PermissionKeys.usersManage},
  ),
  RoutePermissionRequirement(
    routeName: RouteNames.roleManagement,
    pathPattern: RoutePaths.roleManagement,
    allOf: {PermissionKeys.usersManage},
  ),
  RoutePermissionRequirement(
    routeName: RouteNames.permissionMatrix,
    pathPattern: RoutePaths.permissionMatrix,
    allOf: {PermissionKeys.usersManage},
  ),
];

const publicRoutePaths = <String>{RoutePaths.login, RoutePaths.forgotPassword};

const _dashboardPermissions = <String>{
  PermissionKeys.patientsView,
  PermissionKeys.appointmentsView,
  PermissionKeys.visitsView,
  PermissionKeys.dentalChartView,
  PermissionKeys.treatmentPlansView,
  PermissionKeys.financeView,
  PermissionKeys.inventoryView,
  PermissionKeys.purchasesView,
  PermissionKeys.suppliersView,
  PermissionKeys.doctorsView,
  PermissionKeys.employeesView,
  PermissionKeys.assetsView,
  PermissionKeys.reportsView,
  PermissionKeys.settingsView,
  PermissionKeys.usersManage,
};

RoutePermissionRequirement? routePermissionForName(String? routeName) {
  if (routeName == null) {
    return null;
  }
  for (final requirement in routePermissionMatrix) {
    if (requirement.routeName == routeName) {
      return requirement;
    }
  }
  return null;
}

RoutePermissionRequirement? routePermissionForPath(String path) {
  for (final requirement in routePermissionMatrix) {
    if (requirement.matchesPath(path)) {
      return requirement;
    }
  }
  return null;
}

bool isPublicRoutePath(String path) {
  return publicRoutePaths.contains(path) ||
      RoutePermissionRequirement(
        routeName: RouteNames.resetPassword,
        pathPattern: RoutePaths.resetPassword,
      ).matchesPath(path) ||
      RoutePermissionRequirement(
        routeName: RouteNames.patientPortal,
        pathPattern: RoutePaths.patientPortalTemplate,
      ).matchesPath(path);
}

List<String> _segments(String path) {
  return path.split('/').where((segment) => segment.isNotEmpty).toList();
}
