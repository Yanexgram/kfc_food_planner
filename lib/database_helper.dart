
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
      version: 1,
      onCreate: _createDatabase,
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
  }

  // Retrieve all food items from the database.
  static Future<List<Map<String, dynamic>>> getFoodItems() async {
    final db = await database;
    return db.query('food_items', orderBy: 'id ASC');
  }
}
