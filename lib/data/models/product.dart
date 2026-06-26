class Product {
  final String id;
  final String name;
  final double price;
  final String imageUrl;
  final String description;
  final String category;

  const Product({
    required this.id,
    required this.name,
    required this.price,
    required this.imageUrl,
    required this.description,
    required this.category,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': int.parse(id),
      'product_name': name,
      'product_price': price,
      'product_image_url': imageUrl,
      'product_description': description,
      'product_category': category,
    };
  }

  factory Product.fromMap(Map<String, dynamic> map) {
    final rawPrice = map['product_price'];
    return Product(
      id: map['id'].toString(),
      name: map['product_name']?.toString() ?? '',
      price: rawPrice is num
          ? rawPrice.toDouble()
          : double.tryParse(rawPrice?.toString() ?? '') ?? 0,
      imageUrl: map['product_image_url']?.toString() ?? '',
      description: map['product_description']?.toString() ?? '',
      category: map['product_category']?.toString() ?? '',
    );
  }
}
