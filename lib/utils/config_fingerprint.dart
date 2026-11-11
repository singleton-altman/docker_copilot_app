import 'dart:convert';

import 'package:crypto/crypto.dart';

String sha256Hex(String content) {
  return sha256.convert(utf8.encode(content)).toString();
}

bool contentMatchesFingerprint(String content, String fingerprint) {
  final expected = fingerprint.trim().toLowerCase();
  if (expected.isEmpty) return false;
  return sha256Hex(content) == expected;
}
