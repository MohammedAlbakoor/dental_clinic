import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';

import '../models/export_file_model.dart';

class FileDownloadService {
  const FileDownloadService._();

  static Future<bool> save(ExportFileModel file) async {
    final extension = _extension(file.filename);
    final location = await getSaveLocation(
      suggestedName: file.filename,
      acceptedTypeGroups: [
        XTypeGroup(
          label: extension?.toUpperCase() ?? 'File',
          extensions: extension == null ? const [] : [extension],
        ),
      ],
    );
    if (location == null) return false;

    await XFile.fromData(
      Uint8List.fromList(file.bytes),
      name: file.filename,
      mimeType: file.mimeType,
    ).saveTo(location.path);
    return true;
  }

  static String? _extension(String filename) {
    final index = filename.lastIndexOf('.');
    if (index < 0 || index == filename.length - 1) return null;
    return filename.substring(index + 1).toLowerCase();
  }
}
