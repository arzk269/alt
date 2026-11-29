import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';

typedef Json = Map<String, dynamic>;

String str(Json m, String k, [String fallback = '']) {
  final v = m[k];
  return v is String ? v : fallback;
}

String? strOrNull(Json m, String k) {
  final v = m[k];
  if (v is String && v.trim().isNotEmpty) return v;
  return null;
}

int intOf(Json m, String k, [int fallback = 0]) {
  final v = m[k];
  if (v is int) return v;
  if (v is num) return v.round();
  return fallback;
}

int? intOrNull(Json m, String k) {
  final v = m[k];
  if (v is num) return v.round();
  return null;
}

bool boolOf(Json m, String k, [bool fallback = false]) {
  final v = m[k];
  return v is bool ? v : fallback;
}

DateTime? dateOf(Json m, String k) {
  final v = m[k];
  if (v is Timestamp) return v.toDate();
  if (v is DateTime) return v;
  if (v is String) return DateTime.tryParse(v);
  return null;
}

Timestamp? ts(DateTime? d) => d == null ? null : Timestamp.fromDate(d);

List<String> strList(Json m, String k) {
  final v = m[k];
  if (v is List) return v.whereType<String>().where((s) => s.trim().isNotEmpty).toList();
  return const [];
}

List<Json> mapList(Json m, String k) {
  final v = m[k];
  if (v is List) return v.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
  return const [];
}

Json mapOf(Json m, String k) {
  final v = m[k];
  return v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};
}

T enumOf<T extends Enum>(List<T> values, Object? raw, T fallback) {
  if (raw is! String) return fallback;
  for (final v in values) {
    if (v.name == raw) return v;
  }
  return fallback;
}

final _rand = Random.secure();

String newId() {
  const chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
  final t = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
  final r = List.generate(6, (_) => chars[_rand.nextInt(chars.length)]).join();
  return '$t$r';
}
