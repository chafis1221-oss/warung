import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:provider/provider.dart';
import 'app.dart';
import 'core/config/app_config.dart';
import 'providers/product_provider.dart';
import 'services/api_service.dart';
import 'services/cache_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Hive.initFlutter();
    await Hive.openBox<dynamic>(CacheService.boxName);
  } catch (_) {}

  final savedUrl = CacheService.loadServerUrl();
  final api = ApiService(baseUrl: savedUrl ?? AppConfig.defaultBaseUrl);
  final provider = ProductProvider(api: api);

  runApp(
    ChangeNotifierProvider<ProductProvider>.value(
      value: provider,
      child: const WarungApp(),
    ),
  );

  unawaited(provider.sync());
}
