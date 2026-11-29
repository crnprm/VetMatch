import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../providers/profile_providers.dart';
import '../../providers/transfer_providers.dart';

/// The user's photo in a circle, or the first letter of their name.
class UserAvatar extends ConsumerWidget {
  const UserAvatar({super.key, required this.uid, required this.radius});

  final String uid;
  final double radius;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final photo = ref.watch(userPhotoProvider(uid)).value;
    final name = ref.watch(userProvider(uid)).value?.name.trim() ?? '';
    return CircleAvatar(
      radius: radius,
      backgroundImage:
          photo == null ? null : MemoryImage(base64Decode(photo.imageBase64)),
      child: photo != null
          ? null
          : name.isEmpty
              ? Icon(Icons.person, size: radius)
              : Text(
                  name.characters.first.toUpperCase(),
                  style: TextStyle(fontSize: radius * 0.8),
                ),
    );
  }
}
