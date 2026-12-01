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
      title: "Don Cherry's Sports Grill",
      theme: ThemeData(
        brightness: Brightness.dark,
        colorScheme: ColorScheme.dark(
          primary: Colors.red.shade600,
          onPrimary: Colors.white,
          secondary: Colors.redAccent,
          surface: const Color(0xFF121212),
        ),
        scaffoldBackgroundColor: Colors.black,
        cardColor: const Color(0xFF1E1E1E),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.black,
          foregroundColor: Colors.red,
          elevation: 4,
        ),
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: Colors.black,
          indicatorColor: Colors.red.shade900,
          labelTextStyle: WidgetStateProperty.all(
            const TextStyle(color: Colors.white70, fontWeight: FontWeight.bold),
          ),
          iconTheme: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return const IconThemeData(color: Colors.white);
            }
            return const IconThemeData(color: Colors.redAccent);
          }),
        ),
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
            icon: Icon(Icons.sports_hockey),
            label: 'Locker Menu',
          ),
          NavigationDestination(
            icon: Icon(Icons.calculate),
            label: 'Game Plan',
          ),
          NavigationDestination(
            icon: Icon(Icons.history_edu),
            label: 'Saved Matchups',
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
        backgroundColor: const Color(0xFF1E1E1E),
        title: Text(item == null ? 'Add Hockey Menu Item' : 'Edit Menu Item', style: const TextStyle(color: Colors.redAccent)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(labelText: 'Item Name', labelStyle: TextStyle(color: Colors.white70)),
              style: const TextStyle(color: Colors.white),
            ),
            TextField(
              controller: priceController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Price (\$)', labelStyle: TextStyle(color: Colors.white70)),
              style: const TextStyle(color: Colors.white),
            ),
            TextField(
              controller: categoryController,
              decoration: const InputDecoration(labelText: 'Category', labelStyle: TextStyle(color: Colors.white70)),
              style: const TextStyle(color: Colors.white),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red.shade800, foregroundColor: Colors.white),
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
        title: const Text("Don Cherry's Sports Grill - Menu"),
        actions: [
          IconButton(
            icon: const Icon(Icons.add, color: Colors.redAccent),
            tooltip: 'Add Menu Item',
            onPressed: () => _showFoodDialog(),
          ),
        ],
      ),
      body: FutureBuilder<List<FoodItem>>(
        future: _foodItemsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: Colors.red));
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
                    backgroundColor: Colors.red.shade900,
                    child: const Icon(Icons.sports_bar, color: Colors.white),
                  ),
                  title: Text(
                    item.name,
                    style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                  subtitle: Text('Category: ${item.category}', style: const TextStyle(color: Colors.white70)),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '\$${item.price.toStringAsFixed(2)}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: Colors.greenAccent,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.edit, size: 20, color: Colors.blueAccent),
                        onPressed: () => _showFoodDialog(item: item),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete, size: 20, color: Colors.redAccent),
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
      builder: (context, child) {
        return Theme(
          data: ThemeData.dark().copyWith(
            colorScheme: ColorScheme.dark(
              primary: Colors.red.shade800,
              onPrimary: Colors.white,
              surface: const Color(0xFF1E1E1E),
              onSurface: Colors.white,
            ),
          ),
          child: child!,
        );
      },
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
        const SnackBar(content: Text('Please enter a valid target budget per day.')),
      );
      return;
    }

    if (_selectedItemIds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select at least one menu item.')),
      );
      return;
    }

    final total = _totalCost;
    if (total > targetCost) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Total cost exceeds target budget! Cannot save game plan.')),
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
      SnackBar(content: Text('Game plan saved successfully for $dateStr!')),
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
        title: const Text("Don Cherry's - Game Plan & Budget"),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Colors.red))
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
                              Text('Date: $dateStr', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
                              ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(backgroundColor: Colors.red.shade900, foregroundColor: Colors.white),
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
                              labelText: 'Target Budget Per Day (\$)',
                              labelStyle: TextStyle(color: Colors.white70),
                              border: OutlineInputBorder(),
                            ),
                            style: const TextStyle(color: Colors.white),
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
                                  color: isOverBudget ? Colors.redAccent : Colors.greenAccent,
                                ),
                              ),
                              if (targetCost > 0)
                                Text(
                                  'Target: \$${targetCost.toStringAsFixed(2)}',
                                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                                ),
                            ],
                          ),
                          if (isOverBudget)
                            const Padding(
                              padding: EdgeInsets.only(top: 6.0),
                              child: Text(
                                'Warning: Total cost exceeds target budget!',
                                style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold),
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
                    child: Text('Select Menu Items for Your Game Plan:', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white70)),
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    itemCount: _allFoodItems.length,
                    itemBuilder: (context, index) {
                      final item = _allFoodItems[index];
                      final isSelected = item.id != null && _selectedItemIds.contains(item.id);

                      return CheckboxListTile(
                        activeColor: Colors.red,
                        title: Text(item.name, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                        subtitle: Text('${item.category} - \$${item.price.toStringAsFixed(2)}', style: const TextStyle(color: Colors.white70)),
                        value: isSelected,
                        onChanged: (bool? value) {
                          setState(() {
                            if (value == true) {
                              final newTotal = total + item.price;
                              if (targetCost > 0 && newTotal > targetCost) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Cannot select item: exceeds target budget!')),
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
                      backgroundColor: Colors.red.shade900,
                      foregroundColor: Colors.white,
                    ).wrap(
                      ElevatedButton(
                        onPressed: _saveOrderPlan,
                        child: const Text('Save Game Plan', style: TextStyle(fontSize: 16)),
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
            backgroundColor: const Color(0xFF1E1E1E),
            title: Text('Edit Game Plan (${plan.date})', style: const TextStyle(color: Colors.redAccent)),
            content: SizedBox(
              width: double.maxFinite,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: targetCostController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Target Budget (\$)', labelStyle: TextStyle(color: Colors.white70), border: OutlineInputBorder()),
                    style: const TextStyle(color: Colors.white),
                    onChanged: (_) => setStateDialog(() {}),
                  ),
                  const SizedBox(height: 10),
                  Text('Total: \$${currentTotal.toStringAsFixed(2)}', style: TextStyle(fontWeight: FontWeight.bold, color: isOver ? Colors.redAccent : Colors.greenAccent)),
                  const SizedBox(height: 10),
                  const Text('Select Menu Items:', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white70)),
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
                          activeColor: Colors.red,
                          title: Text(item.name, style: const TextStyle(color: Colors.white)),
                          subtitle: Text('\$${item.price.toStringAsFixed(2)}', style: const TextStyle(color: Colors.white70)),
                          value: isSelected,
                          onChanged: (val) {
                            setStateDialog(() {
                              if (val == true) {
                                if (targetCost > 0 && (currentTotal + item.price) > targetCost) {
                                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                                    const SnackBar(content: Text('Exceeds target budget!')),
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
                child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.red.shade800, foregroundColor: Colors.white),
                onPressed: () async {
                  if (targetCost <= 0 || selectedIds.isEmpty || currentTotal > targetCost) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Invalid target budget or items exceed budget.')),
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
      builder: (context, child) {
        return Theme(
          data: ThemeData.dark().copyWith(
            colorScheme: ColorScheme.dark(
              primary: Colors.red.shade800,
              onPrimary: Colors.white,
              surface: const Color(0xFF1E1E1E),
              onSurface: Colors.white,
            ),
          ),
          child: child!,
        );
      },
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
        title: const Text("Don Cherry's - Saved Matchups"),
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
                      const Text('Query Matchup by Date', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Date: $queryDateStr', style: const TextStyle(fontSize: 16, color: Colors.white70)),
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(backgroundColor: Colors.red.shade900, foregroundColor: Colors.white),
                            onPressed: _pickQueryDate,
                            icon: const Icon(Icons.search, size: 16),
                            label: const Text('Select & Query'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      if (_hasQueried) ...[
                        const Divider(color: Colors.grey),
                        if (_queriedPlan == null)
                          Text(
                            'No game plan found for $queryDateStr.',
                            style: const TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold),
                          )
                        else ...[
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('Matchup Found for ${_queriedPlan!.date}', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.greenAccent)),
                              Row(
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.edit, color: Colors.blueAccent),
                                    onPressed: () => _editPlanDialog(_queriedPlan!),
                                    tooltip: 'Edit Plan',
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete, color: Colors.redAccent),
                                    onPressed: () => _deletePlan(_queriedPlan!.id!),
                                    tooltip: 'Delete Plan',
                                  ),
                                ],
                              ),
                            ],
                          ),
                          Text('Target Budget: \$${_queriedPlan!.targetCost.toStringAsFixed(2)}', style: const TextStyle(color: Colors.white70)),
                          Text('Total Cost: \$${_queriedPlan!.totalCost.toStringAsFixed(2)}', style: const TextStyle(color: Colors.white70)),
                          const SizedBox(height: 6),
                          const Text('Menu Items:', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                          ..._queriedPlan!.items.map((i) => Text('- ${i.name} (\$${i.price.toStringAsFixed(2)})', style: const TextStyle(color: Colors.white70))),
                        ],
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              const Text('All Saved Game Plans (Newest First)', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
              const SizedBox(height: 10),
              FutureBuilder<List<OrderPlan>>(
                future: _allPlansFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator(color: Colors.red));
                  } else if (snapshot.hasError) {
                    return Text('Error: ${snapshot.error}', style: const TextStyle(color: Colors.red));
                  } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
                    return const Text('No saved game plans found.', style: TextStyle(color: Colors.white70));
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
                          title: Text('Date: ${plan.date}', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                          subtitle: Text('Budget: \$${plan.targetCost.toStringAsFixed(2)} | Total: \$${plan.totalCost.toStringAsFixed(2)}', style: const TextStyle(color: Colors.white70)),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.edit, color: Colors.blueAccent),
                                onPressed: () => _editPlanDialog(plan),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete, color: Colors.redAccent),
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
                                  const Text('Selected Menu Items:', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                                  const SizedBox(height: 4),
                                  ...plan.items.map((i) => Text('• ${i.name} (${i.category}) - \$${i.price.toStringAsFixed(2)}', style: const TextStyle(color: Colors.white70))),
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
