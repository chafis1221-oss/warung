import '../models/product.dart';

class SearchService {
  static final RegExp _nonAlphanumeric = RegExp(r'[^a-z0-9\s]');
  static final RegExp _spaces = RegExp(r'\s+');
  static final Expando<_IndexedProduct> _productIndex =
      Expando<_IndexedProduct>();

  static String normalize(String text) {
    return text
        .toLowerCase()
        .replaceAll(_nonAlphanumeric, ' ')
        .replaceAll(_spaces, ' ')
        .trim();
  }

  static String lowercaseName(Product product) {
    return (_productIndex[product] ??= _IndexedProduct(product)).lowercaseName;
  }

  static int _maxDistance(int tokenLength) {
    if (tokenLength <= 2) return 0;
    if (tokenLength <= 5) return 1;
    return 2;
  }

  static int _editDistance(String a, String b, int maxAllowed) {
    if (a == b) return 0;
    final lenA = a.length;
    final lenB = b.length;
    if ((lenA - lenB).abs() > maxAllowed) return maxAllowed + 1;
    if (lenA == 0) return lenB;
    if (lenB == 0) return lenA;

    var prevPrev = List<int>.filled(lenB + 1, 0);
    var prev = List<int>.generate(lenB + 1, (j) => j);
    var curr = List<int>.filled(lenB + 1, 0);

    for (var i = 1; i <= lenA; i++) {
      curr[0] = i;
      var rowMin = curr[0];
      final charA = a.codeUnitAt(i - 1);

      for (var j = 1; j <= lenB; j++) {
        final charB = b.codeUnitAt(j - 1);
        final cost = charA == charB ? 0 : 1;
        var val = prev[j] + 1;
        final ins = curr[j - 1] + 1;
        if (ins < val) val = ins;
        final sub = prev[j - 1] + cost;
        if (sub < val) val = sub;

        if (i > 1 &&
            j > 1 &&
            charA == b.codeUnitAt(j - 2) &&
            a.codeUnitAt(i - 2) == charB) {
          final trans = prevPrev[j - 2] + 1;
          if (trans < val) val = trans;
        }

        curr[j] = val;
        if (val < rowMin) rowMin = val;
      }

      if (rowMin > maxAllowed) return maxAllowed + 1;
      final tmp = prevPrev;
      prevPrev = prev;
      prev = curr;
      curr = tmp;
    }

    return prev[lenB];
  }

  static int? _fuzzyTokenDistance(String token, List<String> words) {
    final maxAllowed = _maxDistance(token.length);
    if (maxAllowed == 0) return null;

    int? best;
    for (final word in words) {
      if (word.isEmpty) continue;
      final dist = _editDistance(token, word, maxAllowed);
      if (dist <= maxAllowed) {
        if (best == null || dist < best) best = dist;
        if (best == 0) return 0;
      } else if (word.length > token.length + 1) {
        final sliceLen = token.length <= word.length ? token.length : word.length;
        final prefixDist = _editDistance(
          token,
          word.substring(0, sliceLen),
          maxAllowed,
        );
        if (prefixDist <= maxAllowed && (best == null || prefixDist < best)) {
          best = prefixDist;
        }
      }
    }
    return best;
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
      final indexed = _productIndex[product] ??= _IndexedProduct(product);
      final name = indexed.normalizedName;
      final words = indexed.words;
      int? score;
      var fuzzyPenalty = 0;

      if (name == normalizedQuery) {
        score = 0;
      } else if (name.startsWith(normalizedQuery)) {
        score = 1;
      } else if (name.contains(normalizedQuery)) {
        score = 2;
      } else if (tokens.every((token) => name.contains(token))) {
        score = 3;
      } else if (tokens.every(
        (token) => words.any((word) => word.startsWith(token)),
      )) {
        score = 4;
      } else {
        var allMatched = true;
        var totalDistance = 0;
        for (final token in tokens) {
          if (name.contains(token) ||
              words.any((word) => word.startsWith(token))) {
            continue;
          }
          final dist = _fuzzyTokenDistance(token, words);
          if (dist == null) {
            allMatched = false;
            break;
          }
          totalDistance += dist;
        }
        if (allMatched) {
          score = 5;
          fuzzyPenalty = totalDistance;
        }
      }

      if (score != null) {
        matches.add(
          _SearchMatch(
            product: product,
            score: score,
            fuzzyPenalty: fuzzyPenalty,
          ),
        );
      }
    }

    matches.sort((a, b) {
      final byScore = a.score.compareTo(b.score);
      if (byScore != 0) return byScore;
      final byPenalty = a.fuzzyPenalty.compareTo(b.fuzzyPenalty);
      if (byPenalty != 0) return byPenalty;
      return lowercaseName(a.product).compareTo(lowercaseName(b.product));
    });

    return matches.map((match) => match.product).toList();
  }
}

class _IndexedProduct {
  _IndexedProduct(Product product)
    : normalizedName = SearchService.normalize(product.nama),
      lowercaseName = product.nama.toLowerCase();

  final String normalizedName;
  final String lowercaseName;
  late final List<String> words = normalizedName
      .split(' ')
      .where((word) => word.isNotEmpty)
      .toList();
}

class _SearchMatch {
  const _SearchMatch({
    required this.product,
    required this.score,
    this.fuzzyPenalty = 0,
  });

  final Product product;
  final int score;
  final int fuzzyPenalty;
}
