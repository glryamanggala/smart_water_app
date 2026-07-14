import 'package:flutter/material.dart';

class TransactionItem extends StatelessWidget {
  final String transactionId;
  final String date;
  final String customer;
  final double amount;
  final String method;
  final List<String> items;

  const TransactionItem({
    Key? key,
    required this.transactionId,
    required this.date,
    required this.customer,
    required this.amount,
    required this.method,
    required this.items,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ExpansionTile(
        title: Text(transactionId,
            style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(date),
        trailing: Text(
          'Rp ${amount.toStringAsFixed(0)}',
          style:
              const TextStyle(fontWeight: FontWeight.bold, color: Colors.green),
        ),
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Customer:'),
                    Text(customer),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Metode:'),
                    Text(method),
                  ],
                ),
                const SizedBox(height: 8),
                const Text('Barang:'),
                ...items.map((item) => Text('• $item')),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
