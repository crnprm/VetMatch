import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/breed_rule.dart';
import '../models/health_document.dart';
import '../models/health_record.dart';
import '../repositories/health_repository.dart';
import 'codec.dart';

class FirebaseHealthRepository implements HealthRepository {
  final _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _records => _db.collection('healthRecords');

  HealthRecord _record(DocumentSnapshot<Map<String, dynamic>> s) =>
      HealthRecord.fromMap(s.id, dataOf(s));

  /// Firestore takes up to 30 values in one `whereIn`, so longer lists (the
  /// candidates of a breed) are split into several queries.
  @override
  Stream<List<HealthRecord>> watchRecordsOfPets(List<String> petIds) {
    if (petIds.isEmpty) return Stream.value(const []);
    return joinLatest([
      for (var i = 0; i < petIds.length; i += 30)
        watchQuery(
          _records.where('petId', whereIn: petIds.sublist(i, (i + 30).clamp(0, petIds.length))),
          _record,
        ),
    ]);
  }

  @override
  Stream<List<HealthRecord>> watchPendingRecordsOfVet(String vetId) => watchQuery(
      _records.where('vetId', isEqualTo: vetId).where('status', isEqualTo: 'pending'), _record);

  @override
  Stream<List<HealthRecord>> watchRecordsOfVet(String vetId) =>
      watchQuery(_records.where('vetId', isEqualTo: vetId), _record);

  @override
  Future<List<BreedRule>> getBreedRules() async => [
        for (final d in (await _db.collection('breedRules').get()).docs)
          BreedRule.fromMap(d.id, dataOf(d)),
      ];

  @override
  Future<String> submitRecord({
    required String petId,
    required String ownerId,
    required String testType,
    required String vetId,
    required String clinicId,
    required String imageBase64,
  }) async {
    final ref = _records.doc();
    final batch = _db.batch()
      ..set(ref, {
        'petId': petId,
        'ownerId': ownerId,
        'testType': testType,
        'vetId': vetId,
        'clinicId': clinicId,
        'status': HealthStatus.pending.name,
        'createdAt': serverTime,
      })
      ..set(_db.doc('healthDocuments/${ref.id}'), {
        'ownerId': ownerId,
        'vetId': vetId,
        'imageBase64': imageBase64,
      });
    await batch.commit();
    return ref.id;
  }

  @override
  Future<void> withdrawRecord(String recordId) =>
      _records.doc(recordId).update({'status': HealthStatus.withdrawn.name});

  @override
  Future<void> approveRecord(String recordId, {required DateTime validUntil}) =>
      _records.doc(recordId).update({
        'status': HealthStatus.approved.name,
        'approvedAt': serverTime,
        'validUntil': Timestamp.fromDate(validUntil),
      });

  @override
  Future<void> rejectRecord(String recordId, {required String reason}) =>
      _records.doc(recordId).update({
        'status': HealthStatus.rejected.name,
        'rejectionReason': reason,
      });

  @override
  Future<HealthDocument?> getDocument(String recordId) async {
    try {
      final s = await _db.doc('healthDocuments/$recordId').get();
      return s.exists ? HealthDocument.fromMap(recordId, dataOf(s)) : null;
    } catch (e) {
      if (isPermissionDenied(e)) return null;
      rethrow;
    }
  }
}
