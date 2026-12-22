import '../models/product.dart';

class SearchService {
  static final RegExp _nonAlphanumeric = RegExp(r'[^a-z0-9\s]');
  static final RegExp _spaces = RegExp(r'\s+');

  static String normalize(String text) {
    return text
        .toLowerCase()
        .replaceAll(_nonAlphanumeric, ' ')
        .replaceAll(_spaces, ' ')
        .trim();
  }

  static List<Product> search(String query, List<Product> products) {
    final normalizedQuery = normalize(query);
    if (normalizedQuery.isEmpty) return List<Product>.of(products);

    final tokens = normalizedQuery
        .split(' ')
        .where((token) => token.isNotEmpty)
        .toList();

    final matches = <_SearchMatch>[];
    for (final product in products) {
      final name = normalize(product.nama);
      int? score;

      if (name == normalizedQuery) {
        score = 0;
      } else if (name.startsWith(normalizedQuery)) {
        score = 1;
      } else if (name.contains(normalizedQuery)) {
        score = 2;
      } else if (tokens.every((token) => name.contains(token))) {
        score = 3;
      } else {
        final words = name.split(' ');
        final allPrefixes = tokens.every(
          (token) => words.any((word) => word.startsWith(token)),
        );
        if (allPrefixes) score = 4;
      }

      if (score != null) {
        matches.add(_SearchMatch(product: product, score: score));
      }
    }

    matches.sort((a, b) {
      final byScore = a.score.compareTo(b.score);
      if (byScore != 0) return byScore;
      return a.product.nama.toLowerCase().compareTo(
        b.product.nama.toLowerCase(),
      );
    });

    return matches.map((match) => match.product).toList();
  }
}

class _SearchMatch {
  const _SearchMatch({required this.product, required this.score});

  final Product product;
  final int score;
}
