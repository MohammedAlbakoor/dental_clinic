class CashboxModel {
  const CashboxModel({
    required this.uuid,
    required this.name,
    required this.currentBalance,
    required this.status,
    this.id,
    this.branchId,
    this.branchName,
    this.openingBalance = 0,
  });

  final int? id;
  final String uuid;
  final int? branchId;
  final String? branchName;
  final String name;
  final double openingBalance;
  final double currentBalance;
  final String status;

  factory CashboxModel.fromJson(Map<String, dynamic> json) {
    return CashboxModel(
      id: int.tryParse(json['id']?.toString() ?? ''),
      uuid: json['uuid']?.toString() ?? '',
      branchId: int.tryParse(json['branch_id']?.toString() ?? ''),
      branchName: json['branch_name']?.toString(),
      name: json['name']?.toString() ?? '',
      openingBalance:
          double.tryParse(json['opening_balance']?.toString() ?? '') ?? 0,
      currentBalance:
          double.tryParse(json['current_balance']?.toString() ?? '') ?? 0,
      status: json['status']?.toString() ?? 'active',
    );
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'uuid': uuid,
    'branch_id': branchId,
    'branch_name': branchName,
    'name': name,
    'opening_balance': openingBalance,
    'current_balance': currentBalance,
    'status': status,
  };

  Map<String, Object?> toPayload() => {
    'branch_id': branchId,
    'name': name,
    'opening_balance': openingBalance,
  };
}
