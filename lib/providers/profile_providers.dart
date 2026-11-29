import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/user_photo.dart';
import 'repository_providers.dart';

final userPhotoProvider = StreamProvider.family<UserPhoto?, String>(
  (ref, uid) => ref.watch(userRepositoryProvider).watchUserPhoto(uid),
);

/// Uids the signed-in user has blocked.
final blockedIdsProvider = StreamProvider<Set<String>>((ref) {
  final uid = ref.watch(authStateProvider).value;
  if (uid == null) return Stream.value(const {});
  return ref.watch(blockRepositoryProvider).watchBlocked(uid);
});
