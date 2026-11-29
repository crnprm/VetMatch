/// `users/{uid}/private/notifications`: keys of the notifications the user
/// has seen or deleted. The notifications themselves are built from other
/// data and never stored.
class NotificationState {
  const NotificationState({this.seen = const {}, this.deleted = const {}});

  final Set<String> seen;
  final Set<String> deleted;

  factory NotificationState.fromMap(Map<String, dynamic> map) => NotificationState(
        seen: {...List<String>.from(map['seen'] as List? ?? const [])},
        deleted: {...List<String>.from(map['deleted'] as List? ?? const [])},
      );

  Map<String, dynamic> toMap() => {
        'seen': seen.toList(),
        'deleted': deleted.toList(),
      };
}
