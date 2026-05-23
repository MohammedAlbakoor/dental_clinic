import 'finance_sync_status.dart';

class ExpenseModel {
  const ExpenseModel({
    required this.uuid,
    required this.amount,
    required this.expenseDate,
    required this.paymentMethod,
    required this.description,
    this.id,
    this.branchId,
    this.expenseCategoryId,
    this.expenseCategoryCode,
    this.expenseCategoryName,
    this.cashboxId,
    this.cashboxUuid,
    this.bankAccountId,
    this.bankAccountUuid,
    this.attachmentFileId,
    this.syncVersion = 1,
    this.createdAt,
    this.updatedAt,
    this.syncStatus = FinanceSyncStatus.synced,
  });

  final int? id;
  final String uuid;
  final int? branchId;
  final int? expenseCategoryId;
  final String? expenseCategoryCode;
  final String? expenseCategoryName;
  final double amount;
  final DateTime expenseDate;
  final String paymentMethod;
  final int? cashboxId;
  final String? cashboxUuid;
  final int? bankAccountId;
  final String? bankAccountUuid;
  final String description;
  final int? attachmentFileId;
  final int syncVersion;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final FinanceSyncStatus syncStatus;

  bool get hasPendingSync => syncStatus != FinanceSyncStatus.synced;

  ExpenseModel copyWith({
    int? id,
    String? uuid,
    int? branchId,
    int? expenseCategoryId,
    String? expenseCategoryCode,
    String? expenseCategoryName,
    double? amount,
    DateTime? expenseDate,
    String? paymentMethod,
    int? cashboxId,
    String? cashboxUuid,
    int? bankAccountId,
    String? bankAccountUuid,
    String? description,
    int? attachmentFileId,
    int? syncVersion,
    DateTime? createdAt,
    DateTime? updatedAt,
    FinanceSyncStatus? syncStatus,
  }) {
    return ExpenseModel(
      id: id ?? this.id,
      uuid: uuid ?? this.uuid,
      branchId: branchId ?? this.branchId,
      expenseCategoryId: expenseCategoryId ?? this.expenseCategoryId,
      expenseCategoryCode: expenseCategoryCode ?? this.expenseCategoryCode,
      expenseCategoryName: expenseCategoryName ?? this.expenseCategoryName,
      amount: amount ?? this.amount,
      expenseDate: expenseDate ?? this.expenseDate,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      cashboxId: cashboxId ?? this.cashboxId,
      cashboxUuid: cashboxUuid ?? this.cashboxUuid,
      bankAccountId: bankAccountId ?? this.bankAccountId,
      bankAccountUuid: bankAccountUuid ?? this.bankAccountUuid,
      description: description ?? this.description,
      attachmentFileId: attachmentFileId ?? this.attachmentFileId,
      syncVersion: syncVersion ?? this.syncVersion,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      syncStatus: syncStatus ?? this.syncStatus,
    );
  }

  factory ExpenseModel.fromJson(
    Map<String, dynamic> json, {
    FinanceSyncStatus syncStatus = FinanceSyncStatus.synced,
  }) {
    return ExpenseModel(
      id: int.tryParse(json['id']?.toString() ?? ''),
      uuid: json['uuid']?.toString() ?? '',
      branchId: int.tryParse(json['branch_id']?.toString() ?? ''),
      expenseCategoryId: int.tryParse(
        json['expense_category_id']?.toString() ?? '',
      ),
      expenseCategoryCode: json['expense_category_code']?.toString(),
      expenseCategoryName: json['expense_category_name']?.toString(),
      amount: double.tryParse(json['amount']?.toString() ?? '') ?? 0,
      expenseDate:
          DateTime.tryParse(json['expense_date']?.toString() ?? '') ??
          DateTime.now(),
      paymentMethod: json['payment_method']?.toString() ?? 'cash',
      cashboxId: int.tryParse(json['cashbox_id']?.toString() ?? ''),
      cashboxUuid: json['cashbox_uuid']?.toString(),
      bankAccountId: int.tryParse(json['bank_account_id']?.toString() ?? ''),
      bankAccountUuid: json['bank_account_uuid']?.toString(),
      description: json['description']?.toString() ?? '',
      attachmentFileId: int.tryParse(
        json['attachment_file_id']?.toString() ?? '',
      ),
      syncVersion: int.tryParse(json['sync_version']?.toString() ?? '') ?? 1,
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
      updatedAt: DateTime.tryParse(json['updated_at']?.toString() ?? ''),
      syncStatus: syncStatus,
    );
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'uuid': uuid,
    'branch_id': branchId,
    'expense_category_id': expenseCategoryId,
    'expense_category_code': expenseCategoryCode,
    'expense_category_name': expenseCategoryName,
    'amount': amount,
    'expense_date': expenseDate.toIso8601String(),
    'payment_method': paymentMethod,
    'cashbox_id': cashboxId,
    'cashbox_uuid': cashboxUuid,
    'bank_account_id': bankAccountId,
    'bank_account_uuid': bankAccountUuid,
    'description': description,
    'attachment_file_id': attachmentFileId,
    'sync_version': syncVersion,
    'created_at': createdAt?.toIso8601String(),
    'updated_at': updatedAt?.toIso8601String(),
  };

  Map<String, Object?> toPayload() => {
    'branch_id': branchId,
    'expense_category_id': expenseCategoryId,
    'expense_category_code': expenseCategoryCode,
    'amount': amount,
    'expense_date': expenseDate.toIso8601String(),
    'payment_method': paymentMethod,
    'cashbox_id': cashboxId,
    'cashbox_uuid': cashboxUuid,
    'bank_account_id': bankAccountId,
    'bank_account_uuid': bankAccountUuid,
    'description': description,
    'attachment_file_id': attachmentFileId,
  };
}
