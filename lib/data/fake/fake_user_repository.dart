import '../models/app_user.dart';
import '../models/contact.dart';
import '../models/contact_share.dart';
import '../models/notification_state.dart';
import '../models/user_photo.dart';
import '../repositories/user_repository.dart';
import 'fake_store.dart';

class FakeUserRepository implements UserRepository {
  FakeUserRepository(this._s);

  final FakeStore _s;

  @override
  Stream<AppUser?> watchUser(String uid) => _s.watch(() => _s.users[uid]);

  @override
  Future<AppUser?> findByShareCode(String shareCode) async {
    final code = shareCode.trim().toUpperCase();
    for (final u in _s.users.values) {
      if (u.shareCode == code) return u;
    }
    return null;
  }

  @override
  Stream<List<AppUser>> watchVetsOfClinic(String clinicId) => _s.watch(() => [
        for (final u in _s.users.values)
          if (u.role == UserRole.vet && u.clinicId == clinicId) u,
      ]);

  @override
  Future<Contact?> getContact(String uid) async {
    final me = _s.currentUid;
    if (me == null) return null;
    final allowed =
        me == uid || _s.contactShares.containsKey(ContactShare.idFor(me, uid));
    final phone = _s.phones[uid];
    if (!allowed || phone == null) return null;
    return Contact(uid: uid, phone: phone, address: _s.addresses[uid]);
  }

  @override
  Future<void> updateProfile(
    String uid, {
    required String name,
    String? city,
    String? district,
  }) async {
    final u = _s.users[uid]!;
    _s.users[uid] = AppUser(
      id: u.id,
      role: u.role,
      name: name,
      shareCode: u.shareCode,
      clinicId: u.clinicId,
      city: city,
      district: district,
    );
    _s.notify();
  }

  @override
  Future<void> setContact(String uid, {required String phone, String? address}) async {
    _s.phones[uid] = phone;
    if (address == null) {
      _s.addresses.remove(uid);
    } else {
      _s.addresses[uid] = address;
    }
    _s.notify();
  }

  @override
  Stream<UserPhoto?> watchUserPhoto(String uid) =>
      _s.watch(() => _s.userPhotos[uid]);

  @override
  Future<void> setUserPhoto(String uid, String imageBase64) async {
    _s.userPhotos[uid] = UserPhoto(uid: uid, imageBase64: imageBase64);
    _s.notify();
  }

  @override
  Stream<NotificationState> watchNotificationState(String uid) =>
      _s.watch(() => _s.notificationStates[uid] ?? const NotificationState());

  @override
  Future<void> markNotificationsSeen(String uid, Iterable<String> keys) async {
    final old = _s.notificationStates[uid] ?? const NotificationState();
    _s.notificationStates[uid] =
        NotificationState(seen: {...old.seen, ...keys}, deleted: old.deleted);
    _s.notify();
  }

  @override
  Future<void> deleteNotifications(String uid, Iterable<String> keys) async {
    final old = _s.notificationStates[uid] ?? const NotificationState();
    _s.notificationStates[uid] =
        NotificationState(seen: old.seen, deleted: {...old.deleted, ...keys});
    _s.notify();
  }
}
