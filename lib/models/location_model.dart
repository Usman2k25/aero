class LocationModel {
  final double latitude;
  final double longitude;

  LocationModel({
    required this.latitude,
    required this.longitude,
  });

  Map<String, dynamic> toMap() {
    return {
      'lat': latitude,
      'lng': longitude,
    };
  }

  factory LocationModel.fromMap(Map<String, dynamic> map) {
    return LocationModel(
      latitude: (map['lat'] ?? 0.0).toDouble(),
      longitude: (map['lng'] ?? 0.0).toDouble(),
    );
  }

  @override
  String toString() => 'LocationModel(lat: $latitude, lng: $longitude)';
}

