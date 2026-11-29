import 'package:flutter/material.dart';

import '../settings/site_settings.dart';
import '../theme/app_theme.dart';

/// Admin Portal > Settings: store-wide values kept in Firestore
/// (settings/site) so they can be changed without editing the code.
class AdminSettingsTab extends StatefulWidget {
  const AdminSettingsTab({super.key});

  @override
  State<AdminSettingsTab> createState() => _AdminSettingsTabState();
}

class _AdminSettingsTabState extends State<AdminSettingsTab> {
  final _key = GlobalKey<FormState>();
  final _fee = TextEditingController();
  final _free = TextEditingController();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final s = SiteSettings.instance..ensureStarted();
    _fee.text = s.shippingFee.value.toStringAsFixed(2);
    _free.text = s.freeShippingOver.value.toStringAsFixed(2);
    // Fill the fields again if the saved values arrive after this screen opens.
    s.shippingFee.addListener(_refill);
    s.freeShippingOver.addListener(_refill);
  }

  void _refill() {
    final s = SiteSettings.instance;
    if (!mounted || _saving) return;
    _fee.text = s.shippingFee.value.toStringAsFixed(2);
    _free.text = s.freeShippingOver.value.toStringAsFixed(2);
  }

  @override
  void dispose() {
    SiteSettings.instance.shippingFee.removeListener(_refill);
    SiteSettings.instance.freeShippingOver.removeListener(_refill);
    _fee.dispose();
    _free.dispose();
    super.dispose();
  }

  String? _money(String? v) {
    final n = double.tryParse((v ?? '').trim());
    if (n == null) return 'Enter a number';
    if (n < 0) return 'Cannot be negative';
    return null;
  }

  Future<void> _save() async {
    if (!_key.currentState!.validate()) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _saving = true);
    try {
      await SiteSettings.instance.save(
        shippingFee: double.parse(_fee.text.trim()),
        freeShippingOver: double.parse(_free.text.trim()),
      );
      messenger.showSnackBar(const SnackBar(content: Text('Settings saved.')));
    } catch (e) {
      debugPrint('Saving settings failed: $e');
      messenger.showSnackBar(const SnackBar(
          content: Text('Could not save. Publish the Firestore rules and make sure you are an administrator.')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE4E7EC)),
      ),
      child: Form(
        key: _key,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Shipping',
                style: TextStyle(
                    color: AppTheme.deepBlue,
                    fontSize: 18,
                    fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            const Text(
              'Used in the cart and at checkout for orders that contain a physical product.',
              style: TextStyle(color: AppTheme.greyText, height: 1.4),
            ),
            const SizedBox(height: 18),
            Wrap(
              spacing: 16,
              runSpacing: 16,
              children: [
                SizedBox(
                  width: 260,
                  child: TextFormField(
                    controller: _fee,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                        labelText: 'Flat shipping fee (RM)'),
                    validator: _money,
                  ),
                ),
                SizedBox(
                  width: 260,
                  child: TextFormField(
                    controller: _free,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                        labelText: 'Free shipping from (RM)',
                        helperText: '0 means shipping is never free'),
                    validator: _money,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),
            ElevatedButton.icon(
              onPressed: _saving ? null : _save,
              icon: const Icon(Icons.save_outlined, size: 18),
              label: Text(_saving ? 'Saving…' : 'Save settings'),
            ),
          ],
        ),
      ),
    );
  }
}
