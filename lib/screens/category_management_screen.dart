import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../core/theme/app_colors.dart';
import '../providers/product_provider.dart';
import '../services/api_service.dart';

class CategoryManagementScreen extends StatefulWidget {
  const CategoryManagementScreen({super.key});

  @override
  State<CategoryManagementScreen> createState() =>
      _CategoryManagementScreenState();
}

class _CategoryManagementScreenState extends State<CategoryManagementScreen> {
  final TextEditingController _nameController = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _addCategory() async {
    if (_busy) return;
    final provider = context.read<ProductProvider>();
    if (!provider.canWrite) {
      setState(() {
        _error = 'Mode offline, tidak dapat menambah kategori.';
      });
      return;
    }

    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() {
        _error = 'Nama kategori wajib diisi.';
      });
      return;
    }
    if (name.length > 100) {
      setState(() {
        _error = 'Nama kategori terlalu panjang (maks 100 karakter).';
      });
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      await provider.createCategory(name);
      if (!mounted) return;
      _nameController.clear();
      setState(() {
        _busy = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Kategori "$name" ditambahkan')),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = error is ApiException
            ? error.message
            : 'Gagal menambah kategori';
      });
    }
  }

  Future<void> _confirmDelete(String category, int productCount) async {
    if (_busy) return;
    final provider = context.read<ProductProvider>();
    if (!provider.canWrite) return;

    final detail = productCount > 0
        ? 'Kategori pada $productCount produk akan dikosongkan.'
        : 'Kategori ini belum dipakai produk mana pun.';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Hapus kategori?'),
          content: Text('"$category" akan dihapus.\n\n$detail'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );
    if (confirmed != true || !mounted) return;

    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      await provider.deleteCategory(category);
      if (!mounted) return;
      setState(() {
        _busy = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Kategori "$category" dihapus')),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = error is ApiException
            ? error.message
            : 'Gagal menghapus kategori';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ProductProvider>();
    final categories = provider.categories;
    final canWrite = provider.canWrite;

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(title: const Text('Kelola Kategori')),
      body: SafeArea(
        child: Column(
          children: [
            if (_busy) const LinearProgressIndicator(minHeight: 2),
            if (!canWrite)
              Container(
                width: double.infinity,
                color: AppColors.warningSoft,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpace.md,
                  vertical: 9,
                ),
                child: const Row(
                  children: [
                    Icon(Icons.wifi_off, size: 17, color: AppColors.warning),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Mode offline, tambah dan hapus kategori dinonaktifkan.',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          color: AppColors.warning,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            Container(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.md,
                AppSpace.md,
                AppSpace.md,
                AppSpace.md,
              ),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(
                  bottom: BorderSide(color: AppColors.border, width: 1),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Tambah kategori baru',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: AppSpace.xs),
                  Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 44,
                          child: TextField(
                            controller: _nameController,
                            enabled: canWrite && !_busy,
                            textCapitalization: TextCapitalization.words,
                            textInputAction: TextInputAction.done,
                            onSubmitted: (_) => _addCategory(),
                            style: const TextStyle(fontSize: 14),
                            decoration: const InputDecoration(
                              hintText: 'Contoh: Sembako',
                              contentPadding: EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpace.xs),
                      SizedBox(
                        height: 44,
                        child: FilledButton(
                          onPressed: (canWrite && !_busy) ? _addCategory : null,
                          child: const Text('Tambah'),
                        ),
                      ),
                    ],
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: AppSpace.xs),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.dangerSoft,
                        borderRadius: BorderRadius.circular(AppRadii.control),
                      ),
                      child: Text(
                        _error!,
                        style: const TextStyle(
                          color: AppColors.danger,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Container(
              width: double.infinity,
              color: AppColors.background,
              padding: const EdgeInsets.fromLTRB(
                AppSpace.md,
                10,
                AppSpace.md,
                8,
              ),
              child: Text(
                '${categories.length} kategori',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                                  ),
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: categories.isEmpty
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: AppSpace.xl),
                        child: Text(
                          'Belum ada kategori. Tambahkan kategori pertama di atas.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 13.5,
                          ),
                        ),
                      ),
                    )
                  : ListView.separated(
                      itemCount: categories.length,
                      separatorBuilder: (_, __) => const Divider(
                        height: 1,
                        indent: AppSpace.md,
                      ),
                      itemBuilder: (context, index) {
                        final category = categories[index];
                        final count =
                            provider.productCountForCategory(category);
                        return ListTile(
                          contentPadding: const EdgeInsets.fromLTRB(
                            AppSpace.md,
                            4,
                            AppSpace.xs,
                            4,
                          ),
                          title: Text(
                            category,
                            style: const TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          subtitle: Text(
                            count == 0
                                ? 'Belum dipakai produk'
                                : '$count produk',
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: AppColors.textMuted,
                                                          ),
                          ),
                          trailing: IconButton(
                            tooltip: 'Hapus $category',
                            onPressed: (canWrite && !_busy)
                                ? () => _confirmDelete(category, count)
                                : null,
                            icon: Icon(
                              Icons.delete_outline,
                              size: 20,
                              color: (canWrite && !_busy)
                                  ? AppColors.danger
                                  : AppColors.borderStrong,
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
