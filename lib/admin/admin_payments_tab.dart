import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import '../learning/course_models.dart';
import '../payments/payment_models.dart';
import '../payments/payment_service.dart';
import '../payments/receipt_pdf.dart';
import '../store/store_ui.dart';
import '../theme/app_theme.dart';

/// Payment review. Customers pay by (demo) card and see "Pending"; the admin
/// checks the receipt here and confirms or rejects it.
class AdminPaymentsTab extends StatefulWidget {
  const AdminPaymentsTab({super.key});

  @override
  State<AdminPaymentsTab> createState() => _AdminPaymentsTabState();
}

class _AdminPaymentsTabState extends State<AdminPaymentsTab> {
  late final Stream<List<PaymentRecord>> _stream;
  String _filter = 'pending';
  String? _busyId;

  @override
  void initState() {
    super.initState();
    _stream = PaymentService.instance.all();
  }

  void _snack(String t) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t)));

  Future<void> _approve(PaymentRecord p) async {
    setState(() => _busyId = p.id);
    try {
      await PaymentService.instance.approve(p);
      _snack('Payment confirmed. ${p.kindLabel} released to ${p.userName.isEmpty ? p.userEmail : p.userName}.');
    } catch (e) {
      debugPrint('Approve failed: $e');
      _snack('Could not confirm. Check the Firestore rules are published.');
    }
    if (mounted) setState(() => _busyId = null);
  }

  Future<void> _reject(PaymentRecord p) async {
    final note = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reject this payment?'),
        content: TextField(
          controller: note,
          minLines: 2,
          maxLines: 4,
          decoration: const InputDecoration(
              labelText: 'Reason shown to the customer (optional)'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Reject payment')),
        ],
      ),
    );
    final reason = note.text.trim();
    note.dispose();
    if (ok != true) return;

    setState(() => _busyId = p.id);
    try {
      await PaymentService.instance.reject(p, reason);
      _snack('Payment rejected.');
    } catch (e) {
      debugPrint('Reject failed: $e');
      _snack('Could not reject the payment.');
    }
    if (mounted) setState(() => _busyId = null);
  }

  Future<void> _receipt(PaymentRecord p) async {
    try {
      final bytes = await buildReceiptPdf(p);
      await Printing.sharePdf(bytes: bytes, filename: 'Receipt-${p.reference}.pdf');
    } catch (e) {
      debugPrint('Receipt failed: $e');
      _snack('Could not create the receipt.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<PaymentRecord>>(
      stream: _stream,
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snap.hasError) {
          return const Text('Payments could not be loaded. Are the rules published?');
        }
        final all = snap.data ?? const <PaymentRecord>[];
        final shown =
            _filter == 'all' ? all : all.where((p) => p.status == _filter).toList();
        int n(String s) => all.where((p) => p.status == s).length;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final f in [
                  ('pending', 'Pending review (${n('pending')})'),
                  ('paid', 'Paid (${n('paid')})'),
                  ('rejected', 'Rejected (${n('rejected')})'),
                  ('all', 'All (${all.length})'),
                ])
                  ChoiceChip(
                    label: Text(f.$2),
                    selected: _filter == f.$1,
                    onSelected: (_) => setState(() => _filter = f.$1),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            if (shown.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Text('No payments here.'),
              )
            else
              for (final p in shown) _card(p),
          ],
        );
      },
    );
  }

  Widget _card(PaymentRecord p) {
    final busy = _busyId == p.id;
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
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
                        fontSize: 17,
                        fontWeight: FontWeight.w800)),
              ),
              Text(money(p.amount),
                  style: const TextStyle(
                      color: AppTheme.deepBlue,
                      fontSize: 18,
                      fontWeight: FontWeight.w800)),
              const SizedBox(width: 12),
              StatusChip(p.status),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${p.kindLabel} · ${p.userName.isEmpty ? '' : '${p.userName} · '}${p.userEmail}',
            style: const TextStyle(color: AppTheme.greyText, fontSize: 12),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 18,
            runSpacing: 6,
            children: [
              _fact(Icons.credit_card, p.methodLabel),
              if (p.cardBrand == 'Stripe')
                _fact(Icons.info_outline,
                    'Check this payment in the Stripe dashboard before confirming'),
              _fact(Icons.person_outline, p.cardName),
              _fact(Icons.tag, p.reference),
              _fact(Icons.schedule, formatDate(p.createdAt)),
            ],
          ),
          if (p.note.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text('Note: ${p.note}',
                style: const TextStyle(color: AppTheme.greyText)),
          ],
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              if (p.status == 'pending') ...[
                ElevatedButton.icon(
                  onPressed: busy ? null : () => _approve(p),
                  icon: const Icon(Icons.check_circle_outline, size: 18),
                  label: Text(busy ? 'Working…' : 'Confirm payment received'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF4C7A6B),
                    foregroundColor: Colors.white,
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: busy ? null : () => _reject(p),
                  icon: const Icon(Icons.cancel_outlined, size: 18),
                  label: const Text('Reject'),
                ),
              ],
              OutlinedButton.icon(
                onPressed: () => _receipt(p),
                icon: const Icon(Icons.receipt_long_outlined, size: 18),
                label: const Text('Receipt PDF'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _fact(IconData icon, String text) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: AppTheme.purple),
          const SizedBox(width: 5),
          Text(text, style: const TextStyle(fontSize: 12)),
        ],
      );
}
