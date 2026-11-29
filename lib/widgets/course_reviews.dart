import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../auth/app_user.dart';
import '../auth/auth_provider.dart';
import '../reviews/review_service.dart';
import '../theme/app_theme.dart';

/// Ratings and reviews at the bottom of a course page.
class CourseReviewsSection extends StatefulWidget {
  final String courseId;
  const CourseReviewsSection({super.key, required this.courseId});

  @override
  State<CourseReviewsSection> createState() => _CourseReviewsSectionState();
}

class _CourseReviewsSectionState extends State<CourseReviewsSection> {
  final _comment = TextEditingController();
  int _rating = 5;
  bool _saving = false;
  String? _message;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _submit(AppUser user) async {
    setState(() {
      _saving = true;
      _message = null;
    });
    try {
      await ReviewService.instance.save(
        courseId: widget.courseId,
        uid: user.uid,
        userName: user.name.isEmpty ? 'Learner' : user.name,
        rating: _rating,
        comment: _comment.text,
      );
      _comment.clear();
      _message = 'Thank you! Your review has been saved.';
    } catch (e) {
      debugPrint('Review failed: $e');
      _message = 'Only learners enrolled in this course can leave a review.';
    }
    if (mounted) setState(() => _saving = false);
  }

  Widget _stars(int value, {double size = 18}) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 1; i <= 5; i++)
            Icon(i <= value ? Icons.star_rounded : Icons.star_outline_rounded,
                size: size, color: const Color(0xFFD99A00)),
        ],
      );

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE4E0E9)),
      ),
      child: StreamBuilder<List<Review>>(
        stream: ReviewService.instance.forCourse(widget.courseId),
        builder: (context, snap) {
          final reviews = snap.data ?? const <Review>[];
          final avg = reviews.isEmpty
              ? 0.0
              : reviews.fold<int>(0, (t, r) => t + r.rating) / reviews.length;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Text('Learner reviews',
                      style: TextStyle(
                          color: AppTheme.deepBlue,
                          fontSize: 20,
                          fontWeight: FontWeight.w800)),
                  const SizedBox(width: 14),
                  if (reviews.isNotEmpty) ...[
                    _stars(avg.round()),
                    const SizedBox(width: 8),
                    Text('${avg.toStringAsFixed(1)} (${reviews.length})',
                        style: const TextStyle(color: AppTheme.greyText)),
                  ],
                ],
              ),
              const SizedBox(height: 14),
              if (snap.hasError)
                const Text('Reviews could not be loaded.',
                    style: TextStyle(color: AppTheme.greyText))
              else if (reviews.isEmpty)
                const Text('No reviews yet. Be the first to share your experience.',
                    style: TextStyle(color: AppTheme.greyText)),
              for (final r in reviews.take(10))
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Text(r.userName,
                            style: const TextStyle(fontWeight: FontWeight.w700)),
                        const SizedBox(width: 8),
                        _stars(r.rating, size: 15),
                        const Spacer(),
                        if (user != null &&
                            (user.uid == r.uid || user.role == UserRole.admin))
                          TextButton(
                            onPressed: () => ReviewService.instance.delete(r.id),
                            style: TextButton.styleFrom(
                                minimumSize: Size.zero,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 2)),
                            child: const Text('Delete',
                                style: TextStyle(fontSize: 12)),
                          ),
                      ]),
                      if (r.comment.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(r.comment,
                              style: const TextStyle(height: 1.45)),
                        ),
                    ],
                  ),
                ),
              const Divider(height: 28),
              if (user == null)
                const Text('Sign in to leave a review.',
                    style: TextStyle(color: AppTheme.greyText))
              else if (user.role != UserRole.individual)
                const Text('Reviews can be written by learner accounts.',
                    style: TextStyle(color: AppTheme.greyText))
              else ...[
                const Text('Write a review',
                    style: TextStyle(fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                Row(children: [
                  for (var i = 1; i <= 5; i++)
                    IconButton(
                      tooltip: '$i star${i == 1 ? '' : 's'}',
                      onPressed: () => setState(() => _rating = i),
                      icon: Icon(
                          i <= _rating
                              ? Icons.star_rounded
                              : Icons.star_outline_rounded,
                          color: const Color(0xFFD99A00)),
                    ),
                ]),
                TextField(
                  controller: _comment,
                  minLines: 2,
                  maxLines: 4,
                  maxLength: 500,
                  decoration: const InputDecoration(
                      hintText: 'What did you think of this course?'),
                ),
                const SizedBox(height: 8),
                if (_message != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(_message!,
                        style: const TextStyle(color: AppTheme.greyText)),
                  ),
                ElevatedButton(
                  onPressed: _saving ? null : () => _submit(user),
                  child: Text(_saving ? 'Saving…' : 'Submit review'),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}
