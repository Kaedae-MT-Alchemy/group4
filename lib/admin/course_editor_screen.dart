import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../auth/app_user.dart';
import '../auth/auth_provider.dart';
import '../learning/course_models.dart';
import '../learning/course_service.dart';
import '../theme/app_theme.dart';
import '../media/file_upload.dart';

const _lessonTypes = ['video', 'text', 'pdf', 'audio', 'image', 'link'];
const _images = [
  'assets/images/leadership_discussion.png',
  'assets/images/team_collaboration.png',
  'assets/images/upskilling_workspace.png',
  'assets/images/hero_office.png',
  'assets/images/employer_business.png',
  'assets/images/impact_buildings.png',
  'assets/images/insights_technology.png',
];
const _accents = ['purple', 'blue', 'yellow', 'green'];
const _levels = ['Beginner', 'Intermediate', 'Advanced'];
const _questionTypes = [
  ('single', 'Single choice'),
  ('truefalse', 'True / False'),
  ('multiple', 'Multiple answer'),
  ('short', 'Short answer'),
];

// ---------------------------------------------------------------- drafts
class _LessonDraft {
  final title = TextEditingController();
  final minutes = TextEditingController(text: '10');
  final body = TextEditingController();
  final url = TextEditingController();
  String type = 'text';

  _LessonDraft();

  factory _LessonDraft.from(Lesson l) {
    final d = _LessonDraft();
    d.title.text = l.title;
    d.minutes.text = '${l.minutes}';
    d.body.text = l.body;
    d.url.text = l.url;
    d.type = _lessonTypes.contains(l.type) ? l.type : 'text';
    return d;
  }

  Lesson toLesson() => Lesson(
        title: title.text.trim(),
        type: type,
        body: body.text.trim(),
        url: url.text.trim(),
        minutes: int.tryParse(minutes.text.trim()) ?? 10,
      );

  void dispose() {
    title.dispose();
    minutes.dispose();
    body.dispose();
    url.dispose();
  }
}

class _ModuleDraft {
  final title = TextEditingController();
  final List<_LessonDraft> lessons = [];

  _ModuleDraft();

  factory _ModuleDraft.from(CourseModule m) {
    final d = _ModuleDraft();
    d.title.text = m.title;
    d.lessons.addAll(m.lessons.map(_LessonDraft.from));
    return d;
  }

  void dispose() {
    title.dispose();
    for (final l in lessons) {
      l.dispose();
    }
  }
}

class _QuestionDraft {
  String type = 'single';
  final text = TextEditingController();
  final options = TextEditingController(); // one option per line
  final correct = TextEditingController(); // 1-based numbers, e.g. "1,3"
  final accepted = TextEditingController(); // comma separated keywords
  final explanation = TextEditingController();
  bool trueFalseAnswer = true;

  _QuestionDraft();

  factory _QuestionDraft.from(Question q) {
    final d = _QuestionDraft();
    d.type = q.type;
    d.text.text = q.text;
    d.explanation.text = q.explanation;
    if (q.type == 'truefalse') {
      d.trueFalseAnswer = q.correct.isNotEmpty && q.correct.first == 0;
    } else if (q.type == 'short') {
      d.accepted.text = q.accepted.join(', ');
    } else {
      d.options.text = q.options.join('\n');
      d.correct.text = q.correct.map((i) => i + 1).join(', ');
    }
    return d;
  }

  /// Returns the question, or an error message.
  (Question?, String?) build(int number) {
    final t = text.text.trim();
    if (t.isEmpty) return (null, 'Question $number needs text.');
    final note = explanation.text.trim();

    switch (type) {
      case 'truefalse':
        return (Question.trueFalse(t, trueFalseAnswer, explanation: note), null);
      case 'short':
        final words = accepted.text
            .split(',')
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toList();
        if (words.isEmpty) {
          return (null, 'Question $number needs at least one accepted answer.');
        }
        return (Question.short(t, words, explanation: note), null);
      default:
        final opts = options.text
            .split('\n')
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toList();
        if (opts.length < 2) {
          return (null, 'Question $number needs at least two options.');
        }
        final right = correct.text
            .split(',')
            .map((e) => int.tryParse(e.trim()))
            .whereType<int>()
            .map((n) => n - 1)
            .toList();
        if (right.isEmpty || right.any((i) => i < 0 || i >= opts.length)) {
          return (null,
              'Question $number: enter the correct option number(s), 1 to ${opts.length}.');
        }
        if (type == 'single' && right.length != 1) {
          return (null, 'Question $number: single choice needs exactly one correct option.');
        }
        return type == 'single'
            ? (Question.single(t, opts, right.first, explanation: note), null)
            : (Question.multiple(t, opts, right, explanation: note), null);
    }
  }

  void dispose() {
    text.dispose();
    options.dispose();
    correct.dispose();
    accepted.dispose();
    explanation.dispose();
  }
}

// ---------------------------------------------------------------- screen
/// Create or edit a course (brief 4.31): details, modules and lessons,
/// quiz questions, passing score, price, instructor.
class CourseEditorScreen extends StatefulWidget {
  final Course? course;
  const CourseEditorScreen({super.key, this.course});

  @override
  State<CourseEditorScreen> createState() => _CourseEditorScreenState();
}

class _CourseEditorScreenState extends State<CourseEditorScreen> {
  final _formKey = GlobalKey<FormState>();

  final _title = TextEditingController();
  final _category = TextEditingController();
  final _description = TextEditingController();
  final _about = TextEditingController();
  final _instructor = TextEditingController(text: 'Mabel Tan KH');
  final _hours = TextEditingController(text: '4');
  final _price = TextEditingController(text: '0');
  final _audience = TextEditingController();
  final _objectives = TextEditingController(); // one per line
  final _requirements = TextEditingController(); // one per line
  final _passing = TextEditingController(text: '60');

  String _level = 'Beginner';
  String _image = _images.first;
  String _accent = 'purple';
  bool _featured = false;
  bool _certificate = true;
  String _status = 'draft';

  final List<_ModuleDraft> _modules = [];
  final List<_QuestionDraft> _questions = [];
  bool _saving = false;

  bool get _isNew => widget.course == null;

  // Who owns the course (an MT Alchemy staff member). Admin can change it.
  String _ownerUid = '';
  String _ownerName = '';
  List<({String uid, String name})> _staff = [];

  Future<void> _loadStaff() async {
    try {
      final snap = await FirebaseFirestore.instance
          .collection('users')
          .where('role', isEqualTo: 'trainer')
          .get();
      if (!mounted) return;
      setState(() {
        _staff = [
          for (final d in snap.docs)
            (uid: d.id, name: '${d.data()['name'] ?? d.data()['email'] ?? 'Staff'}'),
        ];
      });
    } catch (e) {
      debugPrint('Could not load staff list: $e');
    }
  }

  @override
  void initState() {
    super.initState();
    final c = widget.course;
    final me = context.read<AuthProvider>().user;
    if (me?.role == UserRole.admin) _loadStaff();
    if (c == null) {
      _modules.add(_ModuleDraft()..lessons.add(_LessonDraft()));
      // A staff member's new course: they are the owner and the instructor.
      if (me?.role == UserRole.trainer) {
        _ownerUid = me!.uid;
        _ownerName = me.name;
        _instructor.text = me.name;
      }
      return;
    }
    _ownerUid = c.ownerUid;
    _ownerName = c.ownerName;
    _title.text = c.title;
    _category.text = c.category;
    _description.text = c.description;
    _about.text = c.about;
    _instructor.text = c.instructor;
    _hours.text = c.durationHours.toString();
    _price.text = c.price.toString();
    _audience.text = c.audience;
    _objectives.text = c.objectives.join('\n');
    _requirements.text = c.requirements.join('\n');
    _level = _levels.contains(c.level) ? c.level : 'Beginner';
    _image = _images.contains(c.image) ? c.image : _images.first;
    _accent = _accents.contains(c.accent) ? c.accent : 'purple';
    _featured = c.featured;
    _certificate = c.certificate;
    _status = c.status;
    _modules.addAll(c.modules.map(_ModuleDraft.from));
    _passing.text = '${c.assessment?.passingScore ?? 60}';
    _questions.addAll((c.assessment?.questions ?? const <Question>[])
        .map(_QuestionDraft.from));
  }

  @override
  void dispose() {
    for (final c in [
      _title, _category, _description, _about, _instructor, _hours, _price,
      _audience, _objectives, _requirements, _passing,
    ]) {
      c.dispose();
    }
    for (final m in _modules) {
      m.dispose();
    }
    for (final q in _questions) {
      q.dispose();
    }
    super.dispose();
  }

  List<String> _lines(TextEditingController c) => c.text
      .split('\n')
      .map((e) => e.trim())
      .where((e) => e.isNotEmpty)
      .toList();

  String _newId(String title) {
    final slug = title
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    const chars = 'abcdefghjkmnpqrstuvwxyz23456789';
    final r = Random.secure();
    final suffix = List.generate(4, (_) => chars[r.nextInt(chars.length)]).join();
    return '${slug.isEmpty ? 'course' : slug}-$suffix';
  }

  void _snack(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      _snack('Please fix the highlighted fields.');
      return;
    }

    // modules and lessons
    final modules = <CourseModule>[];
    for (var i = 0; i < _modules.length; i++) {
      final m = _modules[i];
      if (m.title.text.trim().isEmpty) {
        _snack('Module ${i + 1} needs a title.');
        return;
      }
      final lessons = <Lesson>[];
      for (var j = 0; j < m.lessons.length; j++) {
        final l = m.lessons[j].toLesson();
        if (l.title.isEmpty) {
          _snack('Module ${i + 1}, lesson ${j + 1} needs a title.');
          return;
        }
        lessons.add(l);
      }
      if (lessons.isEmpty) {
        _snack('Module ${i + 1} needs at least one lesson.');
        return;
      }
      modules.add(CourseModule(title: m.title.text.trim(), lessons: lessons));
    }
    if (modules.isEmpty) {
      _snack('Add at least one module.');
      return;
    }

    // questions
    final questions = <Question>[];
    for (var i = 0; i < _questions.length; i++) {
      final (q, error) = _questions[i].build(i + 1);
      if (error != null) {
        _snack(error);
        return;
      }
      questions.add(q!);
    }

    // Staff cannot publish. A new course is a draft, and editing a course that
    // is already live sends it back to the admin for approval.
    final me = context.read<AuthProvider>().user;
    var status = _status;
    if (me?.role == UserRole.trainer) {
      if (_isNew) {
        status = 'draft';
      } else if (status == 'published' || status == 'archived') {
        status = 'pending';
      }
    }

    final course = Course(
      ownerUid: _ownerUid,
      ownerName: _ownerName,
      rejectionReason: widget.course?.rejectionReason ?? '',
      id: widget.course?.id ?? _newId(_title.text),
      title: _title.text.trim(),
      category: _category.text.trim(),
      description: _description.text.trim(),
      about: _about.text.trim(),
      instructor: _instructor.text.trim(),
      level: _level,
      durationHours: double.tryParse(_hours.text.trim()) ?? 0,
      price: double.tryParse(_price.text.trim()) ?? 0,
      status: status,
      featured: _featured,
      image: _image,
      accent: _accent,
      certificate: _certificate,
      audience: _audience.text.trim(),
      objectives: _lines(_objectives),
      requirements: _lines(_requirements),
      modules: modules,
      assessment: questions.isEmpty
          ? null
          : Assessment(
              passingScore: (int.tryParse(_passing.text.trim()) ?? 60).clamp(1, 100),
              questions: questions,
            ),
    );

    setState(() => _saving = true);
    try {
      await CourseService.instance.saveCourse(course);
      if (!mounted) return;
      _snack(me?.role == UserRole.trainer && status == 'pending' && !_isNew
          ? 'Saved. Because the course was live, it now waits for admin approval.'
          : (_isNew ? 'Course created as a draft.' : 'Course saved.'));
      Navigator.pop(context);
    } catch (e) {
      debugPrint('Save course failed: $e');
      if (mounted) {
        setState(() => _saving = false);
        _snack('Could not save the course. Check the Firestore rules.');
      }
    }
  }

  // ---------------------------------------------------------------- build
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: Text(_isNew ? 'New course' : 'Edit course'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: ElevatedButton.icon(
              onPressed: _saving ? null : _save,
              icon: const Icon(Icons.save_outlined, size: 18),
              label: Text(_saving ? 'Saving…' : 'Save course'),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _section('Course details', [
                    _text(_title, 'Course title', required: true),
                    _row([
                      _text(_category, 'Category', required: true,
                          hint: 'e.g. Leadership, People Skills'),
                      _text(_instructor, 'Instructor'),
                    ]),
                    if (context.read<AuthProvider>().role == UserRole.admin &&
                        _staff.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: DropdownButtonFormField<String>(
                          initialValue: _staff.any((s) => s.uid == _ownerUid)
                              ? _ownerUid
                              : '',
                          decoration: const InputDecoration(
                              labelText: 'Course owner (MT Alchemy employee)'),
                          items: [
                            const DropdownMenuItem(value: '', child: Text('No owner (admin)')),
                            for (final s in _staff)
                              DropdownMenuItem(value: s.uid, child: Text(s.name)),
                          ],
                          onChanged: (v) => setState(() {
                            _ownerUid = v ?? '';
                            _ownerName = _staff
                                .where((s) => s.uid == v)
                                .map((s) => s.name)
                                .firstOrNull ?? '';
                          }),
                        ),
                      ),
                    _text(_description, 'Short description (shown on cards)',
                        lines: 2, required: true),
                    _text(_about, 'About this course (long description)', lines: 4),
                    _text(_audience, 'Target audience'),
                    _row([
                      _dropdown('Level', _level, _levels, (v) => setState(() => _level = v)),
                      _text(_hours, 'Duration (hours)', number: true),
                      _text(_price, 'Price (RM, 0 = free)', number: true),
                    ]),
                    _text(_objectives, 'Learning objectives (one per line)', lines: 4),
                    _text(_requirements, 'Requirements (one per line)', lines: 2),
                  ]),
                  _section('Appearance and settings', [
                    _row([
                      _dropdown('Cover image', _image, _images,
                          (v) => setState(() => _image = v),
                          display: (v) => v.split('/').last),
                      _dropdown('Card colour', _accent, _accents,
                          (v) => setState(() => _accent = v)),
                    ]),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      value: _featured,
                      title: const Text('Featured course (shown first on the Learning Hub)'),
                      onChanged: (v) => setState(() => _featured = v),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      value: _certificate,
                      title: const Text('Certificate on completion'),
                      onChanged: (v) => setState(() => _certificate = v),
                    ),
                  ]),
                  _section('Modules and lessons', [
                    for (var i = 0; i < _modules.length; i++) _moduleCard(i),
                    OutlinedButton.icon(
                      onPressed: () => setState(() =>
                          _modules.add(_ModuleDraft()..lessons.add(_LessonDraft()))),
                      icon: const Icon(Icons.add),
                      label: const Text('Add module'),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'For video, PDF and audio lessons, paste a link to the file. '
                      'Direct uploads need Firebase Storage, which can be added later.',
                      style: TextStyle(color: AppTheme.greyText, fontSize: 12),
                    ),
                  ]),
                  _section('Assessment', [
                    _text(_passing, 'Passing score (%)', number: true),
                    const SizedBox(height: 4),
                    for (var i = 0; i < _questions.length; i++) _questionCard(i),
                    OutlinedButton.icon(
                      onPressed: () =>
                          setState(() => _questions.add(_QuestionDraft())),
                      icon: const Icon(Icons.add),
                      label: const Text('Add question'),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Leave this empty for a course without an assessment.',
                      style: TextStyle(color: AppTheme.greyText, fontSize: 12),
                    ),
                  ]),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _saving ? null : _save,
                      icon: const Icon(Icons.save_outlined),
                      label: Text(_saving ? 'Saving…' : 'Save course'),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                    ),
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ------------------------------------------------------------ helpers
  Widget _section(String title, List<Widget> children) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 18),
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE4E0E9)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: const TextStyle(
                  color: AppTheme.deepBlue,
                  fontSize: 18,
                  fontWeight: FontWeight.w800)),
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    );
  }

  Widget _row(List<Widget> children) {
    return LayoutBuilder(builder: (context, c) {
      if (c.maxWidth < 560) return Column(children: children);
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const SizedBox(width: 14),
            Expanded(child: children[i]),
          ],
        ],
      );
    });
  }

  Widget _text(
    TextEditingController c,
    String label, {
    bool required = false,
    bool number = false,
    int lines = 1,
    String? hint,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: c,
        minLines: lines,
        maxLines: lines == 1 ? 1 : lines + 3,
        keyboardType: number
            ? const TextInputType.numberWithOptions(decimal: true)
            : TextInputType.multiline,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          alignLabelWithHint: lines > 1,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(11)),
        ),
        validator: (v) {
          if (required && (v == null || v.trim().isEmpty)) return '$label is required';
          if (number && v != null && v.trim().isNotEmpty && double.tryParse(v.trim()) == null) {
            return 'Enter a number';
          }
          return null;
        },
      ),
    );
  }

  Widget _dropdown(
    String label,
    String value,
    List<String> items,
    ValueChanged<String> onChanged, {
    String Function(String)? display,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: DropdownButtonFormField<String>(
        key: ValueKey('$label-$value'),
        initialValue: value,
        isExpanded: true,
        decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(11)),
        ),
        items: [
          for (final i in items)
            DropdownMenuItem(
              value: i,
              child: Text(display == null ? i : display(i),
                  overflow: TextOverflow.ellipsis),
            ),
        ],
        onChanged: (v) {
          if (v != null) onChanged(v);
        },
      ),
    );
  }

  Widget _moduleCard(int mi) {
    final m = _modules[mi];
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F6F9),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE4E0E9)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: m.title,
                  decoration: InputDecoration(
                    labelText: 'Module ${mi + 1} title',
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(11)),
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Remove module',
                onPressed: _modules.length <= 1
                    ? null
                    : () => setState(() {
                          _modules.removeAt(mi).dispose();
                        }),
                icon: const Icon(Icons.delete_outline),
              ),
            ],
          ),
          const SizedBox(height: 10),
          for (var li = 0; li < m.lessons.length; li++) _lessonRow(m, mi, li),
          TextButton.icon(
            onPressed: () => setState(() => m.lessons.add(_LessonDraft())),
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Add lesson'),
          ),
        ],
      ),
    );
  }

  Widget _lessonRow(_ModuleDraft m, int mi, int li) {
    final l = m.lessons[li];
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE4E0E9)),
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 4,
                child: TextFormField(
                  controller: l.title,
                  decoration: InputDecoration(
                    labelText: 'Lesson ${li + 1} title',
                    isDense: true,
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: DropdownButtonFormField<String>(
                  key: ValueKey('lt-$mi-$li-${l.type}'),
                  initialValue: l.type,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: 'Type',
                    isDense: true,
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  items: [
                    for (final t in _lessonTypes)
                      DropdownMenuItem(value: t, child: Text(t)),
                  ],
                  onChanged: (v) => setState(() => l.type = v ?? l.type),
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                width: 80,
                child: TextFormField(
                  controller: l.minutes,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'Min',
                    isDense: true,
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Remove lesson',
                onPressed: m.lessons.length <= 1
                    ? null
                    : () => setState(() => m.lessons.removeAt(li).dispose()),
                icon: const Icon(Icons.close, size: 20),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (l.type != 'text')
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: TextFormField(
                controller: l.url,
                decoration: InputDecoration(
                  labelText: l.type == 'video'
                      ? 'YouTube link (https://www.youtube.com/watch?v=...)'
                      : 'File or video link (URL)',
                  isDense: true,
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ),
          if (l.type != 'text' && l.type != 'video')
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Align(
                alignment: Alignment.centerLeft,
                child: UploadButton(
                  folder: 'lessons',
                  label: 'Upload a file instead',
                  onUploaded: (url) => setState(() => l.url.text = url),
                ),
              ),
            ),
          TextFormField(
            controller: l.body,
            minLines: 2,
            maxLines: 6,
            decoration: InputDecoration(
              labelText: 'Lesson text / description',
              alignLabelWithHint: true,
              isDense: true,
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _questionCard(int qi) {
    final q = _questions[qi];
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F6F9),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE4E0E9)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('Question ${qi + 1}',
                  style: const TextStyle(fontWeight: FontWeight.w800)),
              const Spacer(),
              SizedBox(
                width: 190,
                child: DropdownButtonFormField<String>(
                  key: ValueKey('qt-$qi-${q.type}'),
                  initialValue: q.type,
                  isExpanded: true,
                  decoration: InputDecoration(
                    isDense: true,
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  items: [
                    for (final t in _questionTypes)
                      DropdownMenuItem(value: t.$1, child: Text(t.$2)),
                  ],
                  onChanged: (v) => setState(() => q.type = v ?? q.type),
                ),
              ),
              IconButton(
                tooltip: 'Remove question',
                onPressed: () => setState(() => _questions.removeAt(qi).dispose()),
                icon: const Icon(Icons.delete_outline),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: q.text,
            minLines: 1,
            maxLines: 3,
            decoration: InputDecoration(
              labelText: 'Question text',
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
            ),
          ),
          const SizedBox(height: 10),
          if (q.type == 'truefalse')
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: true, label: Text('Correct answer: True')),
                ButtonSegment(value: false, label: Text('Correct answer: False')),
              ],
              selected: {q.trueFalseAnswer},
              onSelectionChanged: (s) =>
                  setState(() => q.trueFalseAnswer = s.first),
            )
          else if (q.type == 'short')
            TextFormField(
              controller: q.accepted,
              decoration: InputDecoration(
                labelText: 'Accepted answers / keywords (comma separated)',
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              ),
            )
          else ...[
            TextFormField(
              controller: q.options,
              minLines: 3,
              maxLines: 8,
              decoration: InputDecoration(
                labelText: 'Options (one per line)',
                alignLabelWithHint: true,
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: q.correct,
              decoration: InputDecoration(
                labelText: q.type == 'multiple'
                    ? 'Correct option numbers (e.g. 1, 3)'
                    : 'Correct option number (e.g. 2)',
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ],
          const SizedBox(height: 10),
          TextFormField(
            controller: q.explanation,
            decoration: InputDecoration(
              labelText: 'Explanation shown after submitting (optional)',
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
            ),
          ),
        ],
      ),
    );
  }
}
