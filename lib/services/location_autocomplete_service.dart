import 'package:http/http.dart' as http;
import 'dart:convert';

class LocationAutocompleteService {
  // Using Nominatim (OpenStreetMap) API - completely free, no API key needed
  static const String _baseUrl = 'https://nominatim.openstreetmap.org';

  // Get location suggestions based on user input
  Future<List<LocationSuggestion>> getLocationSuggestions(String query) async {
    if (query.isEmpty || query.length < 3) {
      return [];
    }

    try {
      // Nominatim requires a User-Agent header
      final response = await http.get(
        Uri.parse('$_baseUrl/search?q=$query,Pakistan&format=json&limit=5&addressdetails=1'),
        headers: {
          'User-Agent': 'AeroRideShareApp/1.0',
        },
      ).timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data.map((item) => LocationSuggestion.fromJson(item)).toList();
      }
      return [];
    } catch (e) {
      print('Error fetching location suggestions: $e');
      return [];
    }
  }

  // Get coordinates from a selected suggestion
  Future<Map<String, double>?> getCoordinatesFromSuggestion(LocationSuggestion suggestion) async {
    return {
      'latitude': suggestion.latitude,
      'longitude': suggestion.longitude,
    };
  }
}

class LocationSuggestion {
  final String displayName;
  final double latitude;
  final double longitude;
  final String? city;
  final String? state;

  LocationSuggestion({
    required this.displayName,
    required this.latitude,
    required this.longitude,
    this.city,
    this.state,
  });

  factory LocationSuggestion.fromJson(Map<String, dynamic> json) {
    final address = json['address'] as Map<String, dynamic>?;
    return LocationSuggestion(
      displayName: json['display_name'] ?? '',
      latitude: double.parse(json['lat'] ?? '0'),
      longitude: double.parse(json['lon'] ?? '0'),
      city: address?['city'] ?? address?['town'] ?? address?['village'],
      state: address?['state'],
    );
  }

  String get shortName {
    if (city != null && state != null) {
      return '$city, $state';
    }
    // Return first 2 parts of display name
    final parts = displayName.split(',');
    if (parts.length >= 2) {
      return '${parts[0].trim()}, ${parts[1].trim()}';
    }
    return displayName;
  }
}

