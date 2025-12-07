import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../providers/ride_provider.dart';
import '../../providers/auth_provider.dart';
import '../../models/ride_model.dart';
import '../../theme/app_theme.dart';
import '../ride/ride_details_screen.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final MapController _mapController = MapController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _updateCamera();
    });
  }

  void _updateCamera() {
    final rideProvider = Provider.of<RideProvider>(context, listen: false);
    if (rideProvider.currentLocation != null) {
      _mapController.move(
        LatLng(
          rideProvider.currentLocation!.latitude,
          rideProvider.currentLocation!.longitude,
        ),
        14.0,
      );
    }
  }

  List<Marker> _buildMarkers(List<RideModel> rides, RideProvider rideProvider) {
    final markers = <Marker>[];

    // Add user location marker
    if (rideProvider.currentLocation != null) {
      markers.add(
        Marker(
          width: 40,
          height: 40,
          point: LatLng(
            rideProvider.currentLocation!.latitude,
            rideProvider.currentLocation!.longitude,
          ),
          child: Container(
            decoration: BoxDecoration(
              color: AppTheme.accentBlue,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 3),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.3),
                  blurRadius: 8,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: const Icon(
              Icons.my_location,
              color: Colors.white,
              size: 20,
            ),
          ),
        ),
      );
    }

    // Add ride markers
    for (var ride in rides) {
      if (ride.status == RideStatus.open) {
        markers.add(
          Marker(
            width: 50,
            height: 50,
            point: LatLng(
              ride.pickupLocation.latitude,
              ride.pickupLocation.longitude,
            ),
            child: GestureDetector(
              onTap: () {
                _showRideBottomSheet(ride);
              },
              child: Container(
                decoration: BoxDecoration(
                  color: AppTheme.accentGreen,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.3),
                      blurRadius: 6,
                      spreadRadius: 1,
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.directions_car,
                  color: Colors.white,
                  size: 24,
                ),
              ),
            ),
          ),
        );
      }
    }

    return markers;
  }

  void _showRideBottomSheet(RideModel ride) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.cardDark,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                ride.dropLocationName,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  const Icon(Icons.person, color: AppTheme.lightGrey, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    '${ride.seatsAvailable}/${ride.seatsTotal} seats available',
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                ],
              ),
              if (ride.notes.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  ride.notes,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => RideDetailsScreen(rideId: ride.rideId),
                    ),
                  );
                },
                child: const Text('View Details'),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Map View'),
        actions: [
          IconButton(
            icon: const Icon(Icons.my_location),
            onPressed: _updateCamera,
            tooltip: 'Center on my location',
          ),
        ],
      ),
      body: Consumer<RideProvider>(
        builder: (context, rideProvider, _) {
          final markers = _buildMarkers(rideProvider.allRides, rideProvider);

          return FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: rideProvider.currentLocation != null
                  ? LatLng(
                      rideProvider.currentLocation!.latitude,
                      rideProvider.currentLocation!.longitude,
                    )
                  : const LatLng(33.6844, 73.0479), // Islamabad, Pakistan
              initialZoom: 14.0,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.aero',
              ),
              MarkerLayer(
                markers: markers,
              ),
            ],
          );
        },
      ),
    );
  }
}
