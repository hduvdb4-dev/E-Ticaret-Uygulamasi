import 'package:flutter/material.dart';
import 'package:ceptevar/data/models/order.dart';
import 'package:ceptevar/data/models/product.dart';
import 'package:ceptevar/data/models/address.dart';
import 'package:ceptevar/data/models/session.dart';
import 'package:ceptevar/business/app_repository.dart';
import 'package:ceptevar/ui/widgets/custom_dialog.dart';
import 'package:ceptevar/business/language_service.dart';
import 'package:ceptevar/ui/formatters/price_formatter.dart';
import 'package:ceptevar/ui/widgets/product_image.dart';

class OrderListScreen extends StatefulWidget {
  const OrderListScreen({super.key});

  @override
  State<OrderListScreen> createState() => _OrderListScreenState();
}

class _OrderListScreenState extends State<OrderListScreen> {
  List<Order> _orders = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadOrders();
  }

  Future<void> _loadOrders() async {
    final orders = await AppRepository.fetchOrders();
    setState(() {
      _orders = orders.map((e) => Order.fromMap(e)).toList();
      _isLoading = false;
    });
  }

  Future<List<Product>> _getProducts(int orderId) async {
    final userId = Session.currentUser?.id;
    if (userId == null) return [];
    final productIds = await AppRepository.fetchUserOrderProductIds(
      orderId,
      userId,
    );
    final products = await AppRepository.fetchProducts();
    return products
        .map((item) => Product.fromMap(item))
        .where((product) => productIds.contains(int.tryParse(product.id)))
        .toList();
  }

  Future<Address?> _getAddress(int addressId) async {
    final addresses = await AppRepository.fetchAddresses();
    return addresses.map((e) => Address.fromMap(e)).firstWhere(
      (a) => a.id == addressId,
      orElse: () => Address(
        id: -1,
        city: '',
        district: '',
        neighbourhood: '',
        streetName: '',
        buildingNumber: '',
        apartmentNumber: '',
        addressName: '',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(LanguageService.translate('Siparişlerim'), style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.white),
        backgroundColor: const Color(0xFF1877F2),
        elevation: 6,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(20)),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _orders.isEmpty
              ? Center(child: Text(LanguageService.translate('Henüz siparişiniz yok.')))
              : ListView.builder(
                  itemCount: _orders.length,
                  itemBuilder: (context, index) {
                    final order = _orders[index];
                    return FutureBuilder<List<Product>>(
                      future: _getProducts(order.id!),
                      builder: (context, snapshot) {
                        final products = snapshot.data ?? [];
                        return Card(
                          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                          elevation: 6,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(18.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text('${LanguageService.translate('Sipariş Kodu')}: ${order.orderCode}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                                    Text(order.orderCargoCompany, style: const TextStyle(color: Color(0xFF1877F2), fontWeight: FontWeight.bold)),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text('${LanguageService.translate('Sipariş Tarihi')}: ${order.orderCreatedDate}'),
                                if (order.orderStatus == 'processing' || order.orderStatus == 'shipped' || order.orderStatus == 'delivered') ...[
                                  Text('${LanguageService.translate('Tahmini Teslim')}: ${order.orderEstimatedDelivery}'),
                                ],
                                FutureBuilder<Address?>(
                                  future: _getAddress(order.orderAddress),
                                  builder: (context, addrSnap) {
                                    final addr = addrSnap.data;
                                    if (addr == null) return const SizedBox();
                                    return Text('${LanguageService.translate('Adres')}: ${addr.city}, ${addr.district}, ${addr.streetName} No:${addr.buildingNumber} D:${addr.apartmentNumber}');
                                  },
                                ),
                                const Divider(),
                                Text(LanguageService.translate('Ürünler:'), style: const TextStyle(fontWeight: FontWeight.bold)),
                                ...products.map((p) => ListTile(
                                      contentPadding: EdgeInsets.zero,
                                                                             leading: ProductImage(
                                        imagePath: p.imageUrl,
                                        cacheWidth: 160,
                                        filterQuality: FilterQuality.low,
                                        width: 40,
                                        height: 40,
                                        fit: BoxFit.cover,
                                      ),
                                      title: Text(p.name),
                                      subtitle: Text('₺${formatPrice(p.price)}'),
                                    )),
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
