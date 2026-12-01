import '../models/vehicle.dart';

/// Motor milik pelanggan. Nama method FINAL (dipakai tim).
abstract class VehicleRepository {
  Future<List<Vehicle>> listMine(int userId);

  /// Simpan motor baru; hasilnya sudah punya `id`.
  Future<Vehicle> add(Vehicle v);

  Future<Vehicle> update(Vehicle v);

  Future<void> delete(int id);
}
