import 'food_management.dart';
import 'order_history.dart';
import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'database_helper.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'KFC Food Planner',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFE4002B),
        ),
        scaffoldBackgroundColor: const Color(0xFFF8F8F8),
        useMaterial3: true,
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFFE4002B),
          foregroundColor: Colors.white,
          centerTitle: true,
        ),
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late Future<List<Map<String, dynamic>>> _foods;

  final TextEditingController _budgetController =
      TextEditingController();

  final Map<int, Map<String, dynamic>> _selectedFoods = {};

  DateTime _selectedDate = DateTime.now();

  int _budgetCents = 0;

  // Calculate the total cost of selected items.
  int get _totalCents {
    return _selectedFoods.values.fold<int>(
      0,
      (sum, food) =>
          sum + ((food['price'] as num) * 100).round(),
    );
  }

  String _money(int cents) {
    return '\$${(cents / 100).toStringAsFixed(2)}';
  }

  @override
  void initState() {
    super.initState();
    _foods = DatabaseHelper.getFoodItems();
  }

  @override
  void dispose() {
    _budgetController.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }


  // Validate and save the current order plan.
  Future<void> _saveOrder() async {
    if (_budgetCents <= 0) {
      _showMessage('Please set a daily budget.');
      return;
    }

    if (_selectedFoods.isEmpty) {
      _showMessage('Please select at least one food item.');
      return;
    }

    if (_totalCents > _budgetCents) {
      _showMessage('Order exceeds the budget.');
      return;
    }

    try {
      await DatabaseHelper.saveOrderPlan(
        date: _selectedDate.toIso8601String().split('T')[0],
        budgetCents: _budgetCents,
        totalCents: _totalCents,
        items: jsonEncode(_selectedFoods.values.toList()),
      );

      if (!mounted) return;

      setState(() {
        _selectedFoods.clear();
      });

      _showMessage('Order plan saved successfully!');
    } catch (e) {
      if (!mounted) return;
      _showMessage('Unable to save order: $e');
    }
  }


  // Validate and apply the user's daily budget.
  void _setBudget() {
    final amount =
        double.tryParse(_budgetController.text.trim());

    if (amount == null ||
        !amount.isFinite ||
        amount <= 0 ||
        amount > 1000000) {
      _showMessage('Enter a valid positive budget.');
      return;
    }

    final cents = (amount * 100).round();

    if (cents <= 0 || cents < _totalCents) {
      _showMessage(
        'Budget cannot be below the selected total.',
      );
      return;
    }

    setState(() {
      _budgetCents = cents;
    });

    _showMessage('Daily budget updated.');
  }

  // Open the calendar and update the selected date.
  Future<void> _pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );

    if (date != null && mounted) {
      setState(() {
        _selectedDate = date;
      });
    }
  }

  // Select or remove food while enforcing the budget.
  void _toggleFood(Map<String, dynamic> food) {
    final id = food['id'] as int;
    final priceCents =
        ((food['price'] as num) * 100).round();

    if (_selectedFoods.containsKey(id)) {
      setState(() {
        _selectedFoods.remove(id);
      });
      return;
    }

    if (_budgetCents <= 0) {
      _showMessage('Please set your daily budget first.');
      return;
    }

    if (_totalCents + priceCents > _budgetCents) {
      _showMessage('Cannot select item: budget exceeded!');
      return;
    }

    setState(() {
      _selectedFoods[id] = food;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
   
      appBar: AppBar(
        title: const Text('KFC Food Planner'),
        actions: [
          IconButton(
            icon: const Icon(Icons.history),
            tooltip: 'Order History',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) =>
                      const OrderHistoryPage(),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            tooltip: 'Manage Food Items',
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) =>
                      const FoodManagementPage(),
                ),
              );

              if (!mounted) return;

              setState(() {
                _selectedFoods.clear();
                _foods = DatabaseHelper.getFoodItems();
              });
            },
          ),
        ],
      ),

      body: Column(
        children: [
          Container(
            width: double.infinity,
            color: const Color(0xFFE4002B),
            padding: const EdgeInsets.all(12),
            child: const Text(
              'KFC MENU',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: 26,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _budgetController,
                        keyboardType:
                            const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Daily budget',
                          prefixText: '\$',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      onPressed: _setBudget,
                      child: const Text('Set'),
                    ),
                  ],
                ),

                const SizedBox(height: 8),

                OutlinedButton.icon(
                  onPressed: _pickDate,
                  icon: const Icon(Icons.calendar_today),
                  label: Text(
                    'Date: ${_selectedDate.toIso8601String().split('T')[0]}',
                  ),
                ),

                const SizedBox(height: 8),

                Row(
                  mainAxisAlignment:
                      MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Budget: ${_money(_budgetCents)}'),
                    Text(
                      'Total: ${_money(_totalCents)}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 8),

                LinearProgressIndicator(
                  value: _budgetCents > 0
                      ? _totalCents / _budgetCents
                      : 0,
                  color: const Color(0xFFE4002B),
                ),

                const SizedBox(height: 6),

                Text(
                  'Remaining: ${_money(_budgetCents - _totalCents)}',
                ),
                const SizedBox(height: 8),

SizedBox(
  width: double.infinity,
  child: ElevatedButton.icon(
    onPressed: _saveOrder,
    icon: const Icon(Icons.save),
    label: const Text('Save Order Plan'),
    style: ElevatedButton.styleFrom(
      backgroundColor: const Color(0xFFE4002B),
      foregroundColor: Colors.white,
    ),
  ),
),
              ],
            ),
          ),

          Expanded(
            child: FutureBuilder<List<Map<String, dynamic>>>(
              future: _foods,
              builder: (context, snapshot) {
                if (snapshot.connectionState ==
                    ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Text('Error: ${snapshot.error}'),
                  );
                }

                final foods = snapshot.data ?? [];

                if (foods.isEmpty) {
                  return const Center(
                    child: Text('No food items available'),
                  );
                }

                return ListView.builder(
                  itemCount: foods.length,
                  itemBuilder: (context, index) {
                    final food = foods[index];
                    final id = food['id'] as int;

                    return Card(
                      margin: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 5,
                      ),
                      child: CheckboxListTile(
                        value: _selectedFoods.containsKey(id),
                        onChanged: (_) => _toggleFood(food),
                        secondary: const Icon(
                          Icons.fastfood,
                          color: Color(0xFFE4002B),
                        ),
                        title: Text(food['name'].toString()),
                        subtitle: Text(
                          '\$${(food['price'] as num).toStringAsFixed(2)}',
                        ),
                      ),
                    );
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
