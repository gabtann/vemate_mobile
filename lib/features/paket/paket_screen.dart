import 'package:flutter/material.dart';

import '../../app/app.dart';
import '../../app/app_services.dart';
import '../../app/theme.dart';
import '../../data/models/package.dart';

/// Langkah 1: pilih paket layanan Vemate.
class PaketScreen extends StatefulWidget {
  const PaketScreen({super.key});

  @override
  State<PaketScreen> createState() => _PaketScreenState();
}

class _PaketScreenState extends State<PaketScreen> {
  Future<PackagesResponse>? _packagesFuture;

  String? _selectedCode;
  String? _expandedCode;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _packagesFuture ??= AppServices.apiOf(context).getPackages();
  }

  void _retry() {
    setState(() {
      _packagesFuture = AppServices.apiOf(context).getPackages();
    });
  }

  String _formatRupiah(int value) {
    final digits = value.toString();
    final result = StringBuffer();

    for (int i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) {
        result.write('.');
      }
      result.write(digits[i]);
    }

    return 'Rp$result';
  }

  IconData _packageIcon(String code) {
    switch (code) {
      case 'ganti_oli':
        return Icons.oil_barrel_outlined;
      case 'servis_ringan':
        return Icons.build_outlined;
      case 'servis_lengkap':
        return Icons.handyman_outlined;
      case 'rem':
        return Icons.disc_full_outlined;
      case 'cvt':
        return Icons.settings_outlined;
      case 'kelistrikan_aki':
        return Icons.battery_charging_full_outlined;
      case 'pengecekan':
        return Icons.car_repair_outlined;
      default:
        return Icons.miscellaneous_services_outlined;
    }
  }

  void _selectPackage(PackageCategory package) {
    setState(() {
      _selectedCode = package.code;
    });
  }

  void _continueOrder(List<PackageCategory> packages) {
    if (_selectedCode == null) return;

    final selectedPackage = packages.firstWhere(
      (package) => package.code == _selectedCode,
    );

    Navigator.of(context)
        .pushNamed(AppRoutes.orderForm, arguments: selectedPackage);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: VemateColors.paleLavender,
      appBar: AppBar(
        title: GestureDetector(
          onLongPress: () =>
              Navigator.of(context).pushNamed(AppRoutes.devMenu),
          child: const Text('Pilih Paket'),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.maybePop(context),
        ),
      ),
      body: FutureBuilder<PackagesResponse>(
        future: _packagesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError || !snapshot.hasData) {
            return _buildError();
          }

          final response = snapshot.data!;
          final packages = response.packages;

          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(
                    VemateSpacing.pageHorizontal,
                    24,
                    VemateSpacing.pageHorizontal,
                    20,
                  ),
                  children: [
                    _buildHeader(),
                    const SizedBox(height: 24),

                    _buildSectionTitle(
                      'Pilih layanan motor',
                      '${packages.length} kategori tersedia',
                    ),

                    const SizedBox(height: 14),

                    ...packages.map(
                      (package) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _buildPackageCard(package, response.checkFee),
                      ),
                    ),

                    const SizedBox(height: 8),

                    _buildVisitFee(response.visitFee),

                    const SizedBox(height: 20),
                  ],
                ),
              ),

              _buildBottomBar(packages),
            ],
          );
        },
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Langkah 1 dari 3',
          style: VemateTextStyles.labelSmall.copyWith(
            color: VemateColors.mediumPurple,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'Motor kamu butuh\nperawatan apa?',
          style: VemateTextStyles.displayLargeMobile,
        ),
        const SizedBox(height: 10),
        Text(
          'Pilih layanan yang sesuai dengan kebutuhan '
          'motor kamu. Mitra Vemate siap datang ke lokasi.',
          style: VemateTextStyles.bodyMedium.copyWith(
            color: VemateColors.mutedPurple,
          ),
        ),
      ],
    );
  }

  Widget _buildSectionTitle(String title, String subtitle) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: VemateTextStyles.headlineMedium.copyWith(fontSize: 18),
        ),
        Text(subtitle, style: VemateTextStyles.bodySmall),
      ],
    );
  }

  Widget _buildPackageCard(PackageCategory package, int checkFee) {
    final isSelected = _selectedCode == package.code;
    final isExpanded = _expandedCode == package.code;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      decoration: BoxDecoration(
        color: VemateColors.warmOffWhite,
        borderRadius: BorderRadius.circular(VemateRadius.card),
        border: Border.all(
          color: isSelected
              ? VemateColors.deepPurple
              : VemateColors.lightPurple,
          width: isSelected ? 2 : 1,
        ),
        boxShadow: isSelected ? const [VemateShadows.card] : [],
      ),
      child: Column(
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(VemateRadius.card),
            onTap: () => _selectPackage(package),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: isSelected
                          ? VemateColors.deepPurple
                          : VemateColors.paleLavender,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      _packageIcon(package.code),
                      color: isSelected
                          ? VemateColors.warmOffWhite
                          : VemateColors.deepPurple,
                      size: 25,
                    ),
                  ),

                  const SizedBox(width: 14),

                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          package.label,
                          style: VemateTextStyles.titleMedium.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),

                        const SizedBox(height: 5),

                        if (package.priceFrom != null)
                          Text(
                            'Mulai ${_formatRupiah(package.priceFrom!)}',
                            style: VemateTextStyles.bodySmall.copyWith(
                              fontWeight: FontWeight.w600,
                              color: VemateColors.deepPurple,
                            ),
                          )
                        else
                          Text(
                            package.isCheck
                                ? 'Biaya pengecekan ${_formatRupiah(checkFee)}'
                                : 'Harga dikonfirmasi mitra',
                            style: VemateTextStyles.bodySmall,
                          ),

                        const SizedBox(height: 8),

                        Row(
                          children: [
                            Icon(
                              isSelected
                                  ? Icons.check_circle
                                  : Icons.circle_outlined,
                              size: 17,
                              color: isSelected
                                  ? VemateColors.deepPurple
                                  : VemateColors.mediumPurple,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              isSelected ? 'Dipilih' : 'Pilih paket',
                              style: VemateTextStyles.labelSmall.copyWith(
                                color: isSelected
                                    ? VemateColors.deepPurple
                                    : VemateColors.mutedPurple,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  IconButton(
                    tooltip: isExpanded ? 'Tutup rincian' : 'Lihat rincian',
                    onPressed: () {
                      setState(() {
                        _expandedCode = isExpanded ? null : package.code;
                      });
                    },
                    icon: Icon(
                      isExpanded
                          ? Icons.keyboard_arrow_up
                          : Icons.keyboard_arrow_down,
                      color: VemateColors.deepPurple,
                    ),
                  ),
                ],
              ),
            ),
          ),

          if (isExpanded) ...[
            const Divider(height: 1),

            Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Termasuk layanan:',
                    style: VemateTextStyles.titleSmall.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),

                  const SizedBox(height: 12),

                  ...package.minItems.map(
                    (item) => Padding(
                      padding: const EdgeInsets.only(bottom: 9),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.check_circle_outline,
                            size: 17,
                            color: VemateColors.success,
                          ),

                          const SizedBox(width: 9),

                          Expanded(
                            child: Text(
                              item,
                              style: VemateTextStyles.bodySmall,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildVisitFee(int visitFee) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: VemateColors.paleLavender,
        borderRadius: BorderRadius.circular(VemateRadius.input),
        border: Border.all(color: VemateColors.lightPurple),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.location_on_outlined,
            color: VemateColors.deepPurple,
          ),

          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Biaya kunjungan mitra',
                  style: VemateTextStyles.titleSmall.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  'Dibayarkan terpisah dari harga layanan.',
                  style: VemateTextStyles.bodySmall,
                ),
              ],
            ),
          ),

          Text(
            _formatRupiah(visitFee),
            style: VemateTextStyles.titleSmall.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomBar(List<PackageCategory> packages) {
    final isEnabled = _selectedCode != null;

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
      decoration: BoxDecoration(
        color: VemateColors.warmOffWhite,
        boxShadow: const [VemateShadows.card],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: isEnabled ? () => _continueOrder(packages) : null,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text('Lanjut ke Form Order'),
                const SizedBox(width: 10),
                const Icon(Icons.arrow_forward, size: 19),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_outlined,
              size: 56,
              color: VemateColors.mediumPurple,
            ),

            const SizedBox(height: 16),

            Text('Gagal memuat paket', style: VemateTextStyles.headlineMedium),

            const SizedBox(height: 8),

            Text(
              'Terjadi kendala saat mengambil data layanan. '
              'Silakan coba kembali.',
              textAlign: TextAlign.center,
              style: VemateTextStyles.bodySmall,
            ),

            const SizedBox(height: 20),

            FilledButton.icon(
              onPressed: _retry,
              icon: const Icon(Icons.refresh),
              label: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
    );
  }
}
