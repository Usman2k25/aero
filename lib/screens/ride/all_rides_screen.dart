import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/ride_provider.dart';
import '../../providers/auth_provider.dart';
import '../../models/ride_model.dart';
import '../../widgets/ride_card.dart';
import '../../widgets/empty_state.dart';
import '../../theme/app_theme.dart';
import 'create_ride_screen.dart';
import 'ride_details_screen.dart';

class AllRidesScreen extends StatefulWidget {
  const AllRidesScreen({super.key});

  @override
  State<AllRidesScreen> createState() => _AllRidesScreenState();
}

class _AllRidesScreenState extends State<AllRidesScreen> {
  RideStatus? _selectedStatus;
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _filterByStatus(RideStatus? status) {
    setState(() {
      _selectedStatus = status;
    });
    Provider.of<RideProvider>(context, listen: false).filterByStatus(status);
  }

  void _searchRides(String query) {
    Provider.of<RideProvider>(context, listen: false).searchByArea(query);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Available Rides'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(120),
          child: Column(
            children: [
              // Search Bar
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Search by destination...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _searchController.clear();
                              _searchRides('');
                            },
                          )
                        : null,
                  ),
                  onChanged: _searchRides,
                ),
              ),

              // Filter Chips
              SizedBox(
                height: 50,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    _buildFilterChip('All', null),
                    const SizedBox(width: 8),
                    _buildFilterChip('Open', RideStatus.open),
                    const SizedBox(width: 8),
                    _buildFilterChip('Full', RideStatus.full),
                    const SizedBox(width: 8),
                    _buildFilterChip('Completed', RideStatus.completed),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      body: Consumer2<RideProvider, AuthProvider>(
        builder: (context, rideProvider, authProvider, _) {
          final rides = rideProvider.filteredRides;

          if (rides.isEmpty) {
            return EmptyState(
              icon: Icons.directions_car_outlined,
              title: 'No Rides Found',
              message: 'There are no rides matching your criteria.',
              actionLabel: 'Create a Ride',
              onActionPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const CreateRideScreen()),
                );
              },
            );
          }

          return RefreshIndicator(
            onRefresh: () async {
              rideProvider.listenToAllRides();
            },
            child: ListView.builder(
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
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const CreateRideScreen()),
          );
        },
        icon: const Icon(Icons.add),
        label: const Text('Create Ride'),
      ),
    );
  }

  Widget _buildFilterChip(String label, RideStatus? status) {
    final isSelected = _selectedStatus == status;
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) {
        _filterByStatus(selected ? status : null);
      },
      backgroundColor: AppTheme.secondaryBlack,
      selectedColor: AppTheme.accentBlue,
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : AppTheme.lightGrey,
        fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
      ),
      checkmarkColor: Colors.white,
    );
  }
}

