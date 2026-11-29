import 'package:flutter/material.dart';

import '../content/articles.dart';
import '../theme/app_theme.dart';
import '../widgets/page_sections.dart';

/// Insights (brief Page 26): articles, videos, guides and resources,
/// filtered by category and type. Content is managed by admins.
class InsightsScreen extends StatefulWidget {
  const InsightsScreen({super.key});

  @override
  State<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends State<InsightsScreen> {
  late final Stream<List<ArticleRecord>> _stream;
  String _category = 'All';
  String _type = 'All';

  @override
  void initState() {
    super.initState();
    _stream = ArticleService.instance.published();
  }

  IconData _icon(String type) {
    switch (type) {
      case 'Video':
        return Icons.play_circle_outline_rounded;
      case 'Guide':
        return Icons.menu_book_outlined;
      case 'Resource':
        return Icons.folder_open_outlined;
      default:
        return Icons.article_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<ArticleRecord>>(
      stream: _stream,
      builder: (context, snap) {
        final all = snap.data ?? const <ArticleRecord>[];
        final shown = all.where((a) {
          return (_category == 'All' || a.category == _category) &&
              (_type == 'All' || a.type == _type);
        }).toList();

        return PageShell(
          title: 'Insights',
          children: [
            const PageHero(
              eyebrow: 'INSIGHTS',
              title: 'Ideas worth putting into practice.',
              subtitle:
                  'Articles, guides, videos and resources on emotional intelligence, leadership and workplace well-being.',
            ),
            const SizedBox(height: 22),
            const Text('Content type',
                style: TextStyle(color: AppTheme.greyText, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final t in ['All', ...articleTypes])
                  ChoiceChip(
                    label: Text(t),
                    selected: _type == t,
                    selectedColor: AppTheme.softYellow,
                    onSelected: (_) => setState(() => _type = t),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            const Text('Category',
                style: TextStyle(color: AppTheme.greyText, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final c in ['All', ...articleCategories])
                  ChoiceChip(
                    label: Text(c),
                    selected: _category == c,
                    selectedColor: AppTheme.softYellow,
                    onSelected: (_) => setState(() => _category = c),
                  ),
              ],
            ),
            const SizedBox(height: 24),
            if (snap.connectionState == ConnectionState.waiting)
              const Center(child: CircularProgressIndicator())
            else if (snap.hasError)
              const Text('Insights could not be loaded. Check the Firestore rules.')
            else if (all.isEmpty)
              const Text('New insights are coming soon. Please check back.')
            else if (shown.isEmpty)
              const Text('Nothing matches these filters.')
            else
              ResponsiveGrid(
                maxColumns: 3,
                children: [
                  for (final a in shown)
                    FeatureCard(
                      icon: _icon(a.type),
                      title: a.title,
                      text: '${a.type} · ${a.category}\n${a.summary}',
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => ArticleDetailScreen(article: a)),
                      ),
                    ),
                ],
              ),
          ],
        );
      },
    );
  }
}

class ArticleDetailScreen extends StatelessWidget {
  final ArticleRecord article;
  const ArticleDetailScreen({super.key, required this.article});

  @override
  Widget build(BuildContext context) {
    return PageShell(
      title: article.title,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.arrow_back, size: 18),
            label: const Text('Back to Insights'),
          ),
        ),
        const SizedBox(height: 8),
        Text('${article.type} · ${article.category}'.toUpperCase(),
            style: const TextStyle(
                color: AppTheme.purple,
                fontSize: 12,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.2)),
        const SizedBox(height: 8),
        Text(article.title,
            style: const TextStyle(
                color: AppTheme.deepBlue,
                fontSize: 34,
                height: 1.15,
                fontWeight: FontWeight.w800)),
        const SizedBox(height: 14),
        Text(article.summary,
            style: const TextStyle(
                color: AppTheme.greyText, fontSize: 18, height: 1.6)),
        const SizedBox(height: 24),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Text(article.body,
              style: const TextStyle(fontSize: 16, height: 1.8)),
        ),
        if (article.url.isNotEmpty) ...[
          const SizedBox(height: 20),
          SelectableText('Link: ${article.url}',
              style: const TextStyle(color: AppTheme.purple)),
        ],
      ],
    );
  }
}
