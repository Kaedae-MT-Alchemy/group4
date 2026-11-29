import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import 'package:provider/provider.dart';
import '../auth/auth_provider.dart';
import '../learning/course_models.dart';
import '../payments/payment_models.dart';
import '../payments/payment_service.dart';
import '../payments/receipt_pdf.dart';
import '../store/store_ui.dart';
import '../theme/app_theme.dart';
import '../widgets/main_app_bar.dart';

/// A customer's payments: Pending review -> Paid / Rejected, with receipts.
class MyPaymentsScreen extends StatelessWidget {
  const MyPaymentsScreen({super.key});

  Future<void> _receipt(BuildContext context, PaymentRecord p) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final bytes = await buildReceiptPdf(p);
      await Printing.sharePdf(bytes: bytes, filename: 'Receipt-${p.reference}.pdf');
    } catch (e) {
      debugPrint('Receipt failed: $e');
      messenger.showSnackBar(
          const SnackBar(content: Text('Could not create the receipt.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = context.watch<AuthProvider>().user?.uid;

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: const MainAppBar(),
      body: uid == null
          ? const Center(child: Text('Please sign in to see your payments.'))
          : StreamBuilder<List<PaymentRecord>>(
              stream: PaymentService.instance.mine(uid),
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final items = snap.data ?? const <PaymentRecord>[];

                return SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 820),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('My Payments',
                              style: TextStyle(
                                  color: AppTheme.deepBlue,
                                  fontSize: 30,
                                  fontWeight: FontWeight.w800)),
                          const SizedBox(height: 6),
                          const Text(
                              'Payments are reviewed by our team. You will see Pending until it is confirmed.',
                              style: TextStyle(color: AppTheme.greyText)),
                          const SizedBox(height: 20),
                          if (snap.hasError)
                            const Text('Payments could not be loaded. Check the Firestore rules.')
                          else if (items.isEmpty)
                            const Text('No payments yet.')
                          else
                            for (final p in items)
                              Container(
                                margin: const EdgeInsets.only(bottom: 12),
                                padding: const EdgeInsets.all(18),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: const Color(0xFFE4E0E9)),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(p.title,
                                              style: const TextStyle(
                                                  color: AppTheme.deepBlue,
                                                  fontWeight: FontWeight.w800,
                                                  fontSize: 16)),
                                        ),
                                        Text(money(p.amount),
                                            style: const TextStyle(fontWeight: FontWeight.w800)),
                                        const SizedBox(width: 10),
                                        StatusChip(p.status),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${p.kindLabel} · ${p.cardBrand} •••• ${p.last4} · ${formatDate(p.createdAt)} · ${p.reference}',
                                      style: const TextStyle(color: AppTheme.greyText, fontSize: 12),
                                    ),
                                    if (p.status == 'rejected' && p.note.isNotEmpty)
                                      Padding(
                                        padding: const EdgeInsets.only(top: 6),
                                        child: Text('Reason: ${p.note}',
                                            style: const TextStyle(color: Color(0xFFB42318))),
                                      ),
                                    if (p.status == 'paid')
                                      Padding(
                                        padding: const EdgeInsets.only(top: 10),
                                        child: OutlinedButton.icon(
                                          onPressed: () => _receipt(context, p),
                                          icon: const Icon(Icons.receipt_long_outlined, size: 18),
                                          label: const Text('Download receipt'),
                                        ),
                                      ),
                                  ],
                                ),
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
}
