import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/widgets.dart' as pw;

/// Loads the MT Alchemy logo for use inside generated PDFs.
/// Returns null if the asset cannot be read, so PDFs still build without it.
Future<pw.MemoryImage?> loadPdfLogo() async {
  try {
    final data = await rootBundle.load('assets/images/mt_alchemy_logo.png');
    return pw.MemoryImage(data.buffer.asUint8List());
  } catch (_) {
    return null;
  }
}
