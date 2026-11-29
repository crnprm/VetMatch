import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/transfer_request.dart';
import '../repositories/repository_exception.dart';
import '../repositories/transfer_repository.dart';
import 'codec.dart';
import 'match_queries.dart';

class FirebaseTransferRepository implements TransferRepository {
  final _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _transfers => _db.collection('transferRequests');

  TransferRequest _transfer(DocumentSnapshot<Map<String, dynamic>> s) =>
      TransferRequest.fromMap(s.id, dataOf(s));

  @override
  Stream<List<TransferRequest>> watchIncoming(String uid) =>
      watchQuery(_transfers.where('toOwnerId', isEqualTo: uid), _transfer);

  @override
  Stream<List<TransferRequest>> watchOutgoing(String uid) =>
      watchQuery(_transfers.where('fromOwnerId', isEqualTo: uid), _transfer);

  @override
  Future<void> sendTransfer({
    required String petId,
    required String fromOwnerId,
    required String toOwnerId,
  }) async {
    final ref = _transfers.doc(petId);
    final existing = await ref.get();
    if (existing.exists && _transfer(existing).status == TransferStatus.pending) {
      throw const RepositoryException('Bu hayvan için zaten bekleyen bir devir isteği var.');
    }
    try {
      await ref.set({
        'petId': petId,
        'fromOwnerId': fromOwnerId,
        'toOwnerId': toOwnerId,
        'status': TransferStatus.pending.name,
        'createdAt': serverTime,
      });
    } catch (e) {
      if (isPermissionDenied(e)) {
        throw const RepositoryException('Devir isteği gönderilemedi.');
      }
      rethrow;
    }
  }

  @override
  Future<void> acceptTransfer(String petId) async {
    final t = _transfer(await _transfers.doc(petId).get());
    final records = await _db.collection('healthRecords').where('petId', isEqualTo: petId).get();
    final pending = await pendingRequestsOfPet(_db, petId);
    final newOwner = {'ownerId': t.toOwnerId};
    final batch = _db.batch()
      ..update(_transfers.doc(petId), {'status': TransferStatus.accepted.name})
      ..update(_db.doc('pets/$petId'), newOwner);
    for (final r in records.docs) {
      batch
        ..update(r.reference, newOwner)
        ..update(_db.doc('healthDocuments/${r.id}'), newOwner);
    }
    for (final r in pending) {
      batch.update(r, {'status': 'cancelled'});
    }
    await batch.commit();
  }

  @override
  Future<void> rejectTransfer(String petId) =>
      _transfers.doc(petId).update({'status': TransferStatus.rejected.name});

  @override
  Future<void> cancelTransfer(String petId) =>
      _transfers.doc(petId).update({'status': TransferStatus.cancelled.name});
}
