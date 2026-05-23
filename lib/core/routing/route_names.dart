class RouteNames {
  const RouteNames._();

  static const dashboard = 'dashboard';
  static const login = 'login';
  static const forgotPassword = 'forgot-password';
  static const resetPassword = 'reset-password';
  static const accessDenied = 'access-denied';
  static const patientPortal = 'patient-portal';
  static const patients = 'patients';
  static const patientProfile = 'patient-profile';
  static const appointments = 'appointments';
  static const visits = 'visits';
  static const visitDetails = 'visit-details';
  static const dentalChart = 'dental-chart';
  static const treatmentPlans = 'treatment-plans';
  static const invoices = 'invoices';
  static const invoiceDetails = 'invoice-details';
  static const payments = 'payments';
  static const expenses = 'expenses';
  static const serviceCatalog = 'service-catalog';
  static const accounting = 'accounting';
  static const cashboxes = 'cashboxes';
  static const bankAccounts = 'bank-accounts';
  static const financialReports = 'financial-reports';
  static const inventory = 'inventory';
  static const inventoryList = 'inventory-list';
  static const inventoryItemDetails = 'inventory-item-details';
  static const purchases = 'purchases';
  static const purchaseDetails = 'purchase-details';
  static const suppliers = 'suppliers';
  static const supplierDetails = 'supplier-details';
  static const labWorks = 'lab-works';
  static const doctors = 'doctors';
  static const doctorDetails = 'doctor-details';
  static const employees = 'employees';
  static const employeeDetails = 'employee-details';
  static const attendance = 'attendance';
  static const employeeLeaves = 'employee-leaves';
  static const payroll = 'payroll';
  static const commissions = 'commissions';
  static const assets = 'assets';
  static const assetDetails = 'asset-details';
  static const reports = 'reports';
  static const settings = 'settings';
  static const notifications = 'notifications';
  static const syncConflicts = 'sync-conflicts';
  static const userManagement = 'user-management';
  static const roleManagement = 'role-management';
  static const permissionMatrix = 'permission-matrix';
}

class RoutePaths {
  const RoutePaths._();

  static const dashboard = '/';
  static const login = '/login';
  static const forgotPassword = '/forgot-password';
  static const resetPassword = '/reset-password/:token';
  static const accessDenied = '/access-denied';
  static const patientPortalTemplate = '/portal/:token';
  static const patients = '/patients';
  static const patientProfileTemplate = '/patients/:uuid';
  static const appointments = '/appointments';
  static const visits = '/visits';
  static const visitDetailsTemplate = '/visits/:uuid';
  static const dentalChart = '/dental-chart';
  static const treatmentPlans = '/treatment-plans';
  static const invoices = '/invoices';
  static const invoiceDetailsTemplate = '/invoices/:uuid';
  static const payments = '/payments';
  static const expenses = '/expenses';
  static const serviceCatalog = '/accounting/services';
  static const accounting = '/accounting';
  static const cashboxes = '/cashboxes';
  static const bankAccounts = '/bank-accounts';
  static const financialReports = '/financial-reports';
  static const inventory = '/inventory';
  static const inventoryList = '/inventory/items';
  static const inventoryItemDetailsTemplate = '/inventory/:uuid';
  static const purchases = '/purchases';
  static const purchaseDetailsTemplate = '/purchases/:uuid';
  static const suppliers = '/suppliers';
  static const supplierDetailsTemplate = '/suppliers/:uuid';
  static const labWorks = '/lab-works';
  static const doctors = '/doctors';
  static const doctorDetailsTemplate = '/doctors/:uuid';
  static const employees = '/employees';
  static const employeeDetailsTemplate = '/employees/:uuid';
  static const attendance = '/attendance';
  static const employeeLeaves = '/employee-leaves';
  static const payroll = '/payroll';
  static const commissions = '/commissions';
  static const assets = '/assets';
  static const assetDetailsTemplate = '/assets/:uuid';
  static const reports = '/reports';
  static const settings = '/settings';
  static const notifications = '/notifications';
  static const syncConflicts = '/sync/conflicts';
  static const userManagement = '/auth/users';
  static const roleManagement = '/auth/roles';
  static const permissionMatrix = '/auth/permissions';

  static String patientProfile(String uuid) => '/patients/$uuid';
  static String resetPasswordPath(String token, {String? email}) {
    final query = email == null || email.isEmpty
        ? ''
        : '?email=${Uri.encodeQueryComponent(email)}';

    return '/reset-password/${Uri.encodeComponent(token)}$query';
  }

  static String patientPortal(String token) => '/portal/$token';
  static String visitDetails(String uuid) => '/visits/$uuid';
  static String invoiceDetails(String uuid) => '/invoices/$uuid';
  static String inventoryItemDetails(String uuid) => '/inventory/$uuid';
  static String purchaseDetails(String uuid) => '/purchases/$uuid';
  static String supplierDetails(String uuid) => '/suppliers/$uuid';
  static String assetDetails(String uuid) => '/assets/$uuid';
  static String doctorDetails(String uuid) => '/doctors/$uuid';
  static String employeeDetails(String uuid) => '/employees/$uuid';
}
