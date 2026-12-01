import 'package:flutter/material.dart';
import 'database_helper.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Food 2 Go',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepOrange),
        useMaterial3: true,
      ),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;

  final List<Widget> _screens = [
    const FoodMenuScreen(),
    const OrderPlannerScreen(), // Feature #2
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _screens[_currentIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.restaurant_menu),
            label: 'Menu & CRUD (#5)',
          ),
          NavigationDestination(
            icon: Icon(Icons.add_shopping_cart),
            label: 'Order Planner (#2)',
          ),
        ],
      ),
    );
  }
}

// 1. Food Menu & CRUD Screen (Feature #5)
class FoodMenuScreen extends StatefulWidget {
  const FoodMenuScreen({super.key});

  @override
  State<FoodMenuScreen> createState() => _FoodMenuScreenState();
}

class _FoodMenuScreenState extends State<FoodMenuScreen> {
  late Future<List<FoodItem>> _foodItemsFuture;

  @override
  void initState() {
    super.initState();
    _loadFoodItems();
  }

  void _loadFoodItems() {
    setState(() {
      _foodItemsFuture = DatabaseHelper.instance.getFoodItems();
    });
  }

  void _showFoodDialog({FoodItem? item}) {
    final nameController = TextEditingController(text: item?.name ?? '');
    final priceController = TextEditingController(text: item != null ? item.price.toString() : '');
    final categoryController = TextEditingController(text: item?.category ?? '');

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(item == null ? 'Add New Food Item' : 'Edit Food Item'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(labelText: 'Item Name'),
            ),
            TextField(
              controller: priceController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Price (\$)'),
            ),
            TextField(
              controller: categoryController,
              decoration: const InputDecoration(labelText: 'Category'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final name = nameController.text.trim();
              final price = double.tryParse(priceController.text.trim()) ?? 0.0;
              final category = categoryController.text.trim();

              if (name.isNotEmpty && price > 0 && category.isNotEmpty) {
                if (item == null) {
                  await DatabaseHelper.instance.insertFoodItem(
                    FoodItem(name: name, price: price, category: category),
                  );
                } else {
                  await DatabaseHelper.instance.updateFoodItem(
                    FoodItem(id: item.id, name: name, price: price, category: category),
                  );
                }
                if (!dialogContext.mounted) return;
                Navigator.of(dialogContext).pop();
                _loadFoodItems();
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _deleteItem(int id) async {
    await DatabaseHelper.instance.deleteFoodItem(id);
    _loadFoodItems();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: const Text('Food 2 Go - Menu & CRUD (#5)'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: 'Add Food Item',
            onPressed: () => _showFoodDialog(),
          ),
        ],
      ),
      body: FutureBuilder<List<FoodItem>>(
        future: _foodItemsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          } else if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text('No food items found.'));
          }

          final items = snapshot.data!;

          return ListView.builder(
            itemCount: items.length,
            itemBuilder: (context, index) {
              final item = items[index];
              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: Colors.deepOrange.shade100,
                    child: const Icon(Icons.fastfood, color: Colors.deepOrange),
                  ),
                  title: Text(
                    item.name,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text('Category: ${item.category}'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '\$${item.price.toStringAsFixed(2)}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: Colors.green,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.edit, size: 20, color: Colors.blue),
                        onPressed: () => _showFoodDialog(item: item),
                        tooltip: 'Update Item',
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete, size: 20, color: Colors.red),
                        onPressed: () => _deleteItem(item.id!),
                        tooltip: 'Delete Item',
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

// 2. Order Planner Screen (Feature #2: Target cost, date picker, food selection, budget validation)
class OrderPlannerScreen extends StatefulWidget {
  const OrderPlannerScreen({super.key});

  @override
  State<OrderPlannerScreen> createState() => _OrderPlannerScreenState();
}

class _OrderPlannerScreenState extends State<OrderPlannerScreen> {
  final _targetCostController = TextEditingController();
  DateTime _selectedDate = DateTime.now();
  List<FoodItem> _allFoodItems = [];
  final Set<int> _selectedItemIds = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchFoodItems();
  }

  void _fetchFoodItems() async {
    final items = await DatabaseHelper.instance.getFoodItems();
    setState(() {
      _allFoodItems = items;
      _isLoading = false;
    });
  }

  double get _totalCost {
    double total = 0.0;
    for (var item in _allFoodItems) {
      if (item.id != null && _selectedItemIds.contains(item.id)) {
        total += item.price;
      }
    }
    return total;
  }

  void _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2025),
      lastDate: DateTime(2030),
    );
    if (picked != null) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final dateStr = '${_selectedDate.year}-${_selectedDate.month.toString().padLeft(2, '0')}-${_selectedDate.day.toString().padLeft(2, '0')}';
    final targetCost = double.tryParse(_targetCostController.text.trim()) ?? 0.0;
    final total = _totalCost;
    final isOverBudget = targetCost > 0 && total > targetCost;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: const Text('Food 2 Go - Order Planner (#2)'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Card(
                    elevation: 3,
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('Date: $dateStr', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                              ElevatedButton.icon(
                                onPressed: _pickDate,
                                icon: const Icon(Icons.calendar_today, size: 16),
                                label: const Text('Pick Date'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _targetCostController,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: const InputDecoration(
                              labelText: 'Target Cost Per Day (\$)',
                              border: OutlineInputBorder(),
                            ),
                            onChanged: (val) => setState(() {}),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Selected Total: \$${total.toStringAsFixed(2)}',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: isOverBudget ? Colors.red : Colors.green,
                                ),
                              ),
                              if (targetCost > 0)
                                Text(
                                  'Target: \$${targetCost.toStringAsFixed(2)}',
                                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                                ),
                            ],
                          ),
                          if (isOverBudget)
                            const Padding(
                              padding: EdgeInsets.only(top: 6.0),
                              child: Text(
                                'Warning: Total cost exceeds target cost!',
                                style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text('Select Food Items (Must not exceed target cost):', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    itemCount: _allFoodItems.length,
                    itemBuilder: (context, index) {
                      final item = _allFoodItems[index];
                      final isSelected = item.id != null && _selectedItemIds.contains(item.id);

                      return CheckboxListTile(
                        title: Text(item.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text('${item.category} - \$${item.price.toStringAsFixed(2)}'),
                        value: isSelected,
                        onChanged: (bool? value) {
                          setState(() {
                            if (value == true) {
                              final newTotal = total + item.price;
                              if (targetCost > 0 && newTotal > targetCost) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Cannot select item: exceeds target cost budget!')),
                                );
                              } else {
                                _selectedItemIds.add(item.id!);
                              }
                            } else {
                              _selectedItemIds.remove(item.id!);
                            }
                          });
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
    );
  }
}
