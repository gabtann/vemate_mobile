import 'package:flutter/material.dart';

import '../../app/app.dart';
import '../../app/app_services.dart';

/// Kerangka layar kosong v2 (fase A). Pemilik layar mengganti isinya.
class ComingSoonScaffold extends StatelessWidget {
  const ComingSoonScaffold({
    super.key,
    required this.title,
    required this.owner,
    this.showLogout = false,
  });

  final String title;
  final String owner;
  final bool showLogout;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final args = ModalRoute.of(context)?.settings.arguments;
    final user = AppServices.of(context).currentUser.value;

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [if (showLogout) const LogoutButton()],
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Segera diisi', style: textTheme.titleMedium),
              const SizedBox(height: 8),
              Text('TODO $owner', style: textTheme.bodySmall),
              if (args != null) Text('orderId: $args', style: textTheme.bodySmall),
              if (user != null)
                Text('Masuk sebagai ${user.name} (${user.role})',
                    style: textTheme.bodySmall),
            ],
          ),
        ),
      ),
    );
  }
}

/// Keluar: hapus sesi, kosongkan `currentUser`, kembali ke layar login.
class LogoutButton extends StatelessWidget {
  const LogoutButton({super.key});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      key: const Key('logout'),
      tooltip: 'Keluar',
      icon: const Icon(Icons.logout),
      onPressed: () async {
        final services = AppServices.of(context);
        final navigator = Navigator.of(context);
        await services.auth.logout();
        services.currentUser.value = null;
        navigator.pushNamedAndRemoveUntil(AppRoutes.login, (_) => false);
      },
    );
  }
}
