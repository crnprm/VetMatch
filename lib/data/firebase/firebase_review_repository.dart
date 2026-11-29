import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/review.dart';
import '../repositories/review_repository.dart';
import 'codec.dart';

class FirebaseReviewRepository implements ReviewRepository {
  final _db = FirebaseFirestore.instance;

  @override
  Stream<List<Review>> watchReviews(String clinicId) => watchQuery(
      _db.collection('clinics/$clinicId/reviews'),
      (s) => Review.fromMap(clinicId, s.id, dataOf(s)));

  @override
  Future<void> saveReview(Review review) => _db
      .doc('clinics/${review.clinicId}/reviews/${review.authorId}')
      .set({...review.toMap(), 'createdAt': serverTime});
}
