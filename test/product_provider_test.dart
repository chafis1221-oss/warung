import 'package:flutter_test/flutter_test.dart';
import 'package:warung_katalog/models/product.dart';
import 'package:warung_katalog/providers/product_provider.dart';
import 'package:warung_katalog/services/api_service.dart';

class _FakeApiService extends ApiService {
  _FakeApiService() : super(baseUrl: 'http://server-a:8089');

  List<Product> products = [];
  List<String> categories = [];
  String hash = 'v1';
  int versionCalls = 0;
  final List<Product> updatedInputs = [];

  @override
  Future<Map<String, dynamic>> getVersion() async {
    versionCalls += 1;
    return {'hash': hash};
  }

  @override
  Future<List<Product>> fetchProducts() async => List<Product>.of(products);

  @override
  Future<List<String>> fetchCategories() async => List<String>.of(categories);

  @override
  Future<void> updateProduct(int id, Product product) async {
    updatedInputs.add(product);
  }
}

void main() {
  test('filter kategori tidak peka huruf dan update memakai kategori kanonik', () async {
    final api = _FakeApiService()
      ..products = [
        const Product(id: 1, nama: 'Kopi', harga: 5000, kategori: 'minuman'),
      ]
      ..categories = ['Minuman'];
    final provider = ProductProvider(api: api);

    await provider.sync();
    expect(provider.categories, ['Minuman']);

    provider.setCategory('Minuman');
    expect(provider.products.map((product) => product.id), [1]);

    await provider.updateProduct(
      1,
      const Product(id: 1, nama: 'Kopi', harga: 6000, kategori: 'MINUMAN'),
    );
    expect(api.updatedInputs.single.kategori, 'Minuman');
    expect(provider.productById(1)?.kategori, 'Minuman');
  });

  test('pindah server mengosongkan cache memori dan memaksa sync baru', () async {
    final api = _FakeApiService()
      ..products = [
        const Product(id: 1, nama: 'Kopi', harga: 5000, kategori: 'Minuman'),
      ]
      ..categories = ['Minuman'];
    final provider = ProductProvider(api: api);

    await provider.sync();
    expect(provider.totalProducts, 1);
    expect(api.versionCalls, 1);

    await provider.updateServerUrl('http://server-b:8089');
    expect(provider.totalProducts, 0);

    await provider.sync();
    expect(api.versionCalls, 2);
    expect(provider.totalProducts, 1);
  });
}
