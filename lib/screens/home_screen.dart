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

  int _columnsForWidth(double width, int preference) {
    if (width < 600) return preference.clamp(2, 4);
    final maximum = width < 960 ? 3 : 4;
    return preference.clamp(2, maximum);
  }

  @override
  Widget build(BuildContext context) {
    final canWrite = context.select<ProductProvider, bool>((p) => p.canWrite);

    return Scaffold(
      appBar: AppBar(
        titleSpacing: AppSpace.md,
        title: const Text(
          AppConfig.appName,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Material(
              color: canWrite ? AppColors.skySoft : AppColors.surfaceWell,
              borderRadius: BorderRadius.circular(AppRadii.control),
              clipBehavior: Clip.antiAlias,
              child: IconButton(
                tooltip: 'Tambah produk',
                onPressed: canWrite ? () => _openForm() : null,
                constraints: const BoxConstraints.tightFor(width: 40, height: 40),
                padding: EdgeInsets.zero,
                icon: Icon(
                  Icons.add,
                  size: 22,
                  color: canWrite ? AppColors.skyDark : AppColors.textMuted,
                ),
              ),
            ),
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
                  const LinearProgressIndicator(minHeight: 2),
                _buildToolbar(provider),
                _buildStatusBanner(provider),
                _buildMetaRow(provider),
                Expanded(child: _buildContent(provider)),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildToolbar(ProductProvider provider) {
    final categories = provider.categories;
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(
          bottom: BorderSide(color: AppColors.border, width: 1),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(
        AppSpace.md,
        AppSpace.sm,
        AppSpace.md,
        AppSpace.sm,
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(child: _buildSearchField()),
              const SizedBox(width: AppSpace.xs),
              _buildSortButton(provider),
            ],
          ),
          const SizedBox(height: AppSpace.sm),
          SizedBox(
            height: 34,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                _CategoryChip(
                  label: 'Semua',
                  selected: provider.selectedCategory.isEmpty,
                  onSelected: () => provider.setCategory(''),
                ),
                for (final category in categories)
                  Padding(
                    padding: const EdgeInsets.only(left: 6),
                    child: _CategoryChip(
                      label: category,
                      selected: provider.selectedCategory == category,
                      onSelected: () => provider.setCategory(category),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchField() {
    return SizedBox(
      height: 44,
      child: TextField(
        controller: _searchController,
        onChanged: _onSearchChanged,
        textInputAction: TextInputAction.search,
        style: const TextStyle(fontSize: 14, color: AppColors.textPrimary),
        decoration: InputDecoration(
          hintText: 'Cari nama produk',
          filled: true,
          fillColor: AppColors.surfaceWell,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 10,
          ),
          prefixIcon: const Icon(
            Icons.search,
            size: 20,
            color: AppColors.textMuted,
          ),
          suffixIcon: ValueListenableBuilder<TextEditingValue>(
            valueListenable: _searchController,
            builder: (context, value, _) {
              if (value.text.isEmpty) return const SizedBox.shrink();
              return IconButton(
                tooltip: 'Hapus pencarian',
                onPressed: _clearSearch,
                icon: const Icon(
                  Icons.close,
                  size: 18,
                  color: AppColors.textMuted,
                ),
              );
            },
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppRadii.control),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppRadii.control),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppRadii.control),
            borderSide: const BorderSide(color: AppColors.skyFocus, width: 1.5),
          ),
        ),
      ),
    );
  }

  Widget _buildSortButton(ProductProvider provider) {
    return Material(
      color: AppColors.surfaceWell,
      borderRadius: BorderRadius.circular(AppRadii.control),
      clipBehavior: Clip.antiAlias,
      child: PopupMenuButton<SortMode>(
        tooltip: 'Urutkan: ${sortModeLabel(provider.sortMode)}',
        initialValue: provider.sortMode,
        onSelected: provider.setSortMode,
        constraints: const BoxConstraints(minWidth: 180),
        icon: const Icon(
          Icons.swap_vert,
          size: 20,
          color: AppColors.textPrimary,
        ),
        style: IconButton.styleFrom(
          fixedSize: const Size(44, 44),
          padding: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.control),
          ),
        ),
        itemBuilder: (context) {
          return [
            for (final mode in SortMode.values)
              PopupMenuItem<SortMode>(
                value: mode,
                child: Row(
                  children: [
                    if (mode == provider.sortMode)
                      const Icon(
                        Icons.check,
                        size: 18,
                        color: AppColors.skyDark,
                      )
                    else
                      const SizedBox(width: 18),
                    const SizedBox(width: 8),
                    Text(
                      sortModeLabel(mode),
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: mode == provider.sortMode
                            ? FontWeight.w600
                            : FontWeight.w400,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
          ];
        },
      ),
    );
  }

  Widget _buildMetaRow(ProductProvider provider) {
    final countLabel = provider.visibleProducts == provider.totalProducts
        ? '${provider.totalProducts} produk'
        : '${provider.visibleProducts} dari ${provider.totalProducts} produk';

    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpace.md, 10, AppSpace.md, 8),
      child: Row(
        children: [
          Text(
            countLabel,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
                          ),
          ),
          const Spacer(),
          Text(
            _syncCaption(provider),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textMuted,
                          ),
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
        return updated == null ? 'Online' : 'Sinkron ${formatClock(updated)}';
      case ConnectionStatus.offline:
        return 'Offline';
      case ConnectionStatus.serverError:
        return 'Server bermasalah';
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
    final foreground = isServerError ? AppColors.danger : AppColors.warning;
    final message = isServerError
        ? 'Server bermasalah, menampilkan data tersimpan.'
        : 'Mode offline, menampilkan data tersimpan.';

    return Container(
      margin: const EdgeInsets.fromLTRB(AppSpace.md, AppSpace.sm, AppSpace.md, 0),
      padding: const EdgeInsets.fromLTRB(12, 6, 8, 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadii.control),
      ),
      child: Row(
        children: [
          Icon(
            isServerError ? Icons.error_outline : Icons.wifi_off,
            color: foreground,
            size: 18,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: foreground,
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          TextButton(
            onPressed: provider.isSyncing ? null : () => provider.sync(),
            style: TextButton.styleFrom(
              foregroundColor: foreground,
              minimumSize: const Size(0, 34),
              padding: const EdgeInsets.symmetric(horizontal: 10),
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
        return const _SkeletonGrid();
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
                  'Periksa koneksi ke server lalu tarik layar untuk mencoba lagi.')
              : 'Tekan ikon + di kanan atas untuk menambah produk pertama.',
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
          final crossAxisCount = _columnsForWidth(width, provider.productColumns);
          return GridView.builder(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(
              AppSpace.md,
              2,
              AppSpace.md,
              AppSpace.lg,
            ),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: crossAxisCount,
              mainAxisSpacing: AppSpace.sm,
              crossAxisSpacing: AppSpace.sm,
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
      color: selected ? AppColors.skyDark : AppColors.surfaceWell,
      borderRadius: BorderRadius.circular(AppRadii.pill),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onSelected,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                color: selected ? AppColors.white : AppColors.textSecondary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SkeletonGrid extends StatelessWidget {
  const _SkeletonGrid();

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(AppSpace.md, 2, AppSpace.md, AppSpace.lg),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: AppSpace.sm,
        crossAxisSpacing: AppSpace.sm,
        childAspectRatio: 0.72,
      ),
      itemCount: 6,
      itemBuilder: (context, _) {
        return DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadii.card),
            border: Border.all(color: AppColors.border, width: 1),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Expanded(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.surfaceWell,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(AppRadii.card - 1),
                    ),
                  ),
                  child: SizedBox.expand(),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 10, 10, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      height: 12,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: AppColors.surfaceWell,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      height: 14,
                      width: 84,
                      decoration: BoxDecoration(
                        color: AppColors.surfaceWell,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      height: 10,
                      width: 56,
                      decoration: BoxDecoration(
                        color: AppColors.surfaceWell,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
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
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: AppColors.surfaceWell,
            borderRadius: BorderRadius.circular(AppRadii.card),
          ),
          child: Icon(icon, color: AppColors.textMuted, size: 26),
        ),
        const SizedBox(height: 14),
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
            fontSize: 13.5,
            color: AppColors.textSecondary,
            height: 1.4,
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
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.xl),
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
