import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as path_pkg;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import '../domain/models.dart';
import 'bootstrap_payload.dart';

class LocalOfflineStore {
  static const _webBootstrapKey = 'burnrate.mobile.sqliteFallback.bootstrap';
  static const _webOutboxKey = 'burnrate.mobile.sqliteFallback.outbox';

  Database? _database;

  Future<Database> get database async {
    final current = _database;
    if (current != null) return current;
    final root = await getDatabasesPath();
    final db = await openDatabase(
      path_pkg.join(root, 'burnrate_mobile.db'),
      version: 2,
      onCreate: (db, _) async {
        await db.execute('''
          CREATE TABLE key_value (
            key TEXT PRIMARY KEY,
            value TEXT NOT NULL,
            updated_at TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE outbox_operations (
            id TEXT PRIMARY KEY,
            method TEXT NOT NULL,
            path TEXT NOT NULL,
            entity_type TEXT NOT NULL,
            entity_id TEXT NOT NULL,
            payload TEXT NOT NULL,
            label TEXT,
            conflict INTEGER NOT NULL DEFAULT 0,
            created_at TEXT NOT NULL,
            updated_at TEXT NOT NULL
          )
        ''');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('''
            CREATE TABLE IF NOT EXISTS outbox_operations (
              id TEXT PRIMARY KEY,
              method TEXT NOT NULL,
              path TEXT NOT NULL,
              entity_type TEXT NOT NULL,
              entity_id TEXT NOT NULL,
              payload TEXT NOT NULL,
              label TEXT,
              conflict INTEGER NOT NULL DEFAULT 0,
              created_at TEXT NOT NULL,
              updated_at TEXT NOT NULL
            )
          ''');
          final oldRows = await db.query('outbox_transactions');
          for (final row in oldRows) {
            final id = row['id'] as String;
            final payload = row['payload'] as String;
            final createdAt =
                row['created_at'] as String? ??
                DateTime.now().toIso8601String();
            await db.insert('outbox_operations', {
              'id': 'legacy-create-transaction-$id',
              'method': 'POST',
              'path': '/api/mobile/transactions',
              'entity_type': 'transaction',
              'entity_id': id,
              'payload': payload,
              'label': 'Create transaction',
              'conflict': 0,
              'created_at': createdAt,
              'updated_at': DateTime.now().toIso8601String(),
            }, conflictAlgorithm: ConflictAlgorithm.replace);
          }
          await db.execute('DROP TABLE IF EXISTS outbox_transactions');
        }
      },
    );
    _database = db;
    return db;
  }

  Future<BootstrapPayload?> loadBootstrap() async {
    if (kIsWeb) {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_webBootstrapKey);
      if (raw == null) return null;
      try {
        return BootstrapPayload.fromJson(
          jsonDecode(raw) as Map<String, dynamic>,
        );
      } catch (_) {
        return null;
      }
    }
    final db = await database;
    final rows = await db.query(
      'key_value',
      columns: ['value'],
      where: 'key = ?',
      whereArgs: ['bootstrap'],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    try {
      return BootstrapPayload.fromJson(
        jsonDecode(rows.first['value'] as String) as Map<String, dynamic>,
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> saveBootstrap(BootstrapPayload payload) async {
    if (kIsWeb) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_webBootstrapKey, jsonEncode(payload.toJson()));
      return;
    }
    final db = await database;
    await db.insert('key_value', {
      'key': 'bootstrap',
      'value': jsonEncode(payload.toJson()),
      'updated_at': DateTime.now().toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<OutboxOperation>> readOutbox() async {
    if (kIsWeb) {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_webOutboxKey);
      if (raw == null) return [];
      try {
        return (jsonDecode(raw) as List<dynamic>)
            .cast<Map<String, dynamic>>()
            .map(OutboxOperation.fromJson)
            .toList();
      } catch (_) {
        return [];
      }
    }
    final db = await database;
    final rows = await db.query('outbox_operations', orderBy: 'created_at ASC');
    return rows
        .map((row) {
          try {
            return OutboxOperation(
              id: row['id'] as String,
              method: row['method'] as String,
              path: row['path'] as String,
              entityType: row['entity_type'] as String,
              entityId: row['entity_id'] as String,
              payload:
                  jsonDecode(row['payload'] as String) as Map<String, dynamic>,
              createdAt: DateTime.parse(row['created_at'] as String),
              label: row['label'] as String?,
              conflict: (row['conflict'] as int? ?? 0) == 1,
            );
          } catch (_) {
            return null;
          }
        })
        .whereType<OutboxOperation>()
        .toList();
  }

  Future<void> enqueueOutbox(OutboxOperation operation) async {
    if (kIsWeb) {
      final rows = await readOutbox();
      rows
        ..removeWhere((row) => row.id == operation.id)
        ..add(operation);
      await replaceOutbox(rows);
      return;
    }
    final db = await database;
    final now = DateTime.now().toIso8601String();
    await db.insert('outbox_operations', {
      'id': operation.id,
      'method': operation.method,
      'path': operation.path,
      'entity_type': operation.entityType,
      'entity_id': operation.entityId,
      'payload': jsonEncode(operation.payload),
      'label': operation.label,
      'conflict': operation.conflict ? 1 : 0,
      'created_at': now,
      'updated_at': now,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> replaceOutbox(List<OutboxOperation> operations) async {
    if (kIsWeb) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _webOutboxKey,
        jsonEncode(operations.map((row) => row.toJson()).toList()),
      );
      return;
    }
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('outbox_operations');
      final now = DateTime.now().toIso8601String();
      for (final operation in operations) {
        await txn.insert('outbox_operations', {
          'id': operation.id,
          'method': operation.method,
          'path': operation.path,
          'entity_type': operation.entityType,
          'entity_id': operation.entityId,
          'payload': jsonEncode(operation.payload),
          'label': operation.label,
          'conflict': operation.conflict ? 1 : 0,
          'created_at': operation.createdAt.toIso8601String(),
          'updated_at': now,
        });
      }
    });
  }

  Future<void> clearAll() async {
    if (kIsWeb) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_webBootstrapKey);
      await prefs.remove(_webOutboxKey);
      return;
    }
    final db = await database;
    await db.delete('key_value');
    await db.delete('outbox_operations');
  }
}
