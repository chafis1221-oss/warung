import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../core/theme/app_colors.dart';
import '../models/product.dart';
import '../providers/product_provider.dart';

class ProductImage extends StatelessWidget {
  const ProductImage({
    super.key,
    required this.product,
    this.memCacheWidth = 400,
    this.borderRadius = BorderRadius.zero,
  });

  final Product product;
  final int memCacheWidth;
  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context) {
    final url = context.select<ProductProvider, String>(
      (provider) => provider.imageUrl(product),
    );

    final Widget child;
    if (url.isEmpty) {
      child = const _Placeholder();
    } else {
      child = CachedNetworkImage(
        imageUrl: url,
        cacheKey: url,
        memCacheWidth: memCacheWidth,
        width: double.infinity,
        height: double.infinity,
        fit: BoxFit.cover,
        fadeInDuration: const Duration(milliseconds: 120),
        fadeOutDuration: const Duration(milliseconds: 80),
        placeholder: (context, url) => const _Placeholder(),
        errorWidget: (context, url, error) =>
            const _Placeholder(icon: Icons.broken_image_outlined),
      );
    }

    if (borderRadius == BorderRadius.zero) return child;
    return ClipRRect(borderRadius: borderRadius, child: child);
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder({this.icon = Icons.image_outlined});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.surfaceWell,
      alignment: Alignment.center,
      child: Icon(icon, color: AppColors.borderStrong, size: 28),
    );
  }
}
