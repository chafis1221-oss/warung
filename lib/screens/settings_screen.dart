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
      _messageIsError = !synced;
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

  IconData _statusIcon(ConnectionStatus status) {
    switch (status) {
      case ConnectionStatus.connecting:
        return Icons.sync;
      case ConnectionStatus.online:
        return Icons.check_circle_outline;
      case ConnectionStatus.offline:
        return Icons.wifi_off;
      case ConnectionStatus.serverError:
        return Icons.error_outline;
    }
  }

  Color _statusColor(ConnectionStatus status) {
    switch (status) {
      case ConnectionStatus.connecting:
        return AppColors.skyDark;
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
      backgroundColor: AppColors.surface,
      appBar: AppBar(title: const Text('Pengaturan')),
      body: SafeArea(
        child: Column(
          children: [
            if (_busy) const LinearProgressIndicator(minHeight: 2),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.only(bottom: AppSpace.lg),
                children: [
                  _SectionBlock(
                    title: 'Alamat server',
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
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Default: ${AppConfig.defaultBaseUrl}',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textMuted,
                          ),
                        ),
                        const SizedBox(height: AppSpace.sm),
                        FilledButton(
                          onPressed: _busy ? null : () => _saveAndTest(),
                          child: _busy
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppColors.white,
                                  ),
                                )
                              : const Text('Simpan dan tes koneksi'),
                        ),
                        const SizedBox(height: AppSpace.xs),
                        OutlinedButton(
                          onPressed: _busy ? null : _resetDefault,
                          child: const Text('Reset ke default'),
                        ),
                        if (_message != null) ...[
                          const SizedBox(height: AppSpace.sm),
                          _MessageBanner(
                            message: _message!,
                            isError: _messageIsError,
                          ),
                        ],
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  _SectionBlock(
                    title: 'Status koneksi',
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Icon(
                              _statusIcon(provider.status),
                              size: 19,
                              color: statusColor,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _statusLabel(provider.status),
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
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
                        const SizedBox(height: 10),
                        const Divider(height: 1),
                        _SettingRow(
                          label: 'Alamat aktif',
                          value: provider.serverUrl,
                        ),
                        const Divider(height: 1),
                        _SettingRow(
                          label: 'Terakhir sinkron',
                          value: formatDateTime(provider.lastUpdated),
                        ),
                        const Divider(height: 1),
                        _SettingRow(
                          label: 'Jumlah produk',
                          value: '${provider.totalProducts} produk',
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  _SectionBlock(
                    title: 'Tampilan katalog',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          'Produk per baris',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: AppSpace.sm),
                        SegmentedButton<int>(
                          segments: const [
                            ButtonSegment<int>(value: 2, label: Text('2')),
                            ButtonSegment<int>(value: 3, label: Text('3')),
                            ButtonSegment<int>(value: 4, label: Text('4')),
                          ],
                          selected: {provider.productColumns},
                          showSelectedIcon: false,
                          onSelectionChanged: (selection) {
                            if (selection.isNotEmpty) {
                              provider.setProductColumns(selection.first);
                            }
                          },
                          style: ButtonStyle(
                            shape: WidgetStatePropertyAll(
                              RoundedRectangleBorder(
                                borderRadius:
                                    BorderRadius.circular(AppRadii.control),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  _SectionBlock(
                    title: 'Cache offline',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          'Data produk disimpan di perangkat agar katalog tetap cepat dibuka dan bisa dibaca saat offline.',
                          style: TextStyle(
                            fontSize: 13,
                            height: 1.45,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: AppSpace.sm),
                        OutlinedButton(
                          onPressed: _busy ? null : _clearCache,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.danger,
                            side: const BorderSide(color: AppColors.danger),
                          ),
                          child: const Text('Hapus cache produk'),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  const _SectionBlock(
                    title: 'Tentang aplikasi',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          AppConfig.appName,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Versi ${AppConfig.version}',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: AppColors.textMuted,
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

class _SectionBlock extends StatelessWidget {
  const _SectionBlock({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.md,
        AppSpace.lg - 4,
        AppSpace.md,
        AppSpace.lg - 4,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: AppSpace.sm),
          child,
        ],
      ),
    );
  }
}

class _SettingRow extends StatelessWidget {
  const _SettingRow({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 11),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 118,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textMuted,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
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
    final background = isError ? AppColors.dangerSoft : AppColors.successSoft;
    final foreground = isError ? AppColors.danger : AppColors.success;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadii.control),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isError ? Icons.error_outline : Icons.check_circle_outline,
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
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
