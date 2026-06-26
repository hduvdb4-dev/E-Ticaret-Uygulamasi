import 'package:flutter/material.dart';
import 'package:ceptevar/data/models/order.dart';
import 'package:ceptevar/data/models/product.dart';
import 'package:ceptevar/business/app_repository.dart';
import 'package:ceptevar/ui/widgets/custom_dialog.dart';
import 'package:ceptevar/business/language_service.dart';
import 'package:ceptevar/ui/formatters/price_formatter.dart';
import 'package:ceptevar/ui/widgets/product_image.dart';
import 'package:ceptevar/data/models/session.dart';

class ProductReviewScreen extends StatefulWidget {
  final Order order;
  final List<Product> products;

  const ProductReviewScreen({
    Key? key,
    required this.order,
    required this.products,
  }) : super(key: key);

  @override
  State<ProductReviewScreen> createState() => _ProductReviewScreenState();
}

class _ProductReviewScreenState extends State<ProductReviewScreen> {
  final Map<int, double> _ratings = {};
  final Map<int, TextEditingController> _commentControllers = {};
  bool _isSubmitting = false;
  bool _allReviewed = false; // <-- yeni eklenen state

  @override
  void initState() {
    super.initState();
    // Initialize ratings and comment controllers for each product
    for (var product in widget.products) {
      _ratings[int.parse(product.id)] = 0.0;
      _commentControllers[int.parse(product.id)] = TextEditingController();
    }
    _checkAllProductsReviewed(); // <-- yeni kontrol
  }

  Future<void> _checkAllProductsReviewed() async {
    final userId = Session.currentUser?.id;
    if (userId == null) return;
    
    try {
      final orderId = widget.order.id;
      if (orderId == null) return;
      final reviewedProductIds =
          await AppRepository.fetchUserReviewedProductIdsForOrder(
        userId,
        orderId,
      );
      final productIds = widget.products
          .map((p) => int.tryParse(p.id) ?? -1)
          .toList();
      final allReviewed = productIds.every((id) => reviewedProductIds.contains(id));
      
      if (!mounted) return;
      setState(() {
        _allReviewed = allReviewed;
      });
    } catch (e) {
      print('Error checking reviewed products: $e');
    }
  }

  @override
  void dispose() {
    // Dispose all text controllers
    for (var controller in _commentControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _submitReviews() async {
    if (_ratings.values.any((rating) => rating == 0.0)) {
      CustomDialog.showWarning(
        context: context,
        title: LanguageService.translate('Uyarı'),
        message: LanguageService.translate('Lütfen tüm ürünleri değerlendirin'),
        buttonText: LanguageService.translate('Tamam'),
      );
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      // Submit reviews for each product
      for (var product in widget.products) {
        final productId = int.parse(product.id);
        final rating = _ratings[productId]!;
        final comment = _commentControllers[productId]!.text.trim();
        
        await AppRepository.submitProductReview(
          productId: product.id,
          orderId: widget.order.id!,
          rating: rating.toInt(),
          comment: comment,
        );
      }

      // Değerlendirme başarılı olduktan sonra state'i güncelle
      setState(() {
        _allReviewed = true;
      });

      CustomDialog.showSuccess(
        context: context,
        title: LanguageService.translate('Başarılı'),
        message: LanguageService.translate('Değerlendirmeleriniz başarıyla gönderildi'),
        buttonText: LanguageService.translate('Tamam'),
        onButtonPressed: () {
          Navigator.pop(context, true); // Başarılı olduğunu belirt
        },
      );
    } catch (e) {
      CustomDialog.showError(
        context: context,
        title: LanguageService.translate('Hata'),
        message: LanguageService.translate('Değerlendirme gönderilirken hata oluştu'),
        buttonText: LanguageService.translate('Tamam'),
      );
    } finally {
      setState(() {
        _isSubmitting = false;
      });
    }
  }

  Widget _buildProductReviewCard(Product product) {
    final productId = int.parse(product.id);
    final rating = _ratings[productId] ?? 0.0;
    final commentController = _commentControllers[productId]!;

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Product info
            Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: ProductImage(
                    imagePath: product.imageUrl,
                    cacheWidth: 240,
                    filterQuality: FilterQuality.low,
                    width: 60,
                    height: 60,
                    fit: BoxFit.cover,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product.name,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '₺${formatPrice(product.price)}',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            
            // Rating section
            Text(
              LanguageService.translate('Ürün Değerlendirmesi'),
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: List.generate(5, (index) {
                return GestureDetector(
                  onTap: () {
                    setState(() {
                      _ratings[int.parse(product.id)] = (index + 1).toDouble();
                    });
                  },
                  child: Icon(
                    index < rating ? Icons.star : Icons.star_border,
                    color: index < rating ? Colors.amber : Colors.grey,
                    size: 32,
                  ),
                );
              }),
            ),
            const SizedBox(height: 8),
            Text(
              '${rating.toInt()} / 5',
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[600],
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            
            // Comment section
            Text(
              LanguageService.translate('Yorumunuz (İsteğe bağlı)'),
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: commentController,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: LanguageService.translate('Ürün hakkında düşüncelerinizi paylaşın...'),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                contentPadding: const EdgeInsets.all(12),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          LanguageService.translate('Ürün Değerlendirmesi'),
          style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.white),
        backgroundColor: const Color(0xFF1877F2),
        elevation: 6,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(20)),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Products to review
                  Text(
                    LanguageService.translate('Değerlendirilecek Ürünler'),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  
                  // Product review cards
                  ...widget.products.map((product) => _buildProductReviewCard(product)),
                ],
              ),
            ),
          ),
          
          // Submit button
          Container(
            padding: const EdgeInsets.all(16),
            child: SizedBox(
              width: double.infinity,
              child: _allReviewed
                  ? OutlinedButton(
                      onPressed: null,
                      style: OutlinedButton.styleFrom(
                        backgroundColor: Colors.white,
                        side: const BorderSide(color: Color(0xFF1877F2), width: 2),
                        foregroundColor: const Color(0xFF1877F2),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        LanguageService.translate('Değerlendirildi'),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    )
                  : ElevatedButton(
                      onPressed: _isSubmitting ? null : _submitReviews,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1877F2),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: _isSubmitting
                          ? const CircularProgressIndicator(color: Colors.white)
                          : Text(
                              LanguageService.translate('Değerlendirmeleri Gönder'),
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
