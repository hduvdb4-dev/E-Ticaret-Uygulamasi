import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:ceptevar/data/models/product.dart';
import 'package:ceptevar/data/models/session.dart';

class CartItem {
  final Product product;
  int quantity;
  
  CartItem({
    required this.product,
    this.quantity = 1,
  });

  double get totalPrice => product.price * quantity;

  Map<String, dynamic> toMap() {
    return {
      'product': product.toMap(),
      'quantity': quantity,
    };
  }

  factory CartItem.fromMap(Map<String, dynamic> map) {
    return CartItem(
      product: Product.fromMap(map['product']),
      quantity: map['quantity'],
    );
  }
}

class CartService {
  static List<CartItem> cartItems = [];
  static final ValueNotifier<int> cartItemCount = ValueNotifier<int>(0);

  static Future<void> saveCart() async {
    final prefs = await SharedPreferences.getInstance();
    final userEmail = Session.currentUser?.email ?? 'guest';
    final cartJson = jsonEncode(cartItems.map((item) => item.toMap()).toList());
    await prefs.setString('cart_$userEmail', cartJson);
  }

  static Future<void> loadCart() async {
    final prefs = await SharedPreferences.getInstance();
    final userEmail = Session.currentUser?.email ?? 'guest';
    final cartJson = prefs.getString('cart_$userEmail');

    if (cartJson != null) {
      final List<dynamic> decoded = jsonDecode(cartJson);
      cartItems = decoded.map((e) => CartItem.fromMap(e)).toList();
      _updateCartCount();
    } else {
      cartItems = [];
      _updateCartCount();
    }
  }

  static void addToCart(Product product) {
    final existingItemIndex = cartItems.indexWhere((item) => item.product.id == product.id);
    if (existingItemIndex != -1) {
      cartItems[existingItemIndex].quantity++;
    } else {
      cartItems.add(CartItem(product: product));
    }
    _updateCartCount();
    saveCart();
  }

  static void removeFromCart(CartItem cartItem) {
    cartItems.removeWhere((item) => item.product.id == cartItem.product.id);
    _updateCartCount();
    saveCart();
  }

  static void removeFromCartById(String productId) {
    cartItems.removeWhere((item) => item.product.id == productId);
    _updateCartCount();
    saveCart();
  }

  static void incrementQuantity(String productId) {
    final item = cartItems.firstWhere((item) => item.product.id == productId);
    item.quantity++;
    _updateCartCount();
    saveCart();
  }

  static void decrementQuantity(String productId) {
    final item = cartItems.firstWhere((item) => item.product.id == productId);
    if (item.quantity > 1) {
      item.quantity--;
      _updateCartCount();
      saveCart();
    }
  }

  static void _updateCartCount() {
    cartItemCount.value = cartItems.fold(0, (sum, item) => sum + item.quantity);
  }

  static bool isInCart(String productId) {
    return cartItems.any((item) => item.product.id == productId);
  }

  static Future<void> clearCart() async {
    cartItems.clear();
    cartItemCount.value = 0;
    final prefs = await SharedPreferences.getInstance();
    final userEmail = Session.currentUser?.email ?? 'guest';
    await prefs.remove('cart_$userEmail');
  }

  static Future<void> migrateUserCart(
    String oldEmail,
    String newEmail,
  ) async {
    final sourceEmail = oldEmail.trim();
    final targetEmail = newEmail.trim();
    if (sourceEmail.isEmpty ||
        targetEmail.isEmpty ||
        sourceEmail == targetEmail) {
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    final oldKey = 'cart_$sourceEmail';
    final newKey = 'cart_$targetEmail';
    final oldCartJson = prefs.getString(oldKey);
    if (oldCartJson == null) return;

    final oldItems = (jsonDecode(oldCartJson) as List<dynamic>)
        .map((item) => CartItem.fromMap(item as Map<String, dynamic>))
        .toList();
    final newCartJson = prefs.getString(newKey);
    final mergedItems = newCartJson == null
        ? <CartItem>[]
        : (jsonDecode(newCartJson) as List<dynamic>)
            .map((item) => CartItem.fromMap(item as Map<String, dynamic>))
            .toList();

    for (final oldItem in oldItems) {
      final index = mergedItems.indexWhere(
        (item) => item.product.id == oldItem.product.id,
      );
      if (index == -1) {
        mergedItems.add(oldItem);
      } else {
        mergedItems[index].quantity += oldItem.quantity;
      }
    }

    await prefs.setString(
      newKey,
      jsonEncode(mergedItems.map((item) => item.toMap()).toList()),
    );
    await prefs.remove(oldKey);
    cartItems = mergedItems;
    _updateCartCount();
  }

  static Future<void> mergeGuestCartToUserCart(String userEmail) async {
    final prefs = await SharedPreferences.getInstance();
    final guestCartJson = prefs.getString('cart_guest');
    if (guestCartJson == null) return;
    final List<dynamic> guestDecoded = jsonDecode(guestCartJson);
    final List<CartItem> guestCartItems = guestDecoded.map((e) => CartItem.fromMap(e)).toList();

    // Kullanıcı sepetini yükle
    final userCartJson = prefs.getString('cart_$userEmail');
    List<CartItem> userCartItems = [];
    if (userCartJson != null) {
      final List<dynamic> userDecoded = jsonDecode(userCartJson);
      userCartItems = userDecoded.map((e) => CartItem.fromMap(e)).toList();
    }

    // Guest ürünlerini kullanıcı sepetine ekle (varsa miktarları birleştir)
    for (final guestItem in guestCartItems) {
      final index = userCartItems.indexWhere((item) => item.product.id == guestItem.product.id);
      if (index != -1) {
        userCartItems[index].quantity += guestItem.quantity;
      } else {
        userCartItems.add(guestItem);
      }
    }

    // Sonucu kaydet
    await prefs.setString('cart_$userEmail', jsonEncode(userCartItems.map((item) => item.toMap()).toList()));
    await prefs.remove('cart_guest');
  }
}
