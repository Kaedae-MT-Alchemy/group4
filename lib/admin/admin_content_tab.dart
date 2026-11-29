import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../content/articles.dart';
import '../content/site_content.dart';
import '../content/stories.dart';
import '../theme/app_theme.dart';
import 'admin_service.dart';

/// Content management: Insights articles and testimonials.
class AdminContentTab extends StatelessWidget {
  const AdminContentTab({super.key});

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _ArticlesSection(),
        SizedBox(height: 30),
        _StoriesSection(),
        SizedBox(height: 30),
        _TestimonialsSection(),
      ],
    );
  }
}

void _snack(BuildContext context, String t) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t)));

// ------------------------------------------------------------- articles
class _ArticlesSection extends StatelessWidget {
  const _ArticlesSection();

  Future<void> _form(BuildContext context, [ArticleRecord? a]) async {
    final key = GlobalKey<FormState>();
    final title = TextEditingController(text: a?.title ?? '');
    final summary = TextEditingController(text: a?.summary ?? '');
    final body = TextEditingController(text: a?.body ?? '');
    final url = TextEditingController(text: a?.url ?? '');
    var category = articleCategories.contains(a?.category) ? a!.category : articleCategories.first;
    var type = articleTypes.contains(a?.type) ? a!.type : 'Article';
    var status = a?.status ?? 'draft';

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text(a == null ? 'New insight' : 'Edit insight'),
          content: SizedBox(
            width: 520,
            child: SingleChildScrollView(
              child: Form(
                key: key,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: title,
                      decoration: const InputDecoration(labelText: 'Title'),
                      validator: (v) => (v ?? '').trim().isEmpty ? 'Required' : null,
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: category,
                      decoration: const InputDecoration(labelText: 'Category'),
                      items: [for (final c in articleCategories) DropdownMenuItem(value: c, child: Text(c))],
                      onChanged: (v) => setLocal(() => category = v ?? category),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: type,
                      decoration: const InputDecoration(labelText: 'Content type'),
                      items: [for (final t in articleTypes) DropdownMenuItem(value: t, child: Text(t))],
                      onChanged: (v) => setLocal(() => type = v ?? type),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: summary,
                      minLines: 2,
                      maxLines: 3,
                      decoration: const InputDecoration(labelText: 'Short summary'),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: body,
                      minLines: 5,
                      maxLines: 12,
                      decoration: const InputDecoration(labelText: 'Full text'),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: url,
                      decoration: const InputDecoration(labelText: 'Video / resource link (optional)'),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: status,
                      decoration: const InputDecoration(labelText: 'Status'),
                      items: const [
                        DropdownMenuItem(value: 'draft', child: Text('Draft (hidden)')),
                        DropdownMenuItem(value: 'published', child: Text('Published')),
                      ],
                      onChanged: (v) => setLocal(() => status = v ?? status),
                    ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () {
                if (key.currentState!.validate()) Navigator.pop(ctx, true);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );

    if (ok == true) {
      try {
        await ArticleService.instance.save(ArticleRecord(
          id: a?.id ?? '',
          title: title.text.trim(),
          category: category,
          type: type,
          summary: summary.text.trim(),
          body: body.text.trim(),
          url: url.text.trim(),
          status: status,
          createdAt: a?.createdAt ?? DateTime.now(),
        ));
        if (context.mounted) _snack(context, 'Saved.');
      } catch (e) {
        debugPrint('Save article failed: $e');
        if (context.mounted) _snack(context, 'Could not save. Check the Firestore rules.');
      }
    }
    for (final c in [title, summary, body, url]) {
      c.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<ArticleRecord>>(
      stream: ArticleService.instance.all(),
      builder: (context, snap) {
        final items = snap.data ?? const <ArticleRecord>[];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 10,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Text('Insights (articles, videos, guides, resources)',
                    style: TextStyle(color: AppTheme.deepBlue, fontSize: 20, fontWeight: FontWeight.w800)),
                ElevatedButton.icon(
                  onPressed: () => _form(context),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('New insight'),
                ),
                OutlinedButton.icon(
                  onPressed: () async {
                    try {
                      await ArticleService.instance.loadSamples();
                      if (context.mounted) _snack(context, 'Sample insights loaded.');
                    } catch (_) {
                      if (context.mounted) _snack(context, 'Could not load samples.');
                    }
                  },
                  icon: const Icon(Icons.download_rounded, size: 18),
                  label: const Text('Load samples'),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (snap.hasError)
              const Text('Could not load. Are the rules published?')
            else if (items.isEmpty)
              const Text('Nothing here yet.')
            else
              for (final a in items)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.article_outlined, color: AppTheme.purple),
                  title: Text(a.title),
                  subtitle: Text('${a.type} · ${a.category} · ${a.status}'),
                  trailing: Wrap(
                    children: [
                      IconButton(
                        tooltip: 'Edit',
                        onPressed: () => _form(context, a),
                        icon: const Icon(Icons.edit_outlined),
                      ),
                      IconButton(
                        tooltip: 'Delete',
                        onPressed: () async {
                          await ArticleService.instance.delete(a.id);
                          if (context.mounted) _snack(context, 'Deleted.');
                        },
                        icon: const Icon(Icons.delete_outline),
                      ),
                    ],
                  ),
                ),
          ],
        );
      },
    );
  }
}

// --------------------------------------------------------- testimonials
class _TestimonialsSection extends StatelessWidget {
  const _TestimonialsSection();

  Future<void> _form(BuildContext context, [QueryDocumentSnapshot<Map<String, dynamic>>? doc]) async {
    final key = GlobalKey<FormState>();
    final d = doc?.data() ?? <String, dynamic>{};
    final quote = TextEditingController(text: '${d['quote'] ?? ''}');
    final author = TextEditingController(text: '${d['author'] ?? ''}');
    final role = TextEditingController(text: '${d['role'] ?? ''}');
    var published = (d['published'] ?? true) as bool;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text(doc == null ? 'Add testimonial' : 'Edit testimonial'),
          content: SizedBox(
            width: 480,
            child: Form(
              key: key,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: quote,
                    minLines: 3,
                    maxLines: 6,
                    decoration: const InputDecoration(labelText: 'Quote (real, from MT Alchemy materials)'),
                    validator: (v) => (v ?? '').trim().isEmpty ? 'Required' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: author,
                    decoration: const InputDecoration(labelText: 'Name'),
                    validator: (v) => (v ?? '').trim().isEmpty ? 'Required' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: role,
                    decoration: const InputDecoration(labelText: 'Role / organisation'),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: published,
                    title: const Text('Show on the website'),
                    onChanged: (v) => setLocal(() => published = v),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () {
                if (key.currentState!.validate()) Navigator.pop(ctx, true);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );

    if (ok == true) {
      try {
        await AdminService.instance.saveTestimonial(
          id: doc?.id,
          quote: quote.text.trim(),
          author: author.text.trim(),
          role: role.text.trim(),
          published: published,
        );
        if (context.mounted) _snack(context, 'Saved.');
      } catch (e) {
        debugPrint('Save testimonial failed: $e');
        if (context.mounted) _snack(context, 'Could not save. Check the Firestore rules.');
      }
    }
    quote.dispose();
    author.dispose();
    role.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: AdminService.instance.testimonials(),
      builder: (context, snap) {
        final docs = snap.data?.docs ?? const [];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 10,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Text('Testimonials',
                    style: TextStyle(color: AppTheme.deepBlue, fontSize: 20, fontWeight: FontWeight.w800)),
                ElevatedButton.icon(
                  onPressed: () => _form(context),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Add testimonial'),
                ),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              'Only add genuine testimonials from MT Alchemy materials. Published ones appear on the Home, About, Organizations and Coaching pages.',
              style: TextStyle(color: AppTheme.greyText, fontSize: 12),
            ),
            const SizedBox(height: 12),
            if (snap.hasError)
              const Text('Could not load. Are the rules published?')
            else if (docs.isEmpty)
              const Text('No testimonials yet.')
            else
              for (final d in docs)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.format_quote_rounded, color: AppTheme.purple),
                  title: Text('${d.data()['quote'] ?? ''}', maxLines: 2, overflow: TextOverflow.ellipsis),
                  subtitle: Text('${d.data()['author'] ?? ''} · ${(d.data()['published'] ?? false) ? 'published' : 'hidden'}'),
                  trailing: Wrap(
                    children: [
                      IconButton(
                        tooltip: 'Edit',
                        onPressed: () => _form(context, d),
                        icon: const Icon(Icons.edit_outlined),
                      ),
                      IconButton(
                        tooltip: 'Delete',
                        onPressed: () async {
                          await AdminService.instance.deleteTestimonial(d.id);
                          if (context.mounted) _snack(context, 'Deleted.');
                        },
                        icon: const Icon(Icons.delete_outline),
                      ),
                    ],
                  ),
                ),
          ],
        );
      },
    );
  }
}


// ---------------------------------------------------------- impact stories
class _StoriesSection extends StatelessWidget {
  const _StoriesSection();

  Future<void> _form(BuildContext context, [StoryRecord? r]) async {
    final key = GlobalKey<FormState>();
    final title = TextEditingController(text: r?.title ?? '');
    final programme = TextEditingController(text: r?.programme ?? '');
    final participants = TextEditingController(text: r?.participants ?? '');
    final objective = TextEditingController(text: r?.objective ?? '');
    final activities = TextEditingController(text: r?.activities ?? '');
    final outcome = TextEditingController(text: r?.outcome ?? '');
    final photos = TextEditingController(text: (r?.photos ?? const <String>[]).join('\n'));
    var clientType = storyClientTypes.contains(r?.clientType) ? r!.clientType : storyClientTypes.first;
    final themes = <String>{...?r?.themes};
    var service = serviceCategories.any((s) => s.title == r?.relatedService)
        ? r!.relatedService
        : serviceCategories.first.title;
    var status = r?.status ?? 'draft';
    var isSample = r?.isSample ?? false;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text(r == null ? 'New impact story' : 'Edit impact story'),
          content: SizedBox(
            width: 560,
            child: SingleChildScrollView(
              child: Form(
                key: key,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: title,
                      decoration: const InputDecoration(labelText: 'Title'),
                      validator: (v) => (v ?? '').trim().isEmpty ? 'Required' : null,
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: clientType,
                      decoration: const InputDecoration(labelText: 'Client type'),
                      items: [for (final c in storyClientTypes) DropdownMenuItem(value: c, child: Text(c))],
                      onChanged: (v) => setLocal(() => clientType = v ?? clientType),
                    ),
                    const SizedBox(height: 12),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Wrap(
                        spacing: 8,
                        children: [
                          for (final t in storyThemes)
                            FilterChip(
                              label: Text(t),
                              selected: themes.contains(t),
                              onSelected: (on) => setLocal(() {
                                on ? themes.add(t) : themes.remove(t);
                              }),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(controller: programme, decoration: const InputDecoration(labelText: 'Programme')),
                    const SizedBox(height: 12),
                    TextFormField(controller: participants, decoration: const InputDecoration(labelText: 'Participants (e.g. 45 participants)')),
                    const SizedBox(height: 12),
                    TextFormField(controller: objective, minLines: 2, maxLines: 4, decoration: const InputDecoration(labelText: 'Objective')),
                    const SizedBox(height: 12),
                    TextFormField(controller: activities, minLines: 2, maxLines: 4, decoration: const InputDecoration(labelText: 'Activities')),
                    const SizedBox(height: 12),
                    TextFormField(controller: outcome, minLines: 2, maxLines: 4, decoration: const InputDecoration(labelText: 'Outcome')),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: service,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Related service'),
                      items: [
                        for (final s in serviceCategories)
                          DropdownMenuItem(value: s.title, child: Text(s.title, overflow: TextOverflow.ellipsis)),
                      ],
                      onChanged: (v) => setLocal(() => service = v ?? service),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: photos,
                      minLines: 2,
                      maxLines: 5,
                      decoration: const InputDecoration(labelText: 'Photo links (one per line)'),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: status,
                      decoration: const InputDecoration(labelText: 'Status'),
                      items: const [
                        DropdownMenuItem(value: 'draft', child: Text('Draft (hidden)')),
                        DropdownMenuItem(value: 'published', child: Text('Published')),
                      ],
                      onChanged: (v) => setLocal(() => status = v ?? status),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      value: isSample,
                      title: const Text('Mark as SAMPLE (shows a "Sample" tag)'),
                      onChanged: (v) => setLocal(() => isSample = v),
                    ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () {
                if (key.currentState!.validate()) Navigator.pop(ctx, true);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );

    if (ok == true) {
      try {
        await StoryService.instance.save(StoryRecord(
          id: r?.id ?? '',
          title: title.text.trim(),
          clientType: clientType,
          themes: themes.toList(),
          programme: programme.text.trim(),
          participants: participants.text.trim(),
          objective: objective.text.trim(),
          activities: activities.text.trim(),
          outcome: outcome.text.trim(),
          relatedService: service,
          photos: photos.text
              .split('\n')
              .map((e) => e.trim())
              .where((e) => e.isNotEmpty)
              .toList(),
          status: status,
          isSample: isSample,
          createdAt: r?.createdAt ?? DateTime.now(),
        ));
        if (context.mounted) _snack(context, 'Saved.');
      } catch (e) {
        debugPrint('Save story failed: $e');
        if (context.mounted) _snack(context, 'Could not save. Check the Firestore rules.');
      }
    }
    for (final c in [title, programme, participants, objective, activities, outcome, photos]) {
      c.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<StoryRecord>>(
      stream: StoryService.instance.all(),
      builder: (context, snap) {
        final items = snap.data ?? const <StoryRecord>[];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 10,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Text('Impact stories',
                    style: TextStyle(color: AppTheme.deepBlue, fontSize: 20, fontWeight: FontWeight.w800)),
                ElevatedButton.icon(
                  onPressed: () => _form(context),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('New story'),
                ),
                OutlinedButton.icon(
                  onPressed: () async {
                    try {
                      await StoryService.instance.loadSamples();
                      if (context.mounted) _snack(context, 'Sample stories loaded.');
                    } catch (_) {
                      if (context.mounted) _snack(context, 'Could not load samples.');
                    }
                  },
                  icon: const Icon(Icons.download_rounded, size: 18),
                  label: const Text('Load sample stories'),
                ),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              'Add real stories here. Sample ones show a "Sample" tag until you delete or replace them.',
              style: TextStyle(color: AppTheme.greyText, fontSize: 12),
            ),
            const SizedBox(height: 12),
            if (snap.hasError)
              const Text('Could not load. Are the rules published?')
            else if (items.isEmpty)
              const Text('No stories yet.')
            else
              for (final r in items)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.emoji_events_outlined, color: AppTheme.purple),
                  title: Text(r.title),
                  subtitle: Text('${r.clientType} · ${r.status}${r.isSample ? ' · sample' : ''}'),
                  trailing: Wrap(
                    children: [
                      IconButton(
                        tooltip: 'Edit',
                        onPressed: () => _form(context, r),
                        icon: const Icon(Icons.edit_outlined),
                      ),
                      IconButton(
                        tooltip: 'Delete',
                        onPressed: () async {
                          await StoryService.instance.delete(r.id);
                          if (context.mounted) _snack(context, 'Deleted.');
                        },
                        icon: const Icon(Icons.delete_outline),
                      ),
                    ],
                  ),
                ),
          ],
        );
      },
    );
  }
}
