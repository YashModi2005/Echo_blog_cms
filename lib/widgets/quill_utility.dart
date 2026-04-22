import 'dart:convert';
import 'package:flutter_quill/flutter_quill.dart' as quill;

class QuillUtility {
  /// Converts a Quill Delta JSON string to plain text for snippets.
  /// Falls back to the original string if parsing fails.
  static String getPlainText(dynamic content) {
    if (content == null) return "";
    
    String raw = "";
    dynamic json;

    try {
      if (content is List || content is Map) {
        // Content is already parsed (as a List of Delta operations or a Map)
        json = content;
      } else if (content is String) {
        raw = content.trim();
        if (raw.isEmpty) return "";

        // Handle double-encoded or quoted strings
        if (raw.startsWith('"') && raw.endsWith('"')) {
          try {
            raw = jsonDecode(raw);
          } catch (_) {}
        }

        if (raw.startsWith('[') || raw.startsWith('{')) {
          json = jsonDecode(raw);
        } else {
          // It's just plain text already
          return raw.replaceAll(RegExp(r'\s+'), ' ');
        }
      }

      if (json != null) {
        final doc = quill.Document.fromJson(json);
        String text = doc.toPlainText();
        return text.trim().replaceAll(RegExp(r'\s+'), ' ');
      }
    } catch (e) {
      // Parsing failed, fallback to toString cleanup
    }
    
    return content.toString().replaceAll(RegExp(r'\s+'), ' ');
  }
}
