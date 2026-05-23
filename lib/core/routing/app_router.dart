import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/controllers/auth_controller.dart';
import '../../features/auth/presentation/pages/access_denied_page.dart';
import '../../features/auth/presentation/pages/forgot_password_page.dart';
import '../../features/auth/presentation/pages/login_page.dart';
import '../../features/auth/presentation/pages/permissions_matrix_page.dart';
import '../../features/auth/presentation/pages/reset_password_page.dart';
import '../../features/auth/presentation/pages/roles_management_page.dart';
import '../../features/auth/presentation/pages/users_management_page.dart';
import '../../features/dashboard/presentation/pages/enterprise_dashboard_page.dart';
import '../../features/dental_chart/presentation/pages/dental_chart_page.dart';
import '../../features/dental_chart/presentation/pages/lab_works_page.dart';
import '../../features/appointments/presentation/pages/appointments_calendar_page.dart';
import '../../features/accounting/presentation/pages/bank_accounts_page.dart';
import '../../features/accounting/presentation/pages/cashbox_page.dart';
import '../../features/accounting/presentation/pages/expenses_list_page.dart';
import '../../features/accounting/presentation/pages/financial_dashboard_page.dart';
import '../../features/accounting/presentation/pages/financial_reports_page.dart';
import '../../features/accounting/presentation/pages/invoice_detail_page.dart';
import '../../features/accounting/presentation/pages/invoices_list_page.dart';
import '../../features/accounting/presentation/pages/payments_list_page.dart';
import '../../features/accounting/presentation/pages/service_catalog_page.dart';
import '../../features/assets/presentation/pages/asset_details_page.dart';
import '../../features/assets/presentation/pages/assets_list_page.dart';
import '../../features/hr/presentation/pages/attendance_page.dart';
import '../../features/hr/presentation/pages/commissions_page.dart';
import '../../features/hr/presentation/pages/doctor_profile_page.dart';
import '../../features/hr/presentation/pages/doctors_list_page.dart';
import '../../features/hr/presentation/pages/employee_profile_page.dart';
import '../../features/hr/presentation/pages/employees_list_page.dart';
import '../../features/hr/presentation/pages/payroll_page.dart';
import '../../features/hr/presentation/pages/employee_leaves_page.dart';
import '../../features/inventory/presentation/pages/inventory_dashboard_page.dart';
import '../../features/inventory/presentation/pages/inventory_item_details_page.dart';
import '../../features/inventory/presentation/pages/inventory_list_page.dart';
import '../../features/inventory/presentation/pages/purchase_details_page.dart';
import '../../features/inventory/presentation/pages/purchases_list_page.dart';
import '../../features/inventory/presentation/pages/supplier_details_page.dart';
import '../../features/inventory/presentation/pages/suppliers_list_page.dart';
import '../../features/notifications/presentation/pages/notifications_page.dart';
import '../../features/patient_portal/presentation/pages/patient_portal_page.dart';
import '../../features/patients/presentation/pages/patient_profile_page.dart';
import '../../features/patients/presentation/pages/patients_list_page.dart';
import '../../features/reports/presentation/pages/reports_dashboard_page.dart';
import '../../features/settings/presentation/pages/settings_page.dart';
import '../../features/sync/presentation/pages/sync_conflicts_page.dart';
import '../../features/treatment_plans/presentation/pages/treatment_plans_page.dart';
import '../../features/visits/presentation/pages/visit_details_page.dart';
import '../../features/visits/presentation/pages/visits_list_page.dart';
import '../../shared/widgets/app_shell.dart';
import '../../shared/widgets/foundation_page.dart';
import 'app_navigation.dart';
import 'route_names.dart';
import 'route_permission_matrix.dart';

final _routerRefreshProvider = Provider<ValueNotifier<int>>((ref) {
  final notifier = ValueNotifier<int>(0);
  ref.listen(authControllerProvider, (_, next) {
    notifier.value++;
  });
  ref.onDispose(notifier.dispose);
  return notifier;
});

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: RoutePaths.dashboard,
    refreshListenable: ref.watch(_routerRefreshProvider),
    redirect: (context, state) {
      final auth = ref.read(authControllerProvider);
      final path = state.uri.path;
      final publicRoute = isPublicRoutePath(path);

      if (!auth.isAuthenticated && !publicRoute) {
        return RoutePaths.login;
      }

      final authEntryRoute =
          path == RoutePaths.login ||
          path == RoutePaths.forgotPassword ||
          RoutePermissionRequirement(
            routeName: RouteNames.resetPassword,
            pathPattern: RoutePaths.resetPassword,
          ).matchesPath(path);
      if (auth.isAuthenticated && authEntryRoute) {
        return RoutePaths.dashboard;
      }

      if (path == RoutePaths.accessDenied) {
        return null;
      }

      final permissionRequirement =
          routePermissionForName(state.name) ?? routePermissionForPath(path);
      if (permissionRequirement != null &&
          !permissionRequirement.isSatisfiedBy(auth.hasPermission)) {
        return RoutePaths.accessDenied;
      }

      return null;
    },
    routes: [
      GoRoute(
        path: RoutePaths.login,
        name: RouteNames.login,
        builder: (context, state) => const LoginPage(),
      ),
      GoRoute(
        path: RoutePaths.forgotPassword,
        name: RouteNames.forgotPassword,
        builder: (context, state) => const ForgotPasswordPage(),
      ),
      GoRoute(
        path: RoutePaths.resetPassword,
        name: RouteNames.resetPassword,
        builder: (context, state) => ResetPasswordPage(
          token: state.pathParameters['token'] ?? '',
          email: state.uri.queryParameters['email'],
        ),
      ),
      GoRoute(
        path: RoutePaths.accessDenied,
        name: RouteNames.accessDenied,
        builder: (context, state) => const AccessDeniedPage(),
      ),
      GoRoute(
        path: RoutePaths.patientPortalTemplate,
        name: RouteNames.patientPortal,
        builder: (context, state) {
          return PatientPortalPage(token: state.pathParameters['token'] ?? '');
        },
      ),
      ShellRoute(
        builder: (context, state, child) => AppShell(child: child),
        routes: [
          for (final destination in appNavigationDestinations)
            GoRoute(
              path: destination.path,
              name: destination.name,
              builder: (context, state) {
                if (destination.name == RouteNames.dashboard) {
                  return const EnterpriseDashboardPage();
                }

                if (destination.name == RouteNames.patients) {
                  return const PatientsListPage();
                }

                if (destination.name == RouteNames.appointments) {
                  return const AppointmentsCalendarPage();
                }

                if (destination.name == RouteNames.visits) {
                  return const VisitsListPage();
                }

                if (destination.name == RouteNames.dentalChart) {
                  return const DentalChartPage();
                }

                if (destination.name == RouteNames.treatmentPlans) {
                  return const TreatmentPlansPage();
                }

                if (destination.name == RouteNames.accounting) {
                  return const FinancialDashboardPage();
                }

                if (destination.name == RouteNames.invoices) {
                  return const InvoicesListPage();
                }

                if (destination.name == RouteNames.payments) {
                  return const PaymentsListPage();
                }

                if (destination.name == RouteNames.inventory) {
                  return const InventoryDashboardPage();
                }

                if (destination.name == RouteNames.purchases) {
                  return const PurchasesListPage();
                }

                if (destination.name == RouteNames.suppliers) {
                  return const SuppliersListPage();
                }

                if (destination.name == RouteNames.labWorks) {
                  return const LabWorksPage();
                }

                if (destination.name == RouteNames.assets) {
                  return const AssetsListPage();
                }

                if (destination.name == RouteNames.doctors) {
                  return const DoctorsListPage();
                }

                if (destination.name == RouteNames.employees) {
                  return const EmployeesListPage();
                }

                if (destination.name == RouteNames.reports) {
                  return const ReportsDashboardPage();
                }

                if (destination.name == RouteNames.userManagement) {
                  return const UsersManagementPage();
                }

                if (destination.name == RouteNames.syncConflicts) {
                  return const SyncConflictsPage();
                }

                if (destination.name == RouteNames.notifications) {
                  return const NotificationsPage();
                }

                if (destination.name == RouteNames.settings) {
                  return const SettingsPage();
                }

                if (destination.name == RouteNames.roleManagement) {
                  return const RolesManagementPage();
                }

                if (destination.name == RouteNames.permissionMatrix) {
                  return const PermissionsMatrixPage();
                }

                return const NotFoundPage();
              },
            ),
          GoRoute(
            path: RoutePaths.patientProfileTemplate,
            name: RouteNames.patientProfile,
            builder: (context, state) {
              return PatientProfilePage(
                uuid: state.pathParameters['uuid'] ?? '',
              );
            },
          ),
          GoRoute(
            path: RoutePaths.visitDetailsTemplate,
            name: RouteNames.visitDetails,
            builder: (context, state) {
              return VisitDetailsPage(uuid: state.pathParameters['uuid'] ?? '');
            },
          ),
          GoRoute(
            path: RoutePaths.invoiceDetailsTemplate,
            name: RouteNames.invoiceDetails,
            builder: (context, state) {
              return InvoiceDetailPage(
                uuid: state.pathParameters['uuid'] ?? '',
              );
            },
          ),
          GoRoute(
            path: RoutePaths.serviceCatalog,
            name: RouteNames.serviceCatalog,
            builder: (context, state) => const ServiceCatalogPage(),
          ),
          GoRoute(
            path: RoutePaths.expenses,
            name: RouteNames.expenses,
            builder: (context, state) => const ExpensesListPage(),
          ),
          GoRoute(
            path: RoutePaths.cashboxes,
            name: RouteNames.cashboxes,
            builder: (context, state) => const CashboxPage(),
          ),
          GoRoute(
            path: RoutePaths.bankAccounts,
            name: RouteNames.bankAccounts,
            builder: (context, state) => const BankAccountsPage(),
          ),
          GoRoute(
            path: RoutePaths.financialReports,
            name: RouteNames.financialReports,
            builder: (context, state) => const FinancialReportsPage(),
          ),
          GoRoute(
            path: RoutePaths.inventoryList,
            name: RouteNames.inventoryList,
            builder: (context, state) => const InventoryListPage(),
          ),
          GoRoute(
            path: RoutePaths.inventoryItemDetailsTemplate,
            name: RouteNames.inventoryItemDetails,
            builder: (context, state) {
              return InventoryItemDetailsPage(
                uuid: state.pathParameters['uuid'] ?? '',
              );
            },
          ),
          GoRoute(
            path: RoutePaths.purchaseDetailsTemplate,
            name: RouteNames.purchaseDetails,
            builder: (context, state) {
              return PurchaseDetailsPage(
                uuid: state.pathParameters['uuid'] ?? '',
              );
            },
          ),
          GoRoute(
            path: RoutePaths.supplierDetailsTemplate,
            name: RouteNames.supplierDetails,
            builder: (context, state) {
              return SupplierDetailsPage(
                uuid: state.pathParameters['uuid'] ?? '',
              );
            },
          ),
          GoRoute(
            path: RoutePaths.assetDetailsTemplate,
            name: RouteNames.assetDetails,
            builder: (context, state) {
              return AssetDetailsPage(uuid: state.pathParameters['uuid'] ?? '');
            },
          ),
          GoRoute(
            path: RoutePaths.doctorDetailsTemplate,
            name: RouteNames.doctorDetails,
            builder: (context, state) {
              return DoctorProfilePage(
                uuid: state.pathParameters['uuid'] ?? '',
              );
            },
          ),
          GoRoute(
            path: RoutePaths.employeeDetailsTemplate,
            name: RouteNames.employeeDetails,
            builder: (context, state) {
              return EmployeeProfilePage(
                uuid: state.pathParameters['uuid'] ?? '',
              );
            },
          ),
          GoRoute(
            path: RoutePaths.attendance,
            name: RouteNames.attendance,
            builder: (context, state) => const AttendancePage(),
          ),
          GoRoute(
            path: RoutePaths.employeeLeaves,
            name: RouteNames.employeeLeaves,
            builder: (context, state) => const EmployeeLeavesPage(),
          ),
          GoRoute(
            path: RoutePaths.payroll,
            name: RouteNames.payroll,
            builder: (context, state) => const PayrollPage(),
          ),
          GoRoute(
            path: RoutePaths.commissions,
            name: RouteNames.commissions,
            builder: (context, state) => const CommissionsPage(),
          ),
        ],
      ),
    ],
    errorBuilder: (context, state) => const NotFoundPage(),
  );
});
