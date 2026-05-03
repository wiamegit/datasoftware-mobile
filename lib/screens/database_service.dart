import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseService {
  static final DatabaseService _instance = DatabaseService._internal();
  factory DatabaseService() => _instance;
  DatabaseService._internal();

  static Database? _db;

  Future<Database> get db async {
    _db ??= await _initDb();
    return _db!;
  }

  Future<Database> _initDb() async {
    final path = join(await getDatabasesPath(), 'datasoftware.db');
    return openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        // Table produits cache
        await db.execute('''
          CREATE TABLE products (
            id INTEGER PRIMARY KEY,
            nom TEXT,
            prix_vente REAL,
            stock_quantite INTEGER,
            stock_alerte INTEGER,
            seuil_min INTEGER,
            code_barre TEXT,
            category_id INTEGER,
            category_nom TEXT,
            description TEXT,
            created_at TEXT
          )
        ''');

        // Table stats dashboard cache
        await db.execute('''
          CREATE TABLE dashboard_stats (
            id INTEGER PRIMARY KEY,
            ca_jour REAL,
            nb_ventes INTEGER,
            total_produits INTEGER,
            nb_alertes INTEGER,
            updated_at TEXT
          )
        ''');

        // Table ventes en attente (hors ligne)
        await db.execute('''
          CREATE TABLE pending_sales (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            user_id INTEGER,
            total_ttc REAL,
            mode_paiement TEXT,
            amount_received REAL,
            change_amount REAL,
            items TEXT,
            created_at TEXT,
            synced INTEGER DEFAULT 0
          )
        ''');

        // Table low stock cache
        await db.execute('''
          CREATE TABLE low_stock (
            id INTEGER PRIMARY KEY,
            nom TEXT,
            stock_quantite INTEGER,
            stock_alerte INTEGER
          )
        ''');
      },
    );
  }

  // ── Produits ──────────────────────────────────────────

  Future<void> saveProducts(List<dynamic> products) async {
    final database = await db;
    final batch = database.batch();
    batch.delete('products');
    for (var p in products) {
      batch.insert('products', {
        'id': p['id'],
        'nom': p['nom'],
        'prix_vente': double.parse(p['prix_vente'].toString()),
        'stock_quantite': p['stock_quantite'],
        'stock_alerte': p['stock_alerte'] ?? 5,
        'seuil_min': p['seuil_min'] ?? 5,
        'code_barre': p['code_barre'] ?? '',
        'category_id': p['category_id'],
        'category_nom': p['category_nom'] ?? '',
        'description': p['description'] ?? '',
        'created_at': p['created_at'] ?? '',
      });
    }
    await batch.commit(noResult: true);
  }

  Future<List<Map<String, dynamic>>> getProducts() async {
    final database = await db;
    return database.query('products');
  }

  Future<List<Map<String, dynamic>>> searchProducts(String query) async {
    final database = await db;
    return database.query(
      'products',
      where: 'nom LIKE ? OR code_barre LIKE ?',
      whereArgs: ['%$query%', '%$query%'],
    );
  }

  // ── Dashboard Stats ───────────────────────────────────

  Future<void> saveDashboardStats(Map<String, dynamic> stats) async {
    final database = await db;
    await database.delete('dashboard_stats');
    await database.insert('dashboard_stats', {
      'id': 1,
      'ca_jour': double.parse(stats['ca_jour'].toString()),
      'nb_ventes': stats['nb_ventes'],
      'total_produits': stats['total_produits'],
      'nb_alertes': stats['nb_alertes'],
      'updated_at': DateTime.now().toIso8601String(),
    });
  }

  Future<Map<String, dynamic>?> getDashboardStats() async {
    final database = await db;
    final results = await database.query('dashboard_stats', limit: 1);
    return results.isNotEmpty ? results.first : null;
  }

  // ── Low Stock ─────────────────────────────────────────

  Future<void> saveLowStock(List<dynamic> items) async {
    final database = await db;
    final batch = database.batch();
    batch.delete('low_stock');
    for (var p in items) {
      batch.insert('low_stock', {
        'id': p['id'],
        'nom': p['nom'],
        'stock_quantite': p['stock_quantite'],
        'stock_alerte': p['stock_alerte'],
      });
    }
    await batch.commit(noResult: true);
  }

  Future<List<Map<String, dynamic>>> getLowStock() async {
    final database = await db;
    return database.query('low_stock');
  }

  // ── Ventes hors ligne ─────────────────────────────────

  Future<void> savePendingSale(Map<String, dynamic> sale) async {
    final database = await db;
    await database.insert('pending_sales', {
      'user_id': sale['user_id'],
      'total_ttc': sale['total_ttc'],
      'mode_paiement': sale['mode_paiement'],
      'amount_received': sale['amount_received'],
      'change_amount': sale['change_amount'],
      'items': sale['items'],
      'created_at': DateTime.now().toIso8601String(),
      'synced': 0,
    });
  }

  Future<List<Map<String, dynamic>>> getPendingSales() async {
    final database = await db;
    return database.query(
      'pending_sales',
      where: 'synced = 0',
    );
  }

  Future<void> markSaleSynced(int id) async {
    final database = await db;
    await database.update(
      'pending_sales',
      {'synced': 1},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> getPendingSalesCount() async {
    final database = await db;
    final result = await database.query(
      'pending_sales',
      where: 'synced = 0',
    );
    return result.length;
  }
}