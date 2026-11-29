import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/image_limits.dart';
import '../../core/router.dart';
import '../../data/models/app_user.dart';
import '../../data/models/clinic.dart';
import '../../providers/repository_providers.dart';
import '../../providers/session_providers.dart';
import '../clinics/clinic_detail_screen.dart';
import '../clinics/clinic_labels.dart';
import '../clinics/clinic_photo_view.dart';
import '../common/grouped.dart';

/// The vet's profile page is their clinic: a fixed square photo on top, the
/// details, reviews and sign-out scroll under it.
class MyClinicScreen extends ConsumerWidget {
  const MyClinicScreen({super.key, required this.user});

  final AppUser user;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final clinics = ref.watch(clinicsProvider);
    if (clinics.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    final clinic = clinics.value?.where((c) => c.id == user.clinicId).firstOrNull;
    if (clinic == null) {
      return const Center(child: Text('Klinik bulunamadı.'));
    }
    final size = MediaQuery.sizeOf(context);
    // Square, but never more than the map's share of the screen on home.
    final photoHeight = math.min(size.width, size.height * 0.4);

    return Column(
      children: [
        SizedBox(
          height: photoHeight,
          width: double.infinity,
          child: Stack(
            fit: StackFit.expand,
            children: [
              ClinicPhotoView(clinicId: clinic.id),
              Positioned(right: 12, bottom: 12, child: _ChangePhotoButton(clinicId: clinic.id)),
            ],
          ),
        ),
        Expanded(
          child: _Details(clinic: clinic, user: user),
        ),
      ],
    );
  }
}

class _ChangePhotoButton extends ConsumerStatefulWidget {
  const _ChangePhotoButton({required this.clinicId});

  final String clinicId;

  @override
  ConsumerState<_ChangePhotoButton> createState() => _ChangePhotoButtonState();
}

class _ChangePhotoButtonState extends ConsumerState<_ChangePhotoButton> {
  bool _saving = false;

  Future<void> _pick() async {
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1280,
      imageQuality: 70,
    );
    if (file == null) return;
    final encoded = base64Encode(await file.readAsBytes());
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    if (encoded.length > maxImageBase64Length) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Fotoğraf çok büyük. Daha küçük bir fotoğraf seç.')),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      await ref.read(clinicRepositoryProvider).setClinicPhoto(widget.clinicId, encoded);
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Fotoğraf kaydedilemedi. Lütfen tekrar dene.')),
      );
    }
    if (mounted) setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return FilledButton.tonalIcon(
      onPressed: _saving ? null : _pick,
      style: FilledButton.styleFrom(
        backgroundColor: colors.surface,
        foregroundColor: colors.primary,
        elevation: 2,
      ),
      icon: const Icon(Icons.photo_camera_outlined, size: 18),
      label: const Text('Fotoğrafı değiştir'),
    );
  }
}

class _Details extends ConsumerWidget {
  const _Details({required this.clinic, required this.user});

  final Clinic clinic;
  final AppUser user;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final reviews = ref.watch(clinicReviewsProvider(clinic.id));
    final list = reviews.value ?? const [];
    const gap = SizedBox(height: 24);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        Text(clinic.name, style: theme.textTheme.headlineSmall),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            InfoPill(label: 'Google', value: '${formatRating(clinic.googleRating)} ★'),
            InfoPill(
              label: 'VetMatch',
              value: list.isEmpty
                  ? 'yorum yok'
                  : '${formatRating(averageRating(list))} ★ · ${list.length} yorum',
            ),
          ],
        ),
        gap,
        Row(
          children: [
            Expanded(child: Text('Bilgiler', style: theme.textTheme.titleLarge)),
            TextButton.icon(
              onPressed: () => context.push(clinicEditPath),
              iconAlignment: IconAlignment.end,
              icon: const Icon(Icons.edit_outlined, size: 20),
              label: const Text('Düzenle'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        InfoGroup(
          children: [
            InfoRow('Telefon', clinic.phone),
            InfoRow('Adres', clinic.address),
            InfoRow(
              'Çalışma saatleri',
              clinic.workingHours.isEmpty ? '—' : clinic.workingHours.join('\n'),
            ),
          ],
        ),
        gap,
        const SectionHeader(title: 'Yorumlar'),
        switch (reviews) {
          AsyncData() when list.isEmpty => InfoGroup(
            children: [
              Text(
                'Henüz yorum yok. Hayvan sahipleri yorum yazdıkça burada görünür.',
                style: theme.textTheme.bodyMedium,
              ),
            ],
          ),
          AsyncData() => InfoGroup(children: [for (final r in list) ReviewTile(review: r)]),
          AsyncError() => const Text('Yorumlar yüklenemedi.'),
          _ => const LinearProgressIndicator(),
        },
        gap,
        const SectionHeader(title: 'Hesap'),
        InfoGroup(children: [InfoRow('Veteriner', user.name)]),
        const SizedBox(height: 32),
        OutlinedButton.icon(
          onPressed: () => ref.read(authRepositoryProvider).signOut(),
          icon: const Icon(Icons.logout),
          label: const Text('Çıkış yap'),
        ),
      ],
    );
  }
}
