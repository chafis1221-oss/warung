import 'dart:convert';
import 'package:hive/hive.dart';
import '../core/config/app_config.dart';
import '../models/product.dart';

class CacheService {
  static const String boxName = 'warung_cache';

  static bool get isReady => Hive.isBoxOpen(boxName);

  static Box<dynamic> get _box => Hive.box<dynamic>(boxName);

  static bool hasCatalogSnapshot() {
    if (!isReady) return false;
    try {
      return _box.containsKey('products');
    } catch (_) {
      return false;
    }
  }

  static List<Product> loadProducts() {
    if (!isReady) return [];
    try {
      final raw = _box.get('products');
      if (raw is! List) return [];
      final products = <Product>[];
      for (final item in raw) {
        try {
          final decoded = jsonDecode(item as String);
          if (decoded is Map) {
            products.add(
              Product.fromCacheJson(Map<String, dynamic>.from(decoded)),
            );
          }
        } catch (_) {
          // Lewati baris cache yang rusak.
        }
      }
      return products;
    } catch (_) {
      return [];
    }
  }

  static Future<void> saveProducts(List<Product> products, DateTime? updated) async {
    if (!isReady) return;
    try {
      final data = products
          .map((product) => jsonEncode(product.toCacheJson()))
          .toList();
      await _box.put('products', data);
      await _box.put('last_updated', updated?.toIso8601String());
    } catch (_) {
      // Cache gagal ditulis tidak boleh menggagalkan aplikasi.
    }
  }

  static String? loadVersionHash() {
    if (!isReady) return null;
    try {
      final value = _box.get('version_hash');
      return value is String && value.isNotEmpty ? value : null;
    } catch (_) {
      return null;
    }
  }

  static Future<void> saveVersionHash(String hash) async {
    if (!isReady) return;
    try {
      await _box.put('version_hash', hash);
    } catch (_) {}
  }

  static DateTime? loadLastUpdated() {
    if (!isReady) return null;
    try {
      final value = _box.get('last_updated');
      if (value is! String || value.isEmpty) return null;
      return DateTime.tryParse(value);
    } catch (_) {
      return null;
    }
  }

  static Future<void> saveLastUpdated(DateTime? value) async {
    if (!isReady) return;
    try {
      await _box.put('last_updated', value?.toIso8601String());
    } catch (_) {}
  }

  static String? loadServerUrl() {
    if (!isReady) return null;
    try {
      final value = _box.get('server_url');
      return value is String && value.trim().isNotEmpty ? value.trim() : null;
    } catch (_) {
      return null;
    }
  }

  static Future<void> saveServerUrl(String value) async {
    if (!isReady) return;
    try {
      await _box.put('server_url', value);
    } catch (_) {}
  }

  static int loadProductColumns() {
    if (!isReady) return AppConfig.defaultProductColumns;
    try {
      final value = _box.get(AppConfig.productColumnsKey);
      if (value is int && (value == 2 || value == 3 || value == 4)) {
        return value;
      }
    } catch (_) {}
    return AppConfig.defaultProductColumns;
  }

  static Future<void> saveProductColumns(int value) async {
    if (!isReady || (value != 2 && value != 3 && value != 4)) return;
    try {
      await _box.put(AppConfig.productColumnsKey, value);
    } catch (_) {}
  }

  static List<String> loadCategories() {
    if (!isReady) return [];
    try {
      final raw = _box.get('categories');
      if (raw is! List) return [];
      return raw
          .map((item) => item.toString().trim())
          .where((item) => item.isNotEmpty)
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> saveCategories(List<String> categories) async {
    if (!isReady) return;
    try {
      await _box.put('categories', categories);
    } catch (_) {}
  }

  static Future<void> clearCatalog() async {
    if (!isReady) return;
    try {
      await _box.delete('products');
      await _box.delete('categories');
      await _box.delete('version_hash');
      await _box.delete('last_updated');
    } catch (_) {}
  }
}
