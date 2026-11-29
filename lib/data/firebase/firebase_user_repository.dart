import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/app_user.dart';
import '../models/contact.dart';
import '../models/notification_state.dart';
import '../models/user_photo.dart';
import '../repositories/user_repository.dart';
import 'codec.dart';

class FirebaseUserRepository implements UserRepository {
  final _db = FirebaseFirestore.instance;

  AppUser _user(DocumentSnapshot<Map<String, dynamic>> s) => AppUser.fromMap(s.id, dataOf(s));

  @override
  Stream<AppUser?> watchUser(String uid) => watchDoc(_db.doc('users/$uid'), _user);

  @override
  Future<AppUser?> findByShareCode(String shareCode) async {
    final q = await _db
        .collection('users')
        .where('shareCode', isEqualTo: shareCode.trim().toUpperCase())
        .limit(1)
        .get();
    return q.docs.isEmpty ? null : _user(q.docs.single);
  }

  @override
  Stream<List<AppUser>> watchVetsOfClinic(String clinicId) => watchQuery(
      _db.collection('users').where('clinicId', isEqualTo: clinicId), _user);

  @override
  Future<Contact?> getContact(String uid) async {
    try {
      final s = await _db.doc('users/$uid/private/contact').get();
      return s.exists ? Contact.fromMap(uid, dataOf(s)) : null;
    } catch (e) {
      // No accepted match between the two users.
      if (isPermissionDenied(e)) return null;
      rethrow;
    }
  }

  @override
  Future<void> updateProfile(
    String uid, {
    required String name,
    String? city,
    String? district,
  }) =>
      _db.doc('users/$uid').update({
        'name': name,
        'city': city ?? FieldValue.delete(),
        'district': district ?? FieldValue.delete(),
      });

  @override
  Future<void> setContact(String uid, {required String phone, String? address}) =>
      _db.doc('users/$uid/private/contact').set(Contact(uid: uid, phone: phone, address: address).toMap());

  @override
  Stream<UserPhoto?> watchUserPhoto(String uid) =>
      watchDoc(_db.doc('userPhotos/$uid'), (s) => UserPhoto.fromMap(uid, dataOf(s)));

  @override
  Future<void> setUserPhoto(String uid, String imageBase64) =>
      _db.doc('userPhotos/$uid').set(UserPhoto(uid: uid, imageBase64: imageBase64).toMap());

  DocumentReference<Map<String, dynamic>> _notifications(String uid) =>
      _db.doc('users/$uid/private/notifications');

  @override
  Stream<NotificationState> watchNotificationState(String uid) => _notifications(uid)
      .snapshots()
      .map((s) => s.exists ? NotificationState.fromMap(dataOf(s)) : const NotificationState());

  @override
  Future<void> markNotificationsSeen(String uid, Iterable<String> keys) => _notifications(uid)
      .set({'seen': FieldValue.arrayUnion(keys.toList())}, SetOptions(merge: true));

  @override
  Future<void> deleteNotifications(String uid, Iterable<String> keys) => _notifications(uid)
      .set({'deleted': FieldValue.arrayUnion(keys.toList())}, SetOptions(merge: true));
}
