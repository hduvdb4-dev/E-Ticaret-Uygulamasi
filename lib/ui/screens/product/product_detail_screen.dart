import 'package:flutter/material.dart';
import 'package:ceptevar/router/app_router.dart';
import 'package:ceptevar/business/cart_service.dart';
import 'package:ceptevar/data/models/product.dart';
import 'package:ceptevar/data/models/session.dart';
import 'package:ceptevar/business/favorites_service.dart';
import 'package:ceptevar/business/app_repository.dart';
import 'package:ceptevar/business/language_service.dart';
import 'package:ceptevar/ui/formatters/price_formatter.dart';
import 'package:ceptevar/business/privacy_service.dart';
import 'package:ceptevar/ui/widgets/product_image.dart';

class ProductDetailScreen extends StatefulWidget {
  final Product product;
  const ProductDetailScreen({super.key, required this.product});

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  bool _isFavorite = false;
  List<dynamic> _reviews = [];
  bool _isLoadingReviews = false;
  double _averageRating = 0.0;

  @override
  void initState() {
    super.initState();
    _loadFavoriteStatus();
    _loadCartData();
    _loadProductReviews();
  }

  Future<void> _loadProductReviews() async {
    setState(() {
      _isLoadingReviews = true;
    });
    
    try {
      final reviews = await AppRepository.getProductReviews(int.parse(widget.product.id));
      setState(() {
        _reviews = reviews;
        _isLoadingReviews = false;
        _calculateAverageRating();
      });
    } catch (e) {
      setState(() {
        _isLoadingReviews = false;
      });
    }
  }

  void _calculateAverageRating() {
    if (_reviews.isEmpty) {
      _averageRating = 0.0;
      return;
    }
    
    final totalRating = _reviews.fold<int>(0, (sum, review) => sum + (review['rating'] as int));
    _averageRating = totalRating / _reviews.length;
  }

  String _formatDate(String? dateString) {
            if (dateString == null) return LanguageService.translate('Bilinmiyor');
    
    try {
      final date = DateTime.parse(dateString);
      return '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}.${date.year}';
    } catch (e) {
              return LanguageService.translate('Bilinmiyor');
    }
  }

  Future<void> _loadCartData() async {
    await CartService.loadCart();
    setState(() {});
  }

  Future<void> _loadFavoriteStatus() async {
    final userEmail = Session.currentUser?.email;
    final fav = await FavoritesService.isFavorite(userEmail, widget.product.id);
    setState(() {
      _isFavorite = fav;
    });
  }

  Future<void> _toggleFavorite() async {
    final userEmail = Session.currentUser?.email;
    if (_isFavorite) {
      await FavoritesService.removeFavorite(userEmail, widget.product.id);
    } else {
      await FavoritesService.addFavorite(userEmail, widget.product.id);
    }
    setState(() {
      _isFavorite = !_isFavorite;
    });
  }

  Widget _buildReviewCard(dynamic review) {
    return FutureBuilder<bool>(
      future: PrivacyService.isPrivacyEnabled(),
      builder: (context, privacySnapshot) {
        final isPrivacyEnabled = privacySnapshot.data ?? false;
        String displayName = review['user_name'] ?? LanguageService.translate('Anonim');
        
                  if (isPrivacyEnabled && displayName != LanguageService.translate('Anonim')) {
          displayName = PrivacyService.maskUserName(displayName);
        }
        
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Kullanıcı adı (yıldızların üstünde)
                Text(
                  displayName,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1877F2),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    // Yıldızlar
                    ...List.generate(5, (index) {
                      return Icon(
                        index < review['rating'] ? Icons.star : Icons.star_border,
                        color: index < review['rating'] ? Colors.amber : Colors.grey,
                        size: 20,
                      );
                    }),
                    const SizedBox(width: 8),
                    Text(
                      '${review['rating']}/5',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
                if (review['comment'] != null && review['comment'].toString().isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    review['comment'],
                    style: const TextStyle(fontSize: 14),
                  ),
                ],
                const SizedBox(height: 8),
                // Tarih (sağ tarafta)
                Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    _formatDate(review['created_at']),
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final product = widget.product;
    return Scaffold(
      appBar: AppBar(
        title: Text(LanguageService.translate('Ürün Detayı'), style: const TextStyle(color: Colors.white)),
        backgroundColor: const Color(0xFF1877F2),
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 6,
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: ProductImage(
                        imagePath: product.imageUrl,
                        cacheWidth: 900,
                        filterQuality: FilterQuality.low,
                        width: 220,
                        height: 220,
                        fit: BoxFit.contain,
                        placeholderIconSize: 50,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    product.name,
                    style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    '₺${formatPrice(product.price)}',
                    style: const TextStyle(fontSize: 22, color: Color(0xFF1877F2), fontWeight: FontWeight.bold),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  
                  // Ortalama Yıldız
                  if (_averageRating > 0) ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        ...List.generate(5, (index) {
                          return Icon(
                            index < _averageRating.floor() ? Icons.star : 
                            (index == _averageRating.floor() && _averageRating % 1 > 0) ? Icons.star_half : Icons.star_border,
                            color: Colors.amber,
                            size: 24,
                          );
                        }),
                        const SizedBox(width: 8),
                        Text(
                          '${_averageRating.toStringAsFixed(1)} (${_reviews.length} ${LanguageService.translate('yorum')})',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.amber,
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 24),
                  
                  // Ürün Açıklaması
                  Text(LanguageService.translate('Ürün Açıklaması'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text(
                    product.description,
                    style: const TextStyle(fontSize: 16, color: Colors.black87),
                  ),
                  const SizedBox(height: 32),
                  
                  // Ürün Yorumları
                  if (_reviews.isNotEmpty) ...[
                    Text(LanguageService.translate('Ürün Yorumları'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    ..._reviews.map((review) => _buildReviewCard(review)),
                  ] else if (_isLoadingReviews) ...[
                    const Center(child: CircularProgressIndicator()),
                  ] else ...[
                    Text(
                      LanguageService.translate('Henüz yorum yapılmamış'),
                      style: TextStyle(fontSize: 16, color: Colors.grey[600]),
                      textAlign: TextAlign.center,
                    ),
                  ],
                  
                  // Alt boşluk (sabit buton için)
                  const SizedBox(height: 100),
                ],
              ),
            ),
          ),
          
          // Sabit Sepete Ekle Butonu
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black12,
                    blurRadius: 4,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    if (CartService.isInCart(product.id)) {
                      // Ürün sepette ise ana sayfadaki sepet sekmesine yönlendir
                      AppNavigation.goHome(tab: 1);
                    } else {
                      // Ürün sepette değilse sepete ekle ve ana sayfaya yönlendir
                      CartService.addToCart(product);
                      AppNavigation.goHome();
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: CartService.isInCart(product.id) 
                        ? Colors.white 
                        : const Color(0xFF1877F2),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: CartService.isInCart(product.id) 
                          ? const BorderSide(color: Color(0xFF1877F2), width: 2)
                          : BorderSide.none,
                    ),
                  ),
                  child: Text(
                    CartService.isInCart(product.id) ? LanguageService.translate('Ürün Sepette') : LanguageService.translate('Sepete Ekle'),
                    style: TextStyle(
                      fontSize: 18, 
                      color: CartService.isInCart(product.id) 
                          ? const Color(0xFF1877F2) 
                          : Colors.white, 
                      fontWeight: FontWeight.bold
                    ),
                  ),
                ),
              ),
            ),
          ),
          
          // Favori Butonu
          Positioned(
            top: 16,
            right: 16,
            child: GestureDetector(
              onTap: _toggleFavorite,
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black12,
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                padding: const EdgeInsets.all(10),
                child: Icon(
                  _isFavorite ? Icons.favorite : Icons.favorite_border,
                  color: _isFavorite ? Colors.red : Colors.grey,
                  size: 32,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
} 
