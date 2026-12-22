import '../utils/formatters.dart';

class Product {
  final int id;
  final String nama;
  final int harga;
  final String kategori;
  final String gambar;
  final String versiGambar;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const Product({
    required this.id,
    required this.nama,
    required this.harga,
    required this.kategori,
    this.gambar = '',
    this.versiGambar = '',
    this.createdAt,
    this.updatedAt,
  });

  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      id: _toInt(json['id']),
      nama: json['nama']?.toString() ?? '',
      harga: _toInt(json['harga']),
      kategori: json['kategori']?.toString() ?? '',
      gambar: json['gambar']?.toString() ?? '',
      versiGambar: json['versi_gambar']?.toString() ?? '',
      createdAt: _toDate(json['created_at']),
      updatedAt: _toDate(json['updated_at']),
    );
  }

  factory Product.fromCacheJson(Map<String, dynamic> json) =>
      Product.fromJson(json);

  Map<String, dynamic> toJson() {
    return {
      'nama': nama,
      'harga': harga,
      'kategori': kategori,
    };
  }

  Map<String, dynamic> toCacheJson() {
    return {
      'id': id,
      'nama': nama,
      'harga': harga,
      'kategori': kategori,
      'gambar': gambar,
      'versi_gambar': versiGambar,
      'created_at': createdAt?.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
    };
  }

  Product copyWith({
    String? nama,
    int? harga,
    String? kategori,
    String? gambar,
    String? versiGambar,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Product(
      id: id,
      nama: nama ?? this.nama,
      harga: harga ?? this.harga,
      kategori: kategori ?? this.kategori,
      gambar: gambar ?? this.gambar,
      versiGambar: versiGambar ?? this.versiGambar,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  String get hargaFormatted => formatRupiah(harga);

  bool get hasImage => gambar.trim().isNotEmpty;

  bool get isFullUrl =>
      gambar.startsWith('http://') || gambar.startsWith('https://');

  static int _toInt(dynamic value) {
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  static DateTime? _toDate(dynamic value) {
    if (value == null) return null;
    return DateTime.tryParse(value.toString());
  }
}
