import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../theme/app_theme.dart';
import 'saved_cards.dart';

/// The only card details the app keeps: brand, last four digits, name.
/// The full number, expiry and CVC are NEVER stored or sent anywhere.
class CardDetails {
  final String brand;
  final String last4;
  final String name;
  const CardDetails({required this.brand, required this.last4, required this.name});
}

String cardBrandOf(String digits) {
  if (digits.startsWith('4')) return 'Visa';
  if (RegExp(r'^(5[1-5]|2[2-7])').hasMatch(digits)) return 'Mastercard';
  if (RegExp(r'^3[47]').hasMatch(digits)) return 'Amex';
  return 'Card';
}

bool luhnValid(String digits) {
  var sum = 0;
  var alt = false;
  for (var i = digits.length - 1; i >= 0; i--) {
    var n = int.parse(digits[i]);
    if (alt) {
      n *= 2;
      if (n > 9) n -= 9;
    }
    sum += n;
    alt = !alt;
  }
  return sum % 10 == 0;
}

class _CardNumberFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue old, TextEditingValue next) {
    var digits = next.text.replaceAll(RegExp(r'\D'), '');
    if (digits.length > 19) digits = digits.substring(0, 19);
    final buf = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && i % 4 == 0) buf.write(' ');
      buf.write(digits[i]);
    }
    final text = buf.toString();
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

class _ExpiryFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue old, TextEditingValue next) {
    var digits = next.text.replaceAll(RegExp(r'\D'), '');
    if (digits.length > 4) digits = digits.substring(0, 4);
    final text = digits.length > 2
        ? '${digits.substring(0, 2)}/${digits.substring(2)}'
        : digits;
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

/// DEMO card form (Stripe-style). Accepts test cards only in spirit:
///   4242 4242 4242 4242  -> accepted, goes to admin review
///   4000 0000 0000 0002  -> declined
///   4000 0000 0000 9995  -> insufficient funds
/// Returns the safe card summary, or null if the customer cancelled.
Future<CardDetails?> showCardPayment(
  BuildContext context, {
  required String title,
  required double amount,
  String stripeLink = '',
}) {
  return showDialog<CardDetails>(
    context: context,
    barrierDismissible: false,
    builder: (_) =>
        _CardDialog(title: title, amount: amount, stripeLink: stripeLink),
  );
}

class _CardDialog extends StatefulWidget {
  final String title;
  final double amount;
  final String stripeLink;
  const _CardDialog(
      {required this.title, required this.amount, this.stripeLink = ''});

  @override
  State<_CardDialog> createState() => _CardDialogState();
}

class _CardDialogState extends State<_CardDialog> {
  final _formKey = GlobalKey<FormState>();
  final _number = TextEditingController();
  final _name = TextEditingController();
  final _expiry = TextEditingController();
  final _cvc = TextEditingController();
  bool _busy = false;
  String? _error;

  // Saved cards (brand, last 4, expiry, name only; never the number or CVC).
  final String? _uid = FirebaseAuth.instance.currentUser?.uid;
  SavedCard? _picked; // a saved card chosen for this payment
  bool _saveCard = false;
  bool _stripeOpened = false; // the Stripe page has been opened in a new tab

  @override
  void initState() {
    super.initState();
    // Redraw the card preview while the customer types.
    _number.addListener(_refresh);
    _name.addListener(_refresh);
    _expiry.addListener(_refresh);
  }

  void _refresh() => setState(() {});

  @override
  void dispose() {
    _number.dispose();
    _name.dispose();
    _expiry.dispose();
    _cvc.dispose();
    super.dispose();
  }

  String get _digits => _number.text.replaceAll(RegExp(r'\D'), '');

  Future<void> _pay() async {
    setState(() => _error = null);
    if (!_formKey.currentState!.validate()) return;

    setState(() => _busy = true);
    await Future<void>.delayed(const Duration(milliseconds: 900)); // "processing"
    if (!mounted) return;

    // A saved card: only the CVC was typed. Use the stored safe summary.
    final saved = _picked;
    if (saved != null) {
      Navigator.pop(
        context,
        CardDetails(brand: saved.brand, last4: saved.last4, name: saved.name),
      );
      return;
    }

    if (_digits == '4000000000000002') {
      setState(() {
        _busy = false;
        _error = 'Your card was declined. Please try a different card.';
      });
      return;
    }
    if (_digits == '4000000000009995') {
      setState(() {
        _busy = false;
        _error = 'Your card has insufficient funds.';
      });
      return;
    }

    final brand = cardBrandOf(_digits);
    final last4 = _digits.substring(_digits.length - 4);

    // "Save this card for next time": brand, last 4, expiry and name only.
    final uid = _uid;
    if (_saveCard && uid != null) {
      final m = RegExp(r'^(\d{2})/(\d{2})$').firstMatch(_expiry.text.trim());
      if (m != null) {
        try {
          await SavedCardService.instance.add(
            uid,
            brand: brand,
            last4: last4,
            expMonth: int.parse(m.group(1)!),
            expYear: 2000 + int.parse(m.group(2)!),
            name: _name.text.trim(),
          );
        } catch (_) {
          // Saving is a convenience; the payment must still go through.
        }
      }
    }

    if (!mounted) return;
    Navigator.pop(
      context,
      CardDetails(brand: brand, last4: last4, name: _name.text.trim()),
    );
  }

  /// Opens Stripe's own checkout page (a Payment Link in test mode) in a new
  /// tab. The card is typed on Stripe's page, never in this app.
  Future<void> _openStripe() async {
    final user = FirebaseAuth.instance.currentUser;
    final base = Uri.parse(widget.stripeLink);
    final uri = base.replace(queryParameters: {
      ...base.queryParameters,
      if ((user?.email ?? '').isNotEmpty) 'prefilled_email': user!.email!,
      if (user != null) 'client_reference_id': user.uid,
    });
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!mounted) return;
    if (ok) {
      setState(() => _stripeOpened = true);
    } else {
      setState(() => _error = 'Could not open the Stripe page. Please try again.');
    }
  }

  /// The customer says they finished paying on Stripe. The payment is saved as
  /// PENDING; an administrator confirms it after checking the Stripe dashboard.
  void _stripeDone() {
    final user = FirebaseAuth.instance.currentUser;
    Navigator.pop(
      context,
      CardDetails(
        brand: 'Stripe',
        last4: 'TEST',
        name: user?.displayName ?? user?.email ?? 'Stripe customer',
      ),
    );
  }

  Widget _stripeBlock() {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.purple.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE4E7EC)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Pay with Stripe (test mode)',
              style: TextStyle(
                  color: AppTheme.deepBlue, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          const Text(
            'You pay on Stripe\'s own secure page, which runs in test mode.',
            style: TextStyle(color: AppTheme.greyText, fontSize: 12.5, height: 1.4),
          ),
          const SizedBox(height: 10),
          if (!_stripeOpened)
            ElevatedButton.icon(
              onPressed: _busy ? null : _openStripe,
              icon: const Icon(Icons.open_in_new_rounded, size: 18),
              label: const Text('Open Stripe checkout'),
            )
          else ...[
            const Text(
              'Finish the payment on the Stripe tab, then come back and press the button below.',
              style: TextStyle(fontSize: 12.5, height: 1.4),
            ),
            const SizedBox(height: 10),
            ElevatedButton.icon(
              onPressed: _stripeDone,
              icon: const Icon(Icons.check_circle_outline, size: 18),
              label: const Text('I have paid on Stripe'),
            ),
            TextButton(
              onPressed: _openStripe,
              child: const Text('Open the Stripe page again'),
            ),
          ],
        ],
      ),
    );
  }

  InputDecoration _dec(String label, {String? hint, IconData? icon}) =>
      InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: icon == null ? null : Icon(icon, size: 20),
      );

  @override
  Widget build(BuildContext context) {
    final saved = _picked;
    return Dialog(
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.all(16),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ---- header: what is being paid for and how much
              Container(
                color: AppTheme.deepBlue,
                padding: const EdgeInsets.fromLTRB(22, 18, 8, 18),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(widget.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  color: Colors.white70, fontSize: 13)),
                          const SizedBox(height: 2),
                          Text('RM ${widget.amount.toStringAsFixed(2)}',
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 28,
                                  fontWeight: FontWeight.w800)),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Cancel',
                      onPressed: _busy ? null : () => Navigator.pop(context),
                      icon: const Icon(Icons.close_rounded, color: Colors.white),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 20, 22, 20),
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (widget.stripeLink.isNotEmpty) ...[
                        _stripeBlock(),
                        const Padding(
                          padding: EdgeInsets.only(bottom: 14),
                          child: Center(
                            child: Text('or pay with the demo card form',
                                style: TextStyle(
                                    color: AppTheme.greyText, fontSize: 12.5)),
                          ),
                        ),
                      ],
                      if (_uid != null)
                        StreamBuilder<List<SavedCard>>(
                          stream: SavedCardService.instance.forUser(_uid),
                          builder: (context, snap) {
                            final cards = (snap.data ?? const <SavedCard>[])
                                .where((c) => !c.expired)
                                .toList();
                            if (cards.isEmpty) return const SizedBox.shrink();
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 14),
                              child: Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                children: [
                                  for (final c in cards)
                                    ChoiceChip(
                                      label: Text('${c.label}  ${c.expiry}'),
                                      selected: _picked?.id == c.id,
                                      onSelected: (_) =>
                                          setState(() => _picked = c),
                                    ),
                                  ChoiceChip(
                                    label: const Text('New card'),
                                    selected: _picked == null,
                                    onSelected: (_) =>
                                        setState(() => _picked = null),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),

                      // ---- live card preview
                      if (saved != null)
                        _CardPreview(
                          brand: saved.brand,
                          digits: '',
                          last4: saved.last4,
                          name: saved.name,
                          expiry: saved.expiry,
                        )
                      else
                        _CardPreview(
                          brand: cardBrandOf(_digits),
                          digits: _digits,
                          name: _name.text.trim(),
                          expiry: _expiry.text,
                        ),
                      const SizedBox(height: 18),

                      if (saved != null)
                        Align(
                          alignment: Alignment.centerLeft,
                          child: SizedBox(
                            width: 170,
                            child: TextFormField(
                              controller: _cvc,
                              keyboardType: TextInputType.number,
                              obscureText: true,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                                LengthLimitingTextInputFormatter(4),
                              ],
                              decoration: _dec('CVC', icon: Icons.lock_outline),
                              validator: (v) {
                                final l = (v ?? '').length;
                                return (l < 3 || l > 4) ? '3 or 4 digits' : null;
                              },
                            ),
                          ),
                        )
                      else ...[
                        TextFormField(
                          controller: _number,
                          keyboardType: TextInputType.number,
                          inputFormatters: [_CardNumberFormatter()],
                          decoration:
                              _dec('Card number', icon: Icons.credit_card),
                          validator: (v) {
                            final d = (v ?? '').replaceAll(RegExp(r'\D'), '');
                            if (d.length < 13) return 'Enter the full card number';
                            if (!luhnValid(d)) return 'This card number is not valid';
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _name,
                          textCapitalization: TextCapitalization.words,
                          decoration:
                              _dec('Name on card', icon: Icons.person_outline),
                          validator: (v) => (v ?? '').trim().isEmpty
                              ? 'Enter the name on the card'
                              : null,
                        ),
                        const SizedBox(height: 12),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _expiry,
                                keyboardType: TextInputType.number,
                                inputFormatters: [_ExpiryFormatter()],
                                decoration: _dec('Expiry', hint: 'MM/YY'),
                                validator: (v) {
                                  final t = (v ?? '').trim();
                                  final m = RegExp(r'^(0[1-9]|1[0-2])/(\d{2})$')
                                      .firstMatch(t);
                                  if (m == null) return 'Use MM/YY';
                                  final month = int.parse(m.group(1)!);
                                  final year = 2000 + int.parse(m.group(2)!);
                                  final now = DateTime.now();
                                  if (year < now.year ||
                                      (year == now.year && month < now.month)) {
                                    return 'Card has expired';
                                  }
                                  return null;
                                },
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextFormField(
                                controller: _cvc,
                                keyboardType: TextInputType.number,
                                obscureText: true,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                  LengthLimitingTextInputFormatter(4),
                                ],
                                decoration: _dec('CVC'),
                                validator: (v) {
                                  final l = (v ?? '').length;
                                  return (l < 3 || l > 4)
                                      ? '3 or 4 digits'
                                      : null;
                                },
                              ),
                            ),
                          ],
                        ),
                        if (_uid != null)
                          CheckboxListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            controlAffinity: ListTileControlAffinity.leading,
                            value: _saveCard,
                            onChanged: (v) =>
                                setState(() => _saveCard = v ?? false),
                            title: const Text('Remember this card',
                                style: TextStyle(fontSize: 14)),
                            subtitle: const Text(
                                'Only the type, last 4 digits, expiry and name are kept.',
                                style: TextStyle(fontSize: 11.5)),
                          ),
                      ],

                      if (_error != null) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEF3F2),
                            borderRadius: BorderRadius.circular(10),
                            border:
                                Border.all(color: const Color(0xFFFDA29B)),
                          ),
                          child: Text(_error!,
                              style:
                                  const TextStyle(color: Color(0xFFB42318))),
                        ),
                      ],
                      const SizedBox(height: 18),
                      ElevatedButton(
                        onPressed: _busy ? null : _pay,
                        child: _busy
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2, color: Colors.white),
                              )
                            : Text(
                                'Pay RM ${widget.amount.toStringAsFixed(2)}'),
                      ),
                      const SizedBox(height: 12),
                      const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.lock_outline_rounded,
                              size: 14, color: AppTheme.greyText),
                          SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              'Demo payment. No real money is taken.',
                              style: TextStyle(
                                  fontSize: 12, color: AppTheme.greyText),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A card drawn from what has been typed so far. It shows the same four
/// things the customer is entering and is never stored anywhere.
class _CardPreview extends StatelessWidget {
  final String brand;
  final String digits;
  final String? last4;
  final String name;
  final String expiry;

  const _CardPreview({
    required this.brand,
    required this.digits,
    this.last4,
    required this.name,
    required this.expiry,
  });

  String get _number {
    if (last4 != null) return '••••  ••••  ••••  $last4';
    final chars = <String>[];
    for (var i = 0; i < 16; i++) {
      chars.add(i < digits.length ? digits[i] : '•');
    }
    return [
      for (var g = 0; g < 4; g++) chars.sublist(g * 4, g * 4 + 4).join(),
    ].join('  ');
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 320),
        child: AspectRatio(
          aspectRatio: 1.6,
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              gradient: const LinearGradient(
                colors: [AppTheme.deepBlue, AppTheme.purple],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              boxShadow: const [
                BoxShadow(
                    color: Color(0x331800AC),
                    blurRadius: 18,
                    offset: Offset(0, 8)),
              ],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(brand.toUpperCase(),
                        style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.5)),
                    Container(
                      width: 34,
                      height: 24,
                      decoration: BoxDecoration(
                        color: AppTheme.softYellow,
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                  ],
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    _number,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1.5,
                    ),
                  ),
                ),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text('CARD HOLDER',
                              style: TextStyle(
                                  color: Colors.white60,
                                  fontSize: 9,
                                  letterSpacing: 1)),
                          Text(
                            name.isEmpty ? 'YOUR NAME' : name.toUpperCase(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                                fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('EXPIRES',
                            style: TextStyle(
                                color: Colors.white60,
                                fontSize: 9,
                                letterSpacing: 1)),
                        Text(expiry.isEmpty ? 'MM/YY' : expiry,
                            style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                                fontSize: 13)),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
