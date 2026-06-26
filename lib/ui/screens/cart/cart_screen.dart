import 'package:flutter/material.dart';
import 'package:ceptevar/router/app_router.dart';

import 'package:ceptevar/business/cart_service.dart';
import 'package:ceptevar/business/language_service.dart';
import 'package:ceptevar/data/models/session.dart';
import 'package:ceptevar/ui/formatters/price_formatter.dart';
import 'package:ceptevar/ui/screens/checkout/checkout_screen.dart';
import 'package:ceptevar/ui/screens/profile/account_info_screen.dart';
import 'package:ceptevar/ui/widgets/custom_dialog.dart';
import 'package:ceptevar/ui/widgets/product_image.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  List<CartItem> _cartItems = [];
  Set<String> _selectedItems = {};
  bool _isSelectionMode = false;

  @override
  void initState() {
    super.initState();
    CartService.loadCart().then((_) => _loadCartItems());
  }

  void _loadCartItems() {
    setState(() {
      _cartItems = CartService.cartItems;
    });
  }

  void _removeFromCart(CartItem cartItem) {
    setState(() {
      CartService.removeFromCart(cartItem);
      _cartItems = CartService.cartItems;
      _selectedItems.remove(cartItem.product.id);
    });
  }

  void _updateQuantity(CartItem cartItem, bool increase) {
    setState(() {
      if (increase) {
        CartService.incrementQuantity(cartItem.product.id);
      } else if (cartItem.quantity > 1) {
        CartService.decrementQuantity(cartItem.product.id);
      }
      _cartItems = CartService.cartItems;
    });
  }

  void _toggleSelection(String productId) {
    setState(() {
      if (_selectedItems.contains(productId)) {
        _selectedItems.remove(productId);
      } else {
        _selectedItems.add(productId);
      }
    });
  }

  void _toggleSelectionMode() {
    setState(() {
      _isSelectionMode = !_isSelectionMode;
      _selectedItems.clear();
    });
  }

  void _deleteSelectedItems() {
    setState(() {
      for (var productId in _selectedItems) {
        CartService.removeFromCartById(productId);
      }
      _cartItems = CartService.cartItems;
      _selectedItems.clear();
      _isSelectionMode = false;
    });
  }

  bool _isAccountVerifiedForPayment() {
    final user = Session.currentUser;
    return user?.phoneVerified == 'verified' &&
        user?.emailVerified == 'verified';
  }

  void _showPaymentVerificationRequiredDialog() {
    CustomDialog.showWarning(
      context: context,
      title: LanguageService.translate('Doğrulama Gerekli'),
      message: LanguageService.translate(
        'Ödeme yapabilmek için telefon numaranızın ve e-posta adresinizin doğrulanmış olması gerekir.',
      ),
      buttonText: LanguageService.translate('Hemen Doğrula'),
      onButtonPressed: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => const AccountInfoScreen(),
          ),
        );
      },
    );
  }

  double _calculateTotal() {
    return _cartItems.fold(0, (sum, item) => sum + item.totalPrice);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        if (_cartItems.isNotEmpty)
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TextButton.icon(
                  onPressed: _toggleSelectionMode,
                  icon: Icon(
                    _isSelectionMode ? Icons.close : Icons.check_box_outlined,
                    color: const Color(0xFF1877F2),
                  ),
                  label: Text(
                    _isSelectionMode ? LanguageService.translate('İptal') : LanguageService.translate('Seçim Yap'),
                    style: const TextStyle(
                      color: Color(0xFF1877F2),
                    ),
                  ),
                ),
                if (_isSelectionMode && _selectedItems.isNotEmpty)
                  TextButton.icon(
                    onPressed: _deleteSelectedItems,
                    icon: const Icon(
                      Icons.delete,
                      color: Colors.red,
                    ),
                    label: Text(
                      '${_selectedItems.length} Ürünü Sil',
                      style: const TextStyle(
                        color: Colors.red,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        Expanded(
          child: _cartItems.isEmpty
              ? Center(
                  child: Text(
                    LanguageService.translate('Sepetiniz boş'),
                    style: const TextStyle(
                      fontSize: 18,
                      color: Colors.grey,
                    ),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _cartItems.length,
                  itemBuilder: (context, index) {
                    final cartItem = _cartItems[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 16),
                      child: ListTile(
                        contentPadding: const EdgeInsets.all(8),
                        leading: Container(
                          width: 70,
                          height: 70,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(8),
                            color: Colors.white,
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: ProductImage(
                              imagePath: cartItem.product.imageUrl,
                              cacheWidth: 300,
                              filterQuality: FilterQuality.low,
                              fit: BoxFit.contain,
                              width: 70,
                              height: 70,
                            ),
                          ),
                        ),
                        title: Row(
                          children: [
                            Expanded(
                              child: Text(
                                cartItem.product.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            if (!_isSelectionMode) ...[
                              IconButton(
                                icon: const Icon(Icons.remove),
                                onPressed: cartItem.quantity > 1
                                    ? () => _updateQuantity(cartItem, false)
                                    : null,
                                color: const Color(0xFF1877F2),
                              ),
                              Text(
                                '${cartItem.quantity}',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.add),
                                onPressed: () => _updateQuantity(cartItem, true),
                                color: const Color(0xFF1877F2),
                              ),
                            ],
                          ],
                        ),
                        subtitle: Text(
                          '₺${formatPrice(cartItem.totalPrice)}',
                          style: const TextStyle(
                            color: Color(0xFF1877F2),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        trailing: _isSelectionMode
                            ? Checkbox(
                                value: _selectedItems.contains(cartItem.product.id),
                                onChanged: (bool? value) {
                                  _toggleSelection(cartItem.product.id);
                                },
                                activeColor: const Color(0xFF1877F2),
                              )
                            : IconButton(
                                icon: const Icon(Icons.delete, color: Colors.red),
                                onPressed: () => _removeFromCart(cartItem),
                              ),
                      ),
                    );
                  },
                ),
        ),
        if (_cartItems.isNotEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.withOpacity(0.1),
                  spreadRadius: 1,
                  blurRadius: 10,
                ),
              ],
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      LanguageService.translate('Toplam:'),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      '₺${formatPrice(_calculateTotal())}',
                      style: const TextStyle(
                        fontSize: 18,
                        color: Color(0xFF1877F2),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      if (Session.currentUser == null) {
                        CustomDialog.showWarning(
                          context: context,
                          title: LanguageService.translate('Giriş Gerekli'),
                          message: LanguageService.translate('Ödeme işlemi için giriş yapmanız gerekiyor!'),
                          buttonText: LanguageService.translate('Giriş Yap'),
                          onButtonPressed: () {
                            AppNavigation.goLogin();
                          },
                        );
                      } else if (!_isAccountVerifiedForPayment()) {
                        _showPaymentVerificationRequiredDialog();
                      } else {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => const CheckoutScreen()),
                        );
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1877F2),
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: Text(
                      LanguageService.translate('Ödemeye Geç'),
                      style: const TextStyle(
                        fontSize: 16,
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
