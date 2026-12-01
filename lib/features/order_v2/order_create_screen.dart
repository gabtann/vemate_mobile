import 'package:flutter/material.dart';

import '../../app/app.dart';
import '../../app/app_services.dart';
import '../../data/models/vehicle.dart';
import '../../data/repositories/admin_repository.dart';
import '../../data/repositories/order_repository.dart';

/// Layar Buat Order (v2).
/// Mengambil motor & paket lewat repository, lalu membuat order baru
/// dan membuka `/order-detail` dengan `orderId`.
class OrderCreateScreen extends StatefulWidget {
  const OrderCreateScreen({super.key});

  @override
  State<OrderCreateScreen> createState() => _OrderCreateScreenState();
}

class _OrderCreateScreenState extends State<OrderCreateScreen> {
  Future<({List<Vehicle> vehicles, List<ServicePackage> packages})>? _dataFuture;
  int? _loadedUserId;
  int? _selectedVehicleId;
  String? _selectedPackageCode;
  final _complaintController = TextEditingController();
  final _addressController = TextEditingController();
  bool _isSubmitting = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final user = AppServices.of(context).currentUser.value;
    if (user != null && (_dataFuture == null || _loadedUserId != user.id)) {
      _loadedUserId = user.id;
      _dataFuture = _loadData(user.id);
    }
  }

  @override
  void dispose() {
    _complaintController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  Future<({List<Vehicle> vehicles, List<ServicePackage> packages})> _loadData(
    int userId,
  ) async {
    final services = AppServices.of(context);
    final results = await Future.wait([
      services.vehicles.listMine(userId),
      services.admin.packages(),
    ]);
    return (
      vehicles: results[0] as List<Vehicle>,
      packages: results[1] as List<ServicePackage>,
    );
  }

  void _refresh() {
    final user = AppServices.of(context).currentUser.value;
    if (user == null) return;
    setState(() {
      _loadedUserId = user.id;
      _dataFuture = _loadData(user.id);
    });
  }

  Future<void> _openAddVehicle() async {
    await Navigator.of(context).pushNamed(AppRoutes.vehicleForm);
    if (!mounted) return;
    _refresh();
  }

  Future<void> _submit() async {
    final user = AppServices.of(context).currentUser.value;
    if (user == null || _isSubmitting) return;

    final vehicleId = _selectedVehicleId;
    final packageCode = _selectedPackageCode;
    final address = _addressController.text.trim();
    final complaint = _complaintController.text.trim();

    if (vehicleId == null) {
      _showMessage('Pilih motor terlebih dahulu.');
      return;
    }
    if (packageCode == null) {
      _showMessage('Pilih paket layanan terlebih dahulu.');
      return;
    }
    if (address.isEmpty) {
      _showMessage('Alamat lokasi wajib diisi.');
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final orderId = await AppServices.of(context).orders.create(
            customerId: user.id,
            vehicleId: vehicleId,
            packageCode: packageCode,
            complaint: complaint.isEmpty ? null : complaint,
            address: address,
          );

      if (!mounted) return;
      await Navigator.of(context).pushReplacementNamed(
        AppRoutes.customerOrderDetail,
        arguments: orderId,
      );
    } on InvalidTransitionException catch (error) {
      if (!mounted) return;
      _showMessage(error.toString());
    } on OrderAccessException catch (error) {
      if (!mounted) return;
      _showMessage(error.message);
    } catch (_) {
      if (!mounted) return;
      _showMessage('Gagal membuat order. Silakan coba lagi.');
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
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
    final user = AppServices.of(context).currentUser.value;

    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Pesan Layanan')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Silakan masuk terlebih dahulu untuk membuat order.',
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium,
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () => Navigator.of(context)
                      .pushReplacementNamed(AppRoutes.login),
                  child: const Text('Ke Halaman Masuk'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return FutureBuilder<({List<Vehicle> vehicles, List<ServicePackage> packages})>(
      future: _dataFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasError) {
          return Scaffold(
            appBar: AppBar(title: const Text('Pesan Layanan')),
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Gagal memuat data motor dan paket layanan.',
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
            ),
          );
        }

        final data = snapshot.data;
        if (data == null) {
          return const Scaffold(
            body: Center(child: Text('Data belum tersedia.')),
          );
        }

        final vehicles = data.vehicles;
        final packages = data.packages;

        if (_selectedVehicleId == null && vehicles.isNotEmpty) {
          _selectedVehicleId = vehicles.first.id;
        }
        if (_selectedPackageCode == null && packages.isNotEmpty) {
          _selectedPackageCode = packages.first.code;
        }

        final canSubmit = _selectedVehicleId != null &&
            _selectedPackageCode != null &&
            _addressController.text.trim().isNotEmpty &&
            !_isSubmitting;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Pesan Layanan'),
          ),
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                children: [
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.all(20),
                      children: [
                        Text(
                          '1. Pilih Motor',
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 10),
                        if (vehicles.isEmpty)
                          _buildEmptyVehicleCard(theme)
                        else
                          for (final vehicle in vehicles)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: _buildVehicleCard(theme, vehicle),
                            ),
                        const SizedBox(height: 20),
                        Text(
                          '2. Pilih Paket Layanan',
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 10),
                        for (final pkg in packages)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: _buildPackageCard(theme, pkg),
                          ),
                        const SizedBox(height: 20),
                        Text(
                          '3. Keluhan & Lokasi',
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _complaintController,
                          enabled: !_isSubmitting,
                          maxLines: 3,
                          decoration: const InputDecoration(
                            labelText: 'Keluhan (opsional)',
                            hintText: 'Contoh: Mesin brebet saat digas',
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _addressController,
                          enabled: !_isSubmitting,
                          maxLines: 2,
                          onChanged: (_) => setState(() {}),
                          decoration: const InputDecoration(
                            labelText: 'Alamat Lokasi *',
                            hintText: 'Masukkan alamat lengkap motor berada',
                          ),
                        ),
                      ],
                    ),
                  ),
                  SafeArea(
                    top: false,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                      decoration: BoxDecoration(
                        color: theme.cardColor,
                        border: Border(
                          top: BorderSide(color: colorScheme.outline),
                        ),
                      ),
                      child: SizedBox(
                        height: 52,
                        child: FilledButton(
                          onPressed: canSubmit ? _submit : null,
                          style: FilledButton.styleFrom(
                            backgroundColor: colorScheme.secondary,
                            foregroundColor: colorScheme.onSecondary,
                            shape: const StadiumBorder(),
                            textStyle: textTheme.labelLarge?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          child: _isSubmitting
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Text('Buat Order'),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildEmptyVehicleCard(ThemeData theme) {
    final colorScheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colorScheme.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Belum ada motor terdaftar.',
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Tambahkan motor terlebih dahulu sebelum memesan layanan.',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _openAddVehicle,
            icon: const Icon(Icons.add),
            label: const Text('Tambah Motor'),
          ),
        ],
      ),
    );
  }

  Widget _buildVehicleCard(ThemeData theme, Vehicle vehicle) {
    final colorScheme = theme.colorScheme;
    final selected = _selectedVehicleId == vehicle.id;

    return InkWell(
      onTap: _isSubmitting
          ? null
          : () => setState(() => _selectedVehicleId = vehicle.id),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? colorScheme.primary : colorScheme.outline,
            width: selected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              selected
                  ? Icons.radio_button_checked
                  : Icons.radio_button_off,
              color: selected ? colorScheme.primary : colorScheme.outline,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${vehicle.brand} ${vehicle.model} (${vehicle.year})',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Plat ${vehicle.plate}',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPackageCard(ThemeData theme, ServicePackage pkg) {
    final colorScheme = theme.colorScheme;
    final selected = _selectedPackageCode == pkg.code;
    final priceText = pkg.isCheck || pkg.priceFrom == null
        ? 'Cek di lokasi'
        : 'Mulai ${_rupiah(pkg.priceFrom!)}';

    return InkWell(
      onTap: _isSubmitting
          ? null
          : () => setState(() => _selectedPackageCode = pkg.code),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? colorScheme.primary : colorScheme.outline,
            width: selected ? 2 : 1,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Icon(
                selected
                    ? Icons.radio_button_checked
                    : Icons.radio_button_off,
                color: selected ? colorScheme.primary : colorScheme.outline,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          pkg.label,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Text(
                        priceText,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colorScheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  if (pkg.minItems.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      pkg.minItems.join(' • '),
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ],
              ),
            ),
          ],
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
