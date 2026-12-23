import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:provider/provider.dart';
import 'app.dart';
import 'core/config/app_config.dart';
import 'core/theme/app_theme.dart';
import 'providers/product_provider.dart';
import 'services/api_service.dart';
import 'services/cache_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const WarungBootstrap());
}

class WarungBootstrap extends StatefulWidget {
  const WarungBootstrap({super.key});

  @override
  State<WarungBootstrap> createState() => _WarungBootstrapState();
}

class _WarungBootstrapState extends State<WarungBootstrap> {
  ProductProvider? _provider;

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    try {
      await Hive.initFlutter();
      await Hive.openBox<dynamic>(CacheService.boxName);
    } catch (_) {}

    final savedUrl = CacheService.loadServerUrl();
    final api = ApiService(baseUrl: savedUrl ?? AppConfig.defaultBaseUrl);
    final provider = ProductProvider(api: api);
    if (!mounted) return;
    setState(() => _provider = provider);
    unawaited(provider.sync());
  }

  @override
  Widget build(BuildContext context) {
    final provider = _provider;
    if (provider == null) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        ),
      );
    }
    return ChangeNotifierProvider<ProductProvider>.value(
      value: provider,
      child: const WarungApp(),
    );
  }
}
