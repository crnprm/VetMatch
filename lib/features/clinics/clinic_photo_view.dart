import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../providers/session_providers.dart';

/// The clinic's photo filling its box, or a clinic icon on peach when the
/// clinic has none.
class ClinicPhotoView extends ConsumerWidget {
  const ClinicPhotoView({super.key, required this.clinicId});

  final String clinicId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    final photo = ref.watch(clinicPhotoProvider(clinicId)).value;
    if (photo != null) {
      return Image.memory(
        base64Decode(photo.imageBase64),
        fit: BoxFit.cover,
        gaplessPlayback: true,
      );
    }
    return ColoredBox(
      color: colors.primaryContainer,
      child: Center(
        child: Icon(
          Icons.local_hospital_outlined,
          size: 96,
          color: colors.primary.withValues(alpha: 0.5),
        ),
      ),
    );
  }
}
