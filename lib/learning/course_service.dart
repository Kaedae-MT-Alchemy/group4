import 'dart:math';

import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../notifications/notify_service.dart';
import 'course_models.dart';
import 'seed_courses.dart';

/// All Firestore access for courses and enrolments lives here.
class CourseService {
  CourseService._();
  static final CourseService instance = CourseService._();

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _courses =>
      _db.collection('courses');
  CollectionReference<Map<String, dynamic>> get _enrolments =>
      _db.collection('enrolments');

  // ------------------------------------------------------------------ courses
  Stream<List<Course>> publishedCourses() {
    return _courses
        .where('status', isEqualTo: 'published')
        .snapshots()
        .map((s) {
      final list = s.docs.map(Course.fromDoc).toList();
      list.sort((a, b) => a.title.compareTo(b.title));
      return list;
    });
  }

  // ---- admin / trainer -------------------------------------------------
  /// Every course, including drafts and archived (staff only).
  Stream<List<Course>> allCourses() {
    return _courses.snapshots().map((s) {
      final list = s.docs.map(Course.fromDoc).toList();
      list.sort((a, b) => a.title.compareTo(b.title));
      return list;
    });
  }

  // ---- staff ownership and approval -----------------------------------
  /// Courses owned by one staff member (their "My Courses").
  Stream<List<Course>> ownedCourses(String uid) {
    return _courses.where('ownerUid', isEqualTo: uid).snapshots().map((s) {
      final list = s.docs.map(Course.fromDoc).toList();
      list.sort((a, b) => a.title.compareTo(b.title));
      return list;
    });
  }

  /// Courses waiting for an admin decision.
  Stream<List<Course>> pendingCourses() {
    return _courses.where('status', isEqualTo: 'pending').snapshots().map((s) {
      final list = s.docs.map(Course.fromDoc).toList();
      list.sort((a, b) => a.title.compareTo(b.title));
      return list;
    });
  }

  /// Learners enrolled in the courses of one staff member.
  Stream<List<Enrolment>> enrolmentsForOwner(String uid) {
    return _enrolments.where('ownerUid', isEqualTo: uid).snapshots().map((s) {
      final list = s.docs.map(Enrolment.fromDoc).toList();
      list.sort((a, b) => (b.enrolledAt ?? DateTime(2000))
          .compareTo(a.enrolledAt ?? DateTime(2000)));
      return list;
    });
  }

  /// Owner sends a draft (or rejected / edited course) to the admin.
  Future<void> submitForApproval(Course c) async {
    await _courses.doc(c.id).update({'status': 'pending', 'rejectionReason': ''});
    await Notify.toAdmins(
      'Course submitted for approval',
      '"${c.title}" by ${c.ownerName.isEmpty ? 'a staff member' : c.ownerName} is waiting for review.',
      link: 'approvals',
    );
  }

  Future<void> approveCourse(Course c) async {
    await _courses.doc(c.id).update({'status': 'published', 'rejectionReason': ''});
    await Notify.toUid(c.ownerUid, 'Course approved',
        'Your course "${c.title}" is now published.', link: 'courses');
  }

  Future<void> rejectCourse(Course c, String reason) async {
    await _courses
        .doc(c.id)
        .update({'status': 'rejected', 'rejectionReason': reason});
    await Notify.toUid(c.ownerUid, 'Course needs changes',
        'Your course "${c.title}" was not approved: $reason', link: 'courses');
  }

  DocumentReference<Map<String, dynamic>> _privateDoc(String id) =>
      _courses.doc(id).collection('private').doc('content');

  /// Saves the public record and the protected content separately.
  Future<void> saveCourse(Course c) async {
    final batch = _db.batch();
    batch.set(_courses.doc(c.id), c.toPublicMap());
    batch.set(_privateDoc(c.id), c.toPrivateMap());
    await batch.commit();
  }

  /// The course WITH its lessons and quiz (staff only, or enrolled learners).
  Future<Course?> getFullCourse(String id) async {
    final pub = await _courses.doc(id).get();
    if (!pub.exists) return null;
    Map<String, dynamic>? priv;
    try {
      priv = (await _privateDoc(id).get()).data();
    } catch (_) {
      priv = null;
    }
    return Course.fromDoc(pub, privateData: priv);
  }

  /// Live course + protected content. If the viewer is not allowed to read
  /// the protected part (not enrolled), they simply get the public part.
  Stream<Course?> fullCourse(String id) {
    late final StreamController<Course?> controller;
    StreamSubscription<dynamic>? subPublic;
    StreamSubscription<dynamic>? subPrivate;
    DocumentSnapshot<Map<String, dynamic>>? pub;
    Map<String, dynamic>? priv;

    void emit() {
      final p = pub;
      if (p == null) return;
      controller.add(p.exists ? Course.fromDoc(p, privateData: priv) : null);
    }

    controller = StreamController<Course?>(
      onListen: () {
        subPublic = _courses.doc(id).snapshots().listen((d) {
          pub = d;
          emit();
        }, onError: controller.addError);
        subPrivate = _privateDoc(id).snapshots().listen((d) {
          priv = d.data();
          emit();
        }, onError: (Object _) {
          priv = null;
          emit();
        });
      },
      onCancel: () {
        subPublic?.cancel();
        subPrivate?.cancel();
      },
    );
    return controller.stream;
  }

  Future<void> setCourseStatus(String id, String status) =>
      _courses.doc(id).update({'status': status});

  Future<void> deleteCourse(String id) async {
    final batch = _db.batch();
    batch.delete(_privateDoc(id));
    batch.delete(_courses.doc(id));
    await batch.commit();
  }

  /// courseId -> number of enrolments (staff only).
  Stream<Map<String, int>> enrolmentCounts() {
    return _db.collection('enrolments').snapshots().map((s) {
      final counts = <String, int>{};
      for (final d in s.docs) {
        final id = (d.data()['courseId'] ?? '') as String;
        counts[id] = (counts[id] ?? 0) + 1;
      }
      return counts;
    });
  }

  Stream<Course?> course(String id) {
    return _courses
        .doc(id)
        .snapshots()
        .map((d) => d.exists ? Course.fromDoc(d) : null);
  }

  Future<Course?> getCourse(String id) async {
    final d = await _courses.doc(id).get();
    return d.exists ? Course.fromDoc(d) : null;
  }

  /// Admin/trainer only (enforced by Firestore rules). Safe to run twice.
  Future<void> loadSampleCourses() async {
    final batch = _db.batch();
    for (final c in sampleCourses()) {
      batch.set(_courses.doc(c.id), c.toPublicMap());
      batch.set(_privateDoc(c.id), c.toPrivateMap());
    }
    await batch.commit();
  }

  // --------------------------------------------------------------- enrolments
  String enrolmentId(String uid, String courseId) => '${uid}_$courseId';

  Stream<Enrolment?> enrolment(String uid, String courseId) {
    return _enrolments
        .doc(enrolmentId(uid, courseId))
        .snapshots()
        .map((d) => d.exists ? Enrolment.fromDoc(d) : null);
  }

  Future<void> enrol(
    Course course,
    String uid, {
    double amountPaid = 0,
    String learnerName = '',
    String learnerEmail = '',
  }) async {
    await _enrolments.doc(enrolmentId(uid, course.id)).set({
      'uid': uid,
      'courseId': course.id,
      'courseTitle': course.title,
      'status': 'in_progress',
      'progress': 0,
      'completedLessons': <String>[],
      'lastModule': 0,
      'lastLesson': 0,
      'learningHours': 0,
      'amountPaid': amountPaid,
      'paymentStatus': amountPaid > 0 ? 'paid' : 'free',
      // Lets the course owner see who enrolled (staff cannot read users).
      'learnerName': learnerName,
      'learnerEmail': learnerEmail.toLowerCase(),
      'ownerUid': course.ownerUid,
      'enrolledAt': FieldValue.serverTimestamp(),
    });
    await _tellOwner(course.ownerUid, course.title, learnerName);
  }

  /// In-app notification for the staff member who owns the course.
  Future<void> _tellOwner(String ownerUid, String courseTitle, String learner) {
    return Notify.toUid(
      ownerUid,
      'New learner enrolled',
      '${learner.isEmpty ? 'A learner' : learner} enrolled in "$courseTitle".',
      link: 'learners',
    );
  }

  Future<String> _ownerOf(String courseId) async {
    try {
      final d = await _courses.doc(courseId).get();
      return (d.data()?['ownerUid'] ?? '') as String;
    } catch (_) {
      return '';
    }
  }

  /// Admin confirmed a course payment: enrol the buyer (does nothing if
  /// they are already enrolled, so progress is never reset).
  Future<void> enrolPaid({
    required String courseId,
    required String courseTitle,
    required String uid,
    required double amountPaid,
    String learnerName = '',
    String learnerEmail = '',
  }) async {
    final ref = _enrolments.doc(enrolmentId(uid, courseId));
    if ((await ref.get()).exists) return;
    final ownerUid = await _ownerOf(courseId);
    await ref.set({
      'uid': uid,
      'courseId': courseId,
      'courseTitle': courseTitle,
      'status': 'in_progress',
      'progress': 0,
      'completedLessons': <String>[],
      'lastModule': 0,
      'lastLesson': 0,
      'learningHours': 0,
      'amountPaid': amountPaid,
      'paymentStatus': 'paid',
      'learnerName': learnerName,
      'learnerEmail': learnerEmail.toLowerCase(),
      'ownerUid': ownerUid,
      'enrolledAt': FieldValue.serverTimestamp(),
    });
    await _tellOwner(ownerUid, courseTitle, learnerName);
  }

  /// Opens an employer-assigned course: creates the learner's enrolment on
  /// first use (the employer already paid, so there is no checkout).
  Future<void> enrolFromAssignment(
      Course course, String uid, String assignmentId,
      {String learnerName = '', String learnerEmail = ''}) async {
    final ref = _enrolments.doc(enrolmentId(uid, course.id));
    final existing = await ref.get();
    if (existing.exists) return;
    await ref.set({
      'uid': uid,
      'courseId': course.id,
      'courseTitle': course.title,
      'status': 'in_progress',
      'progress': 0,
      'completedLessons': <String>[],
      'lastModule': 0,
      'lastLesson': 0,
      'learningHours': 0,
      'amountPaid': 0,
      'paymentStatus': 'employer_paid',
      'assignmentId': assignmentId,
      'learnerName': learnerName,
      'learnerEmail': learnerEmail.toLowerCase(),
      'ownerUid': course.ownerUid,
      'enrolledAt': FieldValue.serverTimestamp(),
    });
    await _tellOwner(course.ownerUid, course.title, learnerName);
  }

  /// Keeps the employer's assignment record in step with the learner's
  /// own progress (only does anything for employer-assigned courses).
  Future<void> _syncAssignments({
    required String courseId,
    int? progress,
    double? hours,
    int? score,
    bool passed = false,
  }) async {
    final email = FirebaseAuth.instance.currentUser?.email?.toLowerCase();
    if (email == null) return;
    try {
      final snap = await _db
          .collection('assignments')
          .where('employeeEmail', isEqualTo: email)
          .where('courseId', isEqualTo: courseId)
          .get();
      for (final d in snap.docs) {
        final data = d.data();
        if (data['status'] == 'completed') continue;
        final update = <String, dynamic>{
          'updatedAt': FieldValue.serverTimestamp(),
        };
        if (progress != null) update['progress'] = progress;
        if (hours != null) update['learningHours'] = hours;
        if (score != null) update['score'] = score;
        if (passed) {
          update['status'] = 'completed';
          update['progress'] = 100;
        } else if ((progress ?? 0) > 0 && data['status'] == 'pending') {
          update['status'] = 'in_progress';
        }
        await d.reference.update(update);
      }
    } catch (e) {
      debugPrint('Assignment sync skipped: $e');
    }
  }

  String? _courseIdOf(String enrolmentDocId) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || !enrolmentDocId.startsWith('${uid}_')) return null;
    return enrolmentDocId.substring(uid.length + 1);
  }

  Future<void> saveProgress({
    required String id,
    required List<String> completed,
    required int totalLessons,
    required int lastModule,
    required int lastLesson,
    required double learningHours,
  }) {
    final pct =
        totalLessons == 0 ? 0 : ((completed.length / totalLessons) * 100).round();
    return _enrolments.doc(id).update({
      'completedLessons': completed,
      'progress': pct,
      'lastModule': lastModule,
      'lastLesson': lastLesson,
      'learningHours': learningHours,
      'updatedAt': FieldValue.serverTimestamp(),
    }).then((_) {
      final courseId = _courseIdOf(id);
      if (courseId != null) {
        _syncAssignments(
            courseId: courseId, progress: pct, hours: learningHours);
      }
    });
  }

  // -------------------------------------------------------------- assessment
  /// Saves one assessment attempt on the learner's enrolment.
  Future<void> recordAttempt({
    required String enrolmentId,
    required int percent,
    required int bestPercent,
    required bool passed,
  }) {
    return _enrolments.doc(enrolmentId).update({
      'attempts': FieldValue.increment(1),
      'lastScore': percent,
      'bestScore': bestPercent,
      if (passed) ...{
        'passed': true,
        'status': 'completed',
        'completedAt': FieldValue.serverTimestamp(),
      },
    }).then((_) {
      final courseId = _courseIdOf(enrolmentId);
      if (courseId != null) {
        _syncAssignments(
            courseId: courseId, score: bestPercent, passed: passed);
      }
    });
  }

  // ------------------------------------------------------------ certificates
  String _newCertificateId() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final r = Random.secure();
    final code = List.generate(6, (_) => chars[r.nextInt(chars.length)]).join();
    return 'MTA-${DateTime.now().year}-$code';
  }

  /// Returns the learner's certificate ID for this course, creating the
  /// certificate the first time (call only after the assessment is passed).
  Future<String> ensureCertificate({
    required Course course,
    required String uid,
    required String learnerName,
  }) async {
    final enrolmentRef = _enrolments.doc(enrolmentId(uid, course.id));
    final snap = await enrolmentRef.get();
    final existing = (snap.data()?['certificateId'] ?? '') as String;
    if (existing.isNotEmpty) return existing;

    final id = _newCertificateId();
    await _db.collection('certificates').doc(id).set({
      'uid': uid,
      'learnerName': learnerName,
      'courseId': course.id,
      'courseTitle': course.title,
      'instructor': course.instructor,
      'issuedAt': FieldValue.serverTimestamp(),
    });
    await enrolmentRef.update({'certificateId': id});
    return id;
  }

  Stream<CertificateRecord?> certificate(String id) {
    return _db
        .collection('certificates')
        .doc(id)
        .snapshots()
        .map((d) => d.exists ? CertificateRecord.fromDoc(d) : null);
  }

  Future<CertificateRecord?> getCertificate(String id) async {
    final d = await _db.collection('certificates').doc(id).get();
    return d.exists ? CertificateRecord.fromDoc(d) : null;
  }
}
