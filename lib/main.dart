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
    const OrderPlannerScreen(), // Feature #2 & #3
    const SavedPlansScreen(),   // Feature #4 & #5 (Query, List, Update, Delete)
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
            label: 'Menu & CRUD',
          ),
          NavigationDestination(
            icon: Icon(Icons.add_shopping_cart),
            label: 'Order Planner',
          ),
          NavigationDestination(
            icon: Icon(Icons.history),
            label: 'Saved Plans (#4)',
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
        title: const Text('Food 2 Go - Menu & CRUD'),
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
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete, size: 20, color: Colors.red),
                        onPressed: () => _deleteItem(item.id!),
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

// 2 & 3. Order Planner & Save Screen (Feature #2 & #3)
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

  void _saveOrderPlan() async {
    final targetCost = double.tryParse(_targetCostController.text.trim()) ?? 0.0;
    if (targetCost <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid target cost per day.')),
      );
      return;
    }

    if (_selectedItemIds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select at least one food item.')),
      );
      return;
    }

    final total = _totalCost;
    if (total > targetCost) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Total cost exceeds target cost! Cannot save plan.')),
      );
      return;
    }

    final selectedItemsList = _allFoodItems
        .where((item) => item.id != null && _selectedItemIds.contains(item.id))
        .toList();

    final dateStr = '${_selectedDate.year}-${_selectedDate.month.toString().padLeft(2, '0')}-${_selectedDate.day.toString().padLeft(2, '0')}';

    await DatabaseHelper.instance.saveOrderPlan(dateStr, targetCost, total, selectedItemsList);

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Order plan saved successfully for $dateStr!')),
    );

    setState(() {
      _selectedItemIds.clear();
      _targetCostController.clear();
    });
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
        title: const Text('Food 2 Go - Order Planner & Save'),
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
                    child: Text('Select Food Items for Your Plan:', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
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
                Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.styleFrom(
                      backgroundColor: Colors.deepOrange,
                      foregroundColor: Colors.white,
                    ).wrap(
                      ElevatedButton(
                        onPressed: _saveOrderPlan,
                        child: const Text('Save Order Plan', style: TextStyle(fontSize: 16)),
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

// 4 & 5. Saved Plans, Query, Update & Delete Screen (Feature #4 & #5)
class SavedPlansScreen extends StatefulWidget {
  const SavedPlansScreen({super.key});

  @override
  State<SavedPlansScreen> createState() => _SavedPlansScreenState();
}

class _SavedPlansScreenState extends State<SavedPlansScreen> {
  late Future<List<OrderPlan>> _allPlansFuture;
  DateTime _queryDate = DateTime.now();
  OrderPlan? _queriedPlan;
  bool _hasQueried = false;

  @override
  void initState() {
    super.initState();
    _loadPlans();
  }

  void _loadPlans() {
    setState(() {
      _allPlansFuture = DatabaseHelper.instance.getAllOrderPlans();
    });
  }

  void _queryByDate() async {
    final dateStr = '${_queryDate.year}-${_queryDate.month.toString().padLeft(2, '0')}-${_queryDate.day.toString().padLeft(2, '0')}';
    final plan = await DatabaseHelper.instance.getOrderPlanByDate(dateStr);
    setState(() {
      _queriedPlan = plan;
      _hasQueried = true;
    });
  }

  void _deletePlan(int id) async {
    await DatabaseHelper.instance.deleteOrderPlan(id);
    _loadPlans();
    if (_hasQueried) {
      _queryByDate();
    }
  }

  void _editPlanDialog(OrderPlan plan) async {
    final targetCostController = TextEditingController(text: plan.targetCost.toString());
    List<FoodItem> allFoodItems = await DatabaseHelper.instance.getFoodItems();
    Set<int> selectedIds = plan.items.map((i) => i.foodItemId).whereType<int>().toSet();

    if (!mounted) return;

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogBuildContext, setStateDialog) {
          double currentTotal = 0;
          for (var item in allFoodItems) {
            if (item.id != null && selectedIds.contains(item.id)) {
              currentTotal += item.price;
            }
          }
          final targetCost = double.tryParse(targetCostController.text) ?? 0.0;
          final isOver = targetCost > 0 && currentTotal > targetCost;

          return AlertDialog(
            title: Text('Edit Order Plan (${plan.date})'),
            content: SizedBox(
              width: double.maxFinite,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: targetCostController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Target Cost (\$)', border: OutlineInputBorder()),
                    onChanged: (_) => setStateDialog(() {}),
                  ),
                  const SizedBox(height: 10),
                  Text('Total: \$${currentTotal.toStringAsFixed(2)}', style: TextStyle(fontWeight: FontWeight.bold, color: isOver ? Colors.red : Colors.green)),
                  const SizedBox(height: 10),
                  const Text('Select Food Items:', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  SizedBox(
                    height: 250,
                    width: double.maxFinite,
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: allFoodItems.length,
                      itemBuilder: (ctx, index) {
                        final item = allFoodItems[index];
                        final isSelected = item.id != null && selectedIds.contains(item.id);
                        return CheckboxListTile(
                          title: Text(item.name),
                          subtitle: Text('\$${item.price.toStringAsFixed(2)}'),
                          value: isSelected,
                          onChanged: (val) {
                            setStateDialog(() {
                              if (val == true) {
                                if (targetCost > 0 && (currentTotal + item.price) > targetCost) {
                                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                                    const SnackBar(content: Text('Exceeds target cost!')),
                                  );
                                } else {
                                  selectedIds.add(item.id!);
                                }
                              } else {
                                selectedIds.remove(item.id!);
                              }
                            });
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () async {
                  if (targetCost <= 0 || selectedIds.isEmpty || currentTotal > targetCost) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Invalid target cost or items exceed target cost.')),
                    );
                    return;
                  }
                  final updatedItemsList = allFoodItems
                      .where((item) => item.id != null && selectedIds.contains(item.id))
                      .toList();

                  await DatabaseHelper.instance.updateOrderPlan(
                    plan.id!,
                    plan.date,
                    targetCost,
                    currentTotal,
                    updatedItemsList,
                  );

                  if (!dialogContext.mounted) return;
                  Navigator.of(dialogContext).pop();
                  _loadPlans();
                  if (_hasQueried) _queryByDate();
                },
                child: const Text('Update Plan'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _pickQueryDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _queryDate,
      firstDate: DateTime(2025),
      lastDate: DateTime(2030),
    );
    if (picked != null) {
      setState(() {
        _queryDate = picked;
      });
      _queryByDate();
    }
  }

  @override
  Widget build(BuildContext context) {
    final queryDateStr = '${_queryDate.year}-${_queryDate.month.toString().padLeft(2, '0')}-${_queryDate.day.toString().padLeft(2, '0')}';

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: const Text('Food 2 Go - Saved Plans & Query (#4)'),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Query Section (Feature #4)
              Card(
                elevation: 3,
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Query Order Plan by Date', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Date: $queryDateStr', style: const TextStyle(fontSize: 16)),
                          ElevatedButton.icon(
                            onPressed: _pickQueryDate,
                            icon: const Icon(Icons.search, size: 16),
                            label: const Text('Select & Query'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      if (_hasQueried) ...[
                        const Divider(),
                        if (_queriedPlan == null)
                          Text(
                            'No order plan found for $queryDateStr.',
                            style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
                          )
                        else ...[
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('Plan Found for ${_queriedPlan!.date}', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green)),
                              Row(
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.edit, color: Colors.blue),
                                    onPressed: () => _editPlanDialog(_queriedPlan!),
                                    tooltip: 'Edit Plan',
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete, color: Colors.red),
                                    onPressed: () => _deletePlan(_queriedPlan!.id!),
                                    tooltip: 'Delete Plan',
                                  ),
                                ],
                              ),
                            ],
                          ),
                          Text('Target Cost: \$${_queriedPlan!.targetCost.toStringAsFixed(2)}'),
                          Text('Total Cost: \$${_queriedPlan!.totalCost.toStringAsFixed(2)}'),
                          const SizedBox(height: 6),
                          const Text('Items:', style: TextStyle(fontWeight: FontWeight.bold)),
                          ..._queriedPlan!.items.map((i) => Text('- ${i.name} (\$${i.price.toStringAsFixed(2)})')),
                        ],
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              const Text('All Saved Order Plans (Newest First)', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              FutureBuilder<List<OrderPlan>>(
                future: _allPlansFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  } else if (snapshot.hasError) {
                    return Text('Error: ${snapshot.error}');
                  } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
                    return const Text('No saved order plans found.');
                  }

                  final plans = snapshot.data!;

                  return ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: plans.length,
                    itemBuilder: (context, index) {
                      final plan = plans[index];
                      return Card(
                        margin: const EdgeInsets.symmetric(vertical: 6),
                        child: ExpansionTile(
                          title: Text('Date: ${plan.date}', style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text('Target: \$${plan.targetCost.toStringAsFixed(2)} | Total: \$${plan.totalCost.toStringAsFixed(2)}'),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.edit, color: Colors.blue),
                                onPressed: () => _editPlanDialog(plan),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete, color: Colors.red),
                                onPressed: () => _deletePlan(plan.id!),
                              ),
                            ],
                          ),
                          children: [
                            Padding(
                              padding: const EdgeInsets.all(12.0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Selected Items:', style: TextStyle(fontWeight: FontWeight.bold)),
                                  const SizedBox(height: 4),
                                  ...plan.items.map((i) => Text('• ${i.name} (${i.category}) - \$${i.price.toStringAsFixed(2)}')),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

extension ElevatedButtonStyling on ButtonStyle {
  Widget wrap(Widget child) {
    return ElevatedButton(
      style: this,
      onPressed: (child as ElevatedButton).onPressed,
      child: child.child,
    );
  }
}
