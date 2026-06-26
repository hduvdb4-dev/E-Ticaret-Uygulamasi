import 'dart:io';

import 'package:flutter/material.dart';

class ProductImage extends StatelessWidget {
  const ProductImage({
    super.key,
    required this.imagePath,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.cacheWidth,
    this.filterQuality = FilterQuality.low,
    this.placeholderIconSize = 40,
    this.placeholderColor,
  });

  final String imagePath;
  final double? width;
  final double? height;
  final BoxFit fit;
  final int? cacheWidth;
  final FilterQuality filterQuality;
  final double placeholderIconSize;
  final Color? placeholderColor;

  @override
  Widget build(BuildContext context) {
    final path = _normalizeImagePath(imagePath);
    if (path.isEmpty) return _placeholder();

    if (path.startsWith('assets/')) {
      return Image.asset(
        path,
        width: width,
        height: height,
        fit: fit,
        cacheWidth: cacheWidth,
        filterQuality: filterQuality,
        errorBuilder: (_, __, ___) => _placeholder(),
      );
    }

    return Image.file(
      File(path),
      width: width,
      height: height,
      fit: fit,
      cacheWidth: cacheWidth,
      filterQuality: filterQuality,
      errorBuilder: (_, __, ___) => _placeholder(),
    );
  }

  String _normalizeImagePath(String value) {
    var path = value.trim().replaceAll('\\', '/');
    while (path.startsWith('/')) {
      path = path.substring(1);
    }

    if (path.startsWith('Images/')) {
      path = 'assets/$path';
    }

    if (path.startsWith('assets/Images/products/')) {
      return 'assets/Images/Products/${path.substring('assets/Images/products/'.length)}';
    }

    if (path.startsWith('assets/Images/Products/')) {
      return path;
    }

    if (path.startsWith('assets/Images/')) {
      final fileName = path.substring('assets/Images/'.length);
      if (!fileName.contains('/')) {
        return 'assets/Images/Products/$fileName';
      }
    }

    return path;
  }

  Widget _placeholder() {
    return Container(
      width: width,
      height: height,
      color: placeholderColor ?? Colors.grey[100],
      child: Center(
        child: Icon(
          Icons.image_not_supported,
          size: placeholderIconSize,
          color: Colors.grey,
        ),
      ),
    );
  }
}
