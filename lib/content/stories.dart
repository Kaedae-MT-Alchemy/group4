import 'package:cloud_firestore/cloud_firestore.dart';

/// Filters from the brief (Page 25): client types and themes.
const storyClientTypes = <String>['Corporate', 'Education', 'Youth', 'NGO', 'Community'];
const storyThemes = <String>[
  'Leadership',
  'Mindfulness',
  'Emotional Intelligence',
  'Team Building',
];
const storyFilters = <String>[...storyClientTypes, ...storyThemes];

class StoryRecord {
  final String id;
  final String title;
  final String clientType;
  final List<String> themes;
  final String programme;
  final String participants;
  final String objective;
  final String activities;
  final String outcome;
  final String relatedService;
  final List<String> photos; // image links
  final String status; // draft | published
  final bool isSample; // true = placeholder shown with a "Sample" tag
  final DateTime createdAt;

  const StoryRecord({
    required this.id,
    required this.title,
    required this.clientType,
    required this.themes,
    required this.programme,
    required this.participants,
    required this.objective,
    required this.activities,
    required this.outcome,
    required this.relatedService,
    required this.photos,
    required this.status,
    required this.isSample,
    required this.createdAt,
  });

  bool matches(String filter) =>
      filter == 'All' || clientType == filter || themes.contains(filter);

  factory StoryRecord.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? <String, dynamic>{};
    String s(String k) => (d[k] ?? '') as String;
    return StoryRecord(
      id: doc.id,
      title: s('title'),
      clientType: s('clientType'),
      themes: List<String>.from(d['themes'] ?? const []),
      programme: s('programme'),
      participants: s('participants'),
      objective: s('objective'),
      activities: s('activities'),
      outcome: s('outcome'),
      relatedService: s('relatedService'),
      photos: List<String>.from(d['photos'] ?? const []),
      status: s('status').isEmpty ? 'draft' : s('status'),
      isSample: (d['isSample'] ?? false) as bool,
      createdAt: (d['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap({bool isNew = false}) => {
        'title': title,
        'clientType': clientType,
        'themes': themes,
        'programme': programme,
        'participants': participants,
        'objective': objective,
        'activities': activities,
        'outcome': outcome,
        'relatedService': relatedService,
        'photos': photos,
        'status': status,
        'isSample': isSample,
        if (isNew) 'createdAt': FieldValue.serverTimestamp(),
      };
}

class StoryService {
  StoryService._();
  static final StoryService instance = StoryService._();

  final FirebaseFirestore _db = FirebaseFirestore.instance;
  CollectionReference<Map<String, dynamic>> get _col => _db.collection('stories');

  Stream<List<StoryRecord>> published() {
    return _col.where('status', isEqualTo: 'published').snapshots().map((s) {
      final list = s.docs.map(StoryRecord.fromDoc).toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  /// Staff only.
  Stream<List<StoryRecord>> all() {
    return _col.snapshots().map((s) {
      final list = s.docs.map(StoryRecord.fromDoc).toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  Future<void> save(StoryRecord r) {
    final isNew = r.id.isEmpty;
    final ref = isNew ? _col.doc() : _col.doc(r.id);
    return ref.set(r.toMap(isNew: isNew), SetOptions(merge: true));
  }

  Future<void> delete(String id) => _col.doc(id).delete();

  /// Admin only. SAMPLE stories so the page is not empty before MT Alchemy
  /// adds real ones. They are invented, flagged isSample and shown with a
  /// visible "Sample" tag. Replace them with real stories.
  Future<void> loadSamples() async {
    final batch = _db.batch();
    const samples = <Map<String, Object>>[
      {
        'title': 'Sample: building trust in a manufacturing team',
        'clientType': 'Corporate',
        'themes': ['Leadership', 'Team Building'],
        'programme': 'Leadership & Team Effectiveness Workshop',
        'participants': '30 participants (sample)',
        'objective': 'Help supervisors communicate clearly and build trust with their teams.',
        'activities': 'Facilitated discussions, role-play of difficult conversations and a team challenge.',
        'outcome': 'Supervisors reported feeling more confident giving feedback and the team agreed on shared working habits.',
        'relatedService': 'Leadership & Communication',
      },
      {
        'title': 'Sample: mindfulness session for university students',
        'clientType': 'Education',
        'themes': ['Mindfulness', 'Emotional Intelligence'],
        'programme': 'Mindfulness for Teams',
        'participants': '60 participants (sample)',
        'objective': 'Give students simple tools to manage exam stress.',
        'activities': 'Guided breathing, short reflection exercises and a take-home practice plan.',
        'outcome': 'Students described feeling calmer and more focused, and many chose to continue the practice.',
        'relatedService': 'Emotional Intelligence & Mindfulness',
      },
      {
        'title': 'Sample: emotional intelligence for young leaders',
        'clientType': 'Youth',
        'themes': ['Emotional Intelligence', 'Leadership'],
        'programme': 'Emotional Intelligence at Work',
        'participants': '40 participants (sample)',
        'objective': 'Develop self-awareness and empathy in a youth leadership programme.',
        'activities': 'Emotion-mapping activities, peer coaching and group reflection.',
        'outcome': 'Participants said they understood their reactions better and listened more to others.',
        'relatedService': 'Emotional Intelligence & Mindfulness',
      },
      {
        'title': 'Sample: community well-being day with an NGO',
        'clientType': 'NGO',
        'themes': ['Mindfulness', 'Team Building'],
        'programme': 'Customized Programme',
        'participants': '25 participants (sample)',
        'objective': 'Support volunteers and staff who work under high emotional demand.',
        'activities': 'A half-day of mindfulness, storytelling and team activities.',
        'outcome': 'The group left with shared self-care habits and a plan to check in regularly.',
        'relatedService': 'Customized Programmes',
      },
    ];
    for (final s in samples) {
      batch.set(_col.doc(), {
        ...s,
        'photos': <String>[],
        'status': 'published',
        'isSample': true,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
  }
}
