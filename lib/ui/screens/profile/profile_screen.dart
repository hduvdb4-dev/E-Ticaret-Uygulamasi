import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ceptevar/ui/screens/profile/account_info_screen.dart';
import 'package:ceptevar/ui/screens/profile/favorites_screen.dart';
import 'package:ceptevar/ui/screens/profile/addresses_screen.dart';
import 'package:ceptevar/ui/screens/profile/credit_cards_screen.dart';
import 'package:ceptevar/ui/screens/profile/settings_screen.dart';
import 'package:ceptevar/router/app_router.dart';
import 'package:ceptevar/business/cart_service.dart';
import 'package:ceptevar/ui/screens/orders/orders_screen.dart';
import 'package:ceptevar/data/models/session.dart';
import 'package:ceptevar/business/language_service.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _logout(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    await CartService.clearCart();
    await prefs.remove('user_email');
    Session.currentUser = null;
    if (context.mounted) AppNavigation.goLogin();
  }

  @override
  Widget build(BuildContext context) {
    final isLoggedIn = Session.currentUser != null;
    return SingleChildScrollView(
      padding: const EdgeInsets.only(top: 65, left: 20, right: 20),
      child: Column(
        children: [
          // Modern Header Section
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  const Color(0xFF1877F2),
                  const Color(0xFF0056D6),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF1877F2).withOpacity(0.3),
                  blurRadius: 15,
                  offset: const Offset(0, 8),
                  spreadRadius: 2,
                ),
              ],
            ),
            child: Column(
              children: [
                // Profile Avatar
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withOpacity(0.2),
                    border: Border.all(
                      color: Colors.white.withOpacity(0.3),
                      width: 3,
                    ),
                  ),
                  child: Icon(
                    Icons.person,
                    size: 40,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 16),
                
                // User Info
                Text(
                  isLoggedIn 
                      ? Session.currentUser?.nameSurname ?? 'Kullanıcı'
                      : LanguageService.translate('Hoş Geldiniz'),
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  isLoggedIn 
                      ? Session.currentUser?.email ?? ''
                      : LanguageService.translate('Hesap bilgileriniz'),
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.white.withOpacity(0.9),
                  ),
                ),
              ],
            ),
          ),
          
          const SizedBox(height: 32),
          
          // Menu Items Section
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.withOpacity(0.1),
                  blurRadius: 20,
                  offset: const Offset(0, 5),
                  spreadRadius: 0,
                ),
              ],
            ),
            child: Column(
              children: [
                _buildModernProfileItem(
                  icon: Icons.person_outline,
                  title: LanguageService.translate('Hesap Bilgileri'),
                  subtitle: LanguageService.translate('Kişisel bilgilerinizi yönetin'),
                  onTap: () {
                    if (Session.currentUser == null) {
                      AppNavigation.goLogin(message: LanguageService.translate('Bu alanı kullanabilmek için giriş yapmanız gerekmektedir'));
                    } else {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const AccountInfoScreen()),
                      );
                    }
                  },
                ),
                _buildDivider(),
                _buildModernProfileItem(
                  icon: Icons.shopping_bag_outlined,
                  title: LanguageService.translate('Siparişlerim'),
                  subtitle: LanguageService.translate('Sipariş geçmişinizi görüntüleyin'),
                  onTap: () {
                    if (Session.currentUser == null) {
                      AppNavigation.goLogin(message: LanguageService.translate('Bu alanı kullanabilmek için giriş yapmanız gerekmektedir'));
                    } else {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const OrdersScreen()),
                      );
                    }
                  },
                ),
                _buildDivider(),
                _buildModernProfileItem(
                  icon: Icons.favorite_outline,
                  title: LanguageService.translate('Favorilerim'),
                  subtitle: LanguageService.translate('Beğendiğiniz ürünleri görüntüleyin'),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const FavoritesScreen()),
                    );
                  },
                ),
                _buildDivider(),
                _buildModernProfileItem(
                  icon: Icons.location_on_outlined,
                  title: LanguageService.translate('Adreslerim'),
                  subtitle: LanguageService.translate('Kayıtlı adreslerinizi yönetin'),
                  onTap: () {
                    if (Session.currentUser == null) {
                      AppNavigation.goLogin(message: LanguageService.translate('Bu alanı kullanabilmek için giriş yapmanız gerekmektedir'));
                    } else {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => AddressesScreen(userId: Session.currentUser?.id ?? 0),
                        ),
                      );
                    }
                  },
                ),
                _buildDivider(),
                _buildModernProfileItem(
                  icon: Icons.credit_card_outlined,
                  title: LanguageService.translate('Ödeme Yöntemleri'),
                  subtitle: LanguageService.translate('Kart bilgilerinizi yönetin'),
                  onTap: () {
                    if (Session.currentUser == null) {
                      AppNavigation.goLogin(message: LanguageService.translate('Bu alanı kullanabilmek için giriş yapmanız gerekmektedir'));
                    } else {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => CreditCardsScreen(userId: Session.currentUser?.id ?? 0),
                        ),
                      );
                    }
                  },
                ),
                _buildDivider(),
                _buildModernProfileItem(
                  icon: Icons.settings_outlined,
                  title: LanguageService.translate('Ayarlar'),
                  subtitle: LanguageService.translate('Uygulama ayarlarınızı yönetin'),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const SettingsScreen()),
                    );
                  },
                ),
              ],
            ),
          ),
          
          const SizedBox(height: 32),
          
          // Logout Button
          if (isLoggedIn)
            Container(
              width: double.infinity,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.logout, color: Colors.white, size: 20),
                label: Text(
                  LanguageService.translate('Çıkış Yap'),
                  style: const TextStyle(
                    fontSize: 16, 
                    fontWeight: FontWeight.w600, 
                    color: Colors.white
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red.shade500,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                  elevation: 0,
                  shadowColor: Colors.red.withOpacity(0.3),
                ),
                onPressed: () => _logout(context),
              ),
            ),
          
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildModernProfileItem({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            // Icon Container
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    const Color(0xFF1877F2).withOpacity(0.1),
                    const Color(0xFF0056D6).withOpacity(0.1),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                icon,
                color: const Color(0xFF1877F2),
                size: 24,
              ),
            ),
            
            const SizedBox(width: 16),
            
            // Text Content
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
            
            // Arrow Icon
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                Icons.arrow_forward_ios,
                size: 16,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDivider() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      height: 1,
      color: Colors.grey[200],
    );
  }
}
