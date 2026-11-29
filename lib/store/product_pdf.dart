import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../content/brand_assets.dart';

/// Builds the file a buyer downloads for a digital product.
/// DEMO: this generates a licensed sample PDF. When MT Alchemy has real files,
/// upload them to Firebase Storage and download those instead.
Future<Uint8List> buildProductPdf({
  required String productName,
  required String licensedTo,
  required String orderNumber,
}) async {
  const navy = PdfColor.fromInt(0xFF1800AC);
  const grey = PdfColor.fromInt(0xFF667085);

  final logo = await loadPdfLogo();
  final doc = pw.Document(title: productName, author: 'MT Alchemy');
  doc.addPage(
    pw.Page(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(48),
      build: (context) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          if (logo != null)
            pw.Image(logo, width: 60, height: 60)
          else
            pw.Text('MT ALCHEMY',
                style: pw.TextStyle(
                    color: navy,
                    fontSize: 14,
                    fontWeight: pw.FontWeight.bold,
                    letterSpacing: 3)),
          pw.SizedBox(height: 40),
          pw.Text(productName,
              style: pw.TextStyle(
                  color: navy, fontSize: 30, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 16),
          pw.Text('Sample digital resource (demo file)',
              style: const pw.TextStyle(color: grey, fontSize: 14)),
          pw.SizedBox(height: 40),
          pw.Text(
              'This is a placeholder for the real resource. In the live platform, '
              'MT Alchemy uploads the actual workbook, guide or recording and '
              'buyers download it from their Digital Library.',
              style: const pw.TextStyle(fontSize: 13, lineSpacing: 4)),
          pw.Spacer(),
          pw.Divider(color: grey),
          pw.Text('Licensed to: $licensedTo',
              style: const pw.TextStyle(color: grey, fontSize: 11)),
          pw.Text('Order: $orderNumber',
              style: const pw.TextStyle(color: grey, fontSize: 11)),
          pw.Text('For personal use only. Do not share or redistribute.',
              style: const pw.TextStyle(color: grey, fontSize: 11)),
        ],
      ),
    ),
  );
  return doc.save();
}
