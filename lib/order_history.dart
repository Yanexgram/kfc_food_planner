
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
