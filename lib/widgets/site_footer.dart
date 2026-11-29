import 'package:flutter/material.dart';

import '../screens/about_screen.dart';
import '../screens/contact_screen.dart';
import '../screens/courses_screen.dart';
import '../screens/eq_quiz_screen.dart';
import '../screens/impact_stories_screen.dart';
import '../screens/insights_screen.dart';
import '../screens/organizations_screen.dart';
import '../screens/services_screen.dart';
import '../screens/store_screen.dart';
import '../theme/app_theme.dart';
import 'brand_logo.dart';

/// Footer shown at the bottom of the public pages: brand block, two link
/// columns and a contact column, with a gold accent line on top.
class SiteFooter extends StatelessWidget {
  const SiteFooter({super.key});

  void _open(BuildContext context, Widget page) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    Widget link(String text, Widget page) => InkWell(
          onTap: () => _open(context, page),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Text(text,
                style: const TextStyle(color: Colors.white70, fontSize: 14)),
          ),
        );

    Widget column(String title, List<Widget> items) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title.toUpperCase(),
              style: const TextStyle(
                color: AppTheme.softYellow,
                fontSize: 12,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.3,
              ),
            ),
            const SizedBox(height: 10),
            ...items,
          ],
        );

    final brand = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: const [
        Row(
          children: [
            BrandLogo(size: 44, radius: 11),
            SizedBox(width: 12),
            Text('MT Alchemy',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w800)),
          ],
        ),
        SizedBox(height: 14),
        Text(
          'Elevate your value: master human intelligence in a rapidly '
          'evolving AI-driven world.',
          style: TextStyle(color: Colors.white70, fontSize: 13.5, height: 1.5),
        ),
      ],
    );

    final explore = column('Explore', [
      link('About', const AboutScreen()),
      link('Services', const ServicesScreen()),
      link('Upskilling', const CoursesScreen()),
      link('Store', const StoreScreen()),
    ]);

    final learn = column('Learn more', [
      link('Insights', const InsightsScreen()),
      link('Impact Stories', const ImpactStoriesScreen()),
      link('For organisations', const OrganizationsScreen()),
      link('EQ check-in', const EqQuizScreen()),
    ]);

    final contact = column('Get in touch', [
      link('Contact us', const ContactScreen()),
      const SizedBox(height: 8),
      ElevatedButton(
        onPressed: () => _open(context, const ContactScreen()),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppTheme.softYellow,
          foregroundColor: AppTheme.deepBlue,
          minimumSize: const Size(64, 44),
        ),
        child: const Text('Talk to MT Alchemy'),
      ),
    ]);

    return Container(
      width: double.infinity,
      color: AppTheme.deepBlue,
      child: Column(
        children: [
          Container(height: 4, color: AppTheme.softYellow),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1100),
                child: LayoutBuilder(
                  builder: (context, c) {
                    if (c.maxWidth >= 760) {
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(flex: 3, child: brand),
                          const SizedBox(width: 32),
                          Expanded(flex: 2, child: explore),
                          Expanded(flex: 2, child: learn),
                          Expanded(flex: 2, child: contact),
                        ],
                      );
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        brand,
                        const SizedBox(height: 26),
                        Wrap(
                          spacing: 40,
                          runSpacing: 24,
                          children: [explore, learn, contact],
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
          Container(
            width: double.infinity,
            color: Colors.black.withValues(alpha: 0.18),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
            child: const Center(
              child: Text(
                '© 2026 MT Alchemy (Kaedae Event Management). All rights reserved.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white60, fontSize: 12),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
