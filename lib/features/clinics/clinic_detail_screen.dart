import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/date_format.dart';
import '../../core/name_mask.dart';
import '../../data/models/app_user.dart';
import '../../data/models/clinic.dart';
import '../../data/models/review.dart';
import '../../providers/repository_providers.dart';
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
    final user = ref.watch(currentUserProvider).value;
    final canReview = user?.role == UserRole.owner;
    final theme = Theme.of(context);
    final list = reviews.value ?? const <Review>[];
    final mine = list.where((r) => r.authorId == user?.id).firstOrNull;
    final others = [for (final r in list) if (r != mine) r];

    void openForm() => showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          showDragHandle: true,
          builder: (_) => _ReviewForm(clinic: clinic, existing: mine),
        );

    return Column(
      crossAxisAlignment: .stretch,
      children: [
        _GoogleRating(rating: clinic.googleRating),
        const Divider(height: 24),
        Text('VetMatch kullanıcı yorumları', style: theme.textTheme.labelLarge),
        const SizedBox(height: 8),
        switch (reviews) {
          AsyncData() when list.isEmpty => const Text('Henüz yorum yok.'),
          AsyncData() => Column(
              crossAxisAlignment: .stretch,
              children: [
                Text(
                  'Ortalama ${formatRating(averageRating(list))} · ${list.length} yorum',
                ),
                if (mine != null)
                  Container(
                    margin: const EdgeInsets.only(top: 12),
                    padding: const EdgeInsets.fromLTRB(14, 4, 4, 12),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      crossAxisAlignment: .start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Senin yorumun',
                                style: theme.textTheme.titleSmall?.copyWith(
                                  color: theme.colorScheme.onPrimaryContainer,
                                ),
                              ),
                            ),
                            TextButton(onPressed: openForm, child: const Text('Düzenle')),
                          ],
                        ),
                        Padding(
                          padding: const EdgeInsets.only(right: 10),
                          child: ReviewTile(review: mine, showAuthor: false),
                        ),
                      ],
                    ),
                  ),
                for (final r in others)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: ReviewTile(review: r),
                  ),
              ],
            ),
          AsyncError() => const Text('Yorumlar yüklenemedi.'),
          _ => const LinearProgressIndicator(),
        },
        if (canReview && mine == null && reviews.hasValue) ...[
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: openForm,
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            icon: const Icon(Icons.edit_outlined),
            label: const Text('Yorum yaz'),
          ),
        ],
      ],
    );
  }
}

/// Stars (required) and an optional comment. Saving replaces the user's
/// earlier review, since each user has one review per clinic.
class _ReviewForm extends ConsumerStatefulWidget {
  const _ReviewForm({required this.clinic, this.existing});

  final Clinic clinic;
  final Review? existing;

  @override
  ConsumerState<_ReviewForm> createState() => _ReviewFormState();
}

class _ReviewFormState extends ConsumerState<_ReviewForm> {
  static const _ratingWords = ['Çok kötü', 'Kötü', 'Orta', 'İyi', 'Çok iyi'];

  late int _rating = widget.existing?.rating ?? 0;
  late final _comment = TextEditingController(text: widget.existing?.comment);
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final user = ref.read(currentUserProvider).value;
    if (user == null || _rating == 0) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref.read(reviewRepositoryProvider).saveReview(Review(
            clinicId: widget.clinic.id,
            authorId: user.id,
            // Stored in full (the rules check it); masked when shown.
            authorName: user.name,
            rating: _rating,
            comment: _comment.text.trim(),
            createdAt: DateTime.now(),
          ));
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.pop(context);
      messenger.showSnackBar(const SnackBar(content: Text('Yorumun kaydedildi.')));
    } catch (_) {
      setState(() {
        _saving = false;
        _error = 'Yorum kaydedilemedi. Lütfen tekrar dene.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final name = ref.watch(currentUserProvider).value?.name ?? '';
    return Padding(
      // Keeps the form above the keyboard.
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          crossAxisAlignment: .stretch,
          children: [
            Text(widget.clinic.name, style: theme.textTheme.titleLarge),
            const SizedBox(height: 2),
            Text(
              'Deneyimini puanla',
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: .center,
              children: [
                for (var i = 1; i <= 5; i++)
                  IconButton(
                    tooltip: '$i yıldız',
                    iconSize: 40,
                    onPressed: _saving ? null : () => setState(() => _rating = i),
                    icon: Icon(
                      i <= _rating ? Icons.star_rounded : Icons.star_outline_rounded,
                      color: i <= _rating ? Colors.amber : theme.colorScheme.outlineVariant,
                    ),
                  ),
              ],
            ),
            Text(
              _rating == 0 ? 'Bir yıldız seç' : _ratingWords[_rating - 1],
              textAlign: .center,
              style: theme.textTheme.titleSmall?.copyWith(
                color: _rating == 0
                    ? theme.colorScheme.onSurfaceVariant
                    : theme.colorScheme.onPrimaryContainer,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _comment,
              enabled: !_saving,
              maxLength: 500,
              minLines: 3,
              maxLines: 6,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Yorumun (isteğe bağlı)',
                border: OutlineInputBorder(),
                alignLabelWithHint: true,
              ),
            ),
            if (name.isNotEmpty)
              Text(
                'Yorumunda adın "${maskSurname(name)}" olarak görünür.',
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
            ],
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _rating == 0 || _saving ? null : _save,
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
              child: Text(widget.existing == null ? 'Gönder' : 'Kaydet'),
            ),
          ],
        ),
      ),
    );
  }
}

double averageRating(List<Review> list) =>
    list.fold(0.0, (sum, r) => sum + r.rating) / list.length;

/// Author and date, stars, then the comment. The surname is masked on screen
/// too, so reviews saved with a full name do not show it.
class ReviewTile extends StatelessWidget {
  const ReviewTile({super.key, required this.review, this.showAuthor = true});

  final Review review;
  final bool showAuthor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: .start,
      children: [
        Row(
          children: [
            Expanded(
              child: showAuthor
                  ? Text(
                      maskSurname(review.authorName),
                      style: theme.textTheme.titleSmall,
                      overflow: TextOverflow.ellipsis,
                    )
                  : const SizedBox.shrink(),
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
