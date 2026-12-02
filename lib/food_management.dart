
import 'package:material_ui/material_ui.dart';
import 'database_helper.dart';

class FoodManagementPage extends StatefulWidget {
  const FoodManagementPage({super.key});

  @override
  State<FoodManagementPage> createState() =>
      _FoodManagementPageState();
}

class _FoodManagementPageState
    extends State<FoodManagementPage> {

  late Future<List<Map<String, dynamic>>> _foods;

  @override
  void initState() {
    super.initState();
    _foods = DatabaseHelper.getFoodItems();
  }

  // Reload the menu after a database operation.
  void _refresh() {
    setState(() {
      _foods = DatabaseHelper.getFoodItems();
    });
  }

  void _message(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  // Display a dialog for adding or editing food.
  Future<void> _editFood(
    [Map<String, dynamic>? food]
  ) async {
    String name = food?['name']?.toString() ?? '';
    String price = food?['price']?.toString() ?? '';

    final formKey = GlobalKey<FormState>();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(
            food == null ? 'Add Food Item' : 'Edit Food Item',
          ),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  initialValue: name,
                  decoration: const InputDecoration(
                    labelText: 'Food name',
                  ),
                  onChanged: (value) => name = value,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Enter a food name';
                    }
                    return null;
                  },
                ),
                TextFormField(
                  initialValue: price,
                  keyboardType:
                      const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Price',
                    prefixText: '\$',
                  ),
                  onChanged: (value) => price = value,
                  validator: (value) {
                    final amount = double.tryParse(value ?? '');

                    if (amount == null ||
                        !amount.isFinite ||
                        amount <= 0 ||
                        amount > 1000000) {
                      return 'Enter a valid price';
                    }

                    return null;
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                if (formKey.currentState!.validate()) {
                  Navigator.pop(dialogContext, true);
                }
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    final amount =
        (double.parse(price) * 100).round() / 100;

    try {
      if (food == null) {
        await DatabaseHelper.addFoodItem(
          name.trim(),
          amount,
        );
      } else {
        await DatabaseHelper.updateFoodItem(
          food['id'] as int,
          name.trim(),
          amount,
        );
      }

      if (!mounted) return;

      _refresh();

      _message(
        food == null
            ? 'Food item added successfully!'
            : 'Food item updated successfully!',
      );
    } catch (e) {
      if (!mounted) return;
      _message('Operation failed: $e');
    }
  }

  // Confirm and delete a food item.
  Future<void> _deleteFood(
    Map<String, dynamic> food,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Food Item'),
          content: Text(
            'Delete ${food['name']}?',
          ),
          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () =>
                  Navigator.pop(dialogContext, true),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    try {
      await DatabaseHelper.deleteFoodItem(
        food['id'] as int,
      );

      if (!mounted) return;

      _refresh();
      _message('Food item deleted successfully!');
    } catch (e) {
      if (!mounted) return;
      _message('Unable to delete food: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Manage Food Items'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _editFood(),
        backgroundColor: const Color(0xFFE4002B),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Add Food'),
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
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
            padding: const EdgeInsets.only(bottom: 90),
            itemCount: foods.length,
            itemBuilder: (context, index) {
              final food = foods[index];

              return Card(
                margin: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 5,
                ),
                child: ListTile(
                  leading: const Icon(
                    Icons.fastfood,
                    color: Color(0xFFE4002B),
                  ),
                  title: Text(food['name'].toString()),
                  subtitle: Text(
                    '\$${(food['price'] as num).toStringAsFixed(2)}',
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit),
                        tooltip: 'Edit food',
                        onPressed: () => _editFood(food),
                      ),
                      IconButton(
                        icon: const Icon(
                          Icons.delete,
                          color: Colors.red,
                        ),
                        tooltip: 'Delete food',
                        onPressed: () => _deleteFood(food),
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
