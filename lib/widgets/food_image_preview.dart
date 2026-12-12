import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../config/image_assets.dart';
import '../models/health_models.dart';

/// Displays a meal photo with strict priority:
/// 1. User-uploaded photo (`imageData` base64)
/// 2. Local food asset (`imagePath`)
/// 3. Default placeholder (`AppImages.foodPlaceholder`)
class FoodImagePreview extends StatelessWidget {
  final String foodName;
  final String imagePath;
  final String imageData;
  final MealCategory category;
  final double width;
  final double height;
  final double borderRadius;
  final bool compact;

  const FoodImagePreview({
    super.key,
    required this.foodName,
    required this.imagePath,
    this.imageData = '',
    required this.category,
    this.width = double.infinity,
    this.height = 110,
    this.borderRadius = 14,
    this.compact = false,
  });

  Uint8List? _decodeUserBytes() {
    if (imageData.isEmpty) return null;
    try {
      return base64Decode(imageData);
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final userBytes = _decodeUserBytes();
    final resolvedAsset =
        imagePath.isNotEmpty ? imagePath : AppImages.foodPlaceholder;

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: SizedBox(
        width: width,
        height: height,
        child: userBytes != null
            ? Image.memory(
                userBytes,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Image.asset(
                  resolvedAsset,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Image.asset(
                    AppImages.foodPlaceholder,
                    fit: BoxFit.cover,
                  ),
                ),
              )
            : Image.asset(
                resolvedAsset,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Image.asset(
                  AppImages.foodPlaceholder,
                  fit: BoxFit.cover,
                ),
              ),
      ),
    );
  }
}
