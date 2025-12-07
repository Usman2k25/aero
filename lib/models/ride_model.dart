import 'location_model.dart';

enum RideStatus {
  open,
  full,
  completed;

  String get displayName {
    switch (this) {
      case RideStatus.open:
        return 'Open';
      case RideStatus.full:
        return 'Full';
      case RideStatus.completed:
        return 'Completed';
    }
  }
}

class RideModel {
  final String rideId;
  final String createdBy;
  final LocationModel pickupLocation;
  final String dropLocationName;
  final LocationModel dropLocationCoords;
  final int seatsTotal;
  final int seatsAvailable;
  final DateTime time;
  final String notes;
  final RideStatus status;
  final List<String> participants;
  final DateTime createdAt;

  RideModel({
    required this.rideId,
    required this.createdBy,
    required this.pickupLocation,
    required this.dropLocationName,
    required this.dropLocationCoords,
    required this.seatsTotal,
    required this.seatsAvailable,
    required this.time,
    required this.notes,
    required this.status,
    required this.participants,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'rideId': rideId,
      'createdBy': createdBy,
      'pickupLocation': pickupLocation.toMap(),
      'dropLocationName': dropLocationName,
      'dropLocationCoords': dropLocationCoords.toMap(),
      'seatsTotal': seatsTotal,
      'seatsAvailable': seatsAvailable,
      'time': time.millisecondsSinceEpoch,
      'notes': notes,
      'status': status.name,
      'participants': participants,
      'createdAt': createdAt.millisecondsSinceEpoch,
    };
  }

  factory RideModel.fromMap(Map<dynamic, dynamic> map, String docId) {
    List<String> parseParticipants(dynamic input) {
      if (input == null) return [];
      if (input is List) return input.map((e) => e.toString()).toList();
      if (input is Map) return input.values.map((e) => e.toString()).toList();
      return [];
    }

    return RideModel(
      rideId: docId,
      createdBy: map['createdBy'] ?? '',
      pickupLocation: LocationModel.fromMap(Map<String, dynamic>.from(map['pickupLocation'] ?? {})),
      dropLocationName: map['dropLocationName'] ?? '',
      dropLocationCoords: LocationModel.fromMap(Map<String, dynamic>.from(map['dropLocationCoords'] ?? {})),
      seatsTotal: map['seatsTotal'] ?? 0,
      seatsAvailable: map['seatsAvailable'] ?? 0,
      time: map['time'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['time'])
          : DateTime.now(),
      notes: map['notes'] ?? '',
      status: _parseStatus(map['status']),
      participants: parseParticipants(map['participants']),
      createdAt: map['createdAt'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['createdAt'])
          : DateTime.now(),
    );
  }

  static RideStatus _parseStatus(dynamic status) {
    if (status == null) return RideStatus.open;
    try {
      return RideStatus.values.firstWhere(
        (e) => e.name == status,
        orElse: () => RideStatus.open,
      );
    } catch (e) {
      return RideStatus.open;
    }
  }

  RideModel copyWith({
    String? rideId,
    String? createdBy,
    LocationModel? pickupLocation,
    String? dropLocationName,
    LocationModel? dropLocationCoords,
    int? seatsTotal,
    int? seatsAvailable,
    DateTime? time,
    String? notes,
    RideStatus? status,
    List<String>? participants,
    DateTime? createdAt,
  }) {
    return RideModel(
      rideId: rideId ?? this.rideId,
      createdBy: createdBy ?? this.createdBy,
      pickupLocation: pickupLocation ?? this.pickupLocation,
      dropLocationName: dropLocationName ?? this.dropLocationName,
      dropLocationCoords: dropLocationCoords ?? this.dropLocationCoords,
      seatsTotal: seatsTotal ?? this.seatsTotal,
      seatsAvailable: seatsAvailable ?? this.seatsAvailable,
      time: time ?? this.time,
      notes: notes ?? this.notes,
      status: status ?? this.status,
      participants: participants ?? this.participants,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
