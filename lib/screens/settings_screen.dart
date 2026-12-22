import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../core/config/app_config.dart';
import '../core/theme/app_colors.dart';
import '../providers/product_provider.dart';
import '../utils/formatters.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController _urlController;
  bool _busy = false;
  String? _message;
  bool _messageIsError = false;

  @override
  void initState() {
    super.initState();
    _urlController = TextEditingController(
      text: context.read<ProductProvider>().serverUrl,
    );
  }

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  Future<void> _saveAndTest({String? rawUrl}) async {
    if (_busy) return;
    final raw = rawUrl ?? _urlController.text;
    if (!AppConfig.isValidBaseUrl(raw)) {
      setState(() {
        _message = 'Alamat server tidak valid. Contoh: http://192.168.1.21:8089';
        _messageIsError = true;
      });
      return;
    }

    final normalized = AppConfig.normalizeBaseUrl(raw);
    _urlController.text = normalized;
    _urlController.selection = TextSelection.collapsed(
      offset: normalized.length,
    );

    final provider = context.read<ProductProvider>();
    setState(() {
      _busy = true;
      _message = null;
      _messageIsError = false;
    });

    await provider.updateServerUrl(normalized);
    final results = await Future.wait<bool>([
      provider.testConnection(),
      provider.sync(),
    ]);
    if (!mounted) return;

    final healthOk = results[0];
    final synced = results[1];
    final hasError = !synced;
    final String message;
    if (synced) {
      message = healthOk
          ? 'Terhubung ke server dan katalog berhasil disinkronkan.'
          : 'Katalog berhasil disinkronkan.';
    } else if (healthOk) {
      message =
          'Terhubung ke server, tetapi sinkronisasi katalog gagal: '
          '${provider.syncError ?? 'coba lagi'}';
    } else {
      message =
          'Tidak dapat terhubung ke $normalized. '
          'Periksa IP server dan pastikan perangkat di Wi-Fi yang sama.';
    }

    setState(() {
      _busy = false;
      _messageIsError = hasError;
      _message = message;
    });
  }

  Future<void> _resetDefault() async {
    _urlController.text = AppConfig.defaultBaseUrl;
    await _saveAndTest(rawUrl: AppConfig.defaultBaseUrl);
  }

  Future<void> _clearCache() async {
    if (_busy) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Hapus cache produk?'),
          content: const Text(
            'Data produk yang tersimpan di perangkat akan dihapus. '
            'Data di server tidak berubah.',
          ),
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

    final provider = context.read<ProductProvider>();
    setState(() {
      _busy = true;
      _message = null;
      _messageIsError = false;
    });
    await provider.clearCache();
    if (!mounted) return;

    final online = provider.status == ConnectionStatus.online;
    setState(() {
      _busy = false;
      _messageIsError = false;
      _message = online
          ? 'Cache dihapus dan katalog dimuat ulang dari server.'
          : 'Cache produk dihapus.';
    });
  }

  String _statusLabel(ConnectionStatus status) {
    switch (status) {
      case ConnectionStatus.connecting:
        return 'Menghubungkan...';
      case ConnectionStatus.online:
        return 'Online';
      case ConnectionStatus.offline:
        return 'Offline';
      case ConnectionStatus.serverError:
        return 'Server bermasalah';
    }
  }

  Color _statusColor(ConnectionStatus status) {
    switch (status) {
      case ConnectionStatus.connecting:
        return AppColors.sky;
      case ConnectionStatus.online:
        return AppColors.success;
      case ConnectionStatus.offline:
        return AppColors.warning;
      case ConnectionStatus.serverError:
        return AppColors.danger;
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ProductProvider>();
    final statusColor = _statusColor(provider.status);

    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: SafeArea(
        child: Column(
          children: [
            if (_busy)
              const LinearProgressIndicator(
                minHeight: 2,
                backgroundColor: AppColors.skySoft,
                color: AppColors.sky,
              ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                children: [
                  const _SectionTitle('Alamat Server'),
                  const SizedBox(height: 8),
                  _SectionCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextField(
                          controller: _urlController,
                          enabled: !_busy,
                          keyboardType: TextInputType.url,
                          autocorrect: false,
                          textInputAction: TextInputAction.done,
                          onSubmitted: (_) => _saveAndTest(),
                          decoration: const InputDecoration(
                            labelText: 'URL server',
                            hintText: AppConfig.defaultBaseUrl,
                            prefixIcon: Icon(Icons.dns_outlined),
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Default: ${AppConfig.defaultBaseUrl}',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          height: 46,
                          child: FilledButton.icon(
                            onPressed: _busy ? null : () => _saveAndTest(),
                            icon: _busy
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(Icons.wifi_find_outlined),
                            label: const Text('Simpan & Tes Koneksi'),
                          ),
                        ),
                        const SizedBox(height: 8),
                        OutlinedButton.icon(
                          onPressed: _busy ? null : _resetDefault,
                          icon: const Icon(Icons.restart_alt),
                          label: const Text('Reset ke Default'),
                        ),
                      ],
                    ),
                  ),
                  if (_message != null) ...[
                    const SizedBox(height: 10),
                    _MessageBanner(
                      message: _message!,
                      isError: _messageIsError,
                    ),
                  ],
                  const SizedBox(height: 20),
                  const _SectionTitle('Status Koneksi'),
                  const SizedBox(height: 8),
                  _SectionCard(
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(
                                color: statusColor,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _statusLabel(provider.status),
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: statusColor,
                                ),
                              ),
                            ),
                            if (provider.isSyncing)
                              const SizedBox(
                                width: 15,
                                height: 15,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              ),
                          ],
                        ),
                        const Divider(height: 22),
                        _SettingRow(
                          label: 'Alamat aktif',
                          value: provider.serverUrl,
                        ),
                        _SettingRow(
                          label: 'Terakhir sinkron',
                          value: formatDateTime(provider.lastUpdated),
                        ),
                        _SettingRow(
                          label: 'Jumlah produk',
                          value: '${provider.totalProducts} produk',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  const _SectionTitle('Cache Offline'),
                  const SizedBox(height: 8),
                  _SectionCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          'Data produk disimpan di perangkat agar aplikasi '
                          'terbuka cepat dan tetap bisa dibaca saat offline.',
                          style: TextStyle(
                            fontSize: 12.5,
                            height: 1.4,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          onPressed: _busy ? null : _clearCache,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.danger,
                            side: const BorderSide(color: AppColors.danger),
                          ),
                          icon: const Icon(Icons.delete_sweep_outlined),
                          label: const Text('Hapus Cache Produk'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  const _SectionTitle('Tentang Aplikasi'),
                  const SizedBox(height: 8),
                  const _SectionCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          AppConfig.appName,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Versi ${AppConfig.version} • Katalog produk CRUD',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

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

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(
            color: AppColors.shadow,
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _SettingRow extends StatelessWidget {
  const _SettingRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 118,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MessageBanner extends StatelessWidget {
  const _MessageBanner({required this.message, required this.isError});

  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final background = isError ? AppColors.dangerSoft : const Color(0xFFDCFCE7);
    final foreground = isError ? AppColors.danger : AppColors.success;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isError ? Icons.error_outline : Icons.check_circle_outline,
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
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
