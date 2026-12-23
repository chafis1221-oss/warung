import 'package:flutter_test/flutter_test.dart';
import 'package:warung_katalog/utils/validators.dart';

void main() {
  group('AppValidators', () {
    test('nama produk menolak kosong, terlalu panjang, dan karakter kontrol', () {
      expect(AppValidators.productName('  Beras 5 kg  '), isNull);
      expect(AppValidators.productName('   '), isNotNull);
      expect(AppValidators.productName('a'.padRight(301, 'a')), isNotNull);
      expect(AppValidators.productName('Beras\n5 kg'), isNotNull);
    });

    test('harga hanya menerima angka positif dalam batas', () {
      expect(AppValidators.price('9.000'), isNull);
      expect(AppValidators.price('0'), isNotNull);
      expect(AppValidators.price(''), isNotNull);
      expect(AppValidators.price('1.000.000.000.001'), isNotNull);
    });

    test('nama kategori menolak kosong, terlalu panjang, dan karakter kontrol', () {
      expect(AppValidators.categoryName('  Sembako  '), isNull);
      expect(AppValidators.categoryName(''), isNotNull);
      expect(AppValidators.categoryName('a'.padRight(101, 'a')), isNotNull);
      expect(AppValidators.categoryName('Sembako\tLain'), isNotNull);
    });

    test('kategori dinormalisasi ke ejaan yang sudah ada', () {
      const categories = ['Minuman', 'Sembako', 'Camilan'];
      expect(AppValidators.canonicalCategory('minuman', categories), 'Minuman');
      expect(AppValidators.canonicalCategory('  SEMBAKO ', categories), 'Sembako');
      expect(AppValidators.canonicalCategory('Baru', categories), 'Baru');
      expect(AppValidators.canonicalCategory('  ', categories), '');
    });
  });
}
