import 'dart:convert';
import 'dart:typed_data';

class ExportFileModel {
  const ExportFileModel({
    required this.filename,
    required this.mimeType,
    required this.contentBase64,
  });

  factory ExportFileModel.fromBytes({
    required String filename,
    required String mimeType,
    required List<int> bytes,
  }) {
    return ExportFileModel(
      filename: filename,
      mimeType: mimeType,
      contentBase64: base64Encode(bytes),
    );
  }

  final String filename;
  final String mimeType;
  final String contentBase64;

  Uint8List get bytes => base64Decode(contentBase64);

  factory ExportFileModel.fromJson(Map<String, dynamic> json) {
    return ExportFileModel(
      filename: json['filename']?.toString() ?? 'export.pdf',
      mimeType: json['mime_type']?.toString() ?? 'application/pdf',
      contentBase64: json['content_base64']?.toString() ?? '',
    );
  }
}
