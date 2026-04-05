import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../models/maintenance_models.dart';
import 'browser_storage.dart';

// Mock database for web platform
class MockDatabase {
  MockDatabase() {
    _loadFromStorage();
    _dedupeTables();
    _persist();
  }

  static const String _storageKey = 'aeroassist_mock_database_v1';
  final BrowserStorage _storage = createBrowserStorage();
  final Map<String, List<Map<String, dynamic>>> _tables = {
    'maintenance_procedures': [],
    'maintenance_logs': [],
    'chat_messages': [],
    'tech_specs': [],
    'history': [],
  };

  void _loadFromStorage() {
    final raw = _storage.read(_storageKey);
    if (raw == null || raw.isEmpty) return;

    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      for (final entry in decoded.entries) {
        final tableRows = decoded[entry.key];
        if (tableRows is List<dynamic>) {
          _tables[entry.key] = tableRows
              .whereType<Map>()
              .map((row) => Map<String, dynamic>.from(row))
              .toList();
        }
      }
    } catch (_) {
      // Ignore invalid cached state and continue with empty tables.
    }
  }

  void _persist() {
    try {
      _dedupeTables();
      _storage.write(_storageKey, jsonEncode(_tables));
    } catch (_) {
      // Ignore persistence failures in unsupported environments.
    }
  }

  void _dedupeTables() {
    _tables['maintenance_logs'] =
        _dedupeBy(_tables['maintenance_logs'] ?? [], _maintenanceLogKey);
    _tables['history'] = _dedupeBy(_tables['history'] ?? [], _historyKey);
  }

  List<Map<String, dynamic>> _dedupeBy(
    List<Map<String, dynamic>> rows,
    String Function(Map<String, dynamic>) keyBuilder,
  ) {
    final seen = <String>{};
    final uniqueRows = <Map<String, dynamic>>[];

    for (final row in rows) {
      final key = keyBuilder(row);
      if (seen.contains(key)) continue;
      seen.add(key);
      uniqueRows.add(Map<String, dynamic>.from(row));
    }

    return uniqueRows;
  }

  String _maintenanceLogKey(Map<String, dynamic> row) {
    final technician = (row['technician'] ?? '').toString().trim().toLowerCase();
    final procedure = (row['procedureId'] ?? '').toString().trim().toLowerCase();
    final status = (row['status'] ?? '').toString().trim().toLowerCase();
    final assetId = _extractAssetId(row['notes']?.toString());
    return '$technician|$procedure|$status|$assetId';
  }

  String _historyKey(Map<String, dynamic> row) {
    final type = (row['type'] ?? '').toString().trim().toLowerCase();
    final query = (row['query'] ?? '').toString().trim().toLowerCase();
    return '$type|$query';
  }

  String _extractAssetId(String? notes) {
    if (notes == null || notes.isEmpty) return '';
    final match = RegExp(r'Asset ID:\s*([^\n\r]+)', caseSensitive: false)
        .firstMatch(notes);
    return match?.group(1)?.trim().toLowerCase() ?? '';
  }

  Future<List<Map<String, dynamic>>> query(String table,
      {String? where,
      List? whereArgs,
      String? orderBy,
      int? limit}) async {
    var results = List<Map<String, dynamic>>.from(_tables[table] ?? []);

    if (where != null &&
        whereArgs != null &&
        whereArgs.isNotEmpty &&
        where.contains('?')) {
      final clauses = where.split(' OR ').map((c) => c.trim()).toList();
      results = results.where((row) {
        for (var i = 0; i < clauses.length && i < whereArgs.length; i++) {
          final clause = clauses[i];
          final field = clause.split(' ').first.trim();
          final arg = whereArgs[i];
          final value = row[field];

          if (clause.contains('LIKE')) {
            final needle = arg.toString().replaceAll('%', '').toLowerCase();
            if ((value?.toString().toLowerCase() ?? '').contains(needle)) {
              return true;
            }
          } else if ((value?.toString() ?? '') == arg.toString()) {
            return true;
          }
        }
        return false;
      }).toList();
    }

    if (orderBy != null && orderBy.isNotEmpty) {
      final parts = orderBy.split(' ');
      final field = parts.first.trim();
      final descending =
          parts.length > 1 && parts[1].toUpperCase() == 'DESC';
      results.sort((a, b) {
        final left = a[field]?.toString() ?? '';
        final right = b[field]?.toString() ?? '';
        return descending ? right.compareTo(left) : left.compareTo(right);
      });
    }

    if (limit != null && limit < results.length) {
      results = results.take(limit).toList();
    }

    return results;
  }

  Future<int> insert(String table, Map<String, dynamic> values,
      {dynamic conflictAlgorithm}) async {
    final tableRows = _tables.putIfAbsent(table, () => []);
    final id = values['id'];

    if (id != null) {
      tableRows.removeWhere((row) => row['id'] == id);
    }

    tableRows.add(Map<String, dynamic>.from(values));
    _persist();
    return 1;
  }

  Future<int> delete(String table, {String? where, List? whereArgs}) async {
    final tableRows = _tables[table];
    if (tableRows == null) return 0;

    if (where != null &&
        whereArgs != null &&
        whereArgs.isNotEmpty &&
        where.contains('?')) {
      final field = where.split(' ').first.trim();
      tableRows.removeWhere(
        (row) => row[field]?.toString() == whereArgs.first.toString(),
      );
      _persist();
      return 1;
    }

    final removed = tableRows.length;
    tableRows.clear();
    _persist();
    return removed;
  }

  Future<int> update(String table, Map<String, dynamic> values,
      {String? where, List? whereArgs}) async {
    final tableRows = _tables[table];
    if (tableRows == null) return 0;

    var updated = 0;
    if (where != null &&
        whereArgs != null &&
        whereArgs.isNotEmpty &&
        where.contains('?')) {
      final field = where.split(' ').first.trim();
      for (final row in tableRows) {
        if (row[field]?.toString() == whereArgs.first.toString()) {
          row.addAll(values);
          updated++;
        }
      }
    }

    if (updated > 0) {
      _persist();
    }
    return updated;
  }

  Future<void> execute(String sql, [List? arguments]) async {
    // No-op for mock
  }

  Future<void> close() async {
    // No-op for mock
  }
}

class DatabaseService {
  static dynamic _database;
  static const String _dbName = 'aeroassist_ai.db';

  String _extractAssetId(String? notes) {
    if (notes == null || notes.isEmpty) return '';
    final match = RegExp(r'Asset ID:\s*([^\n\r]+)', caseSensitive: false)
        .firstMatch(notes);
    return match?.group(1)?.trim() ?? '';
  }

  Future<dynamic> get database async {
    if (_database != null) {
      return _database!;
    }
    _database = await _initDatabase();
    return _database!;
  }

  Future<dynamic> _initDatabase() async {
    if (kIsWeb) {
      // Use mock database for web
      return MockDatabase();
    }

    // Use sqflite for mobile/desktop
    // For now, use mock database for all platforms
    return MockDatabase();
  }

  Future<void> _createTables(dynamic db, int version) async {
    if (db is MockDatabase) return;

    try {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS maintenance_procedures (
          id TEXT PRIMARY KEY,
          name TEXT NOT NULL,
          description TEXT,
          aircraftType TEXT,
          steps TEXT NOT NULL,
          createdAt TEXT,
          technician TEXT,
          status TEXT
        )
      ''');

      await db.execute('''
        CREATE TABLE IF NOT EXISTS maintenance_logs (
          id TEXT PRIMARY KEY,
          procedureId TEXT,
          technician TEXT,
          startTime TEXT,
          endTime TEXT,
          stepLogs TEXT,
          status TEXT,
          imagePaths TEXT,
          notes TEXT
        )
      ''');

      await db.execute('''
        CREATE TABLE IF NOT EXISTS chat_messages (
          id TEXT PRIMARY KEY,
          text TEXT,
          isUser INTEGER,
          timestamp TEXT,
          response TEXT
        )
      ''');

      await db.execute('''
        CREATE TABLE IF NOT EXISTS tech_specs (
          id TEXT PRIMARY KEY,
          component TEXT,
          specification TEXT,
          value TEXT,
          unit TEXT,
          range TEXT,
          procedure TEXT
        )
      ''');
    } catch (e) {
      // Ignore errors in web context
    }
  }

  Future<void> init() async {
    await database;
  }

  // Maintenance Procedures
  Future<String> saveProcedure(MaintenanceProcedure procedure) async {
    final db = await database;
    try {
      await db.insert(
        'maintenance_procedures',
        {
          'id': procedure.id,
          'name': procedure.name,
          'description': procedure.description,
          'aircraftType': procedure.aircraftType,
          'steps': procedure.steps.map((s) => s.toMap()).toList(),
          'createdAt': procedure.createdAt.toUtc().toIso8601String(),
          'technician': procedure.technician,
          'status': procedure.status,
        },
        conflictAlgorithm: !kIsWeb ? 1 : null, // ConflictAlgorithm.replace == 1
      );
    } catch (e) {
      // Ignore in web context
    }
    return procedure.id;
  }

  Future<List<MaintenanceProcedure>> getProcedures() async {
    final db = await database;
    try {
      final result = await db.query('maintenance_procedures');
      return result
          .map((map) =>
              MaintenanceProcedure.fromMap(map as Map<String, dynamic>))
          .toList();
    } catch (e) {
      return [];
    }
  }

  Future<MaintenanceProcedure?> getProcedure(String id) async {
    final db = await database;
    try {
      final result = await db.query(
        'maintenance_procedures',
        where: 'id = ?',
        whereArgs: [id],
      );
      if (result.isNotEmpty) {
        return MaintenanceProcedure.fromMap(
            result.first as Map<String, dynamic>);
      }
    } catch (e) {
      // Ignore
    }
    return null;
  }

  // Maintenance Logs
  Future<String> saveLog(MaintenanceLog log) async {
    final db = await database;
    try {
      final existingLogs = await getLogs();
      final duplicateLog = existingLogs.where((existing) {
        final sameTechnician =
            existing.technician.trim().toLowerCase() ==
                log.technician.trim().toLowerCase();
        final sameProcedure =
            existing.procedureId.trim().toLowerCase() ==
                log.procedureId.trim().toLowerCase();
        final sameStatus =
            existing.status.trim().toLowerCase() == log.status.trim().toLowerCase();
        final sameAsset =
            _extractAssetId(existing.notes).toLowerCase() ==
                _extractAssetId(log.notes).toLowerCase();
        return sameTechnician && sameProcedure && sameStatus && sameAsset;
      }).toList();

      if (duplicateLog.isNotEmpty) {
        return duplicateLog.first.id;
      }

      await db.insert(
        'maintenance_logs',
        {
          'id': log.id,
          'procedureId': log.procedureId,
          'technician': log.technician,
          'startTime': log.startTime.toUtc().toIso8601String(),
          'endTime': log.endTime?.toUtc().toIso8601String(),
          'stepLogs': log.stepLogs.map((s) => s.toMap()).toList(),
          'status': log.status,
          'imagePaths': log.imagePaths,
          'notes': log.notes,
        },
        conflictAlgorithm: !kIsWeb ? 1 : null,
      );
    } catch (e) {
      // Ignore
    }
    return log.id;
  }

  Future<List<MaintenanceLog>> getLogs() async {
    final db = await database;
    try {
      final result = await db.query('maintenance_logs', orderBy: 'startTime DESC');
      return result
          .map((map) => MaintenanceLog.fromMap(map as Map<String, dynamic>))
          .toList();
    } catch (e) {
      return [];
    }
  }

  Future<MaintenanceLog?> getLog(String id) async {
    final db = await database;
    try {
      final result = await db.query(
        'maintenance_logs',
        where: 'id = ?',
        whereArgs: [id],
      );
      if (result.isNotEmpty) {
        return MaintenanceLog.fromMap(result.first as Map<String, dynamic>);
      }
    } catch (e) {
      // Ignore
    }
    return null;
  }

  Future<List<MaintenanceLog>> getActiveLogs() async {
    final logs = await getLogs();
    return logs
        .where((log) => log.status.toLowerCase() == 'in-progress')
        .toList();
  }

  Future<MaintenanceLog?> getActiveLogForTechnician(String technician) async {
    final normalizedTechnician = technician.trim().toLowerCase();
    if (normalizedTechnician.isEmpty) return null;

    final activeLogs = await getActiveLogs();
    for (final log in activeLogs) {
      if (log.technician.trim().toLowerCase() == normalizedTechnician) {
        return log;
      }
    }
    return null;
  }

  // Chat Messages
  Future<void> saveChatMessage(ChatMessage message) async {
    final db = await database;
    try {
      await db.insert(
        'chat_messages',
        {
          'id': message.id,
          'text': message.text,
          'isUser': message.isUser ? 1 : 0,
          'timestamp': message.timestamp.toUtc().toIso8601String(),
          'response': message.response,
        },
        conflictAlgorithm: !kIsWeb ? 1 : null,
      );
    } catch (e) {
      // Ignore
    }
  }

  Future<List<ChatMessage>> getChatHistory() async {
    final db = await database;
    try {
      final result = await db.query(
        'chat_messages',
        orderBy: 'timestamp ASC', // FIXED: Show oldest first (ASC, not DESC)
        limit: 100,
      );
      return result
          .map((map) => ChatMessage.fromMap(map as Map<String, dynamic>))
          .toList();
    } catch (e) {
      return [];
    }
  }

  // Tech Specs
  Future<void> saveTechSpec(TechSpec spec) async {
    final db = await database;
    try {
      await db.insert(
        'tech_specs',
        {
          'id': '${spec.component}_${spec.specification}',
          'component': spec.component,
          'specification': spec.specification,
          'value': spec.value,
          'unit': spec.unit,
          'range': spec.range,
          'procedure': spec.procedure,
        },
        conflictAlgorithm: !kIsWeb ? 1 : null,
      );
    } catch (e) {
      // Ignore
    }
  }

  Future<List<TechSpec>> searchTechSpecs(String query) async {
    final db = await database;
    try {
      final result = await db.query(
        'tech_specs',
        where: 'component LIKE ? OR specification LIKE ? OR value LIKE ?',
        whereArgs: ['%$query%', '%$query%', '%$query%'],
      );
      return result
          .map((map) => TechSpec.fromMap(map as Map<String, dynamic>))
          .toList();
    } catch (e) {
      return [];
    }
  }

  // History - For tracking technical queries and searches
  Future<void> saveHistoryEntry(String query, String type) async {
    final db = await database;
    try {
      final existingHistory = await getHistory(limit: 200);
      final normalizedQuery = query.trim().toLowerCase();
      final normalizedType = type.trim().toLowerCase();
      final alreadyExists = existingHistory.any((entry) {
        final entryQuery = (entry['query'] ?? '').toString().trim().toLowerCase();
        final entryType = (entry['type'] ?? '').toString().trim().toLowerCase();
        return entryQuery == normalizedQuery && entryType == normalizedType;
      });

      if (alreadyExists) {
        return;
      }

      await db.insert(
        'history',
        {
          'id': '${DateTime.now().millisecondsSinceEpoch}_${query.hashCode}',
          'query': query,
          'type': type, // 'technical', 'error', 'search', 'procedure'
          'timestamp': DateTime.now().toUtc().toIso8601String(),
        },
        conflictAlgorithm: !kIsWeb ? 1 : null,
      );
    } catch (e) {
      // Ignore
    }
  }

  Future<List<Map<String, dynamic>>> getHistory({int limit = 100}) async {
    final db = await database;
    try {
      final result = await db.query(
        'history',
        orderBy: 'timestamp DESC',
        limit: limit,
      );
      return result;
    } catch (e) {
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> getHistoryByType(String type,
      {int limit = 50}) async {
    final db = await database;
    try {
      final result = await db.query(
        'history',
        where: 'type = ?',
        whereArgs: [type],
        orderBy: 'timestamp DESC',
        limit: limit,
      );
      return result;
    } catch (e) {
      return [];
    }
  }

  Future<void> clearHistory() async {
    final db = await database;
    try {
      await db.delete('history');
    } catch (e) {
      // Ignore
    }
  }

  Future<void> close() async {
    final db = _database;
    if (db != null && db is! MockDatabase) {
      try {
        await db.close();
      } catch (e) {
        // Ignore
      }
    }
  }
}
