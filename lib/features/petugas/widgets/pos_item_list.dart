import 'package:flutter/material.dart';

class POSItemList extends StatelessWidget {
  final List<Map<String, dynamic>> items;
  final VoidCallback? onRemoveItem;

  const POSItemList({
    Key? key,
    required this.items,
    this.onRemoveItem,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return items.isEmpty
        ? const Center(
            child: Text('Keranjang kosong'),
          )
        : ListView.builder(
            itemCount: items.length,
            itemBuilder: (context, index) {
              final item = items[index];
              return ListTile(
                title: Text(item['name']),
                trailing: IconButton(
                  icon: const Icon(Icons.close, size: 18),
                  onPressed: onRemoveItem,
                ),
                subtitle: Text('Rp ${item['price']}'),
              );
            },
          );
  }
}
