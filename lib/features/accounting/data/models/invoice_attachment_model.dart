class InvoiceAttachmentModel {
  const InvoiceAttachmentModel({
    required this.uuid,
    this.id,
    this.invoiceId,
    this.invoiceUuid,
    this.title,
    this.originalFilename,
    this.mimeType,
    this.fileSize = 0,
    this.downloadUrl,
    this.createdAt,
    this.updatedAt,
  });

  final int? id;
  final String uuid;
  final int? invoiceId;
  final String? invoiceUuid;
  final String? title;
  final String? originalFilename;
  final String? mimeType;
  final int fileSize;
  final String? downloadUrl;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory InvoiceAttachmentModel.fromJson(Map<String, dynamic> json) {
    return InvoiceAttachmentModel(
      id: int.tryParse(json['id']?.toString() ?? ''),
      uuid: json['uuid']?.toString() ?? '',
      invoiceId: int.tryParse(json['invoice_id']?.toString() ?? ''),
      invoiceUuid: json['invoice_uuid']?.toString(),
      title: json['title']?.toString(),
      originalFilename: json['original_filename']?.toString(),
      mimeType: json['mime_type']?.toString(),
      fileSize: int.tryParse(json['file_size']?.toString() ?? '') ?? 0,
      downloadUrl: json['download_url']?.toString(),
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
      updatedAt: DateTime.tryParse(json['updated_at']?.toString() ?? ''),
    );
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'uuid': uuid,
    'invoice_id': invoiceId,
    'invoice_uuid': invoiceUuid,
    'title': title,
    'original_filename': originalFilename,
    'mime_type': mimeType,
    'file_size': fileSize,
    'download_url': downloadUrl,
    'created_at': createdAt?.toIso8601String(),
    'updated_at': updatedAt?.toIso8601String(),
  };
}
