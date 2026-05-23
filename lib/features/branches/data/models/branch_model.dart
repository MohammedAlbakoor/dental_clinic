class BranchModel {
  const BranchModel({
    required this.id,
    required this.uuid,
    required this.name,
    required this.code,
    required this.status,
    this.phone,
    this.address,
    this.isDefault = false,
  });

  final int id;
  final String uuid;
  final String name;
  final String code;
  final String status;
  final String? phone;
  final String? address;
  final bool isDefault;

  factory BranchModel.fromJson(Map<String, dynamic> json) {
    return BranchModel(
      id: int.tryParse(json['id']?.toString() ?? '') ?? 0,
      uuid: json['uuid']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      code: json['code']?.toString() ?? '',
      status: json['status']?.toString() ?? 'inactive',
      phone: json['phone']?.toString(),
      address: json['address']?.toString(),
      isDefault: json['is_default'] == true,
    );
  }

  Map<String, dynamic> toCreatePayload() {
    return {
      'name': name,
      if (code.trim().isNotEmpty) 'code': code.trim(),
      if (phone?.trim().isNotEmpty ?? false) 'phone': phone!.trim(),
      if (address?.trim().isNotEmpty ?? false) 'address': address!.trim(),
    };
  }
}
