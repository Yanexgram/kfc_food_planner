
import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'database_helper.dart';

class OrderHistoryPage extends StatefulWidget {
  const OrderHistoryPage({super.key});

  @override
  State<OrderHistoryPage> createState() =>
      _OrderHistoryPageState();
}

class _OrderHistoryPageState extends State<OrderHistoryPage> {
  String? _searchDate;

  late Future<List<Map<String, dynamic>>> _orders;

  @override
  void initState() {
    super.initState();
    _orders = DatabaseHelper.getOrderPlans();
  }

  String _money(num cents) {
    return '\$${(cents / 100).toStringAsFixed(2)}';
  }

  void _refreshOrders() {
    setState(() {
      _orders = DatabaseHelper.getOrderPlans(
        date: _searchDate,
      );
    });
  }

  Future<void> _searchByDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );

    if (date != null && mounted) {
      _searchDate = date.toIso8601String().split('T')[0];
      _refreshOrders();
    }
  }

  void _showAllOrders() {
    _searchDate = null;
    _refreshOrders();
  } 

  // Confirm and delete a saved order.
  Future<void> _deleteOrder(
    Map<String, dynamic> order,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Order'),
        content: Text('Delete order #${order['id']}?'),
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
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await DatabaseHelper.deleteOrderPlan(
        order['id'] as int,
      );

      if (!mounted) return;

      _refreshOrders();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Order deleted successfully!'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Delete failed: $e')),
      );
    }
  }

  // Edit the date, budget and food selection of an order.
  Future<void> _editOrder(
    Map<String, dynamic> order,
  ) async {
    DateTime date = DateTime.parse(
      order['order_date'] as String,
    );

    String budget =
        (order['budget_cents'] / 100).toStringAsFixed(2);

    final originalItems =
        jsonDecode(order['items'] as String) as List;

    final foods = await DatabaseHelper.getFoodItems();

    if (!mounted) return;

    final selected = <int, Map<String, dynamic>>{
      for (final item in originalItems)
        item['id'] as int:
            Map<String, dynamic>.from(item),
    };

    final available = <int, Map<String, dynamic>>{
      for (final food in foods)
        food['id'] as int: food,
      ...selected,
    };

    int totalCents() {
      return selected.values.fold<int>(
        0,
        (sum, item) =>
            sum + ((item['price'] as num) * 100).round(),
      );
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Edit Order Plan'),
              content: SizedBox(
                width: double.maxFinite,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextFormField(
                        initialValue: budget,
                        keyboardType:
                            const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Daily budget',
                          prefixText: '\$',
                        ),
                        onChanged: (value) {
                          budget = value;
                        },
                      ),

                      TextButton.icon(
                        icon: const Icon(Icons.calendar_today),
                        label: Text(
                          date.toIso8601String().split('T')[0],
                        ),
                        onPressed: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: date,
                            firstDate: DateTime(2020),
                            lastDate: DateTime(2100),
                          );

                          if (picked != null &&
                              context.mounted) {
                            setDialogState(() {
                              date = picked;
                            });
                          }
                        },
                      ),

                      Text('Total: ${_money(totalCents())}'),

                      const Divider(),

                      for (final food in available.values)
                        CheckboxListTile(
                          title: Text(food['name'].toString()),
                          subtitle: Text(
                            _money(
                              ((food['price'] as num) * 100)
                                  .round(),
                            ),
                          ),
                          value: selected.containsKey(
                            food['id'],
                          ),
                          onChanged: (checked) {
                            setDialogState(() {
                              final id = food['id'] as int;

                              if (checked == true) {
                                selected[id] = food;
                              } else {
                                selected.remove(id);
                              }
                            });
                          },
                        ),
                    ],
                  ),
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
                    final amount = double.tryParse(budget);

                    if (amount == null ||
                        !amount.isFinite ||
                        amount <= 0 ||
                        amount > 1000000 ||
                        selected.isEmpty ||
                        totalCents() > (amount * 100).round()) {
                      ScaffoldMessenger.of(this.context)
                          .showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Check budget and selected items.',
                          ),
                        ),
                      );
                      return;
                    }

                    Navigator.pop(dialogContext, true);
                  },
                  child: const Text('Save Changes'),
                ),
              ],
            );
          },
        );
      },
    );

    if (confirmed != true || !mounted) return;

    try {
      await DatabaseHelper.updateOrderPlan(
        id: order['id'] as int,
        date: date.toIso8601String().split('T')[0],
        budgetCents: (double.parse(budget) * 100).round(),
        totalCents: totalCents(),
        items: jsonEncode(selected.values.toList()),
      );

      if (!mounted) return;

      _refreshOrders();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Order updated successfully!'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Update failed: $e')),
      );
    }
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Order History'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _searchByDate,
                    icon: const Icon(Icons.search),
                    label: const Text('Search by Date'),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton(
                  onPressed: _showAllOrders,
                  child: const Text('Show All'),
                ),
              ],
            ),
          ),

          if (_searchDate != null)
            Padding(
              padding: const EdgeInsets.all(8),
              child: Text('Orders for: $_searchDate'),
            ),

          Expanded(
            child: FutureBuilder<List<Map<String, dynamic>>>(
              future: _orders,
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

                final orders = snapshot.data ?? [];

                if (orders.isEmpty) {
                  return const Center(
                    child: Text('No orders found'),
                  );
                }

                return ListView.builder(
                  itemCount: orders.length,
                  itemBuilder: (context, index) {
                    final order = orders[index];

                    final items = jsonDecode(
                      order['items'] as String,
                    ) as List;

                    return Card(
                      margin: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      child: ExpansionTile(
                        leading: const Icon(
                          Icons.receipt_long,
                          color: Color(0xFFE4002B),
                        ),
                        title: Text(
                          'Order #${order['id']}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        subtitle: Text(
                          'Date: ${order['order_date']}\n'
                          'Budget: ${_money(order['budget_cents'])}',
                        ),
                        trailing: Text(
                          _money(order['total_cents']),
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        children: [
                          for (final item in items)
                            ListTile(
                              title: Text(
                                item['name'].toString(),
                              ),
                              trailing: Text(
                                '\$${(item['price'] as num).toStringAsFixed(2)}',
                              ),
                            ),

                          Padding(
                            padding: const EdgeInsets.all(12),
                            child: Text(
                              'Remaining: ${_money(order['budget_cents'] - order['total_cents'])}',
                            ),
                          ),

                          Row(
                            mainAxisAlignment:
                                MainAxisAlignment.spaceEvenly,
                            children: [
                              TextButton.icon(
                                onPressed: () =>
                                    _editOrder(order),
                                icon: const Icon(Icons.edit),
                                label: const Text('Edit Order'),
                              ),
                              TextButton.icon(
                                onPressed: () =>
                                    _deleteOrder(order),
                                icon: const Icon(
                                  Icons.delete,
                                  color: Colors.red,
                                ),
                                label: const Text('Delete Order'),
                              ),
                            ],
                          ),

                        ],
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
