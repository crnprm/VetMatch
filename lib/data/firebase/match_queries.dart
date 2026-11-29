import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/contact_share.dart';

typedef Ref = DocumentReference<Map<String, dynamic>>;

Future<List<Ref>> _refs(Query<Map<String, dynamic>> q) async =>
    [for (final d in (await q.get()).docs) d.reference];

/// Pending requests from or to [petId]. Without [ownerId] the caller reads
/// them as the receiver of a pending transfer of the pet; with it, as the
/// owner (the rules only let a query through when it names the reader).
Future<List<Ref>> pendingRequestsOfPet(
  FirebaseFirestore db,
  String petId, {
  String? ownerId,
}) async {
  Query<Map<String, dynamic>> side(String petField, String ownerField) {
    var q = db
        .collection('matchRequests')
        .where(petField, isEqualTo: petId)
        .where('status', isEqualTo: 'pending');
    if (ownerId != null) q = q.where(ownerField, isEqualTo: ownerId);
    return q;
  }

  return [
    ...await _refs(side('fromPetId', 'fromOwnerId')),
    ...await _refs(side('toPetId', 'toOwnerId')),
  ];
}

/// Adds blocking [other] by [uid] to [batch]: the block list entry, the
/// cancelling of pending requests between them (except [skipRequestId]),
/// and removing their contact share and [other]'s spam flag.
Future<void> addBlock(
  FirebaseFirestore db,
  WriteBatch batch,
  String uid,
  String other, {
  String? skipRequestId,
}) async {
  Query<Map<String, dynamic>> between(String from, String to) => db
      .collection('matchRequests')
      .where('fromOwnerId', isEqualTo: from)
      .where('toOwnerId', isEqualTo: to)
      .where('status', isEqualTo: 'pending');

  final pending = [
    ...await _refs(between(uid, other)),
    ...await _refs(between(other, uid)),
  ];
  batch.set(db.doc('users/$uid/private/blocks'), {
    'userIds': FieldValue.arrayUnion([other]),
  }, SetOptions(merge: true));
  for (final r in pending) {
    if (r.id != skipRequestId) batch.update(r, {'status': 'cancelled'});
  }
  batch
    ..delete(db.doc('contactShares/${ContactShare.idFor(uid, other)}'))
    ..delete(db.doc('users/$uid/spamSenders/$other'));
}
