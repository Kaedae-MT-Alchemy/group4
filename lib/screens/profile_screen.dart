import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../auth/app_user.dart';
import '../auth/auth_provider.dart';
import '../auth/auth_widgets.dart' show Validators;
import '../theme/app_theme.dart';
import '../media/file_upload.dart';
import '../payments/saved_cards.dart';
import '../widgets/main_app_bar.dart';
import '../widgets/stat_card.dart';

/// My Profile (brief Page 10): name, photo, email, password, preferences.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  static const _countries = [
    'Malaysia', 'Singapore', 'Indonesia', 'Thailand', 'Philippines',
    'Vietnam', 'Brunei', 'India', 'China', 'Other',
  ];
  static const _industries = [
    'Technology', 'Finance & Banking', 'Education', 'Healthcare',
    'Manufacturing', 'Retail & E-commerce', 'Hospitality',
    'Government / NGO', 'Other',
  ];
  static const _employeeRanges = ['1–10', '11–50', '51–200', '201–500', '500+'];
  static const _learningAreas = [
    'Emotional Intelligence', 'Mindfulness', 'Leadership', 'Communication',
    'Team Effectiveness', 'Workplace Well-being', 'Personal Development',
  ];

  final _detailsKey = GlobalKey<FormState>();
  final _passwordKey = GlobalKey<FormState>();
  final _emailKey = GlobalKey<FormState>();

  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _photo = TextEditingController();
  final _org = TextEditingController();
  final _currentPw = TextEditingController();
  final _newPw = TextEditingController();
  final _confirmPw = TextEditingController();
  final _newEmail = TextEditingController();
  final _emailPw = TextEditingController();

  String? _country;
  String? _industry;
  String? _employees;
  final Set<String> _areas = {};
  bool _updates = false;
  bool _saving = false;
  bool _loaded = false;

  @override
  void dispose() {
    for (final c in [
      _name, _phone, _photo, _org, _currentPw, _newPw, _confirmPw, _newEmail, _emailPw,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  void _load(AppUser user) {
    if (_loaded) return;
    _loaded = true;
    final x = user.extra;
    _name.text = user.name;
    _phone.text = '${x['phone'] ?? ''}';
    _photo.text = '${x['photoUrl'] ?? ''}';
    _org.text = '${x['organizationName'] ?? ''}';
    final country = '${x['country'] ?? ''}';
    _country = _countries.contains(country) ? country : null;
    final industry = '${x['industry'] ?? ''}';
    _industry = _industries.contains(industry) ? industry : null;
    final employees = '${x['employeeCount'] ?? ''}';
    _employees = _employeeRanges.contains(employees) ? employees : null;
    _areas.addAll(List<String>.from(x['preferredLearningAreas'] ?? const []));
    _updates = (x['emailUpdates'] ?? false) as bool;
  }

  void _snack(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  String _roleLabel(String role) {
    switch (role) {
      case UserRole.individual:
        return 'Individual Learner';
      case UserRole.employer:
        return 'Employer';
      case UserRole.trainer:
        return 'Trainer';
      case UserRole.admin:
        return 'Administrator';
      default:
        return role;
    }
  }

  Future<void> _saveDetails(AppUser user) async {
    if (!_detailsKey.currentState!.validate()) return;
    setState(() => _saving = true);

    final name = _name.text.trim();
    final parts = name.split(RegExp(r'\s+'));
    final fields = <String, dynamic>{
      'name': name,
      'phone': _phone.text.trim(),
      'photoUrl': _photo.text.trim(),
      'country': _country,
    };
    if (user.role == UserRole.individual) {
      fields['firstName'] = parts.first;
      fields['lastName'] = parts.length > 1 ? parts.sublist(1).join(' ') : '';
      fields['preferredLearningAreas'] = _areas.toList();
      fields['emailUpdates'] = _updates;
    }
    if (user.role == UserRole.employer) {
      fields['organizationName'] = _org.text.trim();
      fields['industry'] = _industry;
      fields['employeeCount'] = _employees;
    }

    final ok = await context.read<AuthProvider>().updateProfile(fields);
    if (!mounted) return;
    setState(() => _saving = false);
    _snack(ok ? 'Profile saved.' : 'Could not save your profile.');
  }

  Future<void> _changePassword() async {
    if (!_passwordKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final error = await context
        .read<AuthProvider>()
        .changePassword(_currentPw.text, _newPw.text);
    if (!mounted) return;
    setState(() => _saving = false);
    if (error == null) {
      _currentPw.clear();
      _newPw.clear();
      _confirmPw.clear();
      _snack('Password changed.');
    } else {
      _snack(error);
    }
  }

  Future<void> _changeEmail() async {
    if (!_emailKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final newEmail = _newEmail.text.trim();
    final error =
        await context.read<AuthProvider>().changeEmail(_emailPw.text, newEmail);
    if (!mounted) return;
    setState(() => _saving = false);
    if (error == null) {
      _emailPw.clear();
      _newEmail.clear();
      _snack('We sent a verification link to $newEmail. Your login email changes once you confirm it.');
    } else {
      _snack(error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    if (user == null) {
      return const Scaffold(
        appBar: MainAppBar(pageTitle: 'My Profile'),
        body: Center(child: Text('Please sign in to see your profile.')),
      );
    }
    _load(user);
    final photo = _photo.text.trim();

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: const MainAppBar(pageTitle: 'My Profile'),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 36,
                      backgroundColor: AppTheme.deepBlue,
                      backgroundImage: photo.isEmpty ? null : NetworkImage(photo),
                      onBackgroundImageError: photo.isEmpty ? null : (_, _) {},
                      child: photo.isEmpty
                          ? Text(
                              (user.name.isEmpty ? '?' : user.name[0]).toUpperCase(),
                              style: const TextStyle(
                                color: AppTheme.softYellow,
                                fontSize: 28,
                                fontWeight: FontWeight.w800,
                              ),
                            )
                          : null,
                    ),
                    const SizedBox(width: 18),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(user.name.isEmpty ? 'Your profile' : user.name,
                              style: const TextStyle(
                                  color: AppTheme.deepBlue,
                                  fontSize: 26,
                                  fontWeight: FontWeight.w800)),
                          Text(user.email,
                              style: const TextStyle(color: AppTheme.greyText)),
                          const SizedBox(height: 4),
                          Text(_roleLabel(user.role),
                              style: const TextStyle(
                                  color: AppTheme.purple,
                                  fontWeight: FontWeight.w700)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                _detailsCard(user),
                const SizedBox(height: 16),
                if (user.role == UserRole.individual ||
                    user.role == UserRole.employer) ...[
                  _savedCardsCard(user.uid),
                  const SizedBox(height: 16),
                ],
                _passwordCard(),
                const SizedBox(height: 16),
                _emailCard(user),
                const SizedBox(height: 30),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _gap() => const SizedBox(height: 14);

  InputDecoration _dec(String label, {String? hint}) => InputDecoration(
        labelText: label,
        hintText: hint,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(11)),
      );

  Widget _dropdown(String label, List<String> items, String? value,
      ValueChanged<String?> onChanged) {
    return DropdownButtonFormField<String>(
      initialValue: value,
      isExpanded: true,
      decoration: _dec(label),
      items: [for (final i in items) DropdownMenuItem(value: i, child: Text(i))],
      onChanged: onChanged,
    );
  }

  Widget _detailsCard(AppUser user) {
    final isEmployer = user.role == UserRole.employer;
    final isIndividual = user.role == UserRole.individual;

    return DashCard(
      title: 'Personal details',
      child: Form(
        key: _detailsKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextFormField(
              controller: _name,
              decoration: _dec(isEmployer ? 'Contact person' : 'Full name'),
              validator: (v) => Validators.required(v, 'Name'),
            ),
            _gap(),
            if (isEmployer) ...[
              TextFormField(
                controller: _org,
                decoration: _dec('Company name'),
                validator: (v) => Validators.required(v, 'Company name'),
              ),
              _gap(),
              _dropdown('Industry', _industries, _industry,
                  (v) => setState(() => _industry = v)),
              _gap(),
              _dropdown('Number of employees', _employeeRanges, _employees,
                  (v) => setState(() => _employees = v)),
              _gap(),
              Text('Registration no.: ${user.extra['registrationNumber'] ?? '—'} (contact us to change this)',
                  style: const TextStyle(color: AppTheme.greyText, fontSize: 12)),
              _gap(),
            ],
            TextFormField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              decoration: _dec('Phone number'),
              validator: Validators.phone,
            ),
            _gap(),
            _dropdown('Country', _countries, _country,
                (v) => setState(() => _country = v)),
            _gap(),
            TextFormField(
              controller: _photo,
              onChanged: (_) => setState(() {}),
              decoration: _dec('Profile photo link (optional)',
                  hint: 'https://…/photo.jpg'),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: UploadButton(
                folder: 'profiles/${context.read<AuthProvider>().user?.uid ?? 'unknown'}',
                extensions: const ['png', 'jpg', 'jpeg', 'webp'],
                label: 'Upload a photo instead',
                onUploaded: (url) => setState(() => _photo.text = url),
              ),
            ),
            if (isIndividual) ...[
              const SizedBox(height: 18),
              const Text('Learning preferences',
                  style: TextStyle(
                      color: AppTheme.deepBlue, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final a in _learningAreas)
                    FilterChip(
                      label: Text(a),
                      selected: _areas.contains(a),
                      selectedColor: AppTheme.softYellow,
                      onSelected: (on) => setState(() {
                        on ? _areas.add(a) : _areas.remove(a);
                      }),
                    ),
                ],
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: _updates,
                title: const Text('Tell me about new courses and resources'),
                onChanged: (v) => setState(() => _updates = v),
              ),
            ],
            const SizedBox(height: 18),
            ElevatedButton.icon(
              onPressed: _saving ? null : () => _saveDetails(user),
              icon: const Icon(Icons.save_outlined, size: 18),
              label: Text(_saving ? 'Saving…' : 'Save changes'),
            ),
          ],
        ),
      ),
    );
  }

  /// Cards saved at checkout. Only the card type, last 4 digits, expiry and
  /// name are stored; the full number and CVC never are.
  Widget _savedCardsCard(String uid) {
    return DashCard(
      title: 'Saved cards',
      child: StreamBuilder<List<SavedCard>>(
        stream: SavedCardService.instance.forUser(uid),
        builder: (context, snap) {
          final cards = snap.data ?? const <SavedCard>[];
          if (cards.isEmpty) {
            return const Text(
              'No saved cards. Tick "Save this card for next time" when you pay.',
              style: TextStyle(color: AppTheme.greyText),
            );
          }
          return Column(
            children: [
              for (final c in cards)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.credit_card, color: AppTheme.deepBlue),
                  title: Text(c.label),
                  subtitle: Text('${c.name} · expires ${c.expiry}'
                      '${c.expired ? ' (expired)' : ''}'),
                  trailing: IconButton(
                    tooltip: 'Remove card',
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => SavedCardService.instance.remove(uid, c.id),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _passwordCard() {
    return DashCard(
      title: 'Change password',
      child: Form(
        key: _passwordKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextFormField(
              controller: _currentPw,
              obscureText: true,
              decoration: _dec('Current password'),
              validator: (v) =>
                  (v == null || v.isEmpty) ? 'Enter your current password' : null,
            ),
            _gap(),
            TextFormField(
              controller: _newPw,
              obscureText: true,
              decoration: _dec('New password'),
              validator: Validators.password,
            ),
            _gap(),
            TextFormField(
              controller: _confirmPw,
              obscureText: true,
              decoration: _dec('Confirm new password'),
              validator: (v) => v != _newPw.text ? 'Passwords do not match' : null,
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: _saving ? null : _changePassword,
              icon: const Icon(Icons.lock_reset, size: 18),
              label: const Text('Change password'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _emailCard(AppUser user) {
    return DashCard(
      title: 'Change login email',
      child: Form(
        key: _emailKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Current: ${user.email}',
                style: const TextStyle(color: AppTheme.greyText)),
            _gap(),
            TextFormField(
              controller: _newEmail,
              keyboardType: TextInputType.emailAddress,
              decoration: _dec('New email'),
              validator: Validators.email,
            ),
            _gap(),
            TextFormField(
              controller: _emailPw,
              obscureText: true,
              decoration: _dec('Current password'),
              validator: (v) =>
                  (v == null || v.isEmpty) ? 'Enter your current password' : null,
            ),
            const SizedBox(height: 8),
            const Text(
              'We send a verification link to the new address. Your login email changes once you confirm it.',
              style: TextStyle(color: AppTheme.greyText, fontSize: 12),
            ),
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: _saving ? null : _changeEmail,
              icon: const Icon(Icons.alternate_email, size: 18),
              label: const Text('Send verification link'),
            ),
          ],
        ),
      ),
    );
  }
}
