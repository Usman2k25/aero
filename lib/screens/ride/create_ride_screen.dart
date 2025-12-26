import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/ride_provider.dart';
import '../../providers/auth_provider.dart';
import '../../models/ride_model.dart';
import '../../models/location_model.dart';
import '../../services/location_service.dart';
import '../../services/location_autocomplete_service.dart';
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
  final _destinationFocusNode = FocusNode();

  LocationModel? _pickupLocation;
  LocationModel? _dropLocation;
  String _pickupAddress = 'Fetching location...';
  DateTime _selectedDateTime = DateTime.now().add(const Duration(hours: 1));
  bool _isLoadingLocation = false;
  bool _isLoadingSuggestions = false;
  List<LocationSuggestion> _locationSuggestions = [];
  bool _showSuggestions = false;

  final LocationService _locationService = LocationService();
  final LocationAutocompleteService _autocompleteService = LocationAutocompleteService();

  @override
  void initState() {
    super.initState();
    _getCurrentLocation();
    _destinationController.addListener(_onDestinationChanged);
    _destinationFocusNode.addListener(() {
      if (!_destinationFocusNode.hasFocus) {
        setState(() {
          _showSuggestions = false;
        });
      }
    });
  }

  @override
  void dispose() {
    _destinationController.removeListener(_onDestinationChanged);
    _destinationController.dispose();
    _seatsController.dispose();
    _notesController.dispose();
    _destinationFocusNode.dispose();
    super.dispose();
  }

  void _onDestinationChanged() {
    final query = _destinationController.text.trim();
    if (query.length >= 3) {
      _fetchLocationSuggestions(query);
    } else {
      setState(() {
        _locationSuggestions = [];
        _showSuggestions = false;
      });
    }
  }

  Future<void> _fetchLocationSuggestions(String query) async {
    setState(() {
      _isLoadingSuggestions = true;
      _showSuggestions = true;
    });

    try {
      final suggestions = await _autocompleteService.getLocationSuggestions(query);
      if (mounted) {
        setState(() {
          _locationSuggestions = suggestions;
          _isLoadingSuggestions = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _locationSuggestions = [];
          _isLoadingSuggestions = false;
        });
      }
    }
  }

  void _onSuggestionSelected(LocationSuggestion suggestion) {
    setState(() {
      _destinationController.text = suggestion.shortName;
      _dropLocation = LocationModel(
        latitude: suggestion.latitude,
        longitude: suggestion.longitude,
      );
      _showSuggestions = false;
      _locationSuggestions = [];
    });
    _destinationFocusNode.unfocus();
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

    // If already set from suggestions, skip
    if (_dropLocation != null) {
      return;
    }

    try {
      // Try to geocode the entered address
      final location = await _locationService.getCoordinatesFromAddress(destination);
      if (location != null) {
        setState(() {
          _dropLocation = location;
        });
      } else if (_pickupLocation != null) {
        // Fallback: use offset from pickup
        setState(() {
          _dropLocation = LocationModel(
            latitude: _pickupLocation!.latitude + 0.05,
            longitude: _pickupLocation!.longitude + 0.05,
          );
        });
      }
    } catch (e) {
      // Fallback: use offset from pickup
      if (_pickupLocation != null) {
        setState(() {
          _dropLocation = LocationModel(
            latitude: _pickupLocation!.latitude + 0.05,
            longitude: _pickupLocation!.longitude + 0.05,
          );
        });
      }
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

                    // Destination with Autocomplete
                    Text(
                      'Destination',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    Column(
                      children: [
                        TextFormField(
                          controller: _destinationController,
                          focusNode: _destinationFocusNode,
                          decoration: InputDecoration(
                            hintText: 'Enter destination (e.g., DHA Phase 5, Karachi)',
                            prefixIcon: const Icon(Icons.location_on),
                            suffixIcon: _isLoadingSuggestions
                                ? const Padding(
                                    padding: EdgeInsets.all(12.0),
                                    child: SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(strokeWidth: 2),
                                    ),
                                  )
                                : null,
                          ),
                          validator: (value) => Validators.validateRequired(value, 'Destination'),
                          onTap: () {
                            if (_locationSuggestions.isNotEmpty) {
                              setState(() {
                                _showSuggestions = true;
                              });
                            }
                          },
                        ),
                        // Suggestions dropdown
                        if (_showSuggestions && _locationSuggestions.isNotEmpty)
                          Container(
                            margin: const EdgeInsets.only(top: 4),
                            decoration: BoxDecoration(
                              color: AppTheme.cardDark,
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.3),
                                  blurRadius: 8,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: ListView.separated(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: _locationSuggestions.length,
                              separatorBuilder: (context, index) => const Divider(height: 1),
                              itemBuilder: (context, index) {
                                final suggestion = _locationSuggestions[index];
                                return ListTile(
                                  leading: const Icon(
                                    Icons.location_on,
                                    color: AppTheme.accentBlue,
                                    size: 20,
                                  ),
                                  title: Text(
                                    suggestion.shortName,
                                    style: const TextStyle(fontSize: 14),
                                  ),
                                  subtitle: Text(
                                    suggestion.displayName,
                                    style: const TextStyle(fontSize: 11),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  dense: true,
                                  onTap: () => _onSuggestionSelected(suggestion),
                                );
                              },
                            ),
                          ),
                      ],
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
