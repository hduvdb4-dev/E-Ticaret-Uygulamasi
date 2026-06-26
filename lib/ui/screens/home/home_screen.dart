import 'package:flutter/material.dart';

import 'package:ceptevar/business/app_repository.dart';
import 'package:ceptevar/business/language_service.dart';
import 'package:ceptevar/data/models/product.dart';
import 'package:ceptevar/ui/formatters/unicode_text_input_formatter.dart';
import 'package:ceptevar/ui/widgets/product_card.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => HomeScreenState();
}

class HomeScreenState extends State<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();
  List<Product> _products = [];
  List<Product> _filteredProducts = [];
  Map<int, Map<String, dynamic>> _ratingSummaries = {};
  String? _selectedCategory;

  List<String> get _categories => [
    LanguageService.translate('Kıyafet'),
    LanguageService.translate('Elektronik'),
    LanguageService.translate('Kozmetik'),
    LanguageService.translate('Mobilya'),
    LanguageService.translate('Spor'),
    LanguageService.translate('Oyuncak'),
  ];

  @override
  void initState() {
    super.initState();
    refreshProducts();
  }

  Future<void> refreshProducts() async {
    final products = await AppRepository.fetchProducts();
    final ratingSummaries =
        await AppRepository.fetchProductRatingSummaries();
    if (!mounted) return;
    setState(() {
      _products = products.map((item) => Product.fromMap(item)).toList();
      _filteredProducts = _products;
      _ratingSummaries = ratingSummaries;
    });
  }

  void _filterProducts(String query) {
    setState(() {
      _filteredProducts = _products.where((product) {
        final nameLower = product.name.toLowerCase();
        final searchLower = query.toLowerCase();

        // Akıllı arama: Karışık yazıda bile ürün adı geçiyorsa bul
        bool matchesSearch = false;
        if (searchLower.isNotEmpty) {
          // Normal arama
          if (nameLower.contains(searchLower)) {
            matchesSearch = true;
          } else {
            // Akıllı arama: Ürün adının kelimelerini ara
            final productWords = nameLower.split(' ');
            for (final word in productWords) {
              if (word.length >= 3 && searchLower.contains(word)) {
                matchesSearch = true;
                break;
              }
            }
          }
        } else {
          matchesSearch = true; // Arama boşsa tüm ürünleri göster
        }

        // Kategori kontrolü
        bool matchesCategory = true;
        if (_selectedCategory != null) {
          // Seçili kategoriyi orijinal dilde eşleştir
          String originalCategory = '';
          for (final cat in ['Kıyafet', 'Elektronik', 'Kozmetik', 'Mobilya', 'Spor', 'Oyuncak']) {
            if (LanguageService.translate(cat) == _selectedCategory) {
              originalCategory = cat;
              break;
            }
          }
          matchesCategory = product.category == originalCategory;
        }

        return matchesSearch && matchesCategory;
      }).toList();
    });
  }

  void _filterByCategory(String? category) {
    setState(() {
      _selectedCategory = category;
      _filterProducts(_searchController.text);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
          children: [
            Container(
              margin: const EdgeInsets.all(16.0),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(25),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: TextField(
                controller: _searchController,
                keyboardType: TextInputType.text,
                textInputAction: TextInputAction.search,
                inputFormatters: const [UnicodeTextInputFormatter()],
                onChanged: _filterProducts,
                decoration: InputDecoration(
                  hintText: LanguageService.translate('Ürün ara...'),
                  hintStyle: TextStyle(
                    color: Colors.grey[400],
                    fontSize: 16,
                  ),
                  prefixIcon: Container(
                    margin: const EdgeInsets.all(12),
                    child: Icon(
                      Icons.search,
                      color: Colors.grey[600],
                      size: 24,
                    ),
                  ),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: Icon(
                            Icons.clear,
                            color: Colors.grey[600],
                          ),
                          onPressed: () {
                            _searchController.clear();
                            _filterProducts('');
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(25),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(25),
                    borderSide: BorderSide.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(25),
                    borderSide: const BorderSide(color: Color(0xFF1877F2), width: 2),
                  ),
                  contentPadding: const EdgeInsets.symmetric(vertical: 18, horizontal: 20),
                ),
                style: const TextStyle(
                  fontSize: 16,
                  color: Colors.black87,
                ),
              ),
            ),
            SizedBox(
              height: 50,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                physics: const BouncingScrollPhysics(),
                itemCount: _categories.length + 1,
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        label: Text(
                          LanguageService.translate('Tümü'),
                          style: const TextStyle(fontSize: 14),
                        ),
                        selected: _selectedCategory == null,
                        onSelected: (selected) {
                          if (selected) {
                            _filterByCategory(null);
                          }
                        },
                        selectedColor: const Color(0xFF1877F2),
                        showCheckmark: false,
                        labelStyle: TextStyle(
                          color: _selectedCategory == null ? Colors.white : Colors.black,
                          fontWeight: FontWeight.w500,
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                      ),
                    );
                  }
                  final category = _categories[index - 1];
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: Text(
                        category,
                        style: const TextStyle(fontSize: 14),
                      ),
                      selected: _selectedCategory == category,
                      onSelected: (selected) {
                        if (selected) {
                          _filterByCategory(category);
                        } else {
                          _filterByCategory(null);
                        }
                      },
                      selectedColor: const Color(0xFF1877F2),
                      showCheckmark: false,
                      labelStyle: TextStyle(
                        color: _selectedCategory == category ? Colors.white : Colors.black,
                        fontWeight: FontWeight.w500,
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                    ),
                  );
                },
              ),
            ),
            Expanded(
              child: _filteredProducts.isEmpty
                  ? Center(
                      child: Text(
                        LanguageService.translate('Ürün bulunamadı'),
                        style: const TextStyle(
                          fontSize: 18,
                          color: Colors.grey,
                        ),
                      ),
                    )
                  : GridView.builder(
                      padding: const EdgeInsets.all(16),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        childAspectRatio: 0.75,
                        crossAxisSpacing: 16,
                        mainAxisSpacing: 16,
                      ),
                      itemCount: _filteredProducts.length,
                      itemBuilder: (context, index) {
                        final product = _filteredProducts[index];
                        final productId = int.tryParse(product.id);
                        final summary = productId == null
                            ? null
                            : _ratingSummaries[productId];
                        return ProductCard(
                          product: product,
                          averageRating:
                              (summary?['average_rating'] as num?)?.toDouble() ?? 0,
                          reviewCount:
                              (summary?['review_count'] as num?)?.toInt() ?? 0,
                          onCartUpdated: () => setState(() {}),
                        );
                      },
                    ),
            ),
          ],
        );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }
}
