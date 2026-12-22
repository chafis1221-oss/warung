import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../core/config/app_config.dart';
import '../models/product.dart';

class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

class ApiService {
  ApiService({String? baseUrl, http.Client? client})
      : _baseUrl = AppConfig.normalizeBaseUrl(
          baseUrl ?? AppConfig.defaultBaseUrl,
        ),
        _client = client ?? http.Client();

  static const Map<String, String> _jsonHeaders = {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
  };

  final http.Client _client;
  String _baseUrl;

  String get baseUrl => _baseUrl;

  void updateBaseUrl(String raw) {
    _baseUrl = AppConfig.normalizeBaseUrl(raw);
  }

  void dispose() {
    _client.close();
  }

  Uri _uri(String path) => Uri.parse('$_baseUrl$path');

  String imageUrl(Product product) {
    final gambar = product.gambar.trim();
    if (gambar.isEmpty) return '';
    if (product.isFullUrl) return gambar;
    final version = product.versiGambar.isEmpty
        ? ''
        : '?v=${Uri.encodeQueryComponent(product.versiGambar)}';
    return '$_baseUrl/images/${Uri.encodeComponent(gambar)}$version';
  }

  Future<bool> testConnection() async {
    try {
      final response = await _client
          .get(_uri('/health'))
          .timeout(AppConfig.healthTimeout);
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  Future<Map<String, dynamic>> getVersion() {
    return _withErrors(() async {
      final response = await _client
          .get(_uri('/api/products/version'))
          .timeout(AppConfig.versionTimeout);
      if (response.statusCode != 200) {
        throw _errorFromBody(response.statusCode, _body(response));
      }
      final decoded = json.decode(_body(response));
      if (decoded is Map) {
        return Map<String, dynamic>.from(decoded);
      }
      throw const ApiException('Respons versi server tidak valid');
    });
  }

  Future<List<Product>> fetchProducts() {
    return _withErrors(() async {
      final response = await _client
          .get(_uri('/api/products'))
          .timeout(AppConfig.requestTimeout);
      if (response.statusCode != 200) {
        throw _errorFromBody(response.statusCode, _body(response));
      }
      final decoded = json.decode(_body(response));
      if (decoded is! List) {
        throw const ApiException('Respons produk tidak valid');
      }
      return decoded
          .whereType<Map>()
          .map((item) => Product.fromJson(Map<String, dynamic>.from(item)))
          .toList();
    });
  }

  Future<List<String>> fetchCategories() {
    return _withErrors(() async {
      final response = await _client
          .get(_uri('/api/categories'))
          .timeout(AppConfig.requestTimeout);
      if (response.statusCode != 200) {
        throw _errorFromBody(response.statusCode, _body(response));
      }
      final decoded = json.decode(_body(response));
      if (decoded is! List) {
        throw const ApiException('Respons kategori tidak valid');
      }
      return decoded
          .map((item) => item.toString().trim())
          .where((item) => item.isNotEmpty)
          .toList();
    });
  }

  Future<String> createCategory(String nama) {
    return _withErrors(() async {
      final response = await _client
          .post(
            _uri('/api/categories'),
            headers: _jsonHeaders,
            body: json.encode({'nama': nama}),
          )
          .timeout(AppConfig.requestTimeout);
      if (response.statusCode == 201) {
        final map = _decodeMap(response);
        return map['nama']?.toString().trim() ?? nama.trim();
      }
      throw _errorFromBody(
        response.statusCode,
        _body(response),
        'Gagal menambah kategori',
      );
    });
  }

  Future<int> deleteCategory(String nama) {
    return _withErrors(() async {
      final response = await _client
          .delete(_uri('/api/categories/${Uri.encodeComponent(nama)}'))
          .timeout(AppConfig.requestTimeout);
      if (response.statusCode == 200) {
        final body = _body(response).trim();
        if (body.isEmpty) return 0;
        final decoded = json.decode(body);
        if (decoded is Map && decoded['cleared_products'] is num) {
          return (decoded['cleared_products'] as num).toInt();
        }
        return 0;
      }
      throw _errorFromBody(
        response.statusCode,
        _body(response),
        'Gagal menghapus kategori',
      );
    });
  }

  Future<Product> createProduct(Product product) {
    return _withErrors(() async {
      final response = await _client
          .post(
            _uri('/api/products'),
            headers: _jsonHeaders,
            body: json.encode(product.toJson()),
          )
          .timeout(AppConfig.requestTimeout);
      if (response.statusCode == 201) {
        return Product.fromJson(_decodeMap(response));
      }
      throw _errorFromBody(response.statusCode, _body(response), 'Gagal menyimpan produk');
    });
  }

  Future<void> updateProduct(int id, Product product) {
    return _withErrors(() async {
      final response = await _client
          .put(
            _uri('/api/products/$id'),
            headers: _jsonHeaders,
            body: json.encode(product.toJson()),
          )
          .timeout(AppConfig.requestTimeout);
      if (response.statusCode != 200) {
        throw _errorFromBody(response.statusCode, _body(response), 'Gagal memperbarui produk');
      }
    });
  }

  Future<void> deleteProduct(int id) {
    return _withErrors(() async {
      final response = await _client
          .delete(_uri('/api/products/$id'))
          .timeout(AppConfig.requestTimeout);
      if (response.statusCode != 204) {
        throw _errorFromBody(response.statusCode, _body(response), 'Gagal menghapus produk');
      }
    });
  }

  Future<Map<String, String>> uploadImage(int id, String filePath) async {
    http.MultipartFile file;
    try {
      file = await http.MultipartFile.fromPath('gambar', filePath);
    } catch (_) {
      throw const ApiException('Gagal membaca file gambar');
    }

    return _withErrors(() async {
      final request = http.MultipartRequest(
        'POST',
        _uri('/api/products/$id/image'),
      );
      request.files.add(file);
      final streamed = await _client
          .send(request)
          .timeout(AppConfig.uploadTimeout);
      final body = await streamed.stream
          .bytesToString()
          .timeout(AppConfig.uploadTimeout);
      if (streamed.statusCode == 200) {
        final decoded = json.decode(body);
        if (decoded is Map) {
          final map = Map<String, dynamic>.from(decoded);
          return {
            'gambar': map['gambar']?.toString() ?? '',
            'versi_gambar': map['versi_gambar']?.toString() ?? '',
          };
        }
        throw const ApiException('Respons upload tidak valid');
      }
      throw _errorFromBody(streamed.statusCode, body, 'Gagal mengunggah gambar');
    });
  }

  Future<T> _withErrors<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw const ApiException('Koneksi ke server terlalu lama');
    } on FormatException {
      throw const ApiException('Respons server tidak valid');
    } catch (_) {
      throw const ApiException('Tidak dapat terhubung ke server');
    }
  }

  String _body(http.Response response) {
    try {
      return utf8.decode(response.bodyBytes);
    } catch (_) {
      return response.body;
    }
  }

  Map<String, dynamic> _decodeMap(http.Response response) {
    final decoded = json.decode(_body(response));
    if (decoded is Map) return Map<String, dynamic>.from(decoded);
    throw const ApiException('Respons server tidak valid');
  }

  ApiException _errorFromBody(int status, String body, [String? fallback]) {
    String? serverMessage;
    try {
      final decoded = json.decode(body);
      if (decoded is Map && decoded['message'] is String) {
        final message = (decoded['message'] as String).trim();
        if (message.isNotEmpty) serverMessage = message;
      }
    } catch (_) {}

    final message = serverMessage ?? _fallbackMessage(status, fallback);
    return ApiException(message, statusCode: status);
  }

  String _fallbackMessage(int status, String? fallback) {
    if (status == 404) return 'Data tidak ditemukan di server';
    if (status == 413) return 'Ukuran gambar terlalu besar (maksimal 5 MB)';
    if (status == 429) return 'Terlalu banyak permintaan, coba lagi sebentar lagi';
    if (status >= 500) return 'Server sedang bermasalah, coba lagi';
    return fallback ?? 'Permintaan gagal diproses';
  }
}
