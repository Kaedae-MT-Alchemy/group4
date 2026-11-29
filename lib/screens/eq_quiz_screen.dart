import 'package:flutter/material.dart';

import '../learning/course_models.dart';
import '../learning/course_service.dart';
import '../theme/app_theme.dart';
import '../widgets/page_sections.dart';
import 'course_detail_screen.dart';

class _Domain {
  final String key;
  final String label;
  final String advice;
  final String courseKeyword; // used to pick a matching course
  const _Domain(this.key, this.label, this.advice, this.courseKeyword);
}

const _domains = <_Domain>[
  _Domain('awareness', 'Self-awareness',
      'Noticing and naming your emotions, and how they shape your choices.', 'Emotional'),
  _Domain('regulation', 'Self-regulation',
      'Staying steady under pressure and recovering well after setbacks.', 'Well-being'),
  _Domain('empathy', 'Empathy',
      'Sensing how others feel and seeing situations from their side.', 'Team'),
  _Domain('relationships', 'Relationships',
      'Giving feedback, handling disagreement and building trust.', 'Leadership'),
];

class _Item {
  final String text;
  final String domain;
  const _Item(this.text, this.domain);
}

const _items = <_Item>[
  _Item('I can usually name what I am feeling as I am feeling it.', 'awareness'),
  _Item('I know which situations tend to trigger strong reactions in me.', 'awareness'),
  _Item('I reflect on how my emotions affected my decisions.', 'awareness'),
  _Item('When I am under pressure, I can pause before reacting.', 'regulation'),
  _Item('I recover fairly quickly after a setback or disappointment.', 'regulation'),
  _Item('I take short breaks to reset during busy days.', 'regulation'),
  _Item('I notice when someone is struggling, even if they do not say so.', 'empathy'),
  _Item('I try to understand other people\'s point of view before I respond.', 'empathy'),
  _Item('I can give honest feedback in a respectful way.', 'relationships'),
  _Item('I handle disagreements in a way that keeps relationships strong.', 'relationships'),
];

const _scale = <String>[
  'Strongly disagree',
  'Disagree',
  'Neutral',
  'Agree',
  'Strongly agree',
];

/// A short reflective EQ self-check. Scores four domains and recommends
/// courses for the lowest ones. It is a self-reflection tool, not a test.
class EqQuizScreen extends StatefulWidget {
  const EqQuizScreen({super.key});

  @override
  State<EqQuizScreen> createState() => _EqQuizScreenState();
}

class _EqQuizScreenState extends State<EqQuizScreen> {
  final List<int?> _answers = List<int?>.filled(_items.length, null);
  int _index = -1; // -1 = intro
  bool _done = false;

  Map<String, double> get _scores {
    final totals = <String, List<int>>{};
    for (var i = 0; i < _items.length; i++) {
      totals.putIfAbsent(_items[i].domain, () => []).add(_answers[i] ?? 3);
    }
    return {
      for (final e in totals.entries)
        e.key: (e.value.reduce((a, b) => a + b) / e.value.length - 1) / 4 * 100,
    };
  }

  void _restart() => setState(() {
        for (var i = 0; i < _answers.length; i++) {
          _answers[i] = null;
        }
        _index = -1;
        _done = false;
      });

  @override
  Widget build(BuildContext context) {
    return PageShell(
      title: 'EQ Check-in',
      children: [
        if (_index < 0)
          _intro()
        else if (!_done)
          _question()
        else
          _result(),
      ],
    );
  }

  Widget _card(Widget child) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(26),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0xFFE5E7EB)),
        ),
        child: child,
      );

  Widget _intro() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PageHero(
          eyebrow: 'FREE EQ CHECK-IN',
          title: 'How emotionally intelligent are you today?',
          subtitle:
              'Answer ${_items.length} short statements and see your strengths and growth areas across four areas of emotional intelligence. It takes about two minutes.',
          actions: [
            heroButton('Start the check-in', () => setState(() => _index = 0),
                icon: Icons.play_arrow_rounded),
          ],
        ),
        const SizedBox(height: 18),
        const Text(
          'This is a reflective self-check, not a psychological test or diagnosis. Your answers are not saved.',
          style: TextStyle(color: AppTheme.greyText, height: 1.6),
        ),
      ],
    );
  }

  Widget _question() {
    final item = _items[_index];
    final selected = _answers[_index];
    final progress = (_index + 1) / _items.length;

    return _card(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Statement ${_index + 1} of ${_items.length}',
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              Text('${(progress * 100).round()}%',
                  style: const TextStyle(
                      color: AppTheme.purple, fontWeight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: const Color(0xFFE4E7EC),
              color: AppTheme.purple,
            ),
          ),
          const SizedBox(height: 26),
          Text(item.text,
              style: const TextStyle(
                  color: AppTheme.deepBlue,
                  fontSize: 22,
                  height: 1.35,
                  fontWeight: FontWeight.w800)),
          const SizedBox(height: 20),
          for (var v = 0; v < _scale.length; v++)
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: selected == v + 1
                    ? AppTheme.softYellow.withValues(alpha: 0.25)
                    : Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: selected == v + 1
                      ? AppTheme.deepBlue
                      : const Color(0xFFE4E7EC),
                  width: selected == v + 1 ? 1.5 : 1,
                ),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => setState(() => _answers[_index] = v + 1),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Icon(
                        selected == v + 1
                            ? Icons.radio_button_checked_rounded
                            : Icons.radio_button_unchecked_rounded,
                        color: selected == v + 1
                            ? AppTheme.deepBlue
                            : AppTheme.greyText,
                      ),
                      const SizedBox(width: 12),
                      Text(_scale[v]),
                    ],
                  ),
                ),
              ),
            ),
          const SizedBox(height: 10),
          Row(
            children: [
              if (_index > 0)
                OutlinedButton(
                  onPressed: () => setState(() => _index--),
                  child: const Text('Back'),
                ),
              const Spacer(),
              ElevatedButton(
                onPressed: selected == null
                    ? null
                    : () => setState(() {
                          if (_index < _items.length - 1) {
                            _index++;
                          } else {
                            _done = true;
                          }
                        }),
                child: Text(_index == _items.length - 1 ? 'See my results' : 'Next'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _band(double pct) {
    if (pct >= 75) return 'Strength';
    if (pct >= 50) return 'Developing';
    return 'Growth area';
  }

  Color _bandColor(double pct) {
    if (pct >= 75) return const Color(0xFF4C7A6B);
    if (pct >= 50) return AppTheme.purple;
    return const Color(0xFFB7791F);
  }

  Widget _result() {
    final scores = _scores;
    final ranked = [..._domains]
      ..sort((a, b) => scores[a.key]!.compareTo(scores[b.key]!));
    final focus = ranked.take(2).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const PageHero(
          eyebrow: 'YOUR RESULTS',
          title: 'Your EQ snapshot',
          subtitle:
              'Here is how you rated yourself. Use it as a starting point for reflection.',
        ),
        const SizedBox(height: 18),
        _card(
          Column(
            children: [
              for (final d in _domains)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(d.label,
                                style: const TextStyle(
                                    color: AppTheme.deepBlue,
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800)),
                          ),
                          Text(_band(scores[d.key]!),
                              style: TextStyle(
                                  color: _bandColor(scores[d.key]!),
                                  fontWeight: FontWeight.w800)),
                        ],
                      ),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: scores[d.key]! / 100,
                          minHeight: 12,
                          backgroundColor: const Color(0xFFEDEAF4),
                          color: _bandColor(scores[d.key]!),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(d.advice,
                          style: const TextStyle(
                              color: AppTheme.greyText, height: 1.5)),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SectionHeading(
          eyebrow: 'Next steps',
          title: 'Courses to help you grow',
          subtitle: 'Based on your two lowest areas.',
        ),
        StreamBuilder<List<Course>>(
          stream: CourseService.instance.publishedCourses(),
          builder: (context, snap) {
            final courses = snap.data ?? const <Course>[];
            final picks = <Course>[];
            for (final d in focus) {
              final key = d.courseKeyword.toLowerCase();
              for (final c in courses) {
                if ((c.title.toLowerCase().contains(key) ||
                        c.category.toLowerCase().contains(key)) &&
                    !picks.contains(c)) {
                  picks.add(c);
                  break;
                }
              }
            }
            if (picks.isEmpty) {
              return const Text(
                  'Browse our courses on the Upskilling page to continue your journey.',
                  style: TextStyle(color: AppTheme.greyText));
            }
            return ResponsiveGrid(
              maxColumns: 2,
              children: [
                for (final c in picks)
                  FeatureCard(
                    icon: Icons.school_outlined,
                    title: c.title,
                    text: '${c.description}\n${c.priceLabel}',
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => CourseDetailScreen(courseId: c.id)),
                    ),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: 20),
        Wrap(
          spacing: 12,
          runSpacing: 10,
          children: [
            ElevatedButton.icon(
              onPressed: () => openEnquiry(
                context,
                type: 'Individual Coaching',
                service: 'EQ check-in follow-up',
                message:
                    'I completed the EQ check-in. My growth areas were: ${focus.map((d) => d.label).join(' and ')}. I would like to talk about coaching.',
                source: 'eq-quiz',
              ),
              icon: const Icon(Icons.record_voice_over_outlined, size: 18),
              label: const Text('Talk to a coach'),
            ),
            OutlinedButton.icon(
              onPressed: () => openEnquiry(
                context,
                type: 'Team Development',
                service: 'EQ for teams',
                message: 'I would like to run an EQ programme for my team.',
                source: 'eq-quiz',
              ),
              icon: const Icon(Icons.groups_outlined, size: 18),
              label: const Text('Bring this to my team'),
            ),
            TextButton.icon(
              onPressed: _restart,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Retake'),
            ),
          ],
        ),
      ],
    );
  }
}
