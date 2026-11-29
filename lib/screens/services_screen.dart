import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../auth/app_user.dart';
import '../auth/auth_provider.dart';
import '../content/site_content.dart';
import '../theme/app_theme.dart';
import '../widgets/page_sections.dart';
import 'individual_coaching_screen.dart';
import 'organizations_screen.dart';
import 'register_screen.dart';
import 'login_screen.dart';
import '../widgets/photo_blocks.dart';

/// Services directory (brief Page 3, "employer account only"): six categories,
/// each with a write-up, who it is for, key objectives and an Enquiry button.
///
/// The directory itself is shown to employer, trainer and administrator
/// accounts. Everyone else sees the hero, the two paths (individuals and
/// organisations) and a short notice with a way to register as an employer,
/// so journey E can still start from the Organizations page.
class ServicesScreen extends StatelessWidget {
  const ServicesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return PageShell(
      title: 'Services',
      children: [
        PageHero(
          eyebrow: 'MT ALCHEMY SERVICES',
          title: 'Learning that moves people forward.',
          subtitle:
              'Explore how MT Alchemy supports individuals, teams and organisations.',
          actions: [
            heroButton('Get a Free Consultation', () => openEnquiry(
                  context,
                  type: 'Corporate Training',
                  service: 'Free consultation',
                  message: 'I would like a free consultation.',
                  source: 'services',
                )),
          ],
        ),
        const PhotoRow(photos: [
          PhotoSpec('photo_training_whiteboard.jpg',
              'A facilitator presenting at a whiteboard to a seated team'),
          PhotoSpec('photo_workshop_flipchart.jpg',
              'A trainer explaining charts on a flipchart to colleagues'),
        ]),
        const SectionHeading(eyebrow: 'Who it is for', title: 'Choose your path'),
        ResponsiveGrid(
          maxColumns: 2,
          children: [
            FeatureCard(
              icon: Icons.person_outline,
              title: 'For Individuals',
              text: 'One-to-one coaching for career, relationships and personal growth.',
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const IndividualCoachingScreen())),
            ),
            FeatureCard(
              icon: Icons.business_outlined,
              title: 'For Organizations',
              text: 'Build emotionally intelligent leaders and resilient workplace cultures.',
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const OrganizationsScreen())),
            ),
          ],
        ),
        const SectionHeading(
          eyebrow: 'Service directory',
          title: 'What we offer',
          subtitle: 'Tap a service to see who it is for and what it covers.',
        ),
        if (_canSeeDirectory(context))
          for (final s in serviceCategories) _ServiceTile(service: s)
        else
          const _EmployerOnlyNotice(),
        CtaBand(
          title: 'Need help choosing?',
          text: 'Tell us what you or your organisation would like to develop and we will guide you.',
          label: 'Get a Free Consultation',
          onPressed: () => openEnquiry(
            context,
            type: 'Corporate Training',
            service: 'Free consultation',
            source: 'services',
          ),
        ),
      ],
    );
  }
}

bool _canSeeDirectory(BuildContext context) {
  final role = context.watch<AuthProvider>().role;
  return role == UserRole.employer ||
      role == UserRole.trainer ||
      role == UserRole.admin;
}

/// Shown instead of the directory to guests and learners.
class _EmployerOnlyNotice extends StatelessWidget {
  const _EmployerOnlyNotice();

  @override
  Widget build(BuildContext context) {
    final signedIn = context.watch<AuthProvider>().isLoggedIn;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppTheme.purple.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.lock_outline_rounded, color: AppTheme.deepBlue),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'The service directory is for employer accounts',
                  style: TextStyle(
                    color: AppTheme.deepBlue,
                    fontWeight: FontWeight.w800,
                    fontSize: 17,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            signedIn
                ? 'You are signed in with a learner account. Register an employer account to see each corporate service in detail, or read about our solutions on the Organizations page.'
                : 'Register an employer account to see each corporate service in detail, or read about our solutions on the Organizations page. Individuals can explore Individual Coaching.',
            style: const TextStyle(color: AppTheme.greyText, height: 1.5),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              ElevatedButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const RegisterScreen(
                      initialType: RegType.employer,
                      returnToPrevious: true,
                    ),
                  ),
                ),
                child: const Text('Register as an employer'),
              ),
              if (!signedIn)
                OutlinedButton(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          const LoginScreen(returnToPrevious: true),
                    ),
                  ),
                  child: const Text('Sign in'),
                ),
              OutlinedButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const OrganizationsScreen()),
                ),
                child: const Text('Organizations'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ServiceTile extends StatelessWidget {
  final ServiceCategory service;
  const _ServiceTile({required this.service});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
          childrenPadding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          leading: Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: AppTheme.purple.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(service.icon, color: AppTheme.purple),
          ),
          title: Text(service.title,
              style: const TextStyle(
                  color: AppTheme.deepBlue,
                  fontWeight: FontWeight.w800,
                  fontSize: 17)),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(service.summary,
                  style:
                      const TextStyle(color: AppTheme.greyText, height: 1.4)),
              const SizedBox(height: 6),
              Row(
                children: [
                  const Icon(Icons.event_note_outlined,
                      size: 14, color: AppTheme.purple),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(service.format,
                        style: const TextStyle(
                            color: AppTheme.purple,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600)),
                  ),
                ],
              ),
            ],
          ),
          children: [
            const Text('Who it is for',
                style: TextStyle(fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text(service.audience,
                style: const TextStyle(color: AppTheme.greyText, height: 1.5)),
            const SizedBox(height: 14),
            const Text('Key objectives',
                style: TextStyle(fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            for (final o in service.objectives)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.check_circle_rounded,
                        size: 18, color: AppTheme.purple),
                    const SizedBox(width: 8),
                    Expanded(
                        child: Text(o,
                            style: const TextStyle(
                                color: AppTheme.greyText, height: 1.4))),
                  ],
                ),
              ),
            const SizedBox(height: 14),
            ElevatedButton.icon(
              onPressed: () => openEnquiry(
                context,
                type: service.enquiryType,
                service: service.title,
                message: 'I would like to enquire about: ${service.title}.',
                source: 'services',
              ),
              icon: const Icon(Icons.mail_outline, size: 18),
              label: const Text('Enquire about this service'),
            ),
          ],
        ),
      ),
    );
  }
}
