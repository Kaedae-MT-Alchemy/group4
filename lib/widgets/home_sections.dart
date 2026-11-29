import 'package:flutter/material.dart';
import '../learning/course_models.dart';
import '../learning/course_service.dart';
import '../screens/about_screen.dart';
import '../screens/contact_screen.dart';
import '../screens/course_detail_screen.dart';
import '../screens/eq_quiz_screen.dart';
import '../screens/courses_screen.dart';
import '../screens/impact_stories_screen.dart';
import '../screens/individual_coaching_screen.dart';
import '../screens/organizations_screen.dart';
import '../screens/product_detail_screen.dart';
import '../screens/store_screen.dart';
import '../store/product_models.dart';
import '../store/store_service.dart';
import '../store/store_ui.dart';
import '../theme/app_theme.dart';
import 'page_sections.dart';
import 'photo_blocks.dart';

void _go(BuildContext context, Widget page) =>
    Navigator.push(context, MaterialPageRoute(builder: (_) => page));

/// "I'm browsing as an: [Individual] [Employer]" (brief Page 1).
class BrowsingAsStrip extends StatelessWidget {
  const BrowsingAsStrip({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFE4E0E9)),
      ),
      child: Wrap(
        spacing: 14,
        runSpacing: 12,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          const Text("I'm browsing as an:",
              style: TextStyle(
                  color: AppTheme.deepBlue,
                  fontSize: 17,
                  fontWeight: FontWeight.w800)),
          ElevatedButton.icon(
            onPressed: () => _go(context, const IndividualCoachingScreen()),
            icon: const Icon(Icons.person_outline, size: 18),
            label: const Text('Individual'),
          ),
          ElevatedButton.icon(
            onPressed: () => _go(context, const OrganizationsScreen()),
            icon: const Icon(Icons.business_outlined, size: 18),
            label: const Text('Employer'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.softYellow,
              foregroundColor: AppTheme.deepBlue,
            ),
          ),
        ],
      ),
    );
  }
}

/// Work With Us | Upskill With Us | Shop.
class ActivitiesStrip extends StatelessWidget {
  const ActivitiesStrip({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: ResponsiveGrid(
        children: [
          FeatureCard(
            icon: Icons.handshake_outlined,
            title: 'Work With Us',
            text: 'Workshops, assessments and programmes built around your team.',
            onTap: () => _go(context, const OrganizationsScreen()),
          ),
          FeatureCard(
            icon: Icons.school_outlined,
            title: 'Upskill With Us',
            text: 'Self-paced courses with quizzes and certificates.',
            onTap: () => _go(context, const CoursesScreen()),
          ),
          FeatureCard(
            icon: Icons.storefront_outlined,
            title: 'Shop',
            text: 'Journals, kits and downloads to keep practising at home.',
            onTap: () => _go(context, const StoreScreen()),
          ),
        ],
      ),
    );
  }
}

/// About MT Alchemy: short introduction.
class AboutIntro extends StatelessWidget {
  const AboutIntro({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeading(
            eyebrow: 'About MT Alchemy', title: 'People development, human first'),
        const Text(
          'MT Alchemy is a people-development consultancy working with individuals, teams and organisations, taking a human-centered approach to development.',
          style: TextStyle(color: AppTheme.greyText, fontSize: 16, height: 1.7),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          children: [
            TextButton.icon(
              onPressed: () => _go(context, const AboutScreen()),
              icon: const Icon(Icons.arrow_forward_rounded, size: 18),
              label: const Text('Learn more about us'),
            ),
            TextButton.icon(
              onPressed: () => _go(context, const ImpactStoriesScreen()),
              icon: const Icon(Icons.emoji_events_outlined, size: 18),
              label: const Text('Impact stories'),
            ),
          ],
        ),
      ],
    );

    // On wide screens a photo sits beside the text.
    return LayoutBuilder(builder: (context, c) {
      if (c.maxWidth < 760) return text;
      return Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(flex: 6, child: text),
          const SizedBox(width: 28),
          const Expanded(
            flex: 5,
            child: PhotoFrame(
              photo: PhotoSpec('photo_team_conversation.jpg',
                  'A relaxed group conversation where colleagues are laughing together'),
            ),
          ),
        ],
      );
    });
  }
}

/// What We Do: the six service areas from the brief.
class WhatWeDoSection extends StatelessWidget {
  const WhatWeDoSection({super.key});

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [_WhatWeDoGrid(), EqQuizTeaser()],
    );
  }
}

class _WhatWeDoGrid extends StatelessWidget {
  const _WhatWeDoGrid();

  static const _items = <(String, IconData)>[
    ('Organization Well-being Assessment', Icons.monitor_heart_outlined),
    ('Emotional Intelligence & Mindfulness', Icons.psychology_outlined),
    ('Leadership & Communication', Icons.record_voice_over_outlined),
    ('Team Engagement', Icons.groups_outlined),
    ('Corporate Social Responsibility & ESG', Icons.volunteer_activism_outlined),
    ('Customized Programmes', Icons.tune_outlined),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeading(eyebrow: 'What we do', title: 'How we support growth'),
        ResponsiveGrid(
          children: [
            for (final i in _items)
              FeatureCard(
                icon: i.$2,
                title: i.$1,
                onTap: () => openEnquiry(context,
                    type: 'Corporate Training',
                    service: i.$1,
                    message: 'I would like to enquire about: ${i.$1}.',
                    source: 'home'),
              ),
          ],
        ),
      ],
    );
  }
}

/// Upskilling: featured courses.
class FeaturedCoursesRow extends StatelessWidget {
  const FeaturedCoursesRow({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Course>>(
      stream: CourseService.instance.publishedCourses(),
      builder: (context, snap) {
        final all = snap.data ?? const <Course>[];
        if (all.isEmpty) return const SizedBox.shrink();
        final list = [...all]..sort((a, b) => (b.featured ? 1 : 0) - (a.featured ? 1 : 0));
        final shown = list.take(3).toList();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SectionHeading(
              eyebrow: 'Upskilling',
              title: 'Learn at your own pace.',
              subtitle: 'Featured courses to start with.',
            ),
            ResponsiveGrid(
              children: [
                for (final c in shown)
                  FeatureCard(
                    icon: Icons.school_outlined,
                    title: c.title,
                    text:
                        '${c.description}\n${c.moduleCount} modules · ${c.priceLabel}',
                    onTap: () =>
                        _go(context, CourseDetailScreen(courseId: c.id)),
                  ),
              ],
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => _go(context, const CoursesScreen()),
                icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                label: const Text('See all courses'),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Store: a selection of products.
class FeaturedProductsRow extends StatelessWidget {
  const FeaturedProductsRow({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Product>>(
      stream: StoreService.instance.publishedProducts(),
      builder: (context, snap) {
        final all = snap.data ?? const <Product>[];
        if (all.isEmpty) return const SizedBox.shrink();
        final shown = all.take(3).toList();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SectionHeading(
              eyebrow: 'Store',
              title: 'Resources for your next step',
            ),
            ResponsiveGrid(
              children: [
                for (final p in shown)
                  FeatureCard(
                    icon: p.icon,
                    title: p.name,
                    text: '${p.type} · ${money(p.price)}\n${p.description}',
                    onTap: () =>
                        _go(context, ProductDetailScreen(product: p)),
                  ),
              ],
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => _go(context, const StoreScreen()),
                icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                label: const Text('Visit the store'),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// "Let's build a thriving workplace together."
class HomeFinalCta extends StatelessWidget {
  const HomeFinalCta({super.key});

  @override
  Widget build(BuildContext context) {
    return CtaBand(
      title: "Let's build a thriving workplace together.",
      text: 'Tell us about your goals and we will guide you to the right next step.',
      label: 'Get in touch',
      onPressed: () => _go(context, const ContactScreen(source: 'home')),
    );
  }
}


/// Invites visitors to take the free EQ check-in.
class EqQuizTeaser extends StatelessWidget {
  const EqQuizTeaser({super.key});

  @override
  Widget build(BuildContext context) {
    return CtaBand(
      title: 'How emotionally intelligent are you?',
      text: 'Take our free two-minute EQ check-in and get course suggestions based on your results.',
      label: 'Take the EQ check-in',
      onPressed: () => _go(context, const EqQuizScreen()),
    );
  }
}
