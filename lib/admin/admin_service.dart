import 'package:cloud_firestore/cloud_firestore.dart';

class UserRow {
  final String uid;
  final String name;
  final String email;
  final String role;
  final String organisation;
  final String industry;
  final String employeeCount;
  final String registrationNumber;

  const UserRow({
    required this.uid,
    required this.name,
    required this.email,
    required this.role,
    required this.organisation,
    required this.industry,
    required this.employeeCount,
    required this.registrationNumber,
  });

  factory UserRow.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? <String, dynamic>{};
    String s(String k) => (d[k] ?? '') as String;
    return UserRow(
      uid: doc.id,
      name: s('name'),
      email: s('email'),
      role: s('role'),
      organisation: s('organizationName'),
      industry: s('industry'),
      employeeCount: s('employeeCount'),
      registrationNumber: s('registrationNumber'),
    );
  }
}

class AdminService {
  AdminService._();
  static final AdminService instance = AdminService._();

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ------------------------------------------------------------------ users
  Stream<List<UserRow>> users() {
    return _db.collection('users').snapshots().map((s) {
      final list = s.docs.map(UserRow.fromDoc).toList();
      list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      return list;
    });
  }

  /// Admin only (enforced by the Firestore rules).
  Future<void> setRole(String uid, String role) =>
      _db.collection('users').doc(uid).update({'role': role});

  // -------------------------------------------------------------- dashboard
  Future<int> _count(Query<Map<String, dynamic>> q) async {
    final snap = await q.count().get();
    return snap.count ?? 0;
  }

  /// Headline numbers for the admin dashboard.
  Future<Map<String, int>> counts() async {
    final c = _db.collection;
    final results = await Future.wait<int>([
      _count(c('users')),
      _count(c('users').where('role', isEqualTo: 'individual')),
      _count(c('users').where('role', isEqualTo: 'employer')),
      _count(c('courses').where('status', isEqualTo: 'published')),
      _count(c('courses').where('status', isEqualTo: 'draft')),
      _count(c('products').where('status', isEqualTo: 'published')),
      _count(c('enrolments')),
      _count(c('orders')),
      _count(c('payments').where('status', isEqualTo: 'pending')),
      _count(c('enquiries').where('status', isEqualTo: 'new')),
      _count(c('certificates')),
    ]);
    return {
      'users': results[0],
      'individuals': results[1],
      'employers': results[2],
      'coursesPublished': results[3],
      'coursesDraft': results[4],
      'productsPublished': results[5],
      'enrolments': results[6],
      'orders': results[7],
      'ordersPendingPayment': results[8],
      'enquiriesNew': results[9],
      'certificates': results[10],
    };
  }

  // ----------------------------------------------------------- testimonials
  Stream<QuerySnapshot<Map<String, dynamic>>> testimonials() =>
      _db.collection('testimonials').snapshots();

  Future<void> saveTestimonial({
    String? id,
    required String quote,
    required String author,
    required String role,
    required bool published,
  }) {
    final ref = id == null
        ? _db.collection('testimonials').doc()
        : _db.collection('testimonials').doc(id);
    return ref.set({
      'quote': quote,
      'author': author,
      'role': role,
      'published': published,
    });
  }

  Future<void> deleteTestimonial(String id) =>
      _db.collection('testimonials').doc(id).delete();
}
