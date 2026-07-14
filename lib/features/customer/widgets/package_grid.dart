import 'package:flutter/material.dart';
import '../../../models/package_model.dart';

class PackageGrid extends StatelessWidget {
  final List<PackageModel> packages;
  final Function(PackageModel, int) onPackageSelected;

  const PackageGrid({
    super.key,
    required this.packages,
    required this.onPackageSelected,
  });

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.9,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
      ),
      itemCount: packages.length,
      itemBuilder: (context, index) {
        final package = packages[index];
        return _PackageCard(
          package: package,
          onSelected: (quantity) => onPackageSelected(package, quantity),
        );
      },
    );
  }
}

class _PackageCard extends StatefulWidget {
  final PackageModel package;
  final Function(int) onSelected;

  const _PackageCard({
    super.key,
    required this.package,
    required this.onSelected,
  });

  @override
  State<_PackageCard> createState() => __PackageCardState();
}

class __PackageCardState extends State<_PackageCard> {
  int _quantity = 0;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              children: [
                const Icon(Icons.water_drop, size: 40, color: Colors.blue),
                const SizedBox(height: 8),
                Text(
                  widget.package.name,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(
                  widget.package.volume,
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ],
            ),
            Column(
              children: [
                Text(
                  'Rp ${widget.package.price}',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.green,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.remove, size: 18),
                      onPressed: () {
                        if (_quantity > 0) {
                          setState(() => _quantity--);
                        }
                      },
                    ),
                    Text('$_quantity'),
                    IconButton(
                      icon: const Icon(Icons.add, size: 18),
                      onPressed: () {
                        setState(() => _quantity++);
                        widget.onSelected(_quantity);
                      },
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
