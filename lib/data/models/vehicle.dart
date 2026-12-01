/// Motor milik pelanggan. `id` null sebelum disimpan.
class Vehicle {
  const Vehicle({
    this.id,
    required this.userId,
    required this.brand,
    required this.model,
    required this.plate,
    required this.year,
    this.notes,
  });

  final int? id;
  final int userId;
  final String brand;
  final String model;
  final String plate;
  final int year;
  final String? notes;

  Vehicle copyWith({
    int? id,
    String? brand,
    String? model,
    String? plate,
    int? year,
    String? notes,
  }) =>
      Vehicle(
        id: id ?? this.id,
        userId: userId,
        brand: brand ?? this.brand,
        model: model ?? this.model,
        plate: plate ?? this.plate,
        year: year ?? this.year,
        notes: notes ?? this.notes,
      );

  factory Vehicle.fromMap(Map<String, Object?> map) => Vehicle(
        id: map['id'] as int?,
        userId: map['user_id'] as int,
        brand: map['brand'] as String,
        model: map['model'] as String,
        plate: map['plate'] as String,
        year: map['year'] as int,
        notes: map['notes'] as String?,
      );

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'user_id': userId,
        'brand': brand,
        'model': model,
        'plate': plate,
        'year': year,
        'notes': notes,
      };
}
