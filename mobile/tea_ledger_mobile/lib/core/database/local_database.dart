import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

import 'database_tables.dart';

class LocalDatabase {
  LocalDatabase._();

  static final LocalDatabase instance = LocalDatabase._();
  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    final root = await getDatabasesPath();
    _database = await openDatabase(
      path.join(root, 'tea_ledger_offline.db'),
      version: 3,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE ${DatabaseTables.pendingCollectionOperations} (
            clientOperationId TEXT PRIMARY KEY,
            collectorUserId TEXT NOT NULL,
            requestId TEXT NOT NULL UNIQUE,
            collectedAt TEXT NOT NULL,
            grossWeight REAL NOT NULL,
            waterReduction REAL NOT NULL,
            bagWeight REAL NOT NULL,
            otherReduction REAL NOT NULL,
            requestNeedsAcceptance INTEGER NOT NULL DEFAULT 0,
            attempts INTEGER NOT NULL DEFAULT 0,
            lastError TEXT,
            status TEXT NOT NULL DEFAULT 'pending',
            syncedAt TEXT,
            createdAt TEXT NOT NULL
          )
        ''');
        await db.execute(
          'CREATE INDEX idx_pending_collection_created '
          'ON ${DatabaseTables.pendingCollectionOperations}(createdAt)',
        );
        await db.execute('''
          CREATE TABLE ${DatabaseTables.cachedCollectionRequests} (
            collectorUserId TEXT NOT NULL,
            requestId TEXT NOT NULL,
            payload TEXT NOT NULL,
            cachedAt TEXT NOT NULL,
            PRIMARY KEY (collectorUserId, requestId)
          )
        ''');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute(
            'ALTER TABLE ${DatabaseTables.pendingCollectionOperations} '
            'ADD COLUMN requestNeedsAcceptance INTEGER NOT NULL DEFAULT 0',
          );
          await db.execute('''
            CREATE TABLE ${DatabaseTables.cachedCollectionRequests} (
              collectorUserId TEXT NOT NULL,
              requestId TEXT NOT NULL,
              payload TEXT NOT NULL,
              cachedAt TEXT NOT NULL,
              PRIMARY KEY (collectorUserId, requestId)
            )
          ''');
        }
        if (oldVersion < 3) {
          await db.execute(
            'ALTER TABLE ${DatabaseTables.pendingCollectionOperations} '
            "ADD COLUMN status TEXT NOT NULL DEFAULT 'pending'",
          );
          await db.execute(
            'ALTER TABLE ${DatabaseTables.pendingCollectionOperations} '
            'ADD COLUMN syncedAt TEXT',
          );
        }
      },
    );
    return _database!;
  }
}
