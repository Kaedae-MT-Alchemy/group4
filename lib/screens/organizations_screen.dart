import 'package:flutter/material.dart';

import '../content/site_content.dart';
import '../theme/app_theme.dart';
import '../widgets/page_sections.dart';
import '../widgets/testimonials_section.dart';
import 'corporate_programmes_screen.dart';
import 'impact_stories_screen.dart';
import 'services_screen.dart';
import '../widgets/photo_blocks.dart';

/// Main corporate landing page (brief Page 5) and the start of Journey E:
/// Organizations -> select service -> submit enquiry.
class OrganizationsScreen extends StatelessWidget {
  const OrganizationsScreen({super.key});

  void _talk(BuildContext context, {String? service}) => openEnquiry(
        context,
        type: 'Corporate Training',
        service: service ?? 'Talk to MT Alchemy',
        message: service == null
            ? null
            : 'I would like to enquire about: $service.',
        source: 'organizations',
      );

  @override
  Widget build(BuildContext context) {
    return PageShell(
      title: 'Organizations',
      children: [
        PageHero(
          eyebrow: 'FOR ORGANIZATIONS',
          title: 'Build emotionally intelligent leaders and resilient workplace cultures.',
          subtitle:
              'People-centred development that helps your teams communicate, lead and thrive.',
          actions: [
            heroButton('Talk to MT Alchemy', () => _talk(context),
                icon: Icons.chat_bubble_outline),
            heroOutlineButton(
                'View corporate programmes',
                () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const CorporateProgrammesScreen()))),
          ],
        ),
        const PhotoRow(photos: [
          PhotoSpec('photo_partnership_handshake.jpg',
              'Colleagues shaking hands and applauding after an agreement'),
          PhotoSpec('photo_boardroom_view.jpg',
              'A boardroom with a view over the city'),
        ]),
        const SectionHeading(
          eyebrow: 'Organizational challenges',
          title: 'Does any of this sound familiar?',
        ),
        ResponsiveGrid(
          maxColumns: 3,
          children: [
            for (final c in organizationalChallenges)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFE5E7EB)),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppTheme.softYellow.withValues(alpha: 0.30),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(_challengeIcon(c),
                          size: 20, color: AppTheme.deepBlue),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(c,
                          style: const TextStyle(
                              color: AppTheme.deepBlue,
                              fontWeight: FontWeight.w700)),
                    ),
                  ],
                ),
              ),
          ],
        ),
        const SectionHeading(
          eyebrow: 'Solutions',
          title: 'How we help',
          subtitle: 'Tap a solution to start an enquiry.',
        ),
        ResponsiveGrid(
          maxColumns: 4,
          children: [
            for (final s in organizationalSolutions)
              FeatureCard(
                icon: s.$2,
                title: s.$1,
                onTap: () => _talk(context, service: s.$1),
              ),
          ],
        ),
        const SectionHeading(eyebrow: 'Impact', title: 'Real people, real change'),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0xFFE5E7EB)),
          ),
          child: Row(
            children: [
              const Text(participantsImpacted,
                  style: TextStyle(
                      color: AppTheme.deepBlue,
                      fontSize: 44,
                      fontWeight: FontWeight.w900)),
              const SizedBox(width: 18),
              const Expanded(
                child: Text('participants impacted through MT Alchemy programmes.',
                    style: TextStyle(color: AppTheme.greyText, fontSize: 16)),
              ),
            ],
          ),
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: Padding(
            padding: const EdgeInsets.only(top: 12),
            child: TextButton.icon(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ImpactStoriesScreen()),
              ),
              icon: const Icon(Icons.arrow_forward_rounded, size: 18),
              label: const Text('Read impact stories'),
            ),
          ),
        ),
        const TestimonialsSection(),
        Align(
          alignment: Alignment.centerLeft,
          child: Padding(
            padding: const EdgeInsets.only(top: 18),
            child: TextButton.icon(
              onPressed: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const ServicesScreen())),
              icon: const Icon(Icons.arrow_forward_rounded, size: 18),
              label: const Text('See all services'),
            ),
          ),
        ),
        CtaBand(
          title: "Let's build a thriving workplace together.",
          text: 'Tell us about your organisation and we will arrange a consultation.',
          label: 'Talk to MT Alchemy',
          onPressed: () => _talk(context),
        ),
      ],
    );
  }
}

/// One icon per challenge named in the brief.
IconData _challengeIcon(String challenge) {
  switch (challenge) {
    case 'Employee burnout':
      return Icons.battery_alert_outlined;
    case 'Rising stress':
      return Icons.speed_outlined;
    case 'Communication breakdowns':
      return Icons.sms_failed_outlined;
    case 'Team conflicts':
      return Icons.bolt_outlined;
    case 'Leadership gaps':
      return Icons.person_search_outlined;
    case 'Low employee engagement':
      return Icons.sentiment_dissatisfied_outlined;
    case 'High turnover':
      return Icons.logout_outlined;
    default:
      return Icons.error_outline;
  }
}
