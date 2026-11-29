import 'package:material_ui/material_ui.dart';

import '../../core/date_format.dart';
import '../../data/models/health_record.dart';

/// The three boxes on the vet's home page; each opens a filtered list.
enum RecordBox {
  pending('bekleyen', 'Bekleyen belgeler', HealthStatus.pending),
  approved('onaylanan', 'Onaylananlar', HealthStatus.approved),
  rejected('reddedilen', 'Reddedilenler', HealthStatus.rejected);

  const RecordBox(this.slug, this.title, this.status);

  /// Path segment, e.g. `/belgeler/bekleyen`.
  final String slug;
  final String title;
  final HealthStatus status;

  static RecordBox fromSlug(String slug) =>
      values.firstWhere((b) => b.slug == slug, orElse: () => pending);

  /// Pending: oldest first, so the longest waiting is looked at first.
  /// Decided: newest first.
  List<HealthRecord> pick(List<HealthRecord> all) {
    final list = [
      for (final r in all)
        if (r.status == status) r,
    ];
    return switch (this) {
      pending => list..sort((a, b) => a.createdAt.compareTo(b.createdAt)),
      approved =>
        list..sort((a, b) => (b.approvedAt ?? b.createdAt).compareTo(a.approvedAt ?? a.createdAt)),
      rejected => list..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
    };
  }
}

/// Short status line with its colour; "expired" is derived from `validUntil`.
(String, Color) recordStatus(HealthRecord r, ColorScheme colors, DateTime now) {
  return switch (r.status) {
    HealthStatus.approved when r.validUntil != null && r.validUntil!.isBefore(now) => (
      'Süresi doldu · ${formatDate(r.validUntil!)}',
      colors.error,
    ),
    HealthStatus.approved => (
      r.validUntil == null
          ? 'Onaylandı'
          : 'Onaylandı · ${formatDate(r.validUntil!)} tarihine kadar',
      Colors.green.shade800,
    ),
    HealthStatus.rejected => (
      r.rejectionReason == null ? 'Reddedildi' : 'Reddedildi · ${r.rejectionReason}',
      colors.error,
    ),
    HealthStatus.pending => ('Onayını bekliyor', colors.primary),
    HealthStatus.withdrawn => ('Geri çekildi', colors.onSurfaceVariant),
  };
}
