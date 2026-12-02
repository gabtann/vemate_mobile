import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/app_services.dart';
import '../../data/repositories/admin_repository.dart';

/// Kelola Harga Paket untuk Admin (v2).
/// Menampilkan daftar paket layanan dan mengubah harga awal paket.
class AdminPackageScreen extends StatefulWidget {
  const AdminPackageScreen({super.key});

  @override
  State<AdminPackageScreen> createState() => _AdminPackageScreenState();
}

class _AdminPackageScreenState extends State<AdminPackageScreen> {
  Future<List<ServicePackage>>? _packagesFuture;
  bool _isUpdating = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _packagesFuture ??= AppServices.of(context).admin.packages();
  }

  Future<void> _refresh() async {
    final future = AppServices.of(context).admin.packages();
    setState(() {
      _packagesFuture = future;
    });
    await future;
  }

  Future<void> _editPrice(ServicePackage pkg) async {
    if (_isUpdating || pkg.isCheck) return;

    final controller = TextEditingController(
      text: pkg.priceFrom?.toString() ?? '',
    );
    String? errorText;

    final newPrice = await showDialog<int>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final theme = Theme.of(context);
            return AlertDialog(
              title: Text('Ubah Harga ${pkg.label}'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Kode paket: ${pkg.code}',
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: controller,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    autofocus: true,
                    decoration: InputDecoration(
                      labelText: 'Harga Mulai (Rp)',
                      hintText: 'Contoh: 60000',
                      errorText: errorText,
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: const Text('Batal'),
                ),
                FilledButton(
                  onPressed: () {
                    final parsed = int.tryParse(controller.text.trim());
                    if (parsed == null || parsed <= 0) {
                      setDialogState(() {
                        errorText = 'Masukkan harga valid lebih dari 0.';
                      });
                      return;
                    }
                    Navigator.of(dialogContext).pop(parsed);
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: theme.colorScheme.secondary,
                    foregroundColor: theme.colorScheme.onSecondary,
                  ),
                  child: const Text('Simpan'),
                ),
              ],
            );
          },
        );
      },
    );

    controller.dispose();
    if (newPrice == null || !mounted) return;

    setState(() => _isUpdating = true);

    try {
      final admin = AppServices.of(context).admin;
      await admin.setPackagePrice(pkg.code, newPrice);
      if (!mounted) return;
      final refreshed = admin.packages();
      setState(() {
        _packagesFuture = refreshed;
      });
      await refreshed;
      if (!mounted) return;
      _showMessage('Harga ${pkg.label} diperbarui menjadi ${_rupiah(newPrice)}.');
    } catch (_) {
      if (!mounted) return;
      _showMessage('Gagal memperbarui harga paket.');
    } finally {
      if (mounted) setState(() => _isUpdating = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Paket Layanan'),
        actions: [
          IconButton(
            onPressed: _isUpdating ? null : _refresh,
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Segarkan',
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: FutureBuilder<List<ServicePackage>>(
            future: _packagesFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (snapshot.hasError) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Gagal memuat daftar paket layanan.',
                          textAlign: TextAlign.center,
                          style: textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 12),
                        FilledButton(
                          onPressed: _refresh,
                          child: const Text('Coba Lagi'),
                        ),
                      ],
                    ),
                  ),
                );
              }

              final packages = snapshot.data ?? const <ServicePackage>[];
              if (packages.isEmpty) {
                return RefreshIndicator(
                  onRefresh: _refresh,
                  child: ListView(
                    children: [
                      const SizedBox(height: 120),
                      Center(
                        child: Text(
                          'Belum ada paket layanan.',
                          style: textTheme.bodyMedium,
                        ),
                      ),
                    ],
                  ),
                );
              }

              return RefreshIndicator(
                onRefresh: _refresh,
                child: ListView.separated(
                  padding: const EdgeInsets.all(20),
                  itemCount: packages.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final pkg = packages[index];
                    final priceLabel = pkg.isCheck || pkg.priceFrom == null
                        ? 'Cek di lokasi'
                        : 'Mulai ${_rupiah(pkg.priceFrom!)}';

                    return Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: theme.cardColor,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: colorScheme.outline),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  pkg.label,
                                  style: textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: colorScheme.surface,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  priceLabel,
                                  style: textTheme.labelSmall?.copyWith(
                                    color: colorScheme.primary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Kode: ${pkg.code}',
                            style: textTheme.bodySmall,
                          ),
                          if (pkg.minItems.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Text(
                              pkg.minItems.join(' • '),
                              style: textTheme.bodySmall,
                            ),
                          ],
                          const SizedBox(height: 12),
                          Align(
                            alignment: Alignment.centerRight,
                            child: pkg.isCheck
                                ? Text(
                                    'Harga ditentukan setelah pengecekan',
                                    style: textTheme.bodySmall,
                                  )
                                : FilledButton.tonalIcon(
                                    onPressed: _isUpdating
                                        ? null
                                        : () => _editPrice(pkg),
                                    icon: const Icon(Icons.edit_outlined, size: 18),
                                    label: const Text('Ubah Harga'),
                                    style: FilledButton.styleFrom(
                                      backgroundColor: colorScheme.secondary,
                                      foregroundColor: colorScheme.onSecondary,
                                    ),
                                  ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  String _rupiah(int amount) {
    final grouped = amount.toString().replaceAllMapped(
          RegExp(r'\B(?=(\d{3})+(?!\d))'),
          (_) => '.',
        );
    return 'Rp$grouped';
  }
}
