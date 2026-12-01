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

class OrderPlanItem {
  final int? id;
  final int? orderPlanId;
  final int? foodItemId;
  final String name;
  final double price;
  final String category;

  OrderPlanItem({
    this.id,
    this.orderPlanId,
    this.foodItemId,
    required this.name,
    required this.price,
    required this.category,
  });

  factory OrderPlanItem.fromMap(Map<String, dynamic> map) {
    return OrderPlanItem(
      id: map['id'],
      orderPlanId: map['order_plan_id'],
      foodItemId: map['food_item_id'],
      name: map['name'],
      price: (map['price'] as num).toDouble(),
      category: map['category'],
    );
  }
}

class OrderPlan {
  final int? id;
  final String date;
  final double targetCost;
  final double totalCost;
  final List<OrderPlanItem> items;

  OrderPlan({
    this.id,
    required this.date,
    required this.targetCost,
    required this.totalCost,
    required this.items,
  });

  factory OrderPlan.fromMap(Map<String, dynamic> map, List<OrderPlanItem> items) {
    return OrderPlan(
      id: map['id'],
      date: map['date'],
      targetCost: (map['target_cost'] as num).toDouble(),
      totalCost: (map['total_cost'] as num).toDouble(),
      items: items,
    );
  }
}

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('don_cherrys.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 1,
      onCreate: _createDB,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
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

    await db.execute('''
      CREATE TABLE order_plans(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        date TEXT NOT NULL,
        target_cost REAL NOT NULL,
        total_cost REAL NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE order_plan_items(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        order_plan_id INTEGER NOT NULL,
        food_item_id INTEGER,
        name TEXT NOT NULL,
        price REAL NOT NULL,
        category TEXT NOT NULL,
        FOREIGN KEY (order_plan_id) REFERENCES order_plans (id) ON DELETE CASCADE
      )
    ''');

    // Seed 22 Don Cherry's Sports Grill themed food items
    final List<Map<String, dynamic>> initialItems = [
      {'name': 'Grapes Signature Bacon Burger', 'price': 14.99, 'category': 'Burgers'},
      {'name': 'Penalty Box Loaded Poutine', 'price': 10.99, 'category': 'Appetizers'},
      {'name': "Coach's Buffalo Wings (12pc)", 'price': 16.50, 'category': 'Wings'},
      {'name': 'Hat Trick Pepperoni Pizza', 'price': 17.99, 'category': 'Pizza'},
      {'name': 'Blue Line Crispy Chicken Tacos', 'price': 13.49, 'category': 'Mexican'},
      {'name': 'Rookie Slider Combo (3pcs)', 'price': 12.99, 'category': 'Burgers'},
      {'name': 'Stanley Cup Steak Sandwich', 'price': 21.99, 'category': 'Grill'},
      {'name': 'Overtime Onion Rings Basket', 'price': 8.99, 'category': 'Sides'},
      {'name': 'Classic Caesar Salad', 'price': 11.99, 'category': 'Salads'},
      {'name': 'Zamboni Garlic Shrimp Pasta', 'price': 18.50, 'category': 'Pasta'},
      {'name': 'Enforcer Double Bacon Burger', 'price': 16.49, 'category': 'Burgers'},
      {'name': 'Ice Rink Loaded Nachos', 'price': 15.99, 'category': 'Appetizers'},
      {'name': 'Puck Drop Teriyaki Chicken Bowl', 'price': 14.99, 'category': 'Bowls'},
      {'name': 'Checkers Veggie Wrap', 'price': 11.49, 'category': 'Wraps'},
      {'name': "Coach's Draft Beer (Pint)", 'price': 7.50, 'category': 'Beverages'},
      {'name': 'Hockey Night Strawberry Smoothie', 'price': 6.99, 'category': 'Beverages'},
      {'name': 'Grapes Chocolate Lava Brownie', 'price': 8.50, 'category': 'Desserts'},
      {'name': 'Playoff New York Cheesecake', 'price': 9.25, 'category': 'Desserts'},
      {'name': 'Golden Jet Crispy Fries', 'price': 7.99, 'category': 'Sides'},
      {'name': 'MVP Grilled Salmon Fillet', 'price': 22.99, 'category': 'Seafood'},
      {'name': 'All-Star Beef Burrito Supreme', 'price': 13.99, 'category': 'Mexican'},
      {'name': 'Referee Jalapeno Poppers', 'price': 9.99, 'category': 'Appetizers'},
    ];

    for (var item in initialItems) {
      await db.insert('food_items', item);
    }
  }

  // Feature #5: Add, Update, Delete Food Items
  Future<List<FoodItem>> getFoodItems() async {
    final db = await instance.database;
    final result = await db.query('food_items', orderBy: 'name ASC');
    return result.map((json) => FoodItem.fromMap(json)).toList();
  }

  Future<int> insertFoodItem(FoodItem item) async {
    final db = await instance.database;
    return await db.insert('food_items', item.toMap());
  }

  Future<int> updateFoodItem(FoodItem item) async {
    final db = await instance.database;
    return await db.update(
      'food_items',
      item.toMap(),
      where: 'id = ?',
      whereArgs: [item.id],
    );
  }

  Future<int> deleteFoodItem(int id) async {
    final db = await instance.database;
    return await db.delete(
      'food_items',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // Feature #3 & #4 & #5: Order Plan CRUD & Query
  Future<int> saveOrderPlan(String date, double targetCost, double totalCost, List<FoodItem> selectedItems) async {
    final db = await instance.database;
    final planId = await db.insert('order_plans', {
      'date': date,
      'target_cost': targetCost,
      'total_cost': totalCost,
    });
    for (var item in selectedItems) {
      await db.insert('order_plan_items', {
        'order_plan_id': planId,
        'food_item_id': item.id,
        'name': item.name,
        'price': item.price,
        'category': item.category,
      });
    }
    return planId;
  }

  Future<int> updateOrderPlan(int id, String date, double targetCost, double totalCost, List<FoodItem> selectedItems) async {
    final db = await instance.database;
    await db.update(
      'order_plans',
      {'date': date, 'target_cost': targetCost, 'total_cost': totalCost},
      where: 'id = ?',
      whereArgs: [id],
    );
    await db.delete('order_plan_items', where: 'order_plan_id = ?', whereArgs: [id]);
    for (var item in selectedItems) {
      await db.insert('order_plan_items', {
        'order_plan_id': id,
        'food_item_id': item.id,
        'name': item.name,
        'price': item.price,
        'category': item.category,
      });
    }
    return id;
  }

  Future<OrderPlan?> getOrderPlanByDate(String date) async {
    final db = await instance.database;
    final planResult = await db.query('order_plans', where: 'date = ?', whereArgs: [date]);
    if (planResult.isEmpty) return null;

    final planMap = planResult.first;
    final planId = planMap['id'] as int;

    final itemsResult = await db.query('order_plan_items', where: 'order_plan_id = ?', whereArgs: [planId]);
    final items = itemsResult.map((m) => OrderPlanItem.fromMap(m)).toList();

    return OrderPlan.fromMap(planMap, items);
  }

  Future<List<OrderPlan>> getAllOrderPlans() async {
    final db = await instance.database;
    final planResults = await db.query('order_plans', orderBy: 'date DESC');
    List<OrderPlan> plans = [];
    for (var planMap in planResults) {
      final planId = planMap['id'] as int;
      final itemsResult = await db.query('order_plan_items', where: 'order_plan_id = ?', whereArgs: [planId]);
      final items = itemsResult.map((m) => OrderPlanItem.fromMap(m)).toList();
      plans.add(OrderPlan.fromMap(planMap, items));
    }
    return plans;
  }

  Future<int> deleteOrderPlan(int id) async {
    final db = await instance.database;
    return await db.delete('order_plans', where: 'id = ?', whereArgs: [id]);
  }
}
