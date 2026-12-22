import 'package:flutter_test/flutter_test.dart';
import 'package:warung_katalog/models/product.dart';
import 'package:warung_katalog/utils/formatters.dart';

void main() {
  group('Product', () {
    test('fromJson memetakan field dan tipe data dengan benar', () {
      final product = Product.fromJson({
        'id': 371,
        'nama': 'Biskuit malkist',
        'harga': 9000,
        'kategori': 'Camilan',
        'gambar': 'abc.jpg',
        'versi_gambar': 'hash123',
        'created_at': '2026-07-29T10:24:34.000Z',
        'updated_at': '2026-07-29T10:31:20.000Z',
      });

      expect(product.id, 371);
      expect(product.nama, 'Biskuit malkist');
      expect(product.harga, 9000);
      expect(product.kategori, 'Camilan');
      expect(product.gambar, 'abc.jpg');
      expect(product.versiGambar, 'hash123');
      expect(product.hargaFormatted, 'Rp 9.000');
      expect(product.hasImage, isTrue);
      expect(product.isFullUrl, isFalse);
      expect(product.createdAt, isNotNull);
      expect(product.updatedAt, isNotNull);
    });

    test('toJson hanya mengirim field yang diterima API', () {
      const product = Product(
        id: 1,
        nama: 'Beras 5 kg',
        harga: 75000,
        kategori: 'Sembako',
        gambar: 'beras.jpg',
        versiGambar: 'abc',
      );

      expect(product.toJson(), {
        'nama': 'Beras 5 kg',
        'harga': 75000,
        'kategori': 'Sembako',
      });
    });

    test('toCacheJson dan fromCacheJson mempertahankan gambar dan waktu', () {
      final original = Product(
        id: 7,
        nama: 'Kopi Bubuk',
        harga: 12000,
        kategori: 'Minuman',
        gambar: 'kopi.jpg',
        versiGambar: 'v1',
        createdAt: DateTime.utc(2026, 1, 2, 3, 4, 5),
        updatedAt: DateTime.utc(2026, 2, 3, 4, 5, 6),
      );

      final restored = Product.fromCacheJson(original.toCacheJson());

      expect(restored.id, original.id);
      expect(restored.nama, original.nama);
      expect(restored.harga, original.harga);
      expect(restored.kategori, original.kategori);
      expect(restored.gambar, original.gambar);
      expect(restored.versiGambar, original.versiGambar);
      expect(restored.createdAt, original.createdAt);
      expect(restored.updatedAt, original.updatedAt);
    });

    test('copyWith mempertahankan id dan gambar', () {
      const original = Product(
        id: 10,
        nama: 'Sabun',
        harga: 5000,
        kategori: 'Kebersihan',
        gambar: 'sabun.jpg',
        versiGambar: 'v2',
      );

      final updated = original.copyWith(nama: 'Sabun Wangi', harga: 7000);

      expect(updated.id, 10);
      expect(updated.nama, 'Sabun Wangi');
      expect(updated.harga, 7000);
      expect(updated.gambar, 'sabun.jpg');
      expect(updated.versiGambar, 'v2');
    });
  });

  group('Format angka', () {
    test('formatRupiah memakai pemisah ribuan titik', () {
      expect(formatRupiah(0), 'Rp 0');
      expect(formatRupiah(9000), 'Rp 9.000');
      expect(formatRupiah(1250000), 'Rp 1.250.000');
      expect(formatRupiah(-5000), '-Rp 5.000');
    });

    test('formatThousands hanya angka dengan titik', () {
      expect(formatThousands(9000), '9.000');
      expect(formatThousands(1000000), '1.000.000');
    });
  });
}
