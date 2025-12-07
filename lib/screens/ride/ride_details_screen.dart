import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../providers/auth_provider.dart';
import '../../providers/ride_provider.dart';
import '../../services/firestore_service.dart';
import '../../services/location_service.dart';
import '../../models/ride_model.dart';
import '../../models/user_model.dart';
import '../../theme/app_theme.dart';
import '../../utils/date_time_utils.dart';
import '../../widgets/loading_overlay.dart';
import 'chat_screen.dart';

class RideDetailsScreen extends StatefulWidget {
  final String rideId;

  const RideDetailsScreen({super.key, required this.rideId});

  @override
  State<RideDetailsScreen> createState() => _RideDetailsScreenState();
}

class _RideDetailsScreenState extends State<RideDetailsScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  final LocationService _locationService = LocationService();
  RideModel? _ride;
  UserModel? _creator;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadRideDetails();
  }

  Future<void> _loadRideDetails() async {
    try {
      final ride = await _firestoreService.getRide(widget.rideId);
      if (ride != null) {
        setState(() {
          _ride = ride;
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      _showError(e.toString());
    }
  }

  Future<void> _joinRide() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final rideProvider = Provider.of<RideProvider>(context, listen: false);

    if (authProvider.user == null) return;

    final success = await rideProvider.joinRide(
      widget.rideId,
      authProvider.user!.uid,
      authProvider.user!.name,
    );

    if (success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Successfully joined the ride!'),
          backgroundColor: AppTheme.accentGreen,
        ),
      );
      _loadRideDetails();
    } else if (rideProvider.errorMessage != null && mounted) {
      _showError(rideProvider.errorMessage!);
    }
  }

  Future<void> _leaveRide() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final rideProvider = Provider.of<RideProvider>(context, listen: false);

    if (authProvider.user == null) return;

    final confirmed = await _showConfirmDialog(
      'Leave Ride',
      'Are you sure you want to leave this ride?',
    );

    if (confirmed == true) {
      final success = await rideProvider.leaveRide(
        widget.rideId,
        authProvider.user!.uid,
        authProvider.user!.name,
      );

      if (success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('You have left the ride'),
            backgroundColor: AppTheme.accentBlue,
          ),
        );
        _loadRideDetails();
      } else if (rideProvider.errorMessage != null && mounted) {
        _showError(rideProvider.errorMessage!);
      }
    }
  }

  Future<void> _completeRide() async {
    final confirmed = await _showConfirmDialog(
      'Complete Ride',
      'Mark this ride as completed?',
    );

    if (confirmed == true) {
      final rideProvider = Provider.of<RideProvider>(context, listen: false);
      final success = await rideProvider.updateRideStatus(widget.rideId, RideStatus.completed);

      if (success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Ride marked as completed'),
            backgroundColor: AppTheme.accentGreen,
          ),
        );
        _loadRideDetails();
      }
    }
  }

  Future<void> _deleteRide() async {
    final confirmed = await _showConfirmDialog(
      'Delete Ride',
      'Are you sure you want to delete this ride? This action cannot be undone.',
    );

    if (confirmed == true) {
      final rideProvider = Provider.of<RideProvider>(context, listen: false);
      final success = await rideProvider.deleteRide(widget.rideId);

      if (success && mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Ride deleted'),
            backgroundColor: AppTheme.accentRed,
          ),
        );
      }
    }
  }

  Future<bool?> _showConfirmDialog(String title, String message) {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.cardDark,
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppTheme.accentRed,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer2<AuthProvider, RideProvider>(
      builder: (context, authProvider, rideProvider, _) {
        if (_isLoading || _ride == null) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final isCreator = authProvider.user?.uid == _ride!.createdBy;
        final hasJoined = _ride!.participants.contains(authProvider.user?.uid);
        final canJoin = !hasJoined && _ride!.seatsAvailable > 0 && _ride!.status == RideStatus.open;
        final distance = rideProvider.currentLocation != null
            ? _locationService.calculateDistance(
                rideProvider.currentLocation!,
                _ride!.pickupLocation,
              )
            : null;

        return LoadingOverlay(
          isLoading: rideProvider.isLoading,
          child: Scaffold(
            appBar: AppBar(
              title: const Text('Ride Details'),
              actions: [
                if (isCreator) ...[
                  PopupMenuButton(
                    itemBuilder: (context) => [
                      if (_ride!.status != RideStatus.completed)
                        const PopupMenuItem(
                          value: 'complete',
                          child: Text('Mark as Completed'),
                        ),
                      const PopupMenuItem(
                        value: 'delete',
                        child: Text('Delete Ride'),
                      ),
                    ],
                    onSelected: (value) {
                      if (value == 'complete') {
                        _completeRide();
                      } else if (value == 'delete') {
                        _deleteRide();
                      }
                    },
                  ),
                ],
              ],
            ),
            body: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Map Preview with OpenStreetMap
                  SizedBox(
                    height: 200,
                    child: FlutterMap(
                      options: MapOptions(
                        initialCenter: LatLng(
                          _ride!.pickupLocation.latitude,
                          _ride!.pickupLocation.longitude,
                        ),
                        initialZoom: 14.0,
                        interactionOptions: const InteractionOptions(
                          flags: InteractiveFlag.none,
                        ),
                      ),
                      children: [
                        TileLayer(
                          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                          userAgentPackageName: 'com.example.aero',
                        ),
                        MarkerLayer(
                          markers: [
                            // Pickup marker
                            Marker(
                              width: 40,
                              height: 40,
                              point: LatLng(
                                _ride!.pickupLocation.latitude,
                                _ride!.pickupLocation.longitude,
                              ),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: AppTheme.accentGreen,
                                  shape: BoxShape.circle,
                                  border: Border.all(color: Colors.white, width: 2),
                                ),
                                child: const Icon(
                                  Icons.location_on,
                                  color: Colors.white,
                                  size: 20,
                                ),
                              ),
                            ),
                            // Drop marker
                            Marker(
                              width: 40,
                              height: 40,
                              point: LatLng(
                                _ride!.dropLocationCoords.latitude,
                                _ride!.dropLocationCoords.longitude,
                              ),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: AppTheme.accentRed,
                                  shape: BoxShape.circle,
                                  border: Border.all(color: Colors.white, width: 2),
                                ),
                                child: const Icon(
                                  Icons.flag,
                                  color: Colors.white,
                                  size: 20,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Status
                        _buildStatusChip(_ride!.status),
                        const SizedBox(height: 24),

                        // Destination
                        Row(
                          children: [
                            const Icon(Icons.location_on, color: AppTheme.accentBlue, size: 28),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Destination',
                                    style: Theme.of(context).textTheme.bodySmall,
                                  ),
                                  Text(
                                    _ride!.dropLocationName,
                                    style: Theme.of(context).textTheme.headlineSmall,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),

                        // Time
                        _buildInfoRow(
                          Icons.access_time,
                          'Time',
                          DateTimeUtils.formatDateTime(_ride!.time),
                        ),
                        const SizedBox(height: 16),

                        // Seats
                        _buildInfoRow(
                          Icons.person,
                          'Seats',
                          '${_ride!.seatsAvailable}/${_ride!.seatsTotal} available',
                        ),
                        const SizedBox(height: 16),

                        // Distance
                        if (distance != null)
                          _buildInfoRow(
                            Icons.directions_car,
                            'Distance from you',
                            '${distance.toStringAsFixed(1)} km',
                          ),

                        // Notes
                        if (_ride!.notes.isNotEmpty) ...[
                          const SizedBox(height: 24),
                          Text(
                            'Notes',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 8),
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Text(_ride!.notes),
                            ),
                          ),
                        ],

                        const SizedBox(height: 32),

                        // Action Buttons
                        if (hasJoined && !isCreator)
                          ElevatedButton(
                            onPressed: _leaveRide,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.accentRed,
                            ),
                            child: const Padding(
                              padding: EdgeInsets.symmetric(vertical: 4),
                              child: Text('Leave Ride'),
                            ),
                          ),

                        if (canJoin)
                          ElevatedButton(
                            onPressed: _joinRide,
                            child: const Padding(
                              padding: EdgeInsets.symmetric(vertical: 4),
                              child: Text('Join Ride'),
                            ),
                          ),

                        if (hasJoined) ...[
                          const SizedBox(height: 16),
                          OutlinedButton.icon(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => ChatScreen(rideId: widget.rideId),
                                ),
                              );
                            },
                            icon: const Icon(Icons.chat),
                            label: const Padding(
                              padding: EdgeInsets.symmetric(vertical: 12),
                              child: Text('Open Chat'),
                            ),
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: AppTheme.accentBlue),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildStatusChip(RideStatus status) {
    Color color;
    switch (status) {
      case RideStatus.open:
        color = AppTheme.accentGreen;
        break;
      case RideStatus.full:
        color = AppTheme.accentRed;
        break;
      case RideStatus.completed:
        color = AppTheme.lightGrey;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.2),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color, width: 1.5),
      ),
      child: Text(
        status.displayName,
        style: TextStyle(
          color: color,
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, color: AppTheme.lightGrey, size: 24),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            Text(
              value,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          ],
        ),
      ],
    );
  }
}
