import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:cash_flow/data/services/app_settings_storage.dart';
import 'package:cash_flow/domain/models/cash_entry.dart';
import 'package:cash_flow/domain/models/transaction_template.dart';
import 'package:cash_flow/domain/repositories/cash_entry_repository.dart';

/// Persists quick transaction templates & recurring schedules and runs due
/// recurring entries on app startup/resume.
class TemplateService extends ChangeNotifier {
  TemplateService({this.settingsStorage});

  static const _storageKey = 'transactionTemplates';
  final AppSettingsStorage? settingsStorage;
  final List<TransactionTemplate> _templates = <TransactionTemplate>[];
  bool _loaded = false;

  List<TransactionTemplate> get templates =>
      List<TransactionTemplate>.unmodifiable(_templates);

  Future<void> load() async {
    if (_loaded) return;
    _loaded = true;
    final storage = settingsStorage;
    if (storage == null) return;
    try {
      final raw = await storage.loadValue(_storageKey);
      if (raw == null || raw.trim().isEmpty) return;
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        _templates
          ..clear()
          ..addAll(
            decoded.whereType<Map<dynamic, dynamic>>().map(
              (m) => TransactionTemplate.fromJson(Map<String, dynamic>.from(m)),
            ),
          );
        notifyListeners();
      }
    } catch (_) {
      // Ignore corrupt cache.
    }
  }

  Future<void> saveTemplate(TransactionTemplate template) async {
    final idx = _templates.indexWhere((t) => t.id == template.id);
    if (idx >= 0) {
      _templates[idx] = template;
    } else {
      _templates.insert(0, template);
    }
    notifyListeners();
    await _persist();
  }

  Future<void> deleteTemplate(String id) async {
    _templates.removeWhere((t) => t.id == id);
    notifyListeners();
    await _persist();
  }

  Future<int> applyDueRecurring(
    CashEntryRepository repository, {
    DateTime? now,
  }) async {
    await load();
    final ref = now ?? DateTime.now();
    var createdCount = 0;
    var changed = false;

    for (var i = 0; i < _templates.length; i++) {
      final t = _templates[i];
      if (!t.isRecurring || t.amount <= 0) continue;
      var due = t.nextRunAt;
      if (due == null) {
        _templates[i] = t.copyWith(nextRunAt: t.nextAfter(ref));
        changed = true;
        continue;
      }

      // Catch up at most 12 missed occurrences to avoid runaway loops.
      var catches = 0;
      while (!due!.isAfter(ref) && catches < 12) {
        final entry = CashEntry(
          id: 'rec-${t.id}-${due.microsecondsSinceEpoch}',
          title: t.title,
          amount: t.amount,
          type: t.type,
          category: t.category,
          occurredAt: due,
          walletName: t.walletName,
          note: t.note ?? 'Giao dịch định kỳ (${t.frequency.label})',
          source: CashEntrySource.manual,
        );
        final res = await repository.addEntry(entry);
        final ok = res.when(ok: (_) => true, err: (_) => false);
        if (!ok) break;
        createdCount++;
        catches++;
        changed = true;
        due = t.nextAfter(due);
      }
      if (catches > 0) {
        _templates[i] = t.copyWith(lastRunAt: ref, nextRunAt: due);
      }
    }

    if (changed) {
      notifyListeners();
      await _persist();
    }
    return createdCount;
  }

  Future<void> _persist() async {
    await settingsStorage?.save(
      _storageKey,
      jsonEncode(_templates.map((t) => t.toJson()).toList()),
    );
  }
}
