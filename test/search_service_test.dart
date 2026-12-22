import 'package:flutter_test/flutter_test.dart';
import 'package:warung_katalog/models/product.dart';
import 'package:warung_katalog/services/search_service.dart';

Product _product(int id, String nama, {String kategori = ''}) {
  return Product(id: id, nama: nama, harga: 1000 * id, kategori: kategori);
}

void main() {
  group('SearchService', () {
    final products = [
      _product(1, 'Beras Pandan Wangi 5 kg', kategori: 'Sembako'),
      _product(2, 'Minyak Goreng 1L', kategori: 'Sembako'),
      _product(3, 'Teh Manis', kategori: 'Minuman'),
      _product(4, 'Kopi Bubuk', kategori: 'Minuman'),
    ];

    test('normalize lowercase dan menghapus tanda baca', () {
      expect(SearchService.normalize('  Teh—Manis!! '), 'teh manis');
      expect(SearchService.normalize('Beras  5   KG'), 'beras 5 kg');
    });

    test('query kosong mengembalikan semua produk', () {
      final result = SearchService.search('   ', products);
      expect(result.length, products.length);
    });

    test('pencarian tidak peka huruf besar dan tanda baca', () {
      final result = SearchService.search('BERAS!!!', products);
      expect(result.map((p) => p.id), [1]);
    });

    test('semua kata query harus cocok', () {
      final result = SearchService.search('beras 5', products);
      expect(result.map((p) => p.id), [1]);
    });

    test('toleransi salah ketik ringan untuk token panjang', () {
      final result = SearchService.search('beras pandan wangy', products);
      expect(result.map((p) => p.id), [1]);
    });

    test('toleransi transposisi huruf', () {
      final result = SearchService.search('kpoi', products);
      expect(result.map((p) => p.id), [4]);
    });

    test('query 2 huruf yang salah tidak dicocokkan sembarangan', () {
      expect(SearchService.search('zz', products), isEmpty);
    });

    test('toleransi salah ketik di awal kata panjang', () {
      final result = SearchService.search('mynyak', products);
      expect(result.map((p) => p.id), [2]);
    });

    test('tidak ada hasil untuk kata yang tidak cocok', () {
      expect(SearchService.search('sepatu', products), isEmpty);
    });

    test('hasil diurutkan dari kecocokan paling relevan', () {
      final data = [
        _product(1, 'Susu Kopi'),
        _product(2, 'Kopi Susu'),
        _product(3, 'Kopi'),
      ];

      final result = SearchService.search('kopi', data);
      expect(result.map((p) => p.id), [3, 2, 1]);
    });
  });
}
