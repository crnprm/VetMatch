import 'package:cloud_firestore/cloud_firestore.dart';

import '../repositories/block_repository.dart';
import 'match_queries.dart';

class FirebaseBlockRepository implements BlockRepository {
  final _db = FirebaseFirestore.instance;

  @override
  Stream<Set<String>> watchBlocked(String uid) =>
      _db.doc('users/$uid/private/blocks').snapshots().map(
            (s) => {...List<String>.from(s.data()?['userIds'] as List? ?? const [])},
          );

  @override
  Future<void> block(String uid, String otherUid) async {
    final batch = _db.batch();
    await addBlock(_db, batch, uid, otherUid);
    await batch.commit();
  }

  @override
  Future<void> unblock(String uid, String otherUid) =>
      _db.doc('users/$uid/private/blocks').update({
        'userIds': FieldValue.arrayRemove([otherUid]),
      });
}
