import 'package:cloud_firestore/cloud_firestore.dart';

const articleCategories = <String>[
  'Emotional Intelligence',
  'Leadership',
  'Mindfulness',
  'Communication',
  'Workplace',
  'Personal Development',
  'Organizational Development',
];

const articleTypes = <String>['Article', 'Video', 'Guide', 'Resource'];

class ArticleRecord {
  final String id;
  final String title;
  final String category;
  final String type; // Article | Video | Guide | Resource
  final String summary;
  final String body;
  final String url; // for videos and external resources
  final String status; // draft | published
  final DateTime createdAt;

  const ArticleRecord({
    required this.id,
    required this.title,
    required this.category,
    required this.type,
    required this.summary,
    required this.body,
    this.url = '',
    this.status = 'published',
    required this.createdAt,
  });

  factory ArticleRecord.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? <String, dynamic>{};
    String s(String k) => (d[k] ?? '') as String;
    return ArticleRecord(
      id: doc.id,
      title: s('title'),
      category: s('category'),
      type: s('type').isEmpty ? 'Article' : s('type'),
      summary: s('summary'),
      body: s('body'),
      url: s('url'),
      status: s('status').isEmpty ? 'draft' : s('status'),
      createdAt: (d['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap({bool isNew = false}) => {
        'title': title,
        'category': category,
        'type': type,
        'summary': summary,
        'body': body,
        'url': url,
        'status': status,
        if (isNew) 'createdAt': FieldValue.serverTimestamp(),
      };
}

class ArticleService {
  ArticleService._();
  static final ArticleService instance = ArticleService._();

  final FirebaseFirestore _db = FirebaseFirestore.instance;
  CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection('articles');

  Stream<List<ArticleRecord>> published() {
    return _col.where('status', isEqualTo: 'published').snapshots().map((s) {
      final list = s.docs.map(ArticleRecord.fromDoc).toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  /// Staff only.
  Stream<List<ArticleRecord>> all() {
    return _col.snapshots().map((s) {
      final list = s.docs.map(ArticleRecord.fromDoc).toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  Future<void> save(ArticleRecord a) {
    final isNew = a.id.isEmpty;
    final ref = isNew ? _col.doc() : _col.doc(a.id);
    return ref.set(a.toMap(isNew: isNew), SetOptions(merge: true));
  }

  Future<void> delete(String id) => _col.doc(id).delete();

  /// Admin only. PLACEHOLDER content: replace with MT Alchemy's real articles.
  Future<void> loadSamples() async {
    final batch = _db.batch();
    const samples = <(String, String, String, String, String)>[
      ('Why emotional intelligence matters at work', 'Emotional Intelligence', 'Article',
          'Self-awareness and empathy shape how teams communicate and handle pressure.',
          'Emotionally intelligent people notice their own reactions, understand others and respond with care. In teams, that means fewer misunderstandings, healthier conflict and more trust.\n\nStart small: pause before reacting, name what you feel, and ask one more question before assuming.'),
      ('Five habits of effective leaders', 'Leadership', 'Guide',
          'A short guide to everyday habits that build trust and clarity.',
          'Effective leaders listen first, give clear direction, own their mistakes, recognise effort and keep learning.\n\nPick one habit to practise this week and reflect on what changes.'),
      ('A two-minute mindful reset', 'Mindfulness', 'Article',
          'A simple breathing practice you can use between meetings.',
          'Sit comfortably, breathe in for four counts and out for six. Notice your feet on the floor. Repeat five times.\n\nShort resets help you move between tasks with a clearer mind.'),
      ('Having difficult conversations', 'Communication', 'Guide',
          'How to prepare for and hold conversations that matter.',
          'Be clear about your goal, describe what you observed rather than judging, and invite the other person\'s view.\n\nAgree on the next step before you finish.'),
      ('Spotting early signs of burnout', 'Workplace', 'Resource',
          'A checklist of warning signs for individuals and managers.',
          'Persistent exhaustion, cynicism, reduced focus and withdrawal are common early signs.\n\nIf you notice them, talk to someone you trust and review workload and recovery time.'),
      ('Turning learning into action', 'Personal Development', 'Article',
          'Why reflection only helps when it leads to a small, practical change.',
          'After any course or workshop, choose one behaviour to try, decide when you will do it, and review after two weeks.'),
    ];
    for (final s in samples) {
      batch.set(_col.doc(), {
        'title': s.$1,
        'category': s.$2,
        'type': s.$3,
        'summary': s.$4,
        'body': s.$5,
        'url': '',
        'status': 'published',
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
  }
}
