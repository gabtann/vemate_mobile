import 'package:flutter/material.dart';

import '../../app/app.dart';
import '../../app/app_services.dart';
import '../../app/theme.dart';
import '../../data/models/vehicle.dart';

class VehicleListScreen extends StatefulWidget {
  const VehicleListScreen({super.key});

  @override
  State<VehicleListScreen> createState() => _VehicleListScreenState();
}

class _VehicleListScreenState extends State<VehicleListScreen> {
  bool _loading = true;
  String? _error;
  List<Vehicle> _vehicles = [];
  bool _didLoad = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_didLoad) {
      _didLoad = true;
      _loadVehicles();
    }
  }

  Future<void> _loadVehicles() async {
    final user = AppServices.of(context).currentUser.value;
    if (user == null) {
      setState(() {
        _loading = false;
        _error = 'Silakan masuk untuk melihat motor milikmu.';
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final vehicles = await AppServices.of(context).vehicles.listMine(user.id);
      if (!mounted) return;
      setState(() {
        _vehicles = vehicles;
        _loading = false;
      });
    } on Exception catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Gagal memuat daftar motor: $e';
        _loading = false;
      });
    }
  }

  Future<void> _openForm({Vehicle? vehicle}) async {
    // Tanpa tipe generik: route dari tabel `routes` bertipe dynamic, sehingga
    // pushNamed<bool> melempar TypeError dan form tidak pernah terbuka.
    final saved = await Navigator.of(context)
        .pushNamed(AppRoutes.vehicleForm, arguments: vehicle);
    if (saved == true && mounted) await _loadVehicles();
  }

  Future<void> _deleteVehicle(Vehicle vehicle) async {
    final id = vehicle.id;
    if (id == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Motor ini tidak memiliki ID yang valid.'),
        ),
      );
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus motor?'),
        content: Text(
          'Data ${vehicle.brand} ${vehicle.model} akan dihapus dari akunmu.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    if (!mounted) return;

    try {
      await AppServices.of(context).vehicles.delete(id);
      if (!mounted) return;
      await _loadVehicles();
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Motor berhasil dihapus.')));
    } on Exception catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Gagal menghapus motor: $e')));
    }
  }

  void _navigate(int index) {
    const routes = [
      AppRoutes.pelangganHome,
      AppRoutes.orderHistory,
      AppRoutes.vehicles,
      AppRoutes.profile,
    ];
    if (index != 2) {
      Navigator.of(context).pushReplacementNamed(routes[index]);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Motor saya')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        // Tema global memakai CircleBorder; extended butuh bentuk pil.
        shape: const StadiumBorder(),
        backgroundColor: VemateColors.brandOrange,
        foregroundColor: VemateColors.deepPurple,
        icon: const Icon(Icons.add),
        label: const Text('Tambah motor'),
      ),
      body: _buildBody(context, textTheme),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: 2,
        onTap: _navigate,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            label: 'Beranda',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.receipt_long_outlined),
            label: 'Riwayat',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.two_wheeler_outlined),
            activeIcon: Icon(Icons.two_wheeler),
            label: 'Motor saya',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            label: 'Profil',
          ),
        ],
      ),
    );
  }

  Widget _buildBody(BuildContext context, TextTheme textTheme) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.error_outline,
                size: 44,
                color: Theme.of(context).colorScheme.error,
              ),
              const SizedBox(height: 12),
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: _loadVehicles,
                icon: const Icon(Icons.refresh),
                label: const Text('Coba lagi'),
              ),
            ],
          ),
        ),
      );
    }
    if (_vehicles.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.two_wheeler_outlined,
                size: 56,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(height: 16),
              Text('Belum ada motor', style: textTheme.headlineSmall),
              const SizedBox(height: 8),
              Text(
                'Tambahkan data motor agar lebih mudah saat memesan layanan.',
                textAlign: TextAlign.center,
                style: textTheme.bodyMedium,
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: () => _openForm(),
                icon: const Icon(Icons.add),
                label: const Text('Tambah motor'),
              ),
            ],
          ),
        ),
      );
    }

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: ListView.separated(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
          itemCount: _vehicles.length,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final vehicle = _vehicles[index];
            final notes = vehicle.notes?.trim();
            return Card(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 12, 8, 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 8, right: 14),
                      child: Icon(
                        Icons.two_wheeler_outlined,
                        color: Theme.of(context).colorScheme.primary,
                        size: 30,
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${vehicle.brand} ${vehicle.model}',
                            style: textTheme.titleMedium,
                          ),
                          const SizedBox(height: 4),
                          Text('Nomor polisi: ${vehicle.plate}'),
                          Text('Tahun: ${vehicle.year}'),
                          if (notes != null && notes.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text('Catatan: $notes'),
                          ],
                        ],
                      ),
                    ),
                    PopupMenuButton<String>(
                      tooltip: 'Aksi motor',
                      onSelected: (action) {
                        if (action == 'edit') {
                          _openForm(vehicle: vehicle);
                        } else if (action == 'delete') {
                          _deleteVehicle(vehicle);
                        }
                      },
                      itemBuilder: (context) => const [
                        PopupMenuItem(
                          value: 'edit',
                          child: ListTile(
                            leading: Icon(Icons.edit_outlined),
                            title: Text('Edit'),
                          ),
                        ),
                        PopupMenuItem(
                          value: 'delete',
                          child: ListTile(
                            leading: Icon(Icons.delete_outline),
                            title: Text('Hapus'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
