import 'package:flutter/material.dart';

class DeliveryMap extends StatelessWidget {
  final double height;

  const DeliveryMap({
    Key? key,
    this.height = 300,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: Colors.grey[200],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey[400]!),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Map placeholder
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.map, size: 48, color: Colors.grey[400]),
              const SizedBox(height: 12),
              Text(
                'Map akan ditampilkan di sini',
                style: TextStyle(color: Colors.grey[600]),
              ),
            ],
          ),
          // Marker
          Positioned(
            top: 50,
            right: 50,
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.blue,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.location_on,
                      color: Colors.white, size: 20),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Anda',
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
          // Destination marker
          Positioned(
            bottom: 50,
            left: 50,
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.red,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.location_on,
                      color: Colors.white, size: 20),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Tujuan',
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
