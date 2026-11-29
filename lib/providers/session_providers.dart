import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/app_user.dart';
import '../data/models/clinic.dart';
import '../data/models/clinic_photo.dart';
import '../data/models/review.dart';
import 'repository_providers.dart';

/// The signed-in user's profile, or null when signed out.
final currentUserProvider = StreamProvider<AppUser?>((ref) {
  final uid = ref.watch(authStateProvider).value;
  if (uid == null) return Stream.value(null);
  return ref.watch(userRepositoryProvider).watchUser(uid);
});

final clinicsProvider = StreamProvider<List<Clinic>>(
  (ref) => ref.watch(clinicRepositoryProvider).watchClinics(),
);

final clinicPhotoProvider = StreamProvider.family<ClinicPhoto?, String>(
  (ref, clinicId) => ref.watch(clinicRepositoryProvider).watchClinicPhoto(clinicId),
);

/// In-app reviews of a clinic, newest first.
final clinicReviewsProvider = StreamProvider.family<List<Review>, String>(
  (ref, clinicId) => ref
      .watch(reviewRepositoryProvider)
      .watchReviews(clinicId)
      .map((list) => list.toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt))),
);

final clinicVetsProvider = StreamProvider.family<List<AppUser>, String>(
  (ref, clinicId) => ref.watch(userRepositoryProvider).watchVetsOfClinic(clinicId),
);
