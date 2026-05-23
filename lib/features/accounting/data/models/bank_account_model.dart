class BankAccountModel {
  const BankAccountModel({
    required this.uuid,
    required this.bankName,
    required this.accountName,
    required this.currentBalance,
    this.id,
    this.accountNumber,
  });

  final int? id;
  final String uuid;
  final String bankName;
  final String accountName;
  final String? accountNumber;
  final double currentBalance;

  factory BankAccountModel.fromJson(Map<String, dynamic> json) {
    return BankAccountModel(
      id: int.tryParse(json['id']?.toString() ?? ''),
      uuid: json['uuid']?.toString() ?? '',
      bankName: json['bank_name']?.toString() ?? '',
      accountName: json['account_name']?.toString() ?? '',
      accountNumber: json['account_number']?.toString(),
      currentBalance:
          double.tryParse(json['current_balance']?.toString() ?? '') ?? 0,
    );
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'uuid': uuid,
    'bank_name': bankName,
    'account_name': accountName,
    'account_number': accountNumber,
    'current_balance': currentBalance,
  };
}
