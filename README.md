# vemate_mobile

Aplikasi Flutter **pelanggan** Vemate (bengkel panggilan motor). Saat ini semua data dari mock JSON (`assets/mock/`), belum terhubung ke backend.

Kontrak API satu-satunya sumber kebenaran: `vemate-website-main/docs/API.md` (v1.2). Repo backend tidak boleh diubah dari sini.

## Syarat

- Flutter 3.47.x (Dart ^3.13)

## Cara run

```powershell
flutter pub get
flutter run -d chrome
```

Layar awal adalah **Dev Menu** (sementara) berisi tombol ke tiap layar. Untuk Status Order tersedia pilihan mock per status.

Cek kualitas:

```powershell
flutter analyze
flutter test
```

## Pemilik layar / folder

| Folder | Layar | Langkah | Pemilik |
|---|---|---|---|
| `lib/features/paket/` | Pilih paket | 1 | Nadhif |
| `lib/features/order_form/` | Form order | 2 | Nadhif |
| `lib/features/order_status/` | Status order + hasil akhir | 4 + 8 | Hanz |
| `lib/features/cancel/` | Dialog batal | 6 | Hanz |
| `lib/features/invoice/` | Keputusan invoice | 5 | Aji |
| `lib/features/payment/` | Pembayaran | 7 | Aji |
| `lib/app/theme.dart` dan komponen tema | Tema | - | Nadhif |
| `lib/app/app.dart`, `lib/app/app_services.dart`, `lib/main.dart`, `lib/data/`, `assets/mock/`, `pubspec.yaml` | Routing, services, model, API/mock client, storage, aset | - | Gabriel |

`lib/features/dev_menu/` bersifat sementara dan akan dihapus.

## Cara akses data di layar

Layar tidak membuat `ApiClient` sendiri. Ambil lewat `AppServices` (dipasang di `app.dart`, implementasi dipilih di `main.dart`):

```dart
import '../../app/app_services.dart';

// di State.didChangeDependencies, bukan initState:
final api = AppServices.apiOf(context); // atau AppServices.of(context).api
_order ??= api.getOrder(); // Future<Order>
```

Contoh lengkap: `lib/features/order_status/order_status_screen.dart`.

Catatan waktu: `DateTime` dari model sudah di-parse dari ISO 8601 (API mengirim WITA `+08:00`, Dart menyimpannya sebagai UTC). Selalu tampilkan dengan `.toLocal()`.

## Aturan kerja

- Tiap orang hanya mengubah folder miliknya.
- Kerja di branch `fitur/<nama>`.
- Perubahan di `lib/app`, `lib/data`, `pubspec.yaml` (termasuk menambah dependency) lewat Gabriel.
- Token `X-Order-Token` jangan pernah di-print, di-log, atau masuk URL.
- Tombol aksi hanya ditampilkan bila aksinya ada di `order.actions`. Pakai `code` error untuk logika, `message` hanya untuk tampilan.
