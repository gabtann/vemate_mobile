import 'package:flutter/material.dart';

import '../../app/app.dart';
import '../../app/app_services.dart';
import '../../data/models/package.dart';
import '../../data/models/requests.dart';

/// Langkah 2: formulir pemesanan layanan Vemate.
class OrderFormScreen extends StatefulWidget {
  const OrderFormScreen({super.key});

  @override
  State<OrderFormScreen> createState() => _OrderFormScreenState();
}

class _OrderFormScreenState extends State<OrderFormScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _brandController = TextEditingController();
  final _modelController = TextEditingController();
  final _addressController = TextEditingController();
  final _landmarkController = TextEditingController();
  final _problemController = TextEditingController();

  PackageCategory? _selectedPackage;

  int? _motorYear;
  String _locationType = 'rumah';

  DateTime _scheduledAt = DateTime(
    DateTime.now().year,
    DateTime.now().month,
    DateTime.now().day + 1,
    9,
  );

  bool _isSubmitting = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    // Menerima paket dari halaman Pilih Paket.
    final arguments = ModalRoute.of(context)?.settings.arguments;

    if (arguments is PackageCategory) {
      _selectedPackage = arguments;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _brandController.dispose();
    _modelController.dispose();
    _addressController.dispose();
    _landmarkController.dispose();
    _problemController.dispose();

    super.dispose();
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

  String _formatDate(DateTime date) {
    const months = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];

    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  String _formatTime(DateTime date) {
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');

    return '$hour:$minute WIB';
  }

  Future<void> _selectDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _scheduledAt,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 90)),
    );

    if (selected == null || !mounted) return;

    setState(() {
      _scheduledAt = DateTime(
        selected.year,
        selected.month,
        selected.day,
        _scheduledAt.hour,
        _scheduledAt.minute,
      );
    });
  }

  Future<void> _selectTime() async {
    final selected = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_scheduledAt),
    );

    if (selected == null || !mounted) return;

    setState(() {
      _scheduledAt = DateTime(
        _scheduledAt.year,
        _scheduledAt.month,
        _scheduledAt.day,
        selected.hour,
        selected.minute,
      );
    });
  }

  Future<void> _submitOrder() async {
    if (_selectedPackage == null) {
      _showMessage('Paket layanan belum dipilih.');
      return;
    }

    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_motorYear == null) {
      _showMessage('Silakan pilih tahun motor.');
      return;
    }

    if (_scheduledAt.isBefore(DateTime.now())) {
      _showMessage('Jadwal tidak boleh kurang dari waktu sekarang.');
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      final request = CreateOrderRequest(
        customerName: _nameController.text.trim(),
        waNumber: _phoneController.text.trim(),
        motorBrand: _brandController.text.trim(),
        motorModel: _modelController.text.trim(),
        motorYear: _motorYear!,
        packageCode: _selectedPackage!.code,
        problemNote: _problemController.text.trim().isEmpty
            ? null
            : _problemController.text.trim(),
        locationType: _locationType,
        address: _addressController.text.trim(),
        landmark: _landmarkController.text.trim().isEmpty
            ? null
            : _landmarkController.text.trim(),
        scheduledAt: _scheduledAt,
      );

      final createdOrder = await AppServices.apiOf(context)
          .createOrder(request);

      if (!mounted) return;

      setState(() {
        _isSubmitting = false;
      });

      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
          icon: const Icon(Icons.check_circle, color: Colors.green, size: 48),
          title: const Text('Pesanan berhasil dibuat!'),
          content: Text(
            'Pesanan #${createdOrder.order.orderId} berhasil dibuat. '
            'Kamu akan diarahkan ke halaman status pesanan.',
          ),
          actions: [
            FilledButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();

                Navigator.of(context).pushNamedAndRemoveUntil(
                  AppRoutes.orderStatus,
                  (route) => route.settings.name == AppRoutes.devMenu,
                );
              },
              child: const Text('Lihat Pesanan'),
            ),
          ],
        ),
      );
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isSubmitting = false;
      });

      _showMessage('Gagal membuat pesanan: $error');
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  InputDecoration _inputDecoration({
    required String label,
    String? hint,
    IconData? icon,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: icon == null ? null : Icon(icon),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    );
  }

  Widget _buildSectionTitle(String number, String title, String subtitle) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CircleAvatar(
          radius: 17,
          backgroundColor: Theme.of(context).colorScheme.primary,
          foregroundColor: Colors.white,
          child: Text(number),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPackageSummary() {
    final package = _selectedPackage!;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(
            Icons.build_circle_outlined,
            size: 38,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Paket layanan dipilih'),
                const SizedBox(height: 4),
                Text(
                  package.label,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  package.priceFrom != null
                      ? 'Mulai ${_formatRupiah(package.priceFrom!)}'
                      : package.isCheck
                      ? 'Biaya pengecekan dikonfirmasi sesuai ketentuan'
                      : 'Harga dikonfirmasi mitra',
                ),
              ],
            ),
          ),
          Icon(
            Icons.check_circle,
            color: Theme.of(context).colorScheme.primary,
          ),
        ],
      ),
    );
  }

  Widget _buildCustomerForm() {
    return Column(
      children: [
        TextFormField(
          controller: _nameController,
          textCapitalization: TextCapitalization.words,
          decoration: _inputDecoration(
            label: 'Nama lengkap',
            hint: 'Masukkan nama lengkap',
            icon: Icons.person_outline,
          ),
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'Nama lengkap wajib diisi.';
            }
            return null;
          },
        ),
        const SizedBox(height: 14),
        TextFormField(
          controller: _phoneController,
          keyboardType: TextInputType.phone,
          decoration: _inputDecoration(
            label: 'Nomor WhatsApp',
            hint: 'Contoh: 081234567890',
            icon: Icons.phone_outlined,
          ),
          validator: (value) {
            final phone = value?.trim() ?? '';

            if (phone.isEmpty) {
              return 'Nomor WhatsApp wajib diisi.';
            }

            if (!RegExp(r'^[0-9+]{9,16}$').hasMatch(phone)) {
              return 'Masukkan nomor WhatsApp yang valid.';
            }

            return null;
          },
        ),
      ],
    );
  }

  Widget _buildMotorForm() {
    final currentYear = DateTime.now().year;

    return Column(
      children: [
        TextFormField(
          controller: _brandController,
          textCapitalization: TextCapitalization.words,
          decoration: _inputDecoration(
            label: 'Merek motor',
            hint: 'Contoh: Honda, Yamaha, Suzuki',
            icon: Icons.two_wheeler_outlined,
          ),
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'Merek motor wajib diisi.';
            }
            return null;
          },
        ),
        const SizedBox(height: 14),
        TextFormField(
          controller: _modelController,
          textCapitalization: TextCapitalization.words,
          decoration: _inputDecoration(
            label: 'Tipe / model motor',
            hint: 'Contoh: Vario 160, NMAX, Beat',
            icon: Icons.motorcycle_outlined,
          ),
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'Tipe motor wajib diisi.';
            }
            return null;
          },
        ),
        const SizedBox(height: 14),
        DropdownButtonFormField<int>(
          initialValue: _motorYear,
          isExpanded: true,
          decoration: _inputDecoration(
            label: 'Tahun motor',
            icon: Icons.calendar_today_outlined,
          ),
          items: List.generate(currentYear - 1979, (index) {
            final year = currentYear - index;

            return DropdownMenuItem(value: year, child: Text(year.toString()));
          }),
          onChanged: (value) {
            setState(() {
              _motorYear = value;
            });
          },
          validator: (value) {
            if (value == null) {
              return 'Tahun motor wajib dipilih.';
            }
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildLocationForm() {
    return Column(
      children: [
        DropdownButtonFormField<String>(
          initialValue: _locationType,
          isExpanded: true,
          decoration: _inputDecoration(
            label: 'Jenis lokasi',
            icon: Icons.location_on_outlined,
          ),
          items: const [
            DropdownMenuItem(value: 'rumah', child: Text('Rumah')),
            DropdownMenuItem(value: 'kos', child: Text('Kos')),
            DropdownMenuItem(
              value: 'kantor_kampus',
              child: Text('Kantor / Kampus'),
            ),
          ],
          onChanged: (value) {
            if (value != null) {
              setState(() {
                _locationType = value;
              });
            }
          },
        ),
        const SizedBox(height: 14),
        TextFormField(
          controller: _addressController,
          minLines: 2,
          maxLines: 4,
          textCapitalization: TextCapitalization.sentences,
          decoration: _inputDecoration(
            label: 'Alamat lengkap',
            hint: 'Masukkan alamat lokasi servis',
            icon: Icons.home_outlined,
          ),
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'Alamat lengkap wajib diisi.';
            }
            return null;
          },
        ),
        const SizedBox(height: 14),
        TextFormField(
          controller: _landmarkController,
          textCapitalization: TextCapitalization.sentences,
          decoration: _inputDecoration(
            label: 'Patokan lokasi (opsional)',
            hint: 'Contoh: Dekat gerbang utama',
            icon: Icons.place_outlined,
          ),
        ),
      ],
    );
  }

  Widget _buildScheduleForm() {
    return Column(
      children: [
        InkWell(
          onTap: _selectDate,
          borderRadius: BorderRadius.circular(14),
          child: InputDecorator(
            decoration: _inputDecoration(
              label: 'Tanggal servis',
              icon: Icons.calendar_month_outlined,
            ),
            child: Text(_formatDate(_scheduledAt)),
          ),
        ),
        const SizedBox(height: 14),
        InkWell(
          onTap: _selectTime,
          borderRadius: BorderRadius.circular(14),
          child: InputDecorator(
            decoration: _inputDecoration(
              label: 'Waktu servis',
              icon: Icons.access_time,
            ),
            child: Text(_formatTime(_scheduledAt)),
          ),
        ),
      ],
    );
  }

  Widget _buildProblemForm() {
    return TextFormField(
      controller: _problemController,
      minLines: 3,
      maxLines: 5,
      textCapitalization: TextCapitalization.sentences,
      decoration: _inputDecoration(
        label: 'Keluhan motor (opsional)',
        hint: 'Ceritakan masalah yang dialami motor kamu...',
        icon: Icons.edit_note,
      ),
    );
  }

  Widget _buildBottomBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
      color: Theme.of(context).scaffoldBackgroundColor,
      child: SafeArea(
        top: false,
        child: SizedBox(
          width: double.infinity,
          height: 52,
          child: FilledButton(
            onPressed: _isSubmitting ? null : _submitOrder,
            child: _isSubmitting
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text('Buat Pesanan'),
                      SizedBox(width: 10),
                      Icon(Icons.arrow_forward, size: 19),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildMissingPackage() {
    return Scaffold(
      appBar: AppBar(title: const Text('Form Order')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 48),
              const SizedBox(height: 12),
              const Text('Paket layanan tidak ditemukan.'),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () {
                  Navigator.pushNamedAndRemoveUntil(
                    context,
                    AppRoutes.paket,
                    (route) => route.settings.name == AppRoutes.devMenu,
                  );
                },
                child: const Text('Kembali Pilih Paket'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_selectedPackage == null) {
      return _buildMissingPackage();
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Form Order')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 30),
          children: [
            Text(
              'Langkah 2 dari 3',
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Lengkapi data pesanan kamu',
              style: Theme.of(context).textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'Isi informasi berikut agar mitra Vemate '
              'dapat memberikan layanan dengan tepat.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),

            const SizedBox(height: 24),

            _buildPackageSummary(),

            const SizedBox(height: 28),

            _buildSectionTitle(
              '1',
              'Data pelanggan',
              'Informasi untuk menghubungi kamu.',
            ),
            const SizedBox(height: 16),
            _buildCustomerForm(),

            const SizedBox(height: 28),

            _buildSectionTitle(
              '2',
              'Informasi kendaraan',
              'Berikan detail motor yang akan diservis.',
            ),
            const SizedBox(height: 16),
            _buildMotorForm(),

            const SizedBox(height: 28),

            _buildSectionTitle(
              '3',
              'Lokasi servis',
              'Tentukan lokasi kedatangan mitra.',
            ),
            const SizedBox(height: 16),
            _buildLocationForm(),

            const SizedBox(height: 28),

            _buildSectionTitle(
              '4',
              'Jadwal servis',
              'Pilih tanggal dan waktu yang diinginkan.',
            ),
            const SizedBox(height: 16),
            _buildScheduleForm(),

            const SizedBox(height: 28),

            _buildSectionTitle(
              '5',
              'Keluhan motor',
              'Informasikan masalah motor jika ada.',
            ),
            const SizedBox(height: 16),
            _buildProblemForm(),

            const SizedBox(height: 24),
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomBar(),
    );
  }
}
