import 'dart:io';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../core/theme/app_colors.dart';
import '../models/product.dart';
import '../providers/product_provider.dart';
import '../services/api_service.dart';
import '../utils/formatters.dart';
import '../widgets/product_image.dart';

class ProductFormScreen extends StatefulWidget {
  const ProductFormScreen({super.key, this.product});

  final Product? product;

  @override
  State<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends State<ProductFormScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final ImagePicker _picker = ImagePicker();

  late final TextEditingController _namaController;
  late final TextEditingController _hargaController;
  late final TextEditingController _kategoriController;

  XFile? _pickedImage;
  bool _saving = false;
  String? _error;

  bool get _isEdit => widget.product != null;

  @override
  void initState() {
    super.initState();
    final product = widget.product;
    _namaController = TextEditingController(text: product?.nama ?? '');
    _hargaController = TextEditingController(
      text: product != null && product.harga > 0
          ? formatThousands(product.harga)
          : '',
    );
    _kategoriController = TextEditingController(text: product?.kategori ?? '');
  }

  @override
  void dispose() {
    _namaController.dispose();
    _hargaController.dispose();
    _kategoriController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 85,
      );
      if (picked == null || !mounted) return;
      setState(() {
        _pickedImage = picked;
        _error = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Gagal mengambil gambar. Coba lagi atau pilih dari galeri.';
      });
    }
  }

  String? _validateNama(String? value) {
    final text = (value ?? '').trim();
    if (text.isEmpty) return 'Nama produk wajib diisi';
    if (text.length > 300) return 'Nama produk terlalu panjang';
    return null;
  }

  String? _validateHarga(String? value) {
    final digits = (value ?? '').replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return 'Harga wajib diisi';
    final price = int.tryParse(digits);
    if (price == null) return 'Harga tidak valid';
    if (price <= 0) return 'Harga harus lebih dari 0';
    if (price > 1000000000000) return 'Harga terlalu besar';
    return null;
  }

  String? _validateKategori(String? value) {
    if ((value ?? '').trim().length > 100) return 'Kategori terlalu panjang';
    return null;
  }

  List<String> _categorySuggestions(ProductProvider provider) {
    final typed = _kategoriController.text.trim().toLowerCase();
    if (typed.isEmpty) return provider.categories;
    return provider.categories
        .where((category) => category.toLowerCase().contains(typed))
        .toList();
  }

  Future<String> _uploadPickedImage(
    ProductProvider provider,
    int id,
    String successMessage,
  ) async {
    final image = _pickedImage;
    if (image == null) return successMessage;
    try {
      await provider.uploadImage(id, image.path);
      return successMessage;
    } catch (error) {
      final detail = error is ApiException
          ? error.message
          : 'gagal mengunggah gambar';
      return '$successMessage, tetapi gambar gagal diunggah: $detail';
    }
  }

  Future<void> _submit() async {
    if (_saving) return;
    final form = _formKey.currentState;
    if (form == null || !form.validate()) return;

    final provider = context.read<ProductProvider>();
    if (!provider.canWrite) {
      setState(() {
        _error = 'Tidak ada koneksi ke server. Periksa jaringan lalu coba lagi.';
      });
      return;
    }

    final nama = _namaController.text.trim();
    final harga = int.parse(
      _hargaController.text.replaceAll(RegExp(r'\D'), ''),
    );
    final kategori = _kategoriController.text.trim();

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      String message;
      if (_isEdit) {
        final editing = widget.product!;
        await provider.updateProduct(
          editing.id,
          Product(
            id: editing.id,
            nama: nama,
            harga: harga,
            kategori: kategori,
          ),
        );
        message = await _uploadPickedImage(
          provider,
          editing.id,
          'Produk diperbarui',
        );
      } else {
        final created = await provider.createProduct(
          Product(id: 0, nama: nama, harga: harga, kategori: kategori),
        );
        message = await _uploadPickedImage(
          provider,
          created.id,
          'Produk ditambahkan',
        );
      }

      if (!mounted) return;
      Navigator.of(context).pop<String>(message);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = error is ApiException
            ? error.message
            : 'Gagal menyimpan produk';
      });
    }
  }

  Widget _buildImagePreview() {
    final existing = widget.product;
    if (_pickedImage != null) {
      return Image.file(
        File(_pickedImage!.path),
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        cacheWidth: 800,
        errorBuilder: (context, error, stackTrace) => const _ImagePlaceholder(),
      );
    }
    if (existing != null && existing.hasImage) {
      return ProductImage(product: existing, memCacheWidth: 500);
    }
    return const _ImagePlaceholder();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ProductProvider>();
    final categories = _categorySuggestions(provider);

    return PopScope(
      canPop: !_saving,
      child: Scaffold(
        backgroundColor: AppColors.surface,
        appBar: AppBar(
          title: Text(_isEdit ? 'Edit Produk' : 'Tambah Produk'),
        ),
        body: SafeArea(
          bottom: false,
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.md,
                AppSpace.md,
                AppSpace.md,
                AppSpace.lg,
              ),
              children: [
                if (_error != null) ...[
                  _ErrorBanner(message: _error!),
                  const SizedBox(height: AppSpace.md),
                ],
                const _SectionLabel('Foto produk'),
                const SizedBox(height: AppSpace.xs),
                Container(
                  height: 184,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceWell,
                    borderRadius: BorderRadius.circular(AppRadii.card),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: _buildImagePreview(),
                ),
                const SizedBox(height: AppSpace.sm),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _saving
                            ? null
                            : () => _pickImage(ImageSource.camera),
                        icon: const Icon(Icons.camera_alt_outlined, size: 18),
                        label: const Text('Kamera'),
                      ),
                    ),
                    const SizedBox(width: AppSpace.xs),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _saving
                            ? null
                            : () => _pickImage(ImageSource.gallery),
                        icon: const Icon(Icons.photo_library_outlined, size: 18),
                        label: const Text('Galeri'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  _isEdit && widget.product!.hasImage
                      ? 'Pilih gambar baru untuk mengganti foto lama (maks 5 MB, JPG/PNG).'
                      : 'Opsional, maks 5 MB (JPG/PNG).',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: AppSpace.lg),
                const Divider(height: 1),
                const SizedBox(height: AppSpace.lg),
                const _SectionLabel('Informasi produk'),
                const SizedBox(height: AppSpace.sm),
                TextFormField(
                  controller: _namaController,
                  enabled: !_saving,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Nama produk',
                    hintText: 'Contoh: Beras 5 kg',
                  ),
                  validator: _validateNama,
                ),
                const SizedBox(height: AppSpace.sm),
                TextFormField(
                  controller: _hargaController,
                  enabled: !_saving,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.next,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(13),
                    const _ThousandsInputFormatter(),
                  ],
                  decoration: const InputDecoration(
                    labelText: 'Harga',
                    hintText: '9000',
                    prefixText: 'Rp ',
                  ),
                  validator: _validateHarga,
                ),
                const SizedBox(height: AppSpace.sm),
                TextFormField(
                  controller: _kategoriController,
                  enabled: !_saving,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.done,
                  onChanged: (_) => setState(() {}),
                  onFieldSubmitted: (_) => _submit(),
                  decoration: const InputDecoration(
                    labelText: 'Kategori (opsional)',
                    hintText: 'Contoh: Sembako',
                  ),
                  validator: _validateKategori,
                ),
                if (categories.isNotEmpty) ...[
                  const SizedBox(height: AppSpace.sm),
                  ValueListenableBuilder<TextEditingValue>(
                    valueListenable: _kategoriController,
                    builder: (context, value, _) {
                      final active = value.text.trim().toLowerCase();
                      return Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final category in categories)
                            _SuggestionChip(
                              label: category,
                              selected: active == category.toLowerCase(),
                              onTap: _saving
                                  ? null
                                  : () {
                                      _kategoriController.text = category;
                                      _kategoriController.selection =
                                          TextSelection.collapsed(
                                            offset: category.length,
                                          );
                                    },
                            ),
                        ],
                      );
                    },
                  ),
                ],
                if (_isEdit) ...[
                  const SizedBox(height: AppSpace.md),
                  const Text(
                    'Foto baru diunggah setelah perubahan data tersimpan.',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        bottomNavigationBar: DecoratedBox(
          decoration: const BoxDecoration(
            color: AppColors.surface,
            border: Border(top: BorderSide(color: AppColors.border, width: 1)),
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.md,
                AppSpace.sm,
                AppSpace.md,
                AppSpace.sm,
              ),
              child: SizedBox(
                height: 48,
                child: FilledButton.icon(
                  onPressed: _saving ? null : _submit,
                  icon: _saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.white,
                          ),
                        )
                      : Icon(
                          _isEdit ? Icons.check : Icons.add,
                          size: 19,
                        ),
                  label: Text(
                    _saving
                        ? 'Menyimpan...'
                        : (_isEdit ? 'Simpan perubahan' : 'Simpan produk'),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 13.5,
        fontWeight: FontWeight.w600,
        color: AppColors.textPrimary,
      ),
    );
  }
}

class _SuggestionChip extends StatelessWidget {
  const _SuggestionChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.skySoft : AppColors.surfaceWell,
      borderRadius: BorderRadius.circular(AppRadii.pill),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              color: selected ? AppColors.skyDark : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.dangerSoft,
        borderRadius: BorderRadius.circular(AppRadii.control),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.error_outline, color: AppColors.danger, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: AppColors.danger,
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ImagePlaceholder extends StatelessWidget {
  const _ImagePlaceholder();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.add_photo_alternate_outlined,
            size: 34,
            color: AppColors.textMuted,
          ),
          SizedBox(height: 6),
          Text(
            'Belum ada foto',
            style: TextStyle(fontSize: 12.5, color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}

class _ThousandsInputFormatter extends TextInputFormatter {
  const _ThousandsInputFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) {
      return const TextEditingValue(
        text: '',
        selection: TextSelection.collapsed(offset: 0),
      );
    }
    final number = int.tryParse(digits);
    if (number == null) return oldValue;
    final formatted = formatThousands(number);
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}
