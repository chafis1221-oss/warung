import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:provider/provider.dart';
import 'app.dart';
import 'core/config/app_config.dart';
import 'core/theme/app_colors.dart';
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
        home: const _BootstrapScreen(),
      );
    }
    return ChangeNotifierProvider<ProductProvider>.value(
      value: provider,
      child: const WarungApp(),
    );
  }
}

class _BootstrapScreen extends StatelessWidget {
  const _BootstrapScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: AppColors.skySoft,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Icon(
                Icons.storefront_outlined,
                size: 32,
                color: AppColors.skyDark,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              AppConfig.appName,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Menyiapkan katalog...',
              style: TextStyle(fontSize: 13, color: AppColors.textMuted),
            ),
            const SizedBox(height: 20),
            const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            ),
          ],
        ),
      ),
    );
  }
}
