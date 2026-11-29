import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/health_document.dart';
import '../data/models/health_record.dart';
import 'repository_providers.dart';

/// Records sent to the signed-in vet, without the ones the owner withdrew.
final vetRecordsProvider = StreamProvider<List<HealthRecord>>((ref) {
  final uid = ref.watch(authStateProvider).value;
  if (uid == null) return Stream.value(const []);
  return ref
      .watch(healthRepositoryProvider)
      .watchRecordsOfVet(uid)
      .map(
        (list) => [
          for (final r in list)
            if (r.status != HealthStatus.withdrawn) r,
        ],
      );
});

/// Records waiting for the vet's decision, oldest first.
final vetPendingProvider = Provider<List<HealthRecord>>((ref) {
  final list = ref.watch(vetRecordsProvider).value ?? const [];
  return [
    for (final r in list)
      if (r.status == HealthStatus.pending) r,
  ]..sort((a, b) => a.createdAt.compareTo(b.createdAt));
});

/// The image of a health record; null when the reader is not allowed.
final healthDocumentProvider = FutureProvider.autoDispose.family<HealthDocument?, String>(
  (ref, recordId) => ref.watch(healthRepositoryProvider).getDocument(recordId),
);
