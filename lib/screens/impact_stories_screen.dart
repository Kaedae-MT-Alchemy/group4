import 'package:flutter/material.dart';

import '../content/stories.dart';
import '../theme/app_theme.dart';
import '../widgets/page_sections.dart';
import '../widgets/photo_blocks.dart';

/// Impact Stories (brief Page 25): searchable and filterable.
class ImpactStoriesScreen extends StatefulWidget {
  const ImpactStoriesScreen({super.key});

  @override
  State<ImpactStoriesScreen> createState() => _ImpactStoriesScreenState();
}

class _ImpactStoriesScreenState extends State<ImpactStoriesScreen> {
  late final Stream<List<StoryRecord>> _stream;
  final _search = TextEditingController();
  String _filter = 'All';

  @override
  void initState() {
    super.initState();
    _stream = StoryService.instance.published();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<StoryRecord>>(
      stream: _stream,
      builder: (context, snap) {
        final all = snap.data ?? const <StoryRecord>[];
        final q = _search.text.trim().toLowerCase();
        final shown = all.where((s) {
          final text = q.isEmpty ||
              s.title.toLowerCase().contains(q) ||
              s.programme.toLowerCase().contains(q) ||
              s.outcome.toLowerCase().contains(q) ||
              s.relatedService.toLowerCase().contains(q);
          return s.matches(_filter) && text;
        }).toList();

        return PageShell(
          title: 'Impact Stories',
          children: [
            const PageHero(
              eyebrow: 'IMPACT STORIES',
              title: 'Real people, real change.',
              subtitle:
                  'See how MT Alchemy programmes have supported organisations, schools, youth, NGOs and communities.',
            ),
            const SizedBox(height: 22),
            const PhotoRow(photos: [
              PhotoSpec('photo_team_applause.jpg',
                  'A team applauding at a meeting table'),
              PhotoSpec('photo_partnership_handshake.jpg',
                  'Colleagues shaking hands and applauding'),
            ]),
            TextField(
              controller: _search,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Search stories...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _search.text.isEmpty
                    ? null
                    : IconButton(
                        onPressed: () {
                          _search.clear();
                          setState(() {});
                        },
                        icon: const Icon(Icons.close),
                      ),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final f in ['All', ...storyFilters])
                  ChoiceChip(
                    label: Text(f),
                    selected: _filter == f,
                    selectedColor: AppTheme.softYellow,
                    onSelected: (_) => setState(() => _filter = f),
                  ),
              ],
            ),
            const SizedBox(height: 24),
            if (snap.connectionState == ConnectionState.waiting)
              const Center(child: CircularProgressIndicator())
            else if (snap.hasError)
              const Text('Stories could not be loaded. Check the Firestore rules.')
            else if (all.isEmpty)
              const Text('New stories are coming soon. Please check back.')
            else if (shown.isEmpty)
              const Text('No stories match your search or filter.')
            else
              ResponsiveGrid(
                maxColumns: 2,
                children: [for (final s in shown) _card(context, s)],
              ),
          ],
        );
      },
    );
  }

  Widget _card(BuildContext context, StoryRecord s) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => StoryDetailScreen(story: s)),
      ),
      child: Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFE5E7EB)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                _tag(s.clientType, AppTheme.deepBlue.withValues(alpha: 0.08)),
                for (final t in s.themes)
                  _tag(t, AppTheme.purple.withValues(alpha: 0.10)),
                if (s.isSample) _tag('SAMPLE', AppTheme.softYellow.withValues(alpha: 0.5)),
              ],
            ),
            const SizedBox(height: 12),
            Text(s.title,
                style: const TextStyle(
                    color: AppTheme.deepBlue,
                    fontSize: 18,
                    fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text('${s.programme} · ${s.participants}',
                style: const TextStyle(color: AppTheme.greyText, fontSize: 12)),
            const SizedBox(height: 10),
            Text(s.outcome,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: AppTheme.greyText, height: 1.5)),
            const SizedBox(height: 10),
            const Text('Read the story →',
                style: TextStyle(
                    color: AppTheme.purple, fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }

  Widget _tag(String text, Color bg) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
        child: Text(text,
            style: const TextStyle(
                color: AppTheme.deepBlue,
                fontSize: 11,
                fontWeight: FontWeight.w800)),
      );
}

/// One story: client type, programme, participants, objective, activities,
/// outcome, photos and the related service.
class StoryDetailScreen extends StatelessWidget {
  final StoryRecord story;
  const StoryDetailScreen({super.key, required this.story});

  Widget _block(String title, String text) {
    if (text.trim().isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title.toUpperCase(),
              style: const TextStyle(
                  color: AppTheme.purple,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.2)),
          const SizedBox(height: 6),
          Text(text,
              style: const TextStyle(fontSize: 16, height: 1.7)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PageShell(
      title: story.title,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.arrow_back, size: 18),
            label: const Text('Back to Impact Stories'),
          ),
        ),
        const SizedBox(height: 8),
        if (story.isSample)
          Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.softYellow.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text(
                'This is a sample story used while real stories are being added.',
                style: TextStyle(fontSize: 13)),
          ),
        Text(story.title,
            style: const TextStyle(
                color: AppTheme.deepBlue,
                fontSize: 32,
                height: 1.2,
                fontWeight: FontWeight.w800)),
        const SizedBox(height: 18),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _block('Client type', story.clientType),
              _block('Programme', story.programme),
              _block('Participants', story.participants),
              _block('Objective', story.objective),
              _block('Activities', story.activities),
              _block('Outcome', story.outcome),
              if (story.photos.isNotEmpty) ...[
                const Text('PHOTOS',
                    style: TextStyle(
                        color: AppTheme.purple,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.2)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    for (final url in story.photos)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Image.network(
                          url,
                          height: 180,
                          errorBuilder: (_, _, _) => const SizedBox(
                            height: 180,
                            width: 240,
                            child: Center(child: Text('Photo unavailable')),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 22),
              ],
            ],
          ),
        ),
        if (story.relatedService.isNotEmpty)
          CtaBand(
            title: 'Related service: ${story.relatedService}',
            text: 'Interested in something similar for your organisation?',
            label: 'Enquire about this service',
            onPressed: () => openEnquiry(
              context,
              type: 'Corporate Training',
              service: story.relatedService,
              message: 'I read the story "${story.title}" and would like to enquire about ${story.relatedService}.',
              source: 'impact',
            ),
          ),
      ],
    );
  }
}
