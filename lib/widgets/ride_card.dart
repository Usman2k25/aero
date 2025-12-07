import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../models/ride_model.dart';
import '../services/location_service.dart';
import '../models/location_model.dart';
import '../utils/date_time_utils.dart';

class RideCard extends StatelessWidget {
  final RideModel ride;
  final LocationModel? currentLocation;
  final VoidCallback onTap;

  const RideCard({
    super.key,
    required this.ride,
    this.currentLocation,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final locationService = LocationService();
    final distance = currentLocation != null
        ? locationService.calculateDistance(currentLocation!, ride.pickupLocation)
        : null;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header: Status and Time
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildStatusChip(ride.status),
                  Text(
                    DateTimeUtils.formatTime(ride.time),
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Destination
              Row(
                children: [
                  const Icon(
                    Icons.location_on,
                    color: AppTheme.accentBlue,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      ride.dropLocationName,
                      style: Theme.of(context).textTheme.titleLarge,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Seats and Distance
              Row(
                children: [
                  Icon(
                    Icons.person,
                    color: AppTheme.lightGrey,
                    size: 16,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${ride.seatsAvailable}/${ride.seatsTotal} seats',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  if (distance != null) ...[
                    const SizedBox(width: 16),
                    Icon(
                      Icons.directions_car,
                      color: AppTheme.lightGrey,
                      size: 16,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${distance.toStringAsFixed(1)} km away',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ],
              ),

              // Notes (if available)
              if (ride.notes.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  ride.notes,
                  style: Theme.of(context).textTheme.bodySmall,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ],
          ),
        ),
      ),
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
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.2),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color, width: 1),
      ),
      child: Text(
        status.displayName,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

