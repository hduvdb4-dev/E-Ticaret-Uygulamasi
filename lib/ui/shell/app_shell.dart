import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:ceptevar/router/app_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:ceptevar/business/app_repository.dart';
import 'package:ceptevar/business/cart_service.dart';
import 'package:ceptevar/business/language_service.dart';
import 'package:ceptevar/data/models/session.dart';
import 'package:ceptevar/data/models/user.dart';
import 'package:ceptevar/ui/screens/cart/cart_screen.dart';
import 'package:ceptevar/ui/screens/home/home_screen.dart';
import 'package:ceptevar/ui/screens/management/order_management_screen.dart';
import 'package:ceptevar/ui/screens/management/product_management_screen.dart';
import 'package:ceptevar/ui/screens/profile/profile_screen.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key, this.selectedIndex});

  final int? selectedIndex;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  final GlobalKey<HomeScreenState> _homeKey = GlobalKey<HomeScreenState>();
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.selectedIndex ?? 0;
    _initializeSession();
  }

  @override
  void didUpdateWidget(covariant AppShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    final nextIndex = widget.selectedIndex ?? 0;
    if (nextIndex != _selectedIndex) {
      _selectedIndex = nextIndex;
    }
  }

  Future<void> _initializeSession() async {
    await _restoreUserSession();
    await CartService.loadCart();
    if (mounted) setState(() {});
  }

  Future<void> _restoreUserSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final email = prefs.getString('user_email');
      if (email == null || email.isEmpty) return;

      final user = await AppRepository.findUserByEmail(email);
      if (user == null) {
        await prefs.remove('user_email');
        Session.currentUser = null;
        return;
      }
      Session.currentUser = User.fromMap(user.toMap());
    } catch (_) {
      Session.currentUser = null;
    }
  }

  void _onItemTapped(int index) {
    final shouldRefreshProducts = index == 0 && _selectedIndex != 0;
    setState(() => _selectedIndex = index);
    if (shouldRefreshProducts) {
      _homeKey.currentState?.refreshProducts();
    }
  }

  void _showDebugManagementMenu() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.add_box_outlined),
              title: const Text('Ürün Yönetimi'),
              subtitle: const Text('Ürünleri ekle, düzenle ve sil'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.pop(sheetContext);
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (!mounted) return;
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const ProductManagementScreen(),
                    ),
                  ).then((_) {
                    if (mounted) {
                      _homeKey.currentState?.refreshProducts();
                    }
                  });
                });
              },
            ),
            ListTile(
              leading: const Icon(Icons.local_shipping_outlined),
              title: const Text('Sipariş Güncelleme'),
              subtitle: const Text('Sipariş durumlarını yönet'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.pop(sheetContext);
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (!mounted) return;
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const OrderManagementScreen(),
                    ),
                  );
                });
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _selectedIndex == 0
                  ? LanguageService.translate('Ana Sayfa')
                  : _selectedIndex == 1
                      ? LanguageService.translate('Sepetim')
                      : LanguageService.translate('Profilim'),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.5,
                fontFamily: 'Roboto',
              ),
            ),
            const SizedBox(height: 2),
            Text(
              _selectedIndex == 0
                  ? LanguageService.translate('Hoş Geldiniz')
                  : _selectedIndex == 1
                      ? LanguageService.translate('Ürünleriniz')
                      : LanguageService.translate('Hesap Bilgileriniz'),
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 13,
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        ),
        titleSpacing: 8,
        backgroundColor: const Color(0xFF1877F2),
        elevation: 0,
        actions: [
          if (kDebugMode && _selectedIndex == 0)
            IconButton(
              tooltip: 'Debug Yönetimi',
              onPressed: _showDebugManagementMenu,
              icon: const Icon(Icons.bug_report_outlined),
            ),
          if (_selectedIndex == 2 && Session.currentUser == null)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: ElevatedButton(
                onPressed: () {
                  AppNavigation.goLogin();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: const Color(0xFF1877F2),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
                child: Text(
                  LanguageService.translate('Giriş Yap/Kayıt Ol'),
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ),
            ),
        ],
      ),
      body: _buildSelectedScreen(),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        selectedItemColor: const Color(0xFF1877F2),
        unselectedItemColor: Colors.grey,
        type: BottomNavigationBarType.fixed,
        onTap: _onItemTapped,
        items: [
          BottomNavigationBarItem(
            icon: const Icon(Icons.home),
            label: LanguageService.translate('Ana Sayfa'),
          ),
          BottomNavigationBarItem(
            icon: ValueListenableBuilder<int>(
              valueListenable: CartService.cartItemCount,
              builder: (context, count, child) => Stack(
                clipBehavior: Clip.none,
                children: [
                  const Icon(Icons.shopping_cart),
                  if (count > 0)
                    Positioned(
                      right: -8,
                      top: -5,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                        decoration: const BoxDecoration(
                          color: Colors.red,
                          shape: BoxShape.circle,
                        ),
                        child: Text(
                          '$count',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            label: LanguageService.translate('Sepet'),
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.person),
            label: LanguageService.translate('Profil'),
          ),
        ],
      ),
    );
  }

  Widget _buildSelectedScreen() {
    switch (_selectedIndex) {
      case 0:
        return HomeScreen(key: _homeKey);
      case 1:
        return const CartScreen();
      case 2:
        return const ProfileScreen();
      default:
        return HomeScreen(key: _homeKey);
    }
  }
}
