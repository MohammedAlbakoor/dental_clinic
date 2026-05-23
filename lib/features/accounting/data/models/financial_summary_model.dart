class FinancialSummaryModel {
  const FinancialSummaryModel({
    this.todayIncome = 0,
    this.todayExpenses = 0,
    this.netProfit = 0,
    this.pendingDebts = 0,
    this.cashboxBalance = 0,
    this.bankBalance = 0,
    this.monthlyRevenue = 0,
    this.doctorCommissionsDue = 0,
    this.charts = const {},
  });

  final double todayIncome;
  final double todayExpenses;
  final double netProfit;
  final double pendingDebts;
  final double cashboxBalance;
  final double bankBalance;
  final double monthlyRevenue;
  final double doctorCommissionsDue;
  final Map<String, dynamic> charts;

  factory FinancialSummaryModel.fromJson(Map<String, dynamic> json) {
    return FinancialSummaryModel(
      todayIncome: double.tryParse(json['today_income']?.toString() ?? '') ?? 0,
      todayExpenses:
          double.tryParse(json['today_expenses']?.toString() ?? '') ?? 0,
      netProfit: double.tryParse(json['net_profit']?.toString() ?? '') ?? 0,
      pendingDebts:
          double.tryParse(json['pending_debts']?.toString() ?? '') ?? 0,
      cashboxBalance:
          double.tryParse(json['cashbox_balance']?.toString() ?? '') ?? 0,
      bankBalance: double.tryParse(json['bank_balance']?.toString() ?? '') ?? 0,
      monthlyRevenue:
          double.tryParse(json['monthly_revenue']?.toString() ?? '') ?? 0,
      doctorCommissionsDue:
          double.tryParse(json['doctor_commissions_due']?.toString() ?? '') ??
          0,
      charts: json['charts'] is Map<String, dynamic>
          ? json['charts'] as Map<String, dynamic>
          : const {},
    );
  }
}

class ProfitLossModel {
  const ProfitLossModel({
    required this.from,
    required this.to,
    this.revenue = 0,
    this.expenses = 0,
    this.grossProfit = 0,
    this.netProfit = 0,
  });

  final DateTime from;
  final DateTime to;
  final double revenue;
  final double expenses;
  final double grossProfit;
  final double netProfit;

  factory ProfitLossModel.fromJson(Map<String, dynamic> json) {
    return ProfitLossModel(
      from: DateTime.tryParse(json['from']?.toString() ?? '') ?? DateTime.now(),
      to: DateTime.tryParse(json['to']?.toString() ?? '') ?? DateTime.now(),
      revenue: double.tryParse(json['revenue']?.toString() ?? '') ?? 0,
      expenses: double.tryParse(json['expenses']?.toString() ?? '') ?? 0,
      grossProfit: double.tryParse(json['gross_profit']?.toString() ?? '') ?? 0,
      netProfit: double.tryParse(json['net_profit']?.toString() ?? '') ?? 0,
    );
  }
}

class PatientBalanceModel {
  const PatientBalanceModel({
    required this.patientUuid,
    required this.patientName,
    required this.balance,
    required this.invoiceCount,
  });

  final String patientUuid;
  final String patientName;
  final double balance;
  final int invoiceCount;

  factory PatientBalanceModel.fromJson(Map<String, dynamic> json) {
    return PatientBalanceModel(
      patientUuid: json['patient_uuid']?.toString() ?? '',
      patientName: json['patient_name']?.toString() ?? '',
      balance: double.tryParse(json['balance']?.toString() ?? '') ?? 0,
      invoiceCount: int.tryParse(json['invoice_count']?.toString() ?? '') ?? 0,
    );
  }
}

class DoctorCommissionModel {
  const DoctorCommissionModel({
    required this.doctorId,
    required this.revenue,
    required this.commissionRate,
    required this.commissionDue,
    this.doctorName,
  });

  final int doctorId;
  final String? doctorName;
  final double revenue;
  final double commissionRate;
  final double commissionDue;

  factory DoctorCommissionModel.fromJson(Map<String, dynamic> json) {
    return DoctorCommissionModel(
      doctorId: int.tryParse(json['doctor_id']?.toString() ?? '') ?? 0,
      doctorName: json['doctor_name']?.toString(),
      revenue: double.tryParse(json['revenue']?.toString() ?? '') ?? 0,
      commissionRate:
          double.tryParse(json['commission_rate']?.toString() ?? '') ?? 0,
      commissionDue:
          double.tryParse(json['commission_due']?.toString() ?? '') ?? 0,
    );
  }
}
