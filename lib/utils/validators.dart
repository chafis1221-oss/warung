class AppValidators {
  static final RegExp _controlChars = RegExp('[\u0000-\u001F\u007F]');

  static bool hasControlChars(String value) => _controlChars.hasMatch(value);

  static String? productName(String? value) {
    final text = (value ?? '').trim();
    if (text.isEmpty) return 'Nama produk wajib diisi';
    if (text.length > 300) return 'Nama produk terlalu panjang';
    if (hasControlChars(text)) {
      return 'Nama produk mengandung karakter tidak valid';
    }
    return null;
  }

  static String? price(String? value) {
    final digits = (value ?? '').replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return 'Harga wajib diisi';
    final price = int.tryParse(digits);
    if (price == null) return 'Harga tidak valid';
    if (price <= 0) return 'Harga harus lebih dari 0';
    if (price > 1000000000000) return 'Harga terlalu besar';
    return null;
  }

  static String? categoryName(String? value) {
    final text = (value ?? '').trim();
    if (text.isEmpty) return 'Nama kategori wajib diisi';
    if (text.length > 100) {
      return 'Nama kategori terlalu panjang (maks 100 karakter)';
    }
    if (hasControlChars(text)) {
      return 'Kategori mengandung karakter tidak valid';
    }
    return null;
  }

  static String canonicalCategory(String raw, Iterable<String> categories) {
    final target = raw.trim().toLowerCase();
    if (target.isEmpty) return '';
    for (final category in categories) {
      final value = category.trim();
      if (value.toLowerCase() == target) return value;
    }
    return raw.trim();
  }
}
