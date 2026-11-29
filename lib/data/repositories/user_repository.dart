import '../models/app_user.dart';
import '../models/contact.dart';
import '../models/notification_state.dart';
import '../models/user_photo.dart';

abstract interface class UserRepository {
  Stream<AppUser?> watchUser(String uid);

  /// Used to find the receiver of a pet transfer.
  Future<AppUser?> findByShareCode(String shareCode);

  Stream<List<AppUser>> watchVetsOfClinic(String clinicId);

  /// Phone and address of [uid], or null if the signed-in user may not see
  /// them (no accepted match between them).
  Future<Contact?> getContact(String uid);

  /// Updates name and place on `users/{uid}`; role and share code stay.
  Future<void> updateProfile(
    String uid, {
    required String name,
    String? city,
    String? district,
  });

  /// Replaces `users/{uid}/private/contact`.
  Future<void> setContact(String uid, {required String phone, String? address});

  /// `userPhotos/{uid}`, or null when there is no photo.
  Stream<UserPhoto?> watchUserPhoto(String uid);

  /// Creates or replaces `userPhotos/{uid}`.
  Future<void> setUserPhoto(String uid, String imageBase64);

  /// Seen and deleted notification keys; empty until something is stored.
  Stream<NotificationState> watchNotificationState(String uid);

  Future<void> markNotificationsSeen(String uid, Iterable<String> keys);

  Future<void> deleteNotifications(String uid, Iterable<String> keys);
}
