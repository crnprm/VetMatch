import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/match_rules.dart';
import '../models/contact_share.dart';
import '../models/match_request.dart';
import '../models/pet.dart';
import '../models/request_stats.dart';
import '../models/spam_sender.dart';
import '../repositories/match_repository.dart';
import '../repositories/repository_exception.dart';
import 'codec.dart';
import 'match_queries.dart';

class FirebaseMatchRepository implements MatchRepository {
  final _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _requests => _db.collection('matchRequests');

  MatchRequest _request(DocumentSnapshot<Map<String, dynamic>> s) =>
      MatchRequest.fromMap(dataOf(s));

  Future<MatchRequest> _get(String requestId) async =>
      _request(await _requests.doc(requestId).get());

  @override
  Stream<List<MatchRequest>> watchIncoming(String uid) =>
      watchQuery(_requests.where('toOwnerId', isEqualTo: uid), _request);

  @override
  Stream<List<MatchRequest>> watchOutgoing(String uid) =>
      watchQuery(_requests.where('fromOwnerId', isEqualTo: uid), _request);

  // The same message for every refusal, a block included: the sender must
  // not learn that they were blocked (PLAN.md, "Uygunluk").
  static const _notSent = RepositoryException('İstek gönderilemedi.');

  @override
  Future<void> sendRequest({required Pet fromPet, required Pet toPet}) async {
    final me = fromPet.ownerId;
    final to = toPet.ownerId;
    final ref = _requests.doc(MatchRequest.idFor(fromPet.id, toPet.id));
    final statsRef = _db.doc('requestStats/${RequestStats.idFor(me, to)}');
    final now = DateTime.now();

    final snap = await ref.get();
    final existing = snap.exists ? _request(snap) : null;
    if (!canSend(existing, now)) throw _notSent;
    final statsSnap = await statsRef.get();
    final stats = statsSnap.exists ? RequestStats.fromMap(dataOf(statsSnap)) : null;

    final pair = nextSendCount(
        count: existing?.sendCount, windowStart: existing?.windowStart, now: now, window: pairWindow);
    final owner = nextSendCount(
        count: stats?.sendCount, windowStart: stats?.windowStart, now: now, window: ownerWindow);

    final batch = _db.batch()
      ..set(ref, {
        'fromPetId': fromPet.id,
        'toPetId': toPet.id,
        'fromOwnerId': me,
        'toOwnerId': to,
        'status': MatchStatus.pending.name,
        'createdAt': serverTime,
        'resendAllowed': false,
        'sendCount': pair.count,
        'windowStart': pair.newWindow ? serverTime : Timestamp.fromDate(existing!.windowStart),
      })
      ..set(statsRef, {
        'fromUid': me,
        'toUid': to,
        'sendCount': owner.count,
        'windowStart': owner.newWindow ? serverTime : Timestamp.fromDate(stats!.windowStart),
      });
    if (isSpam(pairCount: pair.count, ownerCount: owner.count)) {
      batch.set(_db.doc('users/$to/spamSenders/$me'), {'flaggedAt': serverTime});
    }
    try {
      await batch.commit();
    } catch (e) {
      if (isPermissionDenied(e)) throw _notSent;
      rethrow;
    }
  }

  @override
  Future<void> acceptRequest(String requestId) async {
    final r = await _get(requestId);
    final batch = _db.batch()
      ..update(_requests.doc(requestId), {'status': MatchStatus.accepted.name})
      ..set(_db.doc('contactShares/${ContactShare.idFor(r.fromOwnerId, r.toOwnerId)}'), {
        'userIds': [r.fromOwnerId, r.toOwnerId]..sort(),
        'matchRequestId': requestId,
        'createdAt': serverTime,
      });
    await batch.commit();
  }

  @override
  Future<void> rejectRequest(String requestId, {bool block = false}) async {
    final r = await _get(requestId);
    final batch = _db.batch()
      ..update(_requests.doc(requestId), {
        'status': MatchStatus.rejected.name,
        'rejectedAt': serverTime,
      });
    if (block) {
      await addBlock(_db, batch, r.toOwnerId, r.fromOwnerId, skipRequestId: requestId);
    }
    await batch.commit();
  }

  @override
  Future<void> withdrawRequest(String requestId) =>
      _requests.doc(requestId).update({'status': MatchStatus.withdrawn.name});

  @override
  Future<void> allowResend(String requestId) =>
      _requests.doc(requestId).update({'resendAllowed': true});

  @override
  Stream<List<SpamSender>> watchSpamSenders(String uid) => watchQuery(
      _db.collection('users/$uid/spamSenders'), (s) => SpamSender.fromMap(s.id, dataOf(s)));

  @override
  Future<void> markNotSpam(String uid, String senderUid) =>
      _db.doc('users/$uid/spamSenders/$senderUid').delete();
}
