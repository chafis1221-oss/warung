import 'package:flutter/foundation.dart';
import '../core/config/app_config.dart';
import '../models/product.dart';
import '../services/api_service.dart';
import '../services/cache_service.dart';
import '../services/search_service.dart';

enum ConnectionStatus { connecting, online, offline, serverError }

enum SortMode { nameAsc, nameDesc, priceLow, priceHigh }

String sortModeLabel(SortMode mode) {
  switch (mode) {
    case SortMode.nameAsc:
      return 'Nama A-Z';
    case SortMode.nameDesc:
      return 'Nama Z-A';
    case SortMode.priceLow:
      return 'Harga terendah';
    case SortMode.priceHigh:
      return 'Harga tertinggi';
  }
}

class ProductProvider extends ChangeNotifier {
  ProductProvider({required this.api}) {
    _restoreCache();
  }

  final ApiService api;

  List<Product> _products = [];
  List<Product> _filteredProducts = [];
  String _searchQuery = '';
  String _selectedCategory = '';
  SortMode _sortMode = SortMode.nameAsc;
  ConnectionStatus _status = ConnectionStatus.connecting;
  bool _isSyncing = false;
  bool _hasSnapshot = false;
  DateTime? _lastUpdated;
  String _versionHash = '';
  String? _syncError;
  Future<bool>? _activeSync;
  Future<void> _operationQueue = Future<void>.value();

  Future<T> _enqueue<T>(Future<T> Function() action) {
    final result = _operationQueue.then((_) => action());
    _operationQueue = result.then<void>(
      (_) {},
      onError: (Object _, StackTrace __) {},
    );
    return result;
  }

  List<Product> get products => _filteredProducts;
  List<Product> get allProducts => List.unmodifiable(_products);
  List<String> get categories => _buildCategories();
  SortMode get sortMode => _sortMode;
  ConnectionStatus get status => _status;
  bool get isSyncing => _isSyncing;
  bool get canWrite => _status == ConnectionStatus.online;
  String? get syncError => _syncError;
  String get searchQuery => _searchQuery;
  String get selectedCategory => _selectedCategory;
  String get serverUrl => api.baseUrl;
  DateTime? get lastUpdated => _lastUpdated;
  int get totalProducts => _products.length;
  int get visibleProducts => _filteredProducts.length;
  bool get hasAnyProduct => _products.isNotEmpty;

  void _restoreCache() {
    if (!CacheService.isReady) {
      _applyFilters();
      return;
    }
    _products = CacheService.loadProducts();
    _hasSnapshot = CacheService.hasCatalogSnapshot();
    _versionHash = CacheService.loadVersionHash() ?? '';
    _lastUpdated = CacheService.loadLastUpdated();
    _applyFilters();
  }

  List<String> _buildCategories() {
    final unique = <String>{};
    for (final product in _products) {
      final category = product.kategori.trim();
      if (category.isNotEmpty) unique.add(category);
    }
    final list = unique.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return list;
  }

  void _validateSelectedCategory() {
    if (_selectedCategory.isEmpty) return;
    final exists = _products.any((p) => p.kategori == _selectedCategory);
    if (!exists) _selectedCategory = '';
  }

  void _applyFilters() {
    var result = SearchService.search(_searchQuery, _products);
    if (_selectedCategory.isNotEmpty) {
      result = result
          .where((product) => product.kategori == _selectedCategory)
          .toList();
    }

    switch (_sortMode) {
      case SortMode.nameAsc:
        result.sort(
          (a, b) => a.nama.toLowerCase().compareTo(b.nama.toLowerCase()),
        );
        break;
      case SortMode.nameDesc:
        result.sort(
          (a, b) => b.nama.toLowerCase().compareTo(a.nama.toLowerCase()),
        );
        break;
      case SortMode.priceLow:
        result.sort((a, b) => a.harga.compareTo(b.harga));
        break;
      case SortMode.priceHigh:
        result.sort((a, b) => b.harga.compareTo(a.harga));
        break;
    }
    _filteredProducts = result;
  }

  void setSearch(String query) {
    if (_searchQuery == query) return;
    _searchQuery = query;
    _applyFilters();
    notifyListeners();
  }

  void setCategory(String category) {
    if (_selectedCategory == category) return;
    _selectedCategory = category;
    _applyFilters();
    notifyListeners();
  }

  void setSortMode(SortMode mode) {
    if (_sortMode == mode) return;
    _sortMode = mode;
    _applyFilters();
    notifyListeners();
  }

  void resetFilters() {
    _searchQuery = '';
    _selectedCategory = '';
    _applyFilters();
    notifyListeners();
  }

  Product? productById(int id) {
    for (final product in _products) {
      if (product.id == id) return product;
    }
    return null;
  }

  String imageUrl(Product product) => api.imageUrl(product);

  Future<bool> sync() {
    final active = _activeSync;
    if (active != null) return active;

    final future = _enqueue(() async {
      try {
        return await _performSync();
      } catch (_) {
        return false;
      } finally {
        _activeSync = null;
      }
    });
    _activeSync = future;
    return future;
  }

  Future<bool> _performSync() async {
    _isSyncing = true;
    notifyListeners();

    try {
      final version = await api.getVersion();
      final newHash = version['hash']?.toString() ?? '';
      if (newHash.isEmpty) {
        throw const ApiException('Respons versi server tidak valid');
      }

      if (newHash != _versionHash || !_hasSnapshot) {
        final fresh = await api.fetchProducts();
        _products = fresh;
        _versionHash = newHash;
        _hasSnapshot = true;
        _validateSelectedCategory();
        _applyFilters();
      }

      final now = DateTime.now();
      _lastUpdated = now;
      _status = ConnectionStatus.online;
      _syncError = null;
      await CacheService.saveProducts(_products, now);
      await CacheService.saveVersionHash(_versionHash);
    } on ApiException catch (error) {
      _status = (error.statusCode != null && error.statusCode! >= 500)
          ? ConnectionStatus.serverError
          : ConnectionStatus.offline;
      _syncError = error.message;
    } catch (_) {
      _status = ConnectionStatus.offline;
      _syncError = 'Tidak dapat terhubung ke server';
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
    return _status == ConnectionStatus.online;
  }

  void _markWriteFailure(ApiException error) {
    if (error.statusCode == null || error.statusCode! >= 500) {
      _status = (error.statusCode != null && error.statusCode! >= 500)
          ? ConnectionStatus.serverError
          : ConnectionStatus.offline;
      _syncError = error.message;
      notifyListeners();
    }
  }

  Future<void> _persistAfterMutation() async {
    _status = ConnectionStatus.online;
    _syncError = null;
    _lastUpdated = DateTime.now();
    _hasSnapshot = true;
    _validateSelectedCategory();
    _applyFilters();
    notifyListeners();
    await CacheService.saveProducts(_products, _lastUpdated);
    await CacheService.saveLastUpdated(_lastUpdated);
  }

  Future<Product> createProduct(Product input) {
    return _enqueue(() async {
      try {
        final created = await api.createProduct(input);
        _products = [..._products, created];
        await _persistAfterMutation();
        return created;
      } on ApiException catch (error) {
        _markWriteFailure(error);
        rethrow;
      }
    });
  }

  Future<void> updateProduct(int id, Product input) {
    return _enqueue(() async {
      try {
        final index = _products.indexWhere((product) => product.id == id);
        if (index == -1) {
          throw const ApiException('Produk tidak ditemukan');
        }
        await api.updateProduct(id, input);
        final updated = _products[index].copyWith(
          nama: input.nama,
          harga: input.harga,
          kategori: input.kategori,
          updatedAt: DateTime.now(),
        );
        _products = [..._products]..[index] = updated;
        await _persistAfterMutation();
      } on ApiException catch (error) {
        _markWriteFailure(error);
        rethrow;
      }
    });
  }

  Future<void> deleteProduct(int id) {
    return _enqueue(() async {
      try {
        await api.deleteProduct(id);
        _products = _products.where((product) => product.id != id).toList();
        await _persistAfterMutation();
      } on ApiException catch (error) {
        _markWriteFailure(error);
        rethrow;
      }
    });
  }

  Future<Product> uploadImage(int id, String filePath) {
    return _enqueue(() async {
      try {
        final result = await api.uploadImage(id, filePath);
        final index = _products.indexWhere((product) => product.id == id);
        if (index == -1) {
          throw const ApiException('Produk tidak ditemukan');
        }
        final updated = _products[index].copyWith(
          gambar: result['gambar'] ?? '',
          versiGambar: result['versi_gambar'] ?? '',
          updatedAt: DateTime.now(),
        );
        _products = [..._products]..[index] = updated;
        await _persistAfterMutation();
        return updated;
      } on ApiException catch (error) {
        _markWriteFailure(error);
        rethrow;
      }
    });
  }

  Future<bool> testConnection() => api.testConnection();

  Future<void> updateServerUrl(String raw) {
    return _enqueue(() async {
      final normalized = AppConfig.normalizeBaseUrl(raw);
      api.updateBaseUrl(normalized);
      await CacheService.saveServerUrl(normalized);
      notifyListeners();
    });
  }

  Future<void> clearCache() async {
    final wasOnline = _status == ConnectionStatus.online;
    await _enqueue(() async {
      await CacheService.clearCatalog();
      _products = [];
      _filteredProducts = [];
      _searchQuery = '';
      _selectedCategory = '';
      _versionHash = '';
      _lastUpdated = null;
      _hasSnapshot = false;
      _status = wasOnline ? ConnectionStatus.connecting : _status;
      _syncError = wasOnline ? null : _syncError;
      _applyFilters();
      notifyListeners();
    });
    if (wasOnline) {
      await sync();
    }
  }
}
