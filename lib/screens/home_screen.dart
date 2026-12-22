import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../core/config/app_config.dart';
import '../core/theme/app_colors.dart';
import '../models/product.dart';
import '../providers/product_provider.dart';
import '../utils/formatters.dart';
import '../widgets/product_card.dart';
import 'category_management_screen.dart';
import 'product_detail_screen.dart';
import 'product_form_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;
  Timer? _pollTimer;
  bool _isResumed = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _pollTimer = Timer.periodic(AppConfig.syncInterval, (_) {
      if (!_isResumed || !mounted) return;
      context.read<ProductProvider>().sync();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _debounce?.cancel();
    _pollTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _isResumed = true;
      if (mounted) {
        context.read<ProductProvider>().sync();
      }
    } else {
      _isResumed = false;
    }
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(AppConfig.searchDebounce, () {
      if (!mounted) return;
      context.read<ProductProvider>().setSearch(value);
    });
  }

  void _clearSearch() {
    _debounce?.cancel();
    _searchController.clear();
    context.read<ProductProvider>().setSearch('');
  }

  void _resetFilters(ProductProvider provider) {
    _debounce?.cancel();
    _searchController.clear();
    provider.resetFilters();
  }

  Future<void> _refresh() async {
    final provider = context.read<ProductProvider>();
    await provider.sync();
    if (!mounted) return;
    if (provider.status != ConnectionStatus.online) {
      final message = provider.syncError ?? 'Tidak dapat terhubung ke server';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    }
  }

  Future<void> _openForm({Product? product}) async {
    final result = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => ProductFormScreen(product: product)),
    );
    if (!mounted || result == null || result.isEmpty) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(result)),
    );
  }

  Future<void> _openDetail(Product product) async {
    final result = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => ProductDetailScreen(productId: product.id),
      ),
    );
    if (!mounted || result == null || result.isEmpty) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(result)),
    );
  }

  Future<void> _openSettings() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => const SettingsScreen()),
    );
  }

  Future<void> _openCategories() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => const CategoryManagementScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final canWrite = context.select<ProductProvider, bool>((p) => p.canWrite);

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: const Text(
          AppConfig.appName,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            tooltip: 'Tambah produk',
            onPressed: canWrite ? () => _openForm() : null,
            icon: const Icon(Icons.add_circle_outline),
          ),
          IconButton(
            tooltip: 'Kelola kategori',
            onPressed: _openCategories,
            icon: const Icon(Icons.category_outlined),
          ),
          IconButton(
            tooltip: 'Pengaturan',
            onPressed: _openSettings,
            icon: const Icon(Icons.settings_outlined),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Consumer<ProductProvider>(
        builder: (context, provider, _) {
          return SafeArea(
            child: Column(
              children: [
                if (provider.isSyncing)
                  const LinearProgressIndicator(
                    minHeight: 2,
                    backgroundColor: AppColors.skySoft,
                    color: AppColors.sky,
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                  child: _buildSearchField(),
                ),
                _buildCategories(provider),
                _buildInfoRow(provider),
                _buildStatusBanner(provider),
                Expanded(child: _buildContent(provider)),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildSearchField() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(
            color: AppColors.shadow,
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: TextField(
        controller: _searchController,
        onChanged: _onSearchChanged,
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          hintText: 'Cari produk...',
          prefixIcon: const Icon(Icons.search, color: AppColors.skyDark),
          suffixIcon: ValueListenableBuilder<TextEditingValue>(
            valueListenable: _searchController,
            builder: (context, value, _) {
              if (value.text.isEmpty) return const SizedBox.shrink();
              return IconButton(
                tooltip: 'Hapus pencarian',
                onPressed: _clearSearch,
                icon: const Icon(Icons.clear, color: AppColors.textSecondary),
              );
            },
          ),
          filled: false,
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
        ),
      ),
    );
  }

  Widget _buildCategories(ProductProvider provider) {
    final categories = provider.categories;
    return SizedBox(
      height: 42,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          _CategoryChip(
            label: 'Semua',
            selected: provider.selectedCategory.isEmpty,
            onSelected: () => provider.setCategory(''),
          ),
          for (final category in categories)
            Padding(
              padding: const EdgeInsets.only(left: 8),
              child: _CategoryChip(
                label: category,
                selected: provider.selectedCategory == category,
                onSelected: () => provider.setCategory(category),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(ProductProvider provider) {
    final countLabel = provider.visibleProducts == provider.totalProducts
        ? '${provider.totalProducts} produk'
        : '${provider.visibleProducts} dari ${provider.totalProducts} produk';

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 6),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  countLabel,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _syncCaption(provider),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          PopupMenuButton<SortMode>(
            tooltip: 'Urutkan: ${sortModeLabel(provider.sortMode)}',
            initialValue: provider.sortMode,
            onSelected: provider.setSortMode,
            icon: const Icon(Icons.sort, color: AppColors.skyDark),
            itemBuilder: (context) {
              return [
                for (final mode in SortMode.values)
                  PopupMenuItem<SortMode>(
                    value: mode,
                    child: Row(
                      children: [
                        if (mode == provider.sortMode)
                          const Icon(Icons.check, size: 18, color: AppColors.sky)
                        else
                          const SizedBox(width: 18),
                        const SizedBox(width: 8),
                        Text(sortModeLabel(mode)),
                      ],
                    ),
                  ),
              ];
            },
          ),
        ],
      ),
    );
  }

  String _syncCaption(ProductProvider provider) {
    switch (provider.status) {
      case ConnectionStatus.connecting:
        return 'Menyinkronkan...';
      case ConnectionStatus.online:
        final updated = provider.lastUpdated;
        return updated == null
            ? 'Online'
            : 'Online • Sinkron ${formatClock(updated)}';
      case ConnectionStatus.offline:
        return 'Offline • memakai data tersimpan';
      case ConnectionStatus.serverError:
        return 'Server bermasalah • memakai data tersimpan';
    }
  }

  Widget _buildStatusBanner(ProductProvider provider) {
    if (provider.status != ConnectionStatus.offline &&
        provider.status != ConnectionStatus.serverError) {
      return const SizedBox.shrink();
    }

    final isServerError = provider.status == ConnectionStatus.serverError;
    final background =
        isServerError ? AppColors.dangerSoft : AppColors.warningSoft;
    final foreground = isServerError
        ? AppColors.danger
        : const Color(0xFF92400E);
    final message = isServerError
        ? 'Server bermasalah — menampilkan data tersimpan'
        : 'Mode offline — menampilkan data tersimpan';

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(
            isServerError ? Icons.error_outline : Icons.wifi_off,
            color: foreground,
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: foreground,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          TextButton(
            onPressed: provider.isSyncing ? null : () => provider.sync(),
            style: TextButton.styleFrom(
              foregroundColor: foreground,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              minimumSize: const Size(0, 32),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(provider.isSyncing ? 'Mencoba...' : 'Coba lagi'),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(ProductProvider provider) {
    if (provider.totalProducts == 0) {
      if (provider.status == ConnectionStatus.connecting ||
          provider.isSyncing) {
        return const _LoadingView();
      }
      final offline = provider.status != ConnectionStatus.online;
      return RefreshIndicator(
        onRefresh: _refresh,
        child: _EmptyState(
          scrollable: true,
          icon: offline ? Icons.cloud_off : Icons.inventory_2_outlined,
          title: offline ? 'Tidak dapat memuat produk' : 'Belum ada produk',
          message: offline
              ? (provider.syncError ??
                  'Periksa koneksi ke server lalu tarik untuk mencoba lagi.')
              : 'Tekan ikon + di pojok kanan atas untuk membuat produk pertama.',
          actionLabel: offline ? 'Coba lagi' : null,
          onAction: offline ? _refresh : null,
        ),
      );
    }

    if (provider.products.isEmpty) {
      return RefreshIndicator(
        onRefresh: _refresh,
        child: _EmptyState(
          scrollable: true,
          icon: Icons.search_off,
          title: 'Produk tidak ditemukan',
          message: 'Coba kata kunci atau kategori lain.',
          actionLabel: 'Reset filter',
          onAction: () => _resetFilters(provider),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _refresh,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final crossAxisCount = width >= 1000
              ? 5
              : width >= 760
                  ? 4
                  : width >= 520
                      ? 3
                      : 2;
          return GridView.builder(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: crossAxisCount,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: width < 380 ? 0.68 : 0.72,
            ),
            itemCount: provider.products.length,
            itemBuilder: (context, index) {
              final product = provider.products[index];
              return ProductCard(
                key: ValueKey(product.id),
                product: product,
                onTap: () => _openDetail(product),
                onQuickEdit: provider.canWrite
                    ? () => _openForm(product: product)
                    : null,
              );
            },
          );
        },
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.sky : AppColors.surface,
      shape: StadiumBorder(
        side: BorderSide(
          color: selected ? AppColors.sky : AppColors.border,
        ),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onSelected,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected ? Colors.white : AppColors.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}

class _LoadingView extends StatelessWidget {
  const _LoadingView();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 32,
            height: 32,
            child: CircularProgressIndicator(strokeWidth: 3),
          ),
          SizedBox(height: 14),
          Text(
            'Memuat katalog...',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
    this.scrollable = false,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool scrollable;

  Widget _buildContent() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 72,
          height: 72,
          decoration: const BoxDecoration(
            color: AppColors.skySoft,
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: AppColors.sky, size: 34),
        ),
        const SizedBox(height: 16),
        Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 13,
            color: AppColors.textSecondary,
            height: 1.35,
          ),
        ),
        if (actionLabel != null && onAction != null) ...[
          const SizedBox(height: 16),
          FilledButton(
            onPressed: onAction,
            child: Text(actionLabel!),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final content = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: _buildContent(),
    );
    if (!scrollable) return Center(child: content);
    return LayoutBuilder(
      builder: (context, constraints) {
        return ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            SizedBox(
              height: constraints.maxHeight,
              child: Center(child: content),
            ),
          ],
        );
      },
    );
  }
}
