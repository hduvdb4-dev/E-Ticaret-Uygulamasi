import 'package:flutter/material.dart';
import 'package:ceptevar/business/app_repository.dart';
import 'package:ceptevar/ui/widgets/custom_dialog.dart';

class OrderManagementScreen extends StatefulWidget {
  const OrderManagementScreen({super.key});

  @override
  State<OrderManagementScreen> createState() => _OrderManagementScreenState();
}

class _OrderManagementScreenState extends State<OrderManagementScreen> {
  static const _statuses = <String, String>{
    'pending': 'Beklemede',
    'processing': 'Hazırlanıyor',
    'shipped': 'Kargoda',
    'delivered': 'Teslim Edildi',
    'cancelled': 'İptal Edildi',
  };

  List<Map<String, dynamic>> _orders = [];
  final Map<int, String> _selectedStatuses = {};
  final Set<int> _savingOrderIds = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadOrders();
  }

  Future<void> _loadOrders() async {
    if (mounted) setState(() => _isLoading = true);
    try {
      final rows = await AppRepository.fetchAllOrdersForManagement();
      if (!mounted) return;
      setState(() {
        _orders = rows.map((row) => Map<String, dynamic>.from(row)).toList();
        _selectedStatuses
          ..clear()
          ..addEntries(
            _orders.map(
              (order) => MapEntry(
                order['id'] as int,
                order['order_status']?.toString() ?? 'pending',
              ),
            ),
          );
      });
    } catch (error) {
      if (!mounted) return;
      CustomDialog.showError(
        context: context,
        title: 'Yükleme Hatası',
        message: 'Siparişler yüklenemedi: $error',
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _saveStatus(int orderId) async {
    final status = _selectedStatuses[orderId];
    if (status == null) return;

    setState(() => _savingOrderIds.add(orderId));
    try {
      await AppRepository.updateOrderStatus(orderId, status);
      await _loadOrders();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sipariş durumu güncellendi.')),
      );
    } catch (error) {
      if (!mounted) return;
      CustomDialog.showError(
        context: context,
        title: 'Güncelleme Hatası',
        message: 'Sipariş durumu güncellenemedi: $error',
      );
    } finally {
      if (mounted) {
        setState(() => _savingOrderIds.remove(orderId));
      }
    }
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'processing':
        return Colors.orange;
      case 'shipped':
        return Colors.indigo;
      case 'delivered':
        return Colors.green;
      case 'cancelled':
        return Colors.red;
      default:
        return Colors.blueGrey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FA),
      appBar: AppBar(
        title: const Text('Sipariş Yönetimi'),
        backgroundColor: const Color(0xFF1877F2),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: 'Yenile',
            onPressed: _isLoading ? null : _loadOrders,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _orders.isEmpty
              ? const Center(child: Text('Henüz sipariş bulunmuyor.'))
              : RefreshIndicator(
                  onRefresh: _loadOrders,
                  child: ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: _orders.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final order = _orders[index];
                      final orderId = order['id'] as int;
                      final selectedStatus =
                          _selectedStatuses[orderId] ?? 'pending';
                      final isSaving = _savingOrderIds.contains(orderId);

                      return Card(
                        elevation: 1,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      'Sipariş #${order['order_code']}',
                                      style: const TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  Container(
                                    width: 10,
                                    height: 10,
                                    decoration: BoxDecoration(
                                      color: _statusColor(selectedStatus),
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                order['user_name']?.toString() ??
                                    'Bilinmeyen kullanıcı',
                              ),
                              Text(
                                order['user_email']?.toString() ?? '',
                                style: TextStyle(color: Colors.grey.shade600),
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 16,
                                runSpacing: 6,
                                children: [
                                  _InfoText(
                                    icon: Icons.calendar_today_outlined,
                                    text: order['order_created_date']
                                            ?.toString() ??
                                        '-',
                                  ),
                                  _InfoText(
                                    icon: Icons.inventory_2_outlined,
                                    text:
                                        '${order['product_count'] ?? 0} ürün',
                                  ),
                                  _InfoText(
                                    icon: Icons.local_shipping_outlined,
                                    text: order['order_cargo_company']
                                            ?.toString() ??
                                        '-',
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Expanded(
                                    child: DropdownButtonFormField<String>(
                                      value: selectedStatus,
                                      decoration: const InputDecoration(
                                        labelText: 'Sipariş durumu',
                                        border: OutlineInputBorder(),
                                        isDense: true,
                                      ),
                                      items: _statuses.entries
                                          .map(
                                            (entry) => DropdownMenuItem(
                                              value: entry.key,
                                              child: Text(entry.value),
                                            ),
                                          )
                                          .toList(),
                                      onChanged: isSaving
                                          ? null
                                          : (value) {
                                              if (value != null) {
                                                setState(
                                                  () => _selectedStatuses[
                                                    orderId
                                                  ] = value,
                                                );
                                              }
                                            },
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  IconButton.filled(
                                    tooltip: 'Durumu kaydet',
                                    onPressed: isSaving
                                        ? null
                                        : () => _saveStatus(orderId),
                                    icon: isSaving
                                        ? const SizedBox.square(
                                            dimension: 18,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: Colors.white,
                                            ),
                                          )
                                        : const Icon(Icons.save_outlined),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}

class _InfoText extends StatelessWidget {
  final IconData icon;
  final String text;

  const _InfoText({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: Colors.grey.shade600),
        const SizedBox(width: 5),
        Text(text, style: TextStyle(color: Colors.grey.shade700)),
      ],
    );
  }
}
