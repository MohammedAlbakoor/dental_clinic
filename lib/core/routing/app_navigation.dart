import 'package:fluent_ui/fluent_ui.dart';

import '../localization/app_localizations.dart';
import 'route_names.dart';

typedef LocalizedLabel = String Function(AppLocalizations localizations);

class AppNavigationDestination {
  const AppNavigationDestination({
    required this.name,
    required this.path,
    required this.icon,
    required this.label,
    this.children = const [],
    this.selectedPathPatterns = const [],
    this.footer = false,
  });

  final String name;
  final String path;
  final IconData icon;
  final LocalizedLabel label;
  final List<AppNavigationDestination> children;
  final List<String> selectedPathPatterns;
  final bool footer;
}

final appNavigationDestinations = <AppNavigationDestination>[
  AppNavigationDestination(
    name: RouteNames.dashboard,
    path: RoutePaths.dashboard,
    icon: FluentIcons.home,
    label: (l10n) => l10n.dashboard,
  ),
  AppNavigationDestination(
    name: RouteNames.patients,
    path: RoutePaths.patients,
    icon: FluentIcons.people,
    label: (l10n) => l10n.patients,
    selectedPathPatterns: [RoutePaths.patientProfileTemplate],
  ),
  AppNavigationDestination(
    name: RouteNames.appointments,
    path: RoutePaths.appointments,
    icon: FluentIcons.calendar,
    label: (l10n) => l10n.appointments,
  ),
  AppNavigationDestination(
    name: RouteNames.visits,
    path: RoutePaths.visits,
    icon: FluentIcons.clipboard_list,
    label: (l10n) => l10n.visits,
    selectedPathPatterns: [RoutePaths.visitDetailsTemplate],
  ),
  AppNavigationDestination(
    name: RouteNames.dentalChart,
    path: RoutePaths.dentalChart,
    icon: FluentIcons.medical,
    label: (l10n) => l10n.dentalChart,
  ),
  AppNavigationDestination(
    name: RouteNames.treatmentPlans,
    path: RoutePaths.treatmentPlans,
    icon: FluentIcons.test_plan,
    label: (l10n) => l10n.treatmentPlans,
  ),
  AppNavigationDestination(
    name: RouteNames.invoices,
    path: RoutePaths.invoices,
    icon: FluentIcons.invoice,
    label: (l10n) => l10n.invoices,
    selectedPathPatterns: [RoutePaths.invoiceDetailsTemplate],
  ),
  AppNavigationDestination(
    name: RouteNames.payments,
    path: RoutePaths.payments,
    icon: FluentIcons.payment_card,
    label: (l10n) => l10n.payments,
  ),
  AppNavigationDestination(
    name: RouteNames.accounting,
    path: RoutePaths.accounting,
    icon: FluentIcons.bank,
    label: (l10n) => l10n.accounting,
    selectedPathPatterns: [
      RoutePaths.expenses,
      RoutePaths.serviceCatalog,
      RoutePaths.cashboxes,
      RoutePaths.bankAccounts,
      RoutePaths.financialReports,
    ],
    children: [
      AppNavigationDestination(
        name: RouteNames.serviceCatalog,
        path: RoutePaths.serviceCatalog,
        icon: FluentIcons.medical,
        label: (l10n) => l10n.serviceCatalog,
      ),
      AppNavigationDestination(
        name: RouteNames.expenses,
        path: RoutePaths.expenses,
        icon: FluentIcons.remove,
        label: (l10n) => l10n.expenses,
      ),
      AppNavigationDestination(
        name: RouteNames.cashboxes,
        path: RoutePaths.cashboxes,
        icon: FluentIcons.money,
        label: (l10n) => l10n.cashboxes,
      ),
      AppNavigationDestination(
        name: RouteNames.bankAccounts,
        path: RoutePaths.bankAccounts,
        icon: FluentIcons.bank,
        label: (l10n) => l10n.bankAccounts,
      ),
      AppNavigationDestination(
        name: RouteNames.financialReports,
        path: RoutePaths.financialReports,
        icon: FluentIcons.report_document,
        label: (l10n) => l10n.financialReports,
      ),
    ],
  ),
  AppNavigationDestination(
    name: RouteNames.inventory,
    path: RoutePaths.inventory,
    icon: FluentIcons.package,
    label: (l10n) => l10n.inventory,
    selectedPathPatterns: [
      RoutePaths.inventoryList,
      RoutePaths.inventoryItemDetailsTemplate,
    ],
  ),
  AppNavigationDestination(
    name: RouteNames.purchases,
    path: RoutePaths.purchases,
    icon: FluentIcons.shopping_cart,
    label: (l10n) => l10n.purchases,
    selectedPathPatterns: [RoutePaths.purchaseDetailsTemplate],
  ),
  AppNavigationDestination(
    name: RouteNames.suppliers,
    path: RoutePaths.suppliers,
    icon: FluentIcons.shop,
    label: (l10n) => l10n.suppliers,
    selectedPathPatterns: [RoutePaths.supplierDetailsTemplate],
  ),
  AppNavigationDestination(
    name: RouteNames.labWorks,
    path: RoutePaths.labWorks,
    icon: FluentIcons.test_beaker,
    label: (l10n) => l10n.labWorks,
  ),
  AppNavigationDestination(
    name: RouteNames.doctors,
    path: RoutePaths.doctors,
    icon: FluentIcons.medical_care,
    label: (l10n) => l10n.doctors,
    selectedPathPatterns: [
      RoutePaths.doctorDetailsTemplate,
      RoutePaths.commissions,
    ],
    children: [
      AppNavigationDestination(
        name: RouteNames.commissions,
        path: RoutePaths.commissions,
        icon: FluentIcons.payment_card,
        label: (l10n) => l10n.commissions,
      ),
    ],
  ),
  AppNavigationDestination(
    name: RouteNames.employees,
    path: RoutePaths.employees,
    icon: FluentIcons.employee_self_service,
    label: (l10n) => l10n.employees,
    selectedPathPatterns: [
      RoutePaths.employeeDetailsTemplate,
      RoutePaths.attendance,
      RoutePaths.employeeLeaves,
      RoutePaths.payroll,
    ],
    children: [
      AppNavigationDestination(
        name: RouteNames.attendance,
        path: RoutePaths.attendance,
        icon: FluentIcons.accept,
        label: (l10n) => l10n.attendance,
      ),
      AppNavigationDestination(
        name: RouteNames.employeeLeaves,
        path: RoutePaths.employeeLeaves,
        icon: FluentIcons.calendar,
        label: (l10n) => l10n.leaveRequests,
      ),
      AppNavigationDestination(
        name: RouteNames.payroll,
        path: RoutePaths.payroll,
        icon: FluentIcons.money,
        label: (l10n) => l10n.payroll,
      ),
    ],
  ),
  AppNavigationDestination(
    name: RouteNames.assets,
    path: RoutePaths.assets,
    icon: FluentIcons.asset_library,
    label: (l10n) => l10n.assets,
    selectedPathPatterns: [RoutePaths.assetDetailsTemplate],
  ),
  AppNavigationDestination(
    name: RouteNames.reports,
    path: RoutePaths.reports,
    icon: FluentIcons.report_document,
    label: (l10n) => l10n.reports,
  ),
  AppNavigationDestination(
    name: RouteNames.settings,
    path: RoutePaths.settings,
    icon: FluentIcons.settings,
    label: (l10n) => l10n.settings,
    footer: true,
  ),
  AppNavigationDestination(
    name: RouteNames.notifications,
    path: RoutePaths.notifications,
    icon: FluentIcons.ringer,
    label: (l10n) => l10n.notifications,
    footer: true,
  ),
  AppNavigationDestination(
    name: RouteNames.syncConflicts,
    path: RoutePaths.syncConflicts,
    icon: FluentIcons.branch_compare,
    label: (l10n) => l10n.syncConflicts,
    footer: true,
  ),
  AppNavigationDestination(
    name: RouteNames.userManagement,
    path: RoutePaths.userManagement,
    icon: FluentIcons.contact_card,
    label: (l10n) => l10n.users,
    footer: true,
  ),
  AppNavigationDestination(
    name: RouteNames.roleManagement,
    path: RoutePaths.roleManagement,
    icon: FluentIcons.permissions,
    label: (l10n) => l10n.roles,
    footer: true,
  ),
  AppNavigationDestination(
    name: RouteNames.permissionMatrix,
    path: RoutePaths.permissionMatrix,
    icon: FluentIcons.security_group,
    label: (l10n) => l10n.permissions,
    footer: true,
  ),
];
