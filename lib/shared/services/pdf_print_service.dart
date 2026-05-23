import 'package:printing/printing.dart';

import '../models/export_file_model.dart';

class PdfPrintService {
  const PdfPrintService._();

  static Future<void> printExport(ExportFileModel file) {
    return Printing.layoutPdf(
      name: file.filename,
      onLayout: (_) async => file.bytes,
    );
  }
}
