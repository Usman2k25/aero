import 'package:flutter/material.dart';
import '../models/ride_model.dart';
import '../models/location_model.dart';
import '../services/firestore_service.dart';
import '../services/location_service.dart';
import '../services/notification_service.dart';

class RideProvider with ChangeNotifier {
  final FirestoreService _firestoreService = FirestoreService();
  final LocationService _locationService = LocationService();
  final NotificationService? _notificationService;

  List<RideModel> _allRides = [];
  List<RideModel> _filteredRides = [];
  RideModel? _selectedRide;
  bool _isLoading = false;
  String? _errorMessage;
  LocationModel? _currentLocation;

  List<RideModel> get allRides => _allRides;
  List<RideModel> get filteredRides => _filteredRides;
  RideModel? get selectedRide => _selectedRide;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  LocationModel? get currentLocation => _currentLocation;

  RideProvider({NotificationService? notificationService})
      : _notificationService = notificationService;

  // Initialize location
  Future<void> initializeLocation() async {
    try {
      _currentLocation = await _locationService.getCurrentLocation();
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  // Listen to all rides
  void listenToAllRides() {
    _firestoreService.getAllRidesStream().listen((rides) {
      _allRides = rides;
      _filteredRides = rides;
      notifyListeners();
    });
  }

  // Filter rides by status
  void filterByStatus(RideStatus? status) {
    if (status == null) {
      _filteredRides = _allRides;
    } else {
      _filteredRides = _allRides.where((ride) => ride.status == status).toList();
    }
    notifyListeners();
  }

  // Filter rides by distance
  void filterByDistance(double maxDistanceKm) {
    if (_currentLocation == null) {
      _filteredRides = _allRides;
      return;
    }

    _filteredRides = _allRides.where((ride) {
      final distance = _locationService.calculateDistance(
        _currentLocation!,
        ride.pickupLocation,
      );
      return distance <= maxDistanceKm;
    }).toList();
    notifyListeners();
  }

  // Search rides by area
  void searchByArea(String query) {
    if (query.isEmpty) {
      _filteredRides = _allRides;
    } else {
      _filteredRides = _allRides.where((ride) {
        return ride.dropLocationName.toLowerCase().contains(query.toLowerCase());
      }).toList();
    }
    notifyListeners();
  }

  // Create a ride
  Future<bool> createRide(RideModel ride) async {
    try {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();

      await _firestoreService.createRide(ride);

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // Join a ride
  Future<bool> joinRide(String rideId, String userId, String userName) async {
    try {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();

      await _firestoreService.joinRide(rideId, userId);

      // Send notification to ride creator
      final ride = await _firestoreService.getRide(rideId);
      if (ride != null && _notificationService != null) {
        await _notificationService.sendRideJoinNotification(
          rideId: rideId,
          rideCreatorId: ride.createdBy,
          joinerName: userName,
          destination: ride.dropLocationName,
        );
      }

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // Leave a ride
  Future<bool> leaveRide(String rideId, String userId, String userName) async {
    try {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();

      await _firestoreService.leaveRide(rideId, userId);

      // Send notification to ride creator
      final ride = await _firestoreService.getRide(rideId);
      if (ride != null && _notificationService != null) {
        await _notificationService.sendRideLeaveNotification(
          rideId: rideId,
          rideCreatorId: ride.createdBy,
          leaverName: userName,
          destination: ride.dropLocationName,
        );
      }

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // Update ride status
  Future<bool> updateRideStatus(String rideId, RideStatus status) async {
    try {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();

      await _firestoreService.updateRideStatus(rideId, status);

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // Delete a ride
  Future<bool> deleteRide(String rideId) async {
    try {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();

      await _firestoreService.deleteRide(rideId);

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // Select a ride
  void selectRide(RideModel ride) {
    _selectedRide = ride;
    notifyListeners();
  }

  // Clear selected ride
  void clearSelectedRide() {
    _selectedRide = null;
    notifyListeners();
  }

  // Get distance to ride
  double? getDistanceToRide(RideModel ride) {
    if (_currentLocation == null) return null;
    return _locationService.calculateDistance(_currentLocation!, ride.pickupLocation);
  }

  // Clear error
  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}
