import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../providers/pet_providers.dart';

/// The pet's photo in a circle, or a paw icon when there is none.
class PetAvatar extends ConsumerWidget {
  const PetAvatar({super.key, required this.petId, required this.radius});

  final String petId;
  final double radius;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final photo = ref.watch(petPhotoProvider(petId)).value;
    return CircleAvatar(
      radius: radius,
      backgroundImage:
          photo == null ? null : MemoryImage(base64Decode(photo.imageBase64)),
      child: photo == null ? Icon(Icons.pets, size: radius) : null,
    );
  }
}
