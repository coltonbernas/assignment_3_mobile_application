import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class FoodItem {
  final int? id;
  final String name;
  final double price;
  final String category;

  FoodItem({
    this.id,
    required this.name,
    required this.price,
    required this.category,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'price': price,
      'category': category,
    };
  }

  factory FoodItem.fromMap(Map<String, dynamic> map) {
    return FoodItem(
      id: map['id'],
      name: map['name'],
      price: (map['price'] as num).toDouble(),
      category: map['category'],
    );
  }
}

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('food_2_go.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 1,
      onCreate: _createDB,
    );
  }

  Future _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE food_items(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        price REAL NOT NULL,
        category TEXT NOT NULL
      )
    ''');

    // Seed 22 food items and cost pairs for Food 2 Go (Feature #1)
    final List<Map<String, dynamic>> initialItems = [
      {'name': 'Cheeseburger', 'price': 8.99, 'category': 'Burgers'},
      {'name': 'Pepperoni Pizza', 'price': 14.99, 'category': 'Pizza'},
      {'name': 'Crispy Chicken Tacos', 'price': 10.49, 'category': 'Mexican'},
      {'name': 'California Sushi Roll', 'price': 12.99, 'category': 'Sushi'},
      {'name': 'Classic Caesar Salad', 'price': 7.99, 'category': 'Salads'},
      {'name': 'Creamy Fettuccine Alfredo', 'price': 13.50, 'category': 'Pasta'},
      {'name': 'BBQ Pork Ribs', 'price': 18.99, 'category': 'Grill'},
      {'name': 'Spicy Buffalo Wings', 'price': 9.99, 'category': 'Appetizers'},
      {'name': 'Margherita Pizza', 'price': 12.99, 'category': 'Pizza'},
      {'name': 'Double Bacon Burger', 'price': 11.49, 'category': 'Burgers'},
      {'name': 'Loaded Nachos Supreme', 'price': 8.50, 'category': 'Mexican'},
      {'name': 'Teriyaki Chicken Bowl', 'price': 11.99, 'category': 'Bowls'},
      {'name': 'Garlic Butter Shrimp Pasta', 'price': 15.49, 'category': 'Pasta'},
      {'name': 'Veggie Delight Wrap', 'price': 7.49, 'category': 'Wraps'},
      {'name': 'Iced Caramel Macchiato', 'price': 4.99, 'category': 'Beverages'},
      {'name': 'Fresh Strawberry Smoothie', 'price': 5.50, 'category': 'Beverages'},
      {'name': 'Classic Chocolate Brownie', 'price': 4.50, 'category': 'Desserts'},
      {'name': 'New York Cheesecake', 'price': 6.50, 'category': 'Desserts'},
      {'name': 'French Fries with Dip', 'price': 4.25, 'category': 'Sides'},
      {'name': 'Onion Rings Basket', 'price': 4.99, 'category': 'Sides'},
      {'name': 'Grilled Salmon Fillet', 'price': 16.99, 'category': 'Seafood'},
      {'name': 'Beef Burrito Supreme', 'price': 10.99, 'category': 'Mexican'},
    ];

    for (var item in initialItems) {
      await db.insert('food_items', item);
    }
  }

  Future<List<FoodItem>> getFoodItems() async {
    final db = await instance.database;
    final result = await db.query('food_items');
    return result.map((json) => FoodItem.fromMap(json)).toList();
  }
}
