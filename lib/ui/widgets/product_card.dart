import 'package:flutter/material.dart';

import 'package:ceptevar/business/language_service.dart';
import 'package:ceptevar/data/models/product.dart';
import 'package:ceptevar/ui/formatters/price_formatter.dart';
import 'package:ceptevar/ui/screens/product/product_detail_screen.dart';
import 'package:ceptevar/ui/widgets/product_image.dart';

class ProductCard extends StatefulWidget {
  final Product product;
  final double averageRating;
  final int reviewCount;
  final VoidCallback onCartUpdated;

  const ProductCard({
    super.key,
    required this.product,
    required this.averageRating,
    required this.reviewCount,
    required this.onCartUpdated,
  });

  @override
  State<ProductCard> createState() => _ProductCardState();
}

class _ProductCardState extends State<ProductCard> {
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ProductDetailScreen(product: widget.product),
          ),
        );
      },
      child: Card(
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(15),
        ),
        child: Column(
          children: [
            Expanded(
              flex: 3,
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(15)),
                  color: Colors.white,
                ),
                child: ClipRRect(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(15)),
                  child: ProductImage(
                    imagePath: widget.product.imageUrl,
                    cacheWidth: 600,
                    filterQuality: FilterQuality.low,
                    fit: BoxFit.contain,
                    width: double.infinity,
                    height: double.infinity,
                    placeholderIconSize: 50,
                  ),
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.all(8.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.product.name,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '₺${formatPrice(widget.product.price)}',
                    style: const TextStyle(
                      fontSize: 16,
                      color: Color(0xFF1877F2),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  // Ortalama Yıldız
                  if (widget.averageRating > 0) ...[
                    Row(
                      children: [
                        ...List.generate(5, (index) {
                          return Icon(
                            index < widget.averageRating.floor() ? Icons.star :
                            (index == widget.averageRating.floor() && widget.averageRating % 1 > 0) ? Icons.star_half : Icons.star_border,
                            color: Colors.amber,
                            size: 14,
                          );
                        }),
                        const SizedBox(width: 4),
                        Text(
                          '${widget.averageRating.toStringAsFixed(1)}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Colors.amber,
                          ),
                        ),
                      ],
                    ),
                  ] else ...[
                    Row(
                      children: [
                        ...List.generate(5, (index) {
                          return Icon(
                            Icons.star_border,
                            color: Colors.grey[300],
                            size: 14,
                          );
                        }),
                        const SizedBox(width: 4),
                        Text(
                          LanguageService.translate('Yeni'),
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
