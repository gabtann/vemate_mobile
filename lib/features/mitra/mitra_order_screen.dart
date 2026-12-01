import 'package:flutter/material.dart';

class MitraOrderScreen extends StatelessWidget {
  const MitraOrderScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mitra')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Card(
            child: ListTile(
              leading: Icon(Icons.two_wheeler),
              title: Text('Pesanan'),
              subtitle: Text('Data pesanan belum dimuat'),
            ),
          ),
          const SizedBox(height: 16),
          const FilledButton(onPressed: null, child: Text('Terima Pesanan')),
          const SizedBox(height: 8),
          const OutlinedButton(onPressed: null, child: Text('Kirim Invoice')),
          const SizedBox(height: 8),
          const OutlinedButton(
            onPressed: null,
            child: Text('Mulai Pengerjaan'),
          ),
          const SizedBox(height: 8),
          const OutlinedButton(
            onPressed: null,
            child: Text('Selesaikan Pengerjaan'),
          ),
        ],
      ),
    );
  }
}
