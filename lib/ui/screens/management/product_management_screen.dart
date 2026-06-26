import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

import 'package:ceptevar/data/models/product.dart';
import 'package:ceptevar/business/app_repository.dart';
import 'package:ceptevar/ui/formatters/price_formatter.dart';
import 'package:ceptevar/ui/formatters/unicode_text_input_formatter.dart';
import 'package:ceptevar/ui/widgets/custom_dialog.dart';
import 'package:ceptevar/ui/widgets/product_image.dart';

class ProductManagementScreen extends StatefulWidget {
  const ProductManagementScreen({super.key});

  @override
  State<ProductManagementScreen> createState() => _ProductManagementScreenState();
}

class _ProductManagementScreenState extends State<ProductManagementScreen> {
  List<Product> _products = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  Future<void> _loadProducts() async {
    setState(() => _isLoading = true);
    try {
      final rows = await AppRepository.fetchProducts();
      if (!mounted) return;
      setState(() {
        _products = rows.map((item) => Product.fromMap(item)).toList();
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      CustomDialog.showError(
        context: context,
        title: 'Yükleme Hatası',
        message: 'Ürünler yüklenemedi: $error',
      );
    }
  }

  Future<void> _openEditor([Product? product]) async {
    final changed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => ProductEditorSheet(product: product),
    );

    if (changed == true) {
      await _loadProducts();
    }
  }

  Future<void> _deleteProduct(Product product) async {
    final productId = int.tryParse(product.id);
    if (productId == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ürünü Sil'),
        content: Text('"${product.name}" ürününü silmek istiyor musun?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Sil'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await AppRepository.deleteProduct(productId);
      if (!mounted) return;
      await _loadProducts();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ürün silindi.')),
      );
    } catch (error) {
      if (!mounted) return;
      final raw = error.toString().toLowerCase();
      final message = raw.contains('foreign key')
          ? 'Bu ürün daha önce siparişte kullanıldığı için silinemez. İstersen ürün bilgilerini düzenleyebilirsin.'
          : 'Ürün silinemedi: $error';
      CustomDialog.showError(
        context: context,
        title: 'Silme Hatası',
        message: message,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FA),
      appBar: AppBar(
        title: const Text('Ürün Yönetimi'),
        backgroundColor: const Color(0xFF1877F2),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: 'Yenile',
            onPressed: _loadProducts,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(),
        icon: const Icon(Icons.add),
        label: const Text('Yeni Ürün'),
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: _loadProducts,
                child: _products.isEmpty
                    ? ListView(
                        children: const [
                          SizedBox(height: 180),
                          Icon(Icons.inventory_2_outlined, size: 64, color: Colors.grey),
                          SizedBox(height: 12),
                          Center(child: Text('Henüz ürün yok.')),
                        ],
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                        itemCount: _products.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (context, index) => _ProductListCard(
                          product: _products[index],
                          onEdit: () => _openEditor(_products[index]),
                          onDelete: () => _deleteProduct(_products[index]),
                        ),
                      ),
              ),
      ),
    );
  }
}

class _ProductListCard extends StatelessWidget {
  const _ProductListCard({
    required this.product,
    required this.onEdit,
    required this.onDelete,
  });

  final Product product;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: ProductImage(
                imagePath: product.imageUrl,
                width: 72,
                height: 72,
                fit: BoxFit.cover,
                cacheWidth: 220,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    product.category,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: Colors.grey[700]),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'TL ${formatPrice(product.price)}',
                    style: const TextStyle(
                      color: Color(0xFF1877F2),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Düzenle',
              onPressed: onEdit,
              icon: const Icon(Icons.edit_outlined),
            ),
            IconButton(
              tooltip: 'Sil',
              onPressed: onDelete,
              color: Colors.red,
              icon: const Icon(Icons.delete_outline),
            ),
          ],
        ),
      ),
    );
  }
}

class ProductEditorSheet extends StatefulWidget {
  const ProductEditorSheet({super.key, this.product});

  final Product? product;

  @override
  State<ProductEditorSheet> createState() => _ProductEditorSheetState();
}

class _ProductEditorSheetState extends State<ProductEditorSheet> {
  static const _categories = [
    'Kıyafet',
    'Elektronik',
    'Kozmetik',
    'Mobilya',
    'Spor',
    'Oyuncak',
  ];

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _priceController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _picker = ImagePicker();

  String _category = _categories.first;
  String _imagePath = '';
  bool _isSaving = false;

  bool get _isEditing => widget.product != null;

  @override
  void initState() {
    super.initState();
    final product = widget.product;
    if (product != null) {
      _nameController.text = product.name;
      _priceController.text = formatPrice(product.price);
      _descriptionController.text = product.description;
      _category = _categories.contains(product.category)
          ? product.category
          : _categories.first;
      _imagePath = product.imageUrl;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picked = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 88,
      maxWidth: 1600,
    );
    if (picked == null) return;

    final savedPath = await _copyPickedImage(picked);
    if (!mounted) return;
    setState(() => _imagePath = savedPath);
  }

  Future<String> _copyPickedImage(XFile picked) async {
    final appDir = await getApplicationDocumentsDirectory();
    final imageDir = Directory(path.join(appDir.path, 'product_images'));
    await imageDir.create(recursive: true);

    final extension = path.extension(picked.path).isNotEmpty
        ? path.extension(picked.path)
        : '.jpg';
    final fileName = 'product_${DateTime.now().millisecondsSinceEpoch}$extension';
    final savedFile = await File(picked.path).copy(path.join(imageDir.path, fileName));
    return savedFile.path;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_imagePath.trim().isEmpty) {
      CustomDialog.showWarning(
        context: context,
        title: 'Görsel Gerekli',
        message: 'Lütfen galeriden bir ürün görseli seç.',
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      final data = {
        'product_name': _nameController.text,
        'product_price': double.parse(_priceController.text.replaceAll(',', '.')),
        'product_description': _descriptionController.text,
        'product_category': _category,
        'product_image_url': _imagePath,
      };

      if (_isEditing) {
        await AppRepository.updateProduct(int.parse(widget.product!.id), data);
      } else {
        await AppRepository.addProduct(data);
      }

      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      CustomDialog.showError(
        context: context,
        title: 'Kayıt Hatası',
        message: 'Ürün kaydedilemedi: $error',
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20,
          4,
          20,
          MediaQuery.of(context).viewInsets.bottom + 20,
        ),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                _isEditing ? 'Urunu Düzenle' : 'Yeni Ürün Ekle',
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              AspectRatio(
                aspectRatio: 16 / 9,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: ProductImage(
                    imagePath: _imagePath,
                    fit: BoxFit.contain,
                    cacheWidth: 900,
                    placeholderIconSize: 56,
                    placeholderColor: Colors.grey[200],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _pickImage,
                icon: const Icon(Icons.photo_library_outlined),
                label: Text(_imagePath.isEmpty ? 'Galeriden Fotoğraf Seç' : 'Fotoğrafı Değiştir'),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _nameController,
                textInputAction: TextInputAction.next,
                inputFormatters: const [UnicodeTextInputFormatter()],
                decoration: const InputDecoration(
                  labelText: 'Ürün adı',
                  prefixIcon: Icon(Icons.inventory_2_outlined),
                  border: OutlineInputBorder(),
                ),
                validator: (value) => value == null || value.trim().length < 2
                    ? 'Ürün adı giriniz.'
                    : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _priceController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Fiyat',
                  prefixIcon: Icon(Icons.payments_outlined),
                  suffixText: 'TL',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  final price = double.tryParse((value ?? '').replaceAll(',', '.'));
                  return price == null || price <= 0
                      ? 'Geçerli bir fiyat giriniz.'
                      : null;
                },
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                value: _category,
                decoration: const InputDecoration(
                  labelText: 'Kategori',
                  prefixIcon: Icon(Icons.category_outlined),
                  border: OutlineInputBorder(),
                ),
                items: _categories
                    .map((category) => DropdownMenuItem(value: category, child: Text(category)))
                    .toList(),
                onChanged: (value) {
                  if (value != null) setState(() => _category = value);
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _descriptionController,
                minLines: 3,
                maxLines: 5,
                inputFormatters: const [UnicodeTextInputFormatter()],
                decoration: const InputDecoration(
                  labelText: 'Açıklama',
                  alignLabelWithHint: true,
                  border: OutlineInputBorder(),
                ),
                validator: (value) => value == null || value.trim().length < 5
                    ? 'Ürün açıklaması giriniz.'
                    : null,
              ),
              const SizedBox(height: 20),
              SizedBox(
                height: 50,
                child: FilledButton.icon(
                  onPressed: _isSaving ? null : _save,
                  icon: _isSaving
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Icon(_isEditing ? Icons.save_outlined : Icons.add),
                  label: Text(_isSaving
                      ? 'Kaydediliyor...'
                      : _isEditing
                          ? 'Güncelle'
                          : 'Ekle'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
