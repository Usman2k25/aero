import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/ride_provider.dart';
import '../../providers/auth_provider.dart';
import '../../services/firestore_service.dart';
import '../../models/ride_model.dart';
import '../../widgets/ride_card.dart';
import '../../widgets/empty_state.dart';
import 'create_ride_screen.dart';
import 'ride_details_screen.dart';

class MyRidesScreen extends StatelessWidget {
  const MyRidesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('My Rides'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Created'),
              Tab(text: 'Joined'),
            ],
          ),
        ),
        body: Consumer<AuthProvider>(
          builder: (context, authProvider, _) {
            if (authProvider.user == null) {
              return const Center(child: Text('Please login'));
            }

            return TabBarView(
              children: [
                _CreatedRidesTab(userId: authProvider.user!.uid),
                _JoinedRidesTab(userId: authProvider.user!.uid),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _CreatedRidesTab extends StatelessWidget {
  final String userId;

  const _CreatedRidesTab({required this.userId});

  @override
  Widget build(BuildContext context) {
    final firestoreService = FirestoreService();
    final rideProvider = Provider.of<RideProvider>(context);

    return StreamBuilder<List<RideModel>>(
      stream: firestoreService.getMyCreatedRidesStream(userId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }

        final rides = snapshot.data ?? [];

        if (rides.isEmpty) {
          return EmptyState(
            icon: Icons.add_road,
            title: 'No Rides Created',
            message: 'Create your first ride and share the journey!',
            actionLabel: 'Create Ride',
            onActionPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const CreateRideScreen()),
              );
            },
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.symmetric(vertical: 8),
          itemCount: rides.length,
          itemBuilder: (context, index) {
            final ride = rides[index];
            return RideCard(
              ride: ride,
              currentLocation: rideProvider.currentLocation,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => RideDetailsScreen(rideId: ride.rideId),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }
}

class _JoinedRidesTab extends StatelessWidget {
  final String userId;

  const _JoinedRidesTab({required this.userId});

  @override
  Widget build(BuildContext context) {
    final firestoreService = FirestoreService();
    final rideProvider = Provider.of<RideProvider>(context);

    return StreamBuilder<List<RideModel>>(
      stream: firestoreService.getMyJoinedRidesStream(userId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }

        final rides = snapshot.data ?? [];

        if (rides.isEmpty) {
          return const EmptyState(
            icon: Icons.groups_outlined,
            title: 'No Rides Joined',
            message: 'Join a ride and start your journey!',
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.symmetric(vertical: 8),
          itemCount: rides.length,
          itemBuilder: (context, index) {
            final ride = rides[index];
            return RideCard(
              ride: ride,
              currentLocation: rideProvider.currentLocation,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => RideDetailsScreen(rideId: ride.rideId),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }
}

