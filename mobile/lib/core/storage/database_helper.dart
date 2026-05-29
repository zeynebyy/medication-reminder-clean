// SQLite database helper for local storage.
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../config/app_config.dart';


class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  static Database? _database;
  
  factory DatabaseHelper() => _instance;
  
  DatabaseHelper._internal();
  
  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }
  
  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, AppConfig.databaseName);
    
    return await openDatabase(
      path,
      version: AppConfig.databaseVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }
  
  Future<void> _onCreate(Database db, int version) async {
    // Users table (cached)
    await db.execute('''
      CREATE TABLE users (
        id INTEGER PRIMARY KEY,
        full_name TEXT NOT NULL,
        email TEXT NOT NULL,
        timezone TEXT NOT NULL,
        is_active INTEGER NOT NULL DEFAULT 1,
        created_at TEXT NOT NULL,
        synced_at TEXT
      )
    ''');
    
    // Medications table
    await db.execute('''
      CREATE TABLE medications (
        id INTEGER PRIMARY KEY,
        user_id INTEGER NOT NULL,
        name TEXT NOT NULL,
        dosage TEXT NOT NULL,
        form TEXT,
        instructions TEXT,
        start_date TEXT NOT NULL,
        end_date TEXT,
        frequency_type TEXT NOT NULL,
        frequency_interval INTEGER NOT NULL,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        synced_at TEXT,
        is_dirty INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (user_id) REFERENCES users(id)
      )
    ''');
    
    // Reminders table
    await db.execute('''
      CREATE TABLE reminders (
        id INTEGER PRIMARY KEY,
        medication_id INTEGER NOT NULL,
        reminder_time TEXT NOT NULL,
        days_of_week TEXT,
        enabled INTEGER NOT NULL DEFAULT 1,
        last_triggered_at TEXT,
        next_trigger_at TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        synced_at TEXT,
        is_dirty INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (medication_id) REFERENCES medications(id) ON DELETE CASCADE
      )
    ''');
    
    // Medication logs table
    await db.execute('''
      CREATE TABLE medication_logs (
        id INTEGER PRIMARY KEY,
        user_id INTEGER NOT NULL,
        medication_id INTEGER NOT NULL,
        scheduled_time TEXT NOT NULL,
        action TEXT NOT NULL,
        action_time TEXT NOT NULL,
        notes TEXT,
        synced_at TEXT,
        is_dirty INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (user_id) REFERENCES users(id),
        FOREIGN KEY (medication_id) REFERENCES medications(id)
      )
    ''');
    
    // Interaction warnings cache
    await db.execute('''
      CREATE TABLE interaction_warnings (
        id INTEGER PRIMARY KEY,
        user_id INTEGER NOT NULL,
        medication_a TEXT NOT NULL,
        medication_b TEXT NOT NULL,
        severity TEXT NOT NULL,
        message TEXT NOT NULL,
        source TEXT,
        checked_at TEXT NOT NULL,
        FOREIGN KEY (user_id) REFERENCES users(id)
      )
    ''');
    
    // Sync queue for offline operations
    await db.execute('''
      CREATE TABLE sync_queue (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        entity_type TEXT NOT NULL,
        entity_id INTEGER,
        operation TEXT NOT NULL,
        payload TEXT NOT NULL,
        created_at TEXT NOT NULL,
        retry_count INTEGER NOT NULL DEFAULT 0
      )
    ''');
    
    // Create indexes
    await db.execute('CREATE INDEX idx_medications_user_id ON medications(user_id)');
    await db.execute('CREATE INDEX idx_reminders_medication_id ON reminders(medication_id)');
    await db.execute('CREATE INDEX idx_logs_user_id ON medication_logs(user_id)');
    await db.execute('CREATE INDEX idx_logs_medication_id ON medication_logs(medication_id)');
    await db.execute('CREATE INDEX idx_logs_scheduled_time ON medication_logs(scheduled_time)');
  }
  
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    // Handle database migrations here
  }
  
  Future<void> clearAllData() async {
    final db = await database;
    await db.delete('users');
    await db.delete('medications');
    await db.delete('reminders');
    await db.delete('medication_logs');
    await db.delete('interaction_warnings');
    await db.delete('sync_queue');
  }
}
