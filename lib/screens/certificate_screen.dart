import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:printing/printing.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../learning/certificate_pdf.dart';
import '../learning/certificate_utils.dart';
import '../learning/course_models.dart';
import '../learning/course_service.dart';
import '../theme/app_theme.dart';
import '../widgets/brand_logo.dart';

/// Shows a learner's certificate: name, course, date, ID, instructor and a
/// QR code that opens the public verification page. Can be downloaded as PDF.
class CertificateScreen extends StatelessWidget {
  final String certificateId;
  const CertificateScreen({super.key, required this.certificateId});

  Future<void> _download(BuildContext context, CertificateRecord cert) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final bytes = await buildCertificatePdf(cert, verifyUrlFor(cert.id));
      await Printing.sharePdf(bytes: bytes, filename: 'Certificate-${cert.id}.pdf');
    } catch (e) {
      debugPrint('Certificate PDF failed: $e');
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not create the PDF. Please try again.')),
      );
    }
  }

  Future<void> _copyLink(BuildContext context, CertificateRecord cert) async {
    final messenger = ScaffoldMessenger.of(context);
    await Clipboard.setData(ClipboardData(text: verifyUrlFor(cert.id)));
    messenger.showSnackBar(
      const SnackBar(content: Text('Verification link copied.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F6F9),
      appBar: AppBar(title: const Text('Course Certificate')),
      body: StreamBuilder<CertificateRecord?>(
        stream: CourseService.instance.certificate(certificateId),
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final cert = snap.data;
          if (snap.hasError || cert == null) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text('This certificate could not be found.'),
              ),
            );
          }

          return Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 850),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 7),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE7F4EC),
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.check_circle_rounded,
                              size: 18, color: Color(0xFF2E7D5B)),
                          SizedBox(width: 8),
                          Text('Course completed. Well done!',
                              style: TextStyle(
                                  color: Color(0xFF2E7D5B),
                                  fontWeight: FontWeight.w700)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    _certificate(context, cert),
                    const SizedBox(height: 24),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        ElevatedButton.icon(
                          onPressed: () => _download(context, cert),
                          icon: const Icon(Icons.download_outlined),
                          label: const Text('Download PDF'),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => _copyLink(context, cert),
                          icon: const Icon(Icons.link_rounded),
                          label: const Text('Copy verification link'),
                        ),
                        TextButton(
                          onPressed: () => Navigator.popUntil(
                              context, (route) => route.isFirst),
                          child: const Text('Back to dashboard'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _certificate(BuildContext context, CertificateRecord cert) {
    const gold = Color(0xFFB8901C);
    const serif = ['Georgia', 'Times New Roman', 'Noto Serif', 'serif'];

    Widget fact(String value, String label) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(value,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontWeight: FontWeight.w700, color: AppTheme.darkText)),
            const SizedBox(height: 4),
            Container(width: 120, height: 1, color: const Color(0x33000000)),
            const SizedBox(height: 5),
            Text(label,
                style: const TextStyle(color: AppTheme.greyText, fontSize: 12)),
          ],
        );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppTheme.deepBlue,
        borderRadius: BorderRadius.circular(8),
        boxShadow: const [
          BoxShadow(
              color: Color(0x26000000), blurRadius: 24, offset: Offset(0, 10)),
        ],
      ),
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: const Color(0xFFFFFDF6),
          border: Border.all(color: gold, width: 2),
        ),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
          decoration: BoxDecoration(
            border: Border.all(color: gold.withValues(alpha: 0.5)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const BrandLogo(size: 60, radius: 14),
              const SizedBox(height: 10),
              const Text(
                'MT ALCHEMY',
                style: TextStyle(
                  color: AppTheme.deepBlue,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 4,
                ),
              ),
              const SizedBox(height: 22),
              const Text(
                'Certificate of Achievement',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamilyFallback: serif,
                  color: AppTheme.deepBlue,
                  fontSize: 32,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              Container(width: 90, height: 2, color: gold),
              const SizedBox(height: 18),
              const Text('Awarded with pride to',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: AppTheme.greyText, fontStyle: FontStyle.italic)),
              const SizedBox(height: 12),
              Text(
                cert.learnerName,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamilyFallback: serif,
                  color: AppTheme.purple,
                  fontSize: 36,
                  fontStyle: FontStyle.italic,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 14),
              const Text('for completing the course',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppTheme.greyText)),
              const SizedBox(height: 8),
              Text(
                cert.courseTitle,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppTheme.deepBlue,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 30),
              Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.end,
                spacing: 34,
                runSpacing: 22,
                children: [
                  fact(cert.instructor, 'Trainer / Instructor'),
                  Container(
                    width: 64,
                    height: 64,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: [Color(0xFFE8C14A), Color(0xFFB8901C)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    child: const Icon(Icons.workspace_premium,
                        color: Colors.white, size: 34),
                  ),
                  fact(formatDate(cert.issuedAt), 'Date of completion'),
                ],
              ),
              const SizedBox(height: 28),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  QrImageView(
                    data: verifyUrlFor(cert.id),
                    size: 74,
                    padding: EdgeInsets.zero,
                    backgroundColor: Colors.white,
                  ),
                  const SizedBox(width: 14),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Check this certificate online',
                          style: TextStyle(
                              color: AppTheme.greyText, fontSize: 12)),
                      const SizedBox(height: 4),
                      Text(cert.id,
                          style: const TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 13)),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
