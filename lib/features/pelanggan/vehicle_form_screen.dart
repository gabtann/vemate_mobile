import 'package:flutter/material.dart';

import '../../app/app_services.dart';
import '../../data/models/vehicle.dart';

class VehicleFormScreen extends StatefulWidget {
  const VehicleFormScreen({super.key});

  @override
  State<VehicleFormScreen> createState() => _VehicleFormScreenState();
}

class _VehicleFormScreenState extends State<VehicleFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _brandController = TextEditingController();
  final _modelController = TextEditingController();
  final _plateController = TextEditingController();
  final _yearController = TextEditingController();
  final _notesController = TextEditingController();

  Vehicle? _vehicle;
  bool _initialized = false;
  bool _invalidRouteArgument = false;
  bool _busy = false;

  bool get _isEditing => _vehicle != null;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;

    final argument = ModalRoute.of(context)?.settings.arguments;
    if (argument is Vehicle) {
      _vehicle = argument;
      _brandController.text = argument.brand;
      _modelController.text = argument.model;
      _plateController.text = argument.plate;
      _yearController.text = argument.year.toString();
      _notesController.text = argument.notes ?? '';
    } else if (argument != null) {
      _invalidRouteArgument = true;
    }
  }

  @override
  void dispose() {
    _brandController.dispose();
    _modelController.dispose();
    _plateController.dispose();
    _yearController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  String? _required(String? value, String label) =>
      value == null || value.trim().isEmpty ? '$label wajib diisi.' : null;

  String? _validateYear(String? value) {
    final year = int.tryParse(value?.trim() ?? '');
    if (year == null) return 'Masukkan tahun yang valid.';
    if (year < 1885 || year > DateTime.now().year + 1) {
      return 'Tahun motor tidak valid.';
    }
    return null;
  }

  Future<void> _save() async {
    if (_busy || !_formKey.currentState!.validate()) return;

    final services = AppServices.of(context);
    final user = services.currentUser.value;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Silakan masuk sebelum menyimpan motor.')),
      );
      return;
    }
    if (_isEditing && _vehicle!.id == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('ID motor tidak valid untuk diperbarui.')),
      );
      return;
    }

    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final vehicle = Vehicle(
      id: _vehicle?.id,
      userId: user.id,
      brand: _brandController.text.trim(),
      model: _modelController.text.trim(),
      plate: _plateController.text.trim().toUpperCase(),
      year: int.parse(_yearController.text.trim()),
      notes: _notesController.text.trim().isEmpty
          ? null
          : _notesController.text.trim(),
    );

    try {
      if (_isEditing) {
        await services.vehicles.update(vehicle);
      } else {
        await services.vehicles.add(vehicle);
      }
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            _isEditing
                ? 'Motor berhasil diperbarui.'
                : 'Motor berhasil ditambahkan.',
          ),
        ),
      );
      navigator.pop(true);
    } on Exception catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text('Gagal menyimpan motor: $e')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;

    return Scaffold(
      appBar: AppBar(title: Text(_isEditing ? 'Edit motor' : 'Tambah motor')),
      body: _invalidRouteArgument
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Data motor tidak dapat dibuka.',
                      style: textTheme.bodyLarge,
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Kembali'),
                    ),
                  ],
                ),
              ),
            )
          : SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 560),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            _isEditing
                                ? 'Perbarui informasi motor'
                                : 'Tambahkan motor milikmu',
                            style: textTheme.headlineSmall,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Informasi ini membantu mekanik menyiapkan layanan '
                            'yang tepat.',
                            style: textTheme.bodyMedium,
                          ),
                          const SizedBox(height: 24),
                          TextFormField(
                            controller: _brandController,
                            textCapitalization: TextCapitalization.words,
                            textInputAction: TextInputAction.next,
                            validator: (value) => _required(value, 'Merek'),
                            decoration: const InputDecoration(
                              labelText: 'Merek',
                              hintText: 'Contoh: Honda',
                              prefixIcon: Icon(Icons.factory_outlined),
                            ),
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _modelController,
                            textCapitalization: TextCapitalization.words,
                            textInputAction: TextInputAction.next,
                            validator: (value) => _required(value, 'Model'),
                            decoration: const InputDecoration(
                              labelText: 'Model',
                              hintText: 'Contoh: Vario 160',
                              prefixIcon: Icon(Icons.two_wheeler_outlined),
                            ),
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _plateController,
                            textCapitalization: TextCapitalization.characters,
                            textInputAction: TextInputAction.next,
                            validator: (value) =>
                                _required(value, 'Nomor polisi'),
                            decoration: const InputDecoration(
                              labelText: 'Nomor polisi',
                              hintText: 'Contoh: B 1234 XYZ',
                              prefixIcon: Icon(Icons.pin_outlined),
                            ),
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _yearController,
                            keyboardType: TextInputType.number,
                            textInputAction: TextInputAction.next,
                            validator: _validateYear,
                            decoration: const InputDecoration(
                              labelText: 'Tahun',
                              hintText: 'Contoh: 2022',
                              prefixIcon: Icon(Icons.calendar_today_outlined),
                            ),
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _notesController,
                            minLines: 3,
                            maxLines: 5,
                            textCapitalization: TextCapitalization.sentences,
                            decoration: const InputDecoration(
                              labelText: 'Catatan (opsional)',
                              hintText: 'Contoh: ada suara pada bagian rem',
                              alignLabelWithHint: true,
                              prefixIcon: Icon(Icons.notes_outlined),
                            ),
                          ),
                          const SizedBox(height: 24),
                          FilledButton(
                            onPressed: _busy ? null : _save,
                            child: _busy
                                ? const SizedBox(
                                    height: 22,
                                    width: 22,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : Text(
                                    _isEditing
                                        ? 'Simpan perubahan'
                                        : 'Simpan motor',
                                  ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}
