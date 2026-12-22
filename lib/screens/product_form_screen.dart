import 'dart:io';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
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
    final categories = context.read<ProductProvider>().categories;

    return PopScope(
      canPop: !_saving,
      child: Scaffold(
        appBar: AppBar(
          title: Text(_isEdit ? 'Edit Produk' : 'Tambah Produk'),
        ),
        body: SafeArea(
          bottom: false,
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              children: [
                if (_error != null) ...[
                  _ErrorBanner(message: _error!),
                  const SizedBox(height: 14),
                ],
                const _SectionLabel('Gambar Produk'),
                const SizedBox(height: 8),
                Container(
                  height: 190,
                  decoration: BoxDecoration(
                    color: AppColors.skySoft,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: _buildImagePreview(),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _saving
                            ? null
                            : () => _pickImage(ImageSource.camera),
                        icon: const Icon(Icons.camera_alt_outlined),
                        label: const Text('Kamera'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _saving
                            ? null
                            : () => _pickImage(ImageSource.gallery),
                        icon: const Icon(Icons.photo_library_outlined),
                        label: const Text('Galeri'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  _isEdit && widget.product!.hasImage
                      ? 'Pilih gambar baru untuk mengganti gambar lama. Maks 5 MB, JPG/PNG/WebP.'
                      : 'Opsional. Maks 5 MB, JPG/PNG/WebP.',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 18),
                const _SectionLabel('Informasi Produk'),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _namaController,
                  enabled: !_saving,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Nama produk',
                    hintText: 'Contoh: Beras 5 kg',
                    prefixIcon: Icon(Icons.label_outline),
                  ),
                  validator: _validateNama,
                ),
                const SizedBox(height: 12),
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
                    prefixIcon: Icon(Icons.payments_outlined),
                  ),
                  validator: _validateHarga,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _kategoriController,
                  enabled: !_saving,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _submit(),
                  decoration: const InputDecoration(
                    labelText: 'Kategori (opsional)',
                    hintText: 'Contoh: Sembako',
                    prefixIcon: Icon(Icons.category_outlined),
                  ),
                  validator: _validateKategori,
                ),
                if (categories.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      for (final category in categories)
                        ActionChip(
                          label: Text(category),
                          onPressed: _saving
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
                  ),
                ],
                if (_isEdit) ...[
                  const SizedBox(height: 16),
                  const Text(
                    'Perubahan data disimpan ke server. Gambar baru diunggah setelah data berhasil disimpan.',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: AppColors.textSecondary,
                      height: 1.35,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        bottomNavigationBar: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: SizedBox(
              height: 50,
              child: FilledButton.icon(
                onPressed: _saving ? null : _submit,
                icon: _saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Icon(_isEdit ? Icons.save_outlined : Icons.add),
                label: Text(
                  _saving
                      ? 'Menyimpan...'
                      : (_isEdit ? 'Simpan Perubahan' : 'Simpan Produk'),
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
        fontSize: 13,
        fontWeight: FontWeight.w700,
        color: AppColors.skyDark,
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
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.error_outline, color: AppColors.danger, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: AppColors.danger,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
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
            size: 38,
            color: AppColors.sky,
          ),
          SizedBox(height: 6),
          Text(
            'Belum ada gambar',
            style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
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
