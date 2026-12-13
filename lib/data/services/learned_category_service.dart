import 'dart:convert';

import 'package:cash_flow/data/services/app_settings_storage.dart';

/// Learns user's manual category assignments per title/recipient and applies
/// them automatically to future imported or manual transactions.
class LearnedCategoryService {
  LearnedCategoryService({this.settingsStorage});

  static const _storageKey = 'learnedCategoryRules';
  final AppSettingsStorage? settingsStorage;
  final Map<String, String> _rules = <String, String>{};
  bool _loaded = false;

  Map<String, String> get rules => Map<String, String>.unmodifiable(_rules);

  static String normalizeKey(String raw) {
    return raw
        .toLowerCase()
        .replaceAll(RegExp(r'''["'`.,:;!?()\[\]{}]'''), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  Future<void> load() async {
    if (_loaded) return;
    _loaded = true;
    final storage = settingsStorage;
    if (storage == null) return;
    try {
      final raw = await storage.loadValue(_storageKey);
      if (raw == null || raw.trim().isEmpty) return;
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        _rules.clear();
        decoded.forEach((k, v) {
          final key = normalizeKey(k.toString());
          final cat = v?.toString().trim() ?? '';
          if (key.isNotEmpty && cat.isNotEmpty) {
            _rules[key] = cat;
          }
        });
      }
    } catch (_) {
      // Ignore malformed cache; user edits will repopulate cleanly.
    }
  }

  Future<void> learn({
    required String title,
    String? note,
    required String category,
  }) async {
    final cat = category.trim();
    if (cat.isEmpty) return;
    final keys = <String>{
      normalizeKey(title),
      if (note != null && note.trim().length <= 64) normalizeKey(note),
    }..removeWhere((k) => k.length < 2);
    if (keys.isEmpty) return;

    var changed = false;
    for (final k in keys) {
      if (_rules[k] != cat) {
        _rules[k] = cat;
        changed = true;
      }
    }
    if (!changed) return;

    // Keep rule map bounded to the 200 most recent entries.
    while (_rules.length > 200) {
      _rules.remove(_rules.keys.first);
    }
    await settingsStorage?.save(_storageKey, jsonEncode(_rules));
  }

  String? suggestCategory({String? title, String? note, String? raw}) {
    if (_rules.isEmpty) return null;
    for (final candidate in [title, note]) {
      if (candidate == null) continue;
      final key = normalizeKey(candidate);
      if (key.isNotEmpty && _rules.containsKey(key)) {
        return _rules[key];
      }
    }

    final haystack = normalizeKey('${title ?? ''} ${note ?? ''} ${raw ?? ''}');
    if (haystack.isEmpty) return null;
    String? bestMatch;
    var bestLen = 0;
    for (final entry in _rules.entries) {
      if (entry.key.length >= 3 &&
          haystack.contains(entry.key) &&
          entry.key.length > bestLen) {
        bestMatch = entry.value;
        bestLen = entry.key.length;
      }
    }
    return bestMatch;
  }
}
