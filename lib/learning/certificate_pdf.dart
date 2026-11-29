import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../content/brand_assets.dart';
import 'course_models.dart';

/// Builds a landscape A4 certificate PDF (plain ASCII text only, so the
/// built-in PDF font renders everything correctly). It follows the same
/// design as the certificate shown on screen.
Future<Uint8List> buildCertificatePdf(
  CertificateRecord cert,
  String verifyUrl,
) async {
  const navy = PdfColor.fromInt(0xFF1800AC);
  const purple = PdfColor.fromInt(0xFF5B3FD6);
  const gold = PdfColor.fromInt(0xFFB8901C);
  const cream = PdfColor.fromInt(0xFFFFFDF6);
  const grey = PdfColor.fromInt(0xFF667085);
  const rule = PdfColor.fromInt(0xFFBFBFBF);

  final logo = await loadPdfLogo();
  final doc = pw.Document(title: 'Certificate ${cert.id}', author: 'MT Alchemy');

  pw.Widget fact(String value, String label) => pw.Column(
        mainAxisSize: pw.MainAxisSize.min,
        children: [
          pw.Text(value,
              style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 4),
          pw.Container(width: 150, height: 0.8, color: rule),
          pw.SizedBox(height: 4),
          pw.Text(label, style: const pw.TextStyle(color: grey, fontSize: 10)),
        ],
      );

  doc.addPage(
    pw.Page(
      pageFormat: PdfPageFormat.a4.landscape,
      margin: const pw.EdgeInsets.all(20),
      build: (context) => pw.Container(
        color: navy,
        padding: const pw.EdgeInsets.all(10),
        child: pw.Container(
          color: cream,
          padding: const pw.EdgeInsets.all(6),
          child: pw.Container(
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: gold, width: 1.5),
            ),
            padding: const pw.EdgeInsets.symmetric(horizontal: 40, vertical: 22),
            child: pw.Column(
              mainAxisAlignment: pw.MainAxisAlignment.center,
              children: [
                if (logo != null) pw.Image(logo, width: 46, height: 46),
                pw.SizedBox(height: 6),
                pw.Text('MT ALCHEMY',
                    style: pw.TextStyle(
                        color: navy,
                        fontSize: 11,
                        fontWeight: pw.FontWeight.bold,
                        letterSpacing: 4)),
                pw.SizedBox(height: 14),
                pw.Text('Certificate of Achievement',
                    style: pw.TextStyle(
                        color: navy,
                        fontSize: 30,
                        fontWeight: pw.FontWeight.bold)),
                pw.SizedBox(height: 8),
                pw.Container(width: 80, height: 2, color: gold),
                pw.SizedBox(height: 14),
                pw.Text('Awarded with pride to',
                    style: pw.TextStyle(
                        color: grey,
                        fontSize: 12,
                        fontStyle: pw.FontStyle.italic)),
                pw.SizedBox(height: 8),
                pw.Text(cert.learnerName,
                    style: pw.TextStyle(
                        color: purple,
                        fontSize: 34,
                        fontStyle: pw.FontStyle.italic,
                        fontWeight: pw.FontWeight.bold)),
                pw.SizedBox(height: 8),
                pw.Text('for completing the course',
                    style: const pw.TextStyle(color: grey, fontSize: 12)),
                pw.SizedBox(height: 6),
                pw.Text(cert.courseTitle,
                    style: pw.TextStyle(
                        color: navy,
                        fontSize: 22,
                        fontWeight: pw.FontWeight.bold)),
                pw.SizedBox(height: 22),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceEvenly,
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    fact(cert.instructor, 'Trainer / Instructor'),
                    pw.Container(
                      width: 56,
                      height: 56,
                      decoration: const pw.BoxDecoration(
                        shape: pw.BoxShape.circle,
                        color: gold,
                      ),
                      alignment: pw.Alignment.center,
                      child: pw.Text('MT',
                          style: pw.TextStyle(
                              color: PdfColors.white,
                              fontSize: 20,
                              fontWeight: pw.FontWeight.bold)),
                    ),
                    fact(formatDate(cert.issuedAt), 'Date of completion'),
                  ],
                ),
                pw.SizedBox(height: 16),
                pw.Row(
                  mainAxisSize: pw.MainAxisSize.min,
                  children: [
                    pw.BarcodeWidget(
                      barcode: pw.Barcode.qrCode(),
                      data: verifyUrl,
                      width: 58,
                      height: 58,
                    ),
                    pw.SizedBox(width: 12),
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text('Check this certificate online',
                            style:
                                const pw.TextStyle(color: grey, fontSize: 10)),
                        pw.SizedBox(height: 3),
                        pw.Text(cert.id,
                            style: pw.TextStyle(
                                fontSize: 11, fontWeight: pw.FontWeight.bold)),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  return doc.save();
}
