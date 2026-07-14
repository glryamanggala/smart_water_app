class PackageModel {
  final String id;
  final String name;
  final String volume;
  final int price;
  final String description;
  final int minOrder;
  final bool canDeliver; // ✅ TAMBAHKAN: true jika bisa diantar kurir

  const PackageModel({
    required this.id,
    required this.name,
    required this.volume,
    required this.price,
    required this.description,
    this.minOrder = 1,
    this.canDeliver = true, // Default true
  });

  factory PackageModel.fromJson(Map<String, dynamic> json) => PackageModel(
        id: json['id'] as String? ?? '',
        name: json['name'] as String? ?? '',
        volume: json['volume'] as String? ?? '',
        price: json['price'] as int? ?? 0,
        description: json['description'] as String? ?? '',
        minOrder: json['min_order'] as int? ?? 1,
        canDeliver: json['can_deliver'] as bool? ?? true,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'volume': volume,
        'price': price,
        'description': description,
        'min_order': minOrder,
        'can_deliver': canDeliver,
      };
}

class PackageData {
  static const List<PackageModel> packages = [
    PackageModel(
      id: '1',
      name: 'Paket 1',
      volume: '600 ml',
      price: 700,
      description: 'Botol 600 ml',
      minOrder: 1,
      canDeliver: false, // ❌ TIDAK BISA DIANTAR
    ),
    PackageModel(
      id: '2',
      name: 'Paket 2',
      volume: '1.500 ml',
      price: 1200,
      description: 'Botol 1.500 ml',
      minOrder: 1,
      canDeliver: false, // ❌ TIDAK BISA DIANTAR
    ),
    PackageModel(
      id: '3',
      name: 'Paket 3',
      volume: '5.000 ml',
      price: 2500,
      description: 'Botol 5 liter',
      minOrder: 2,
      canDeliver: true, // ✅ BISA DIANTAR
    ),
    PackageModel(
      id: '4',
      name: 'Paket 4',
      volume: '19.000 ml',
      price: 6000,
      description: 'Galon 19 liter',
      minOrder: 2,
      canDeliver: true, // ✅ BISA DIANTAR
    ),
  ];
}
