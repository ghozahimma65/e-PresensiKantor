class OfficeLocationModel {
  final int? id;
  final double lat;
  final double lng;
  final double radius;

  const OfficeLocationModel({
    this.id,
    required this.lat,
    required this.lng,
    this.radius = 100.0,
  });

  factory OfficeLocationModel.fromMap(Map<String, dynamic> map) {
    return OfficeLocationModel(
      id: map['id'] as int?,
      lat: (map['lat'] as num).toDouble(),
      lng: (map['lng'] as num).toDouble(),
      radius: (map['radius'] as num?)?.toDouble() ?? 100.0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'lat': lat,
      'lng': lng,
      'radius': radius,
    };
  }

  OfficeLocationModel copyWith({
    int? id,
    double? lat,
    double? lng,
    double? radius,
  }) {
    return OfficeLocationModel(
      id: id ?? this.id,
      lat: lat ?? this.lat,
      lng: lng ?? this.lng,
      radius: radius ?? this.radius,
    );
  }
}
