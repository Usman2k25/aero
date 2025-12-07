import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/ride_provider.dart';
import '../../providers/auth_provider.dart';
import '../../models/ride_model.dart';
import '../../models/location_model.dart';
import '../../services/location_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/validators.dart';
import '../../widgets/loading_overlay.dart';

class CreateRideScreen extends StatefulWidget {
  const CreateRideScreen({super.key});

  @override
  State<CreateRideScreen> createState() => _CreateRideScreenState();
}

class _CreateRideScreenState extends State<CreateRideScreen> {
  final _formKey = GlobalKey<FormState>();
  final _destinationController = TextEditingController();
  final _seatsController = TextEditingController();
  final _notesController = TextEditingController();

  LocationModel? _pickupLocation;
  LocationModel? _dropLocation;
  String _pickupAddress = 'Fetching location...';
  DateTime _selectedDateTime = DateTime.now().add(const Duration(hours: 1));
  bool _isLoadingLocation = false;

  final LocationService _locationService = LocationService();

  @override
  void initState() {
    super.initState();
    _getCurrentLocation();
  }

  @override
  void dispose() {
    _destinationController.dispose();
    _seatsController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _getCurrentLocation() async {
    setState(() {
      _isLoadingLocation = true;
    });

    try {
      _pickupLocation = await _locationService.getCurrentLocation();
      _pickupAddress = await _locationService.getAddressFromCoordinates(_pickupLocation!);
    } catch (e) {
      _pickupAddress = 'Failed to get location';
      _showError(e.toString());
    } finally {
      setState(() {
        _isLoadingLocation = false;
      });
    }
  }

  Future<void> _selectDateTime() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _selectedDateTime,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 30)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.dark(
              primary: AppTheme.accentBlue,
              onPrimary: Colors.white,
              surface: AppTheme.cardDark,
              onSurface: AppTheme.silver,
            ),
          ),
          child: child!,
        );
      },
    );

    if (date != null && mounted) {
      final time = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime(_selectedDateTime),
        builder: (context, child) {
          return Theme(
            data: Theme.of(context).copyWith(
              colorScheme: const ColorScheme.dark(
                primary: AppTheme.accentBlue,
                onPrimary: Colors.white,
                surface: AppTheme.cardDark,
                onSurface: AppTheme.silver,
              ),
            ),
            child: child!,
          );
        },
      );

      if (time != null) {
        setState(() {
          _selectedDateTime = DateTime(
            date.year,
            date.month,
            date.day,
            time.hour,
            time.minute,
          );
        });
      }
    }
  }

  Future<void> _selectDropLocation() async {
    final destination = _destinationController.text.trim();
    if (destination.isEmpty) {
      _showError('Please enter a destination first');
      return;
    }

    try {
      // For demo purposes, we'll use a simple offset from pickup location
      // In production, you'd use proper geocoding or map selection
      if (_pickupLocation != null) {
        setState(() {
          _dropLocation = LocationModel(
            latitude: _pickupLocation!.latitude + 0.05,
            longitude: _pickupLocation!.longitude + 0.05,
          );
        });
      }
    } catch (e) {
      _showError('Failed to set drop location');
    }
  }

  Future<void> _createRide() async {
    if (!_formKey.currentState!.validate()) return;

    if (_pickupLocation == null) {
      _showError('Pickup location is required');
      return;
    }

    await _selectDropLocation();

    if (_dropLocation == null) {
      _showError('Failed to set drop location');
      return;
    }

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final rideProvider = Provider.of<RideProvider>(context, listen: false);

    if (authProvider.user == null) {
      _showError('You must be logged in to create a ride');
      return;
    }

    final seatsTotal = int.parse(_seatsController.text);

    final ride = RideModel(
      rideId: '',
      createdBy: authProvider.user!.uid,
      pickupLocation: _pickupLocation!,
      dropLocationName: _destinationController.text.trim(),
      dropLocationCoords: _dropLocation!,
      seatsTotal: seatsTotal,
      seatsAvailable: seatsTotal,
      time: _selectedDateTime,
      notes: _notesController.text.trim(),
      status: RideStatus.open,
      participants: [authProvider.user!.uid],
      createdAt: DateTime.now(),
    );

    final success = await rideProvider.createRide(ride);

    if (success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ride created successfully!'),
          backgroundColor: AppTheme.accentGreen,
        ),
      );
      Navigator.of(context).pop();
    } else if (rideProvider.errorMessage != null && mounted) {
      _showError(rideProvider.errorMessage!);
    }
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
    return Consumer<RideProvider>(
      builder: (context, rideProvider, _) {
        return LoadingOverlay(
          isLoading: rideProvider.isLoading,
          child: Scaffold(
            appBar: AppBar(
              title: const Text('Create Ride'),
            ),
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Pickup Location
                    Text(
                      'Pickup Location',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            const Icon(Icons.my_location, color: AppTheme.accentBlue),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _isLoadingLocation
                                  ? const Text('Fetching location...')
                                  : Text(
                                      _pickupAddress,
                                      style: Theme.of(context).textTheme.bodyLarge,
                                    ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.refresh),
                              onPressed: _getCurrentLocation,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Destination
                    Text(
                      'Destination',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _destinationController,
                      decoration: const InputDecoration(
                        hintText: 'Enter destination (e.g., DHA Phase 5, Karachi)',
                        prefixIcon: Icon(Icons.location_on),
                      ),
                      validator: (value) => Validators.validateRequired(value, 'Destination'),
                    ),
                    const SizedBox(height: 24),

                    // Date & Time
                    Text(
                      'Date & Time',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    Card(
                      child: InkWell(
                        onTap: _selectDateTime,
                        borderRadius: BorderRadius.circular(16),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            children: [
                              const Icon(Icons.access_time, color: AppTheme.accentBlue),
                              const SizedBox(width: 12),
                              Text(
                                '${_selectedDateTime.day}/${_selectedDateTime.month}/${_selectedDateTime.year} at ${_selectedDateTime.hour}:${_selectedDateTime.minute.toString().padLeft(2, '0')}',
                                style: Theme.of(context).textTheme.bodyLarge,
                              ),
                              const Spacer(),
                              const Icon(Icons.edit, size: 20),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Number of Seats
                    Text(
                      'Available Seats',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _seatsController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        hintText: 'e.g., 3',
                        prefixIcon: Icon(Icons.person),
                      ),
                      validator: (value) => Validators.validatePositiveNumber(value, 'Seats'),
                    ),
                    const SizedBox(height: 24),

                    // Notes
                    Text(
                      'Notes (Optional)',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _notesController,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        hintText: 'Any additional information...',
                        prefixIcon: Icon(Icons.note),
                      ),
                    ),
                    const SizedBox(height: 32),

                    // Create Button
                    ElevatedButton(
                      onPressed: _createRide,
                      child: const Padding(
                        padding: EdgeInsets.symmetric(vertical: 4),
                        child: Text('Create Ride'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
