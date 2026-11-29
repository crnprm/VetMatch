import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:latlong2/latlong.dart';

/// Models use `DateTime` and `LatLng`; Firestore stores `Timestamp` and
/// `GeoPoint`. These convert whole maps, nested lists and maps included.
Map<String, dynamic> decode(Map<String, dynamic> map) =>
    {for (final e in map.entries) e.key: _decode(e.value)};

Map<String, dynamic> encode(Map<String, dynamic> map) =>
    {for (final e in map.entries) e.key: _encode(e.value)};

Object? _decode(Object? v) => switch (v) {
      Timestamp t => t.toDate(),
      GeoPoint g => LatLng(g.latitude, g.longitude),
      List l => [for (final x in l) _decode(x)],
      Map m => {for (final e in m.entries) e.key as String: _decode(e.value)},
      _ => v,
    };

Object? _encode(Object? v) => switch (v) {
      DateTime d => Timestamp.fromDate(d),
      LatLng p => GeoPoint(p.latitude, p.longitude),
      List l => [for (final x in l) _encode(x)],
      Map m => {for (final e in m.entries) e.key as String: _encode(e.value)},
      _ => v,
    };

/// The decoded data of an existing document.
///
/// A server timestamp that is still being written reads as null. The app
/// never stores null values (optional fields are left out), so while a
/// write is pending a null is read as "now".
Map<String, dynamic> dataOf(DocumentSnapshot<Map<String, dynamic>> s) {
  final data = decode(s.data()!);
  if (s.metadata.hasPendingWrites) {
    for (final e in data.entries) {
      if (e.value == null) data[e.key] = DateTime.now();
    }
  }
  return data;
}

/// Emits the documents of [q] as models whenever they change.
Stream<List<T>> watchQuery<T>(
  Query<Map<String, dynamic>> q,
  T Function(DocumentSnapshot<Map<String, dynamic>> s) toModel,
) =>
    q.snapshots().map((s) => [for (final d in s.docs) toModel(d)]);

/// Emits the document at [ref] as a model, or null while it does not exist.
Stream<T?> watchDoc<T>(
  DocumentReference<Map<String, dynamic>> ref,
  T Function(DocumentSnapshot<Map<String, dynamic>> s) toModel,
) =>
    ref.snapshots().map((s) => s.exists ? toModel(s) : null);

/// Emits the lists of all [streams] joined, once each has emitted.
Stream<List<T>> joinLatest<T>(List<Stream<List<T>>> streams) {
  if (streams.length == 1) return streams.single;
  final latest = List<List<T>?>.filled(streams.length, null);
  final subs = <StreamSubscription<List<T>>>[];
  late final StreamController<List<T>> out;
  out = StreamController(
    onListen: () {
      for (var i = 0; i < streams.length; i++) {
        subs.add(streams[i].listen((v) {
          latest[i] = v;
          if (!latest.contains(null)) out.add([for (final l in latest) ...l!]);
        }, onError: out.addError));
      }
    },
    onCancel: () async {
      for (final s in subs) {
        await s.cancel();
      }
    },
  );
  return out.stream;
}

final serverTime = FieldValue.serverTimestamp();

bool isPermissionDenied(Object e) =>
    e is FirebaseException && e.code == 'permission-denied';
