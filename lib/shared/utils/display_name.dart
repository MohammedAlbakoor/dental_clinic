import 'package:flutter/foundation.dart';

String displayNamedReference(String label, Object? id, String? name) {
  final trimmed = name?.trim();
  if (trimmed != null && trimmed.isNotEmpty) {
    return trimmed;
  }

  if (kDebugMode && id != null && id.toString().isNotEmpty) {
    return '$label ${id.toString()}';
  }

  return '-';
}

String displayNumberedLabel(String label, Object? id, String? name) {
  final trimmed = name?.trim();
  if (trimmed != null && trimmed.isNotEmpty) {
    return trimmed;
  }

  if (id == null || id.toString().isEmpty) {
    return '-';
  }

  return '$label ${id.toString()}';
}
