import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import 'package:cash_flow/data/database/app_database.dart';

class PersistedSettings {
  const PersistedSettings({
    this.biometricLockEnabled = false,
    this.hideAmountOnLaunch = false,
    this.hideAmountInNotifications = true,
    this.themeMode = ThemeMode.system,
  });

  final bool biometricLockEnabled;
  final bool hideAmountOnLaunch;
  final bool hideAmountInNotifications;
  final ThemeMode themeMode;
}

/// Persists user preferences in the SQLite `app_settings` table.
class AppSettingsStorage {
  AppSettingsStorage({required this._database});

  final AppDatabase _database;

  Future<PersistedSettings> load() async {
    final db = await _database.database;
    final rows = await db.query('app_settings');
    final map = {
      for (final r in rows) r['key']! as String: r['value']! as String,
    };

    final themeRaw = map['themeMode'];
    final themeMode = switch (themeRaw) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };

    return PersistedSettings(
      biometricLockEnabled: map['biometricLockEnabled'] == 'true',
      hideAmountOnLaunch: map['hideAmountOnLaunch'] == 'true',
      hideAmountInNotifications: map['hideAmountInNotifications'] != 'false',
      themeMode: themeMode,
    );
  }

  Future<String?> loadValue(String key) async {
    final db = await _database.database;
    final rows = await db.query(
      'app_settings',
      columns: const ['value'],
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first['value'] as String?;
  }

  Future<void> save(String key, String value) async {
    final db = await _database.database;
    await db.insert(
      'app_settings',
      {'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }
}
