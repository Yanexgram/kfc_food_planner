
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseHelper {
  static Database? _database;

  // Open the database or create it on first launch.
  static Future<Database> get database async {
    if (_database != null) {
      return _database!;
    }

    _database = await openDatabase(
      join(await getDatabasesPath(), 'kfc_planner.db'),
     version: 2,
onCreate: _createDatabase,
onUpgrade: (db, oldVersion, newVersion) async {
  if (oldVersion < 2) {
    await _createOrderTable(db);
  }
},
    );

    return _database!;
  }

  // Create the food table and seed the initial menu.
  static Future<void> _createDatabase(
    Database db,
    int version,
  ) async {
    await db.execute('''
      CREATE TABLE food_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        price REAL NOT NULL CHECK(price >= 0)
      )
    ''');

    final foods = [
      {'name': 'Original Recipe Chicken', 'price': 4.99},
      {'name': 'Zinger Sandwich', 'price': 7.99},
      {'name': 'Big Crunch Sandwich', 'price': 8.49},
      {'name': 'Popcorn Chicken', 'price': 6.49},
      {'name': 'Chicken Tenders', 'price': 7.49},
      {'name': 'Hot Wings', 'price': 6.99},
      {'name': 'Chicken Wrap', 'price': 5.99},
      {'name': 'Chicken Bucket', 'price': 24.99},
      {'name': 'Boneless Bucket', 'price': 22.99},
      {'name': 'Family Feast', 'price': 34.99},
      {'name': 'Regular Fries', 'price': 3.49},
      {'name': 'Large Fries', 'price': 5.49},
      {'name': 'Gravy', 'price': 2.49},
      {'name': 'Coleslaw', 'price': 3.49},
      {'name': 'Mashed Potatoes', 'price': 3.99},
      {'name': 'Mac and Cheese', 'price': 4.49},
      {'name': 'Pepsi', 'price': 2.49},
      {'name': 'Diet Pepsi', 'price': 2.49},
      {'name': 'Bottled Water', 'price': 1.99},
      {'name': 'Chocolate Cookie', 'price': 1.49},
    ];

    final batch = db.batch();

    for (final food in foods) {
      batch.insert('food_items', food);
    }

    await batch.commit(noResult: true);
    await _createOrderTable(db);
  }

  // Retrieve all food items from the database.
  static Future<List<Map<String, dynamic>>> getFoodItems() async {
    final db = await database;
    return db.query('food_items', orderBy: 'id ASC');
  }

  // Create the table for saved order plans.
  static Future<void> _createOrderTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS order_plans (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        order_date TEXT NOT NULL,
        budget_cents INTEGER NOT NULL,
        total_cents INTEGER NOT NULL,
        items TEXT NOT NULL,
        CHECK(budget_cents > 0),
        CHECK(total_cents >= 0),
        CHECK(total_cents <= budget_cents)
      )
    ''');
  }

  // Save an order plan to the database.
  static Future<int> saveOrderPlan({
    required String date,
    required int budgetCents,
    required int totalCents,
    required String items,
  }) async {
    final db = await database;

    return db.insert('order_plans', {
      'order_date': date,
      'budget_cents': budgetCents,
      'total_cents': totalCents,
      'items': items,
    });
  }

  // Retrieve saved orders, optionally filtered by date.
  static Future<List<Map<String, dynamic>>> getOrderPlans({
    String? date,
  }) async {
    final db = await database;

    return db.query(
      'order_plans',
      where: date == null ? null : 'order_date = ?',
      whereArgs: date == null ? null : [date],
      orderBy: 'order_date DESC, id DESC',
    );
  }

  // Add a new food item.
  static Future<int> addFoodItem(
    String name,
    double price,
  ) async {
    final db = await database;

    return db.insert('food_items', {
      'name': name,
      'price': price,
    });
  }

  // Update an existing food item.
  static Future<int> updateFoodItem(
    int id,
    String name,
    double price,
  ) async {
    final db = await database;

    return db.update(
      'food_items',
      {
        'name': name,
        'price': price,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // Delete a food item.
  static Future<int> deleteFoodItem(int id) async {
    final db = await database;

    return db.delete(
      'food_items',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // Update an existing order plan.
  static Future<int> updateOrderPlan({
    required int id,
    required String date,
    required int budgetCents,
    required int totalCents,
    required String items,
  }) async {
    final db = await database;

    return db.update(
      'order_plans',
      {
        'order_date': date,
        'budget_cents': budgetCents,
        'total_cents': totalCents,
        'items': items,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // Delete an existing order plan.
  static Future<int> deleteOrderPlan(int id) async {
    final db = await database;

    return db.delete(
      'order_plans',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

}
