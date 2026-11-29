import 'package:cloud_firestore/cloud_firestore.dart';

/// A learner's rating and comment for a course.
/// Stored in reviews/{uid_courseId}, so each learner has one review per course.
class Review {
  final String id;
  final String courseId;
  final String uid;
  final String userName;
  final int rating; // 1-5
  final String comment;
  final DateTime createdAt;

  const Review({
    required this.id,
    required this.courseId,
    required this.uid,
    required this.userName,
    required this.rating,
    required this.comment,
    required this.createdAt,
  });

  factory Review.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? <String, dynamic>{};
    return Review(
      id: doc.id,
      courseId: (d['courseId'] ?? '') as String,
      uid: (d['uid'] ?? '') as String,
      userName: (d['userName'] ?? 'Learner') as String,
      rating: ((d['rating'] ?? 5) as num).toInt(),
      comment: (d['comment'] ?? '') as String,
      createdAt: (d['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}

class ReviewService {
  ReviewService._();
  static final ReviewService instance = ReviewService._();

  final _col = FirebaseFirestore.instance.collection('reviews');

  Stream<List<Review>> forCourse(String courseId) {
    return _col.where('courseId', isEqualTo: courseId).snapshots().map((s) {
      final list = s.docs.map(Review.fromDoc).toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  /// Saves (or replaces) the signed-in learner's review.
  Future<void> save({
    required String courseId,
    required String uid,
    required String userName,
    required int rating,
    required String comment,
  }) {
    return _col.doc('${uid}_$courseId').set({
      'courseId': courseId,
      'uid': uid,
      'userName': userName,
      'rating': rating,
      'comment': comment.trim(),
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> delete(String reviewId) => _col.doc(reviewId).delete();
}
