import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/date_format.dart';
import '../../data/models/clinic.dart';
import '../../data/models/review.dart';
import '../../providers/session_providers.dart';
import '../common/info_section.dart';
import 'clinic_labels.dart';
import 'clinic_photo_view.dart';

class ClinicDetailScreen extends ConsumerWidget {
  const ClinicDetailScreen({super.key, required this.clinicId});

  final String clinicId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final clinics = ref.watch(clinicsProvider);
    if (clinics.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    final clinic = clinics.value?.where((c) => c.id == clinicId).firstOrNull;
    if (clinic == null) {
      return const Center(child: Text('Klinik bulunamadı.'));
    }
    final theme = Theme.of(context);

    final hasPhoto = ref.watch(clinicPhotoProvider(clinicId)).value != null;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Shown only when the clinic's vet has uploaded one.
        if (hasPhoto) ...[
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: AspectRatio(
              aspectRatio: 4 / 3,
              child: ClinicPhotoView(clinicId: clinicId),
            ),
          ),
          const SizedBox(height: 16),
        ],
        Text(clinic.name, style: theme.textTheme.headlineSmall),
        const SizedBox(height: 4),
        _GoogleRating(rating: clinic.googleRating),
        const SizedBox(height: 16),
        InfoSection(
          title: 'Adres',
          icon: Icons.location_on_outlined,
          child: Text(clinic.address),
        ),
        InfoSection(
          title: 'İletişim',
          icon: Icons.phone_outlined,
          child: Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              style: TextButton.styleFrom(padding: EdgeInsets.zero),
              onPressed: () => launchUrl(
                Uri(scheme: 'tel', path: clinic.phone.replaceAll(' ', '')),
              ),
              icon: const Icon(Icons.call, size: 18),
              label: Text(clinic.phone),
            ),
          ),
        ),
        InfoSection(
          title: 'Çalışma saatleri',
          icon: Icons.schedule,
          child: clinic.workingHours.isEmpty
              ? const Text('Bilgi yok.')
              : Column(
                  crossAxisAlignment: .start,
                  children: [
                    for (final line in clinic.workingHours)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Text(line),
                      ),
                  ],
                ),
        ),
        InfoSection(
          title: 'Uzmanlık alanları',
          icon: Icons.medical_services_outlined,
          child: _Specialties(clinic: clinic),
        ),
        InfoSection(
          title: 'Değerlendirmeler',
          icon: Icons.star_outline,
          child: _Reviews(clinic: clinic),
        ),
      ],
    );
  }
}

class _GoogleRating extends StatelessWidget {
  const _GoogleRating({required this.rating});

  final double rating;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Icon(Icons.star, size: 20, color: Colors.amber),
        const SizedBox(width: 4),
        Text(
          formatRating(rating),
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        const SizedBox(width: 6),
        const Text('Google puanı'),
      ],
    );
  }
}

class _Specialties extends StatelessWidget {
  const _Specialties({required this.clinic});

  final Clinic clinic;

  @override
  Widget build(BuildContext context) {
    final labelStyle = Theme.of(context).textTheme.labelLarge;
    return Column(
      crossAxisAlignment: .start,
      children: [
        Text('Baktığı hayvanlar', style: labelStyle),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final s in clinic.species) Chip(label: Text(speciesLabels[s]!)),
          ],
        ),
        const SizedBox(height: 12),
        Text('İşlemler', style: labelStyle),
        const SizedBox(height: 6),
        if (clinic.capabilities.isEmpty)
          const Text('Bilgi yok.')
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final c in clinic.capabilities) Chip(label: Text(capabilityLabel(c))),
            ],
          ),
      ],
    );
  }
}

class _Reviews extends ConsumerWidget {
  const _Reviews({required this.clinic});

  final Clinic clinic;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reviews = ref.watch(clinicReviewsProvider(clinic.id));
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: .start,
      children: [
        _GoogleRating(rating: clinic.googleRating),
        const Divider(height: 24),
        Text('VetMatch kullanıcı yorumları', style: theme.textTheme.labelLarge),
        const SizedBox(height: 8),
        switch (reviews) {
          AsyncData(value: final list) when list.isEmpty =>
            const Text('Henüz yorum yok.'),
          AsyncData(value: final list) => Column(
              crossAxisAlignment: .start,
              children: [
                Text(
                  'Ortalama ${formatRating(averageRating(list))} · ${list.length} yorum',
                ),
                for (final r in list)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: ReviewTile(review: r),
                  ),
              ],
            ),
          AsyncError() => const Text('Yorumlar yüklenemedi.'),
          _ => const LinearProgressIndicator(),
        },
      ],
    );
  }
}

double averageRating(List<Review> list) =>
    list.fold(0.0, (sum, r) => sum + r.rating) / list.length;

/// Author and date, stars, then the comment.
class ReviewTile extends StatelessWidget {
  const ReviewTile({super.key, required this.review});

  final Review review;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: .start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                review.authorName,
                style: theme.textTheme.titleSmall,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Text(formatDate(review.createdAt), style: theme.textTheme.bodySmall),
          ],
        ),
        const SizedBox(height: 2),
        Row(
          children: [
            for (var i = 1; i <= 5; i++)
              Icon(
                i <= review.rating ? Icons.star : Icons.star_border,
                size: 16,
                color: Colors.amber,
              ),
          ],
        ),
        if (review.comment.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(review.comment),
        ],
      ],
    );
  }
}
