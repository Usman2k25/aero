import 'package:firebase_database/firebase_database.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';
import '../models/ride_model.dart';
import '../models/message_model.dart';

class FirestoreService {
  final DatabaseReference _dbRef = FirebaseDatabase.instance.ref();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final Uuid _uuid = const Uuid();

  // =============== RIDES (Now in Firestore) ===============

  // Create a new ride
  Future<String> createRide(RideModel ride) async {
    try {
      final rideId = _uuid.v4();
      final rideData = ride.copyWith(rideId: rideId);
      await _firestore.collection('rides').doc(rideId).set(rideData.toMap());
      return rideId;
    } catch (e) {
      throw 'Failed to create ride: ${e.toString()}';
    }
  }

  // Get a single ride
  Future<RideModel?> getRide(String rideId) async {
    try {
      final doc = await _firestore.collection('rides').doc(rideId).get();
      if (doc.exists && doc.data() != null) {
        return RideModel.fromMap(doc.data()!, rideId);
      }
      return null;
    } catch (e) {
      throw 'Failed to get ride: ${e.toString()}';
    }
  }

  // Stream of all rides
  Stream<List<RideModel>> getAllRidesStream() {
    return _firestore.collection('rides')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs.map((doc) {
            return RideModel.fromMap(doc.data(), doc.id);
          }).toList();
        });
  }

  // Stream of rides by status
  Stream<List<RideModel>> getRidesByStatusStream(RideStatus status) {
    return _firestore.collection('rides')
        .where('status', isEqualTo: status.name)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs.map((doc) {
            return RideModel.fromMap(doc.data(), doc.id);
          }).toList();
        });
  }

  // Stream of rides created by user
  Stream<List<RideModel>> getMyCreatedRidesStream(String userId) {
    return _firestore.collection('rides')
        .where('createdBy', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs.map((doc) {
            return RideModel.fromMap(doc.data(), doc.id);
          }).toList();
        });
  }

  // Stream of rides joined by user
  Stream<List<RideModel>> getMyJoinedRidesStream(String userId) {
    return _firestore.collection('rides')
        .where('participants', arrayContains: userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs.map((doc) {
            return RideModel.fromMap(doc.data(), doc.id);
          }).toList();
        });
  }

  // Join a ride with transaction
  Future<void> joinRide(String rideId, String userId) async {
    try {
      final rideRef = _firestore.collection('rides').doc(rideId);

      await _firestore.runTransaction((transaction) async {
        final snapshot = await transaction.get(rideRef);

        if (!snapshot.exists) {
          throw 'Ride not found';
        }

        final data = snapshot.data()!;
        List<String> participants = List<String>.from(data['participants'] ?? []);

        if (participants.contains(userId)) {
          throw 'Already joined this ride';
        }

        int seatsAvailable = data['seatsAvailable'] ?? 0;
        String status = data['status'] ?? 'open';

        if (seatsAvailable <= 0 || status != 'open') {
          throw 'Ride is not available';
        }

        participants.add(userId);
        seatsAvailable -= 1;

        Map<String, dynamic> updates = {
          'participants': participants,
          'seatsAvailable': seatsAvailable,
        };

        if (seatsAvailable == 0) {
          updates['status'] = 'full';
        }

        transaction.update(rideRef, updates);
      });
    } catch (e) {
      throw 'Failed to join ride: ${e.toString()}';
    }
  }

  // Leave a ride with transaction
  Future<void> leaveRide(String rideId, String userId) async {
    try {
      final rideRef = _firestore.collection('rides').doc(rideId);

      await _firestore.runTransaction((transaction) async {
        final snapshot = await transaction.get(rideRef);

        if (!snapshot.exists) {
          throw 'Ride not found';
        }

        final data = snapshot.data()!;

        if (data['createdBy'] == userId) {
          throw 'Creator cannot leave the ride';
        }

        List<String> participants = List<String>.from(data['participants'] ?? []);

        if (!participants.contains(userId)) {
          throw 'Not a participant';
        }

        participants.remove(userId);
        int seatsAvailable = (data['seatsAvailable'] ?? 0) + 1;

        transaction.update(rideRef, {
          'participants': participants,
          'seatsAvailable': seatsAvailable,
          'status': 'open',
        });
      });
    } catch (e) {
      throw 'Failed to leave ride: ${e.toString()}';
    }
  }

  // Update ride status
  Future<void> updateRideStatus(String rideId, RideStatus status) async {
    try {
      await _firestore.collection('rides').doc(rideId).update({
        'status': status.name,
      });
    } catch (e) {
      throw 'Failed to update status: ${e.toString()}';
    }
  }

  // Delete ride
  Future<void> deleteRide(String rideId) async {
    try {
      // Delete ride from Firestore
      await _firestore.collection('rides').doc(rideId).delete();

      // Also delete associated chat from Realtime Database
      await _dbRef.child('chats/$rideId').remove();
    } catch (e) {
      throw 'Failed to delete ride: ${e.toString()}';
    }
  }

  // =============== CHAT (Stays in Realtime Database) ===============

  // Send a message
  Future<void> sendMessage(String rideId, String senderId, String text) async {
    try {
      final messageId = _uuid.v4();
      final message = MessageModel(
        messageId: messageId,
        senderId: senderId,
        text: text,
        timestamp: DateTime.now(),
      );

      await _dbRef.child('chats/$rideId/$messageId').set(message.toMap());
    } catch (e) {
      throw 'Failed to send message: ${e.toString()}';
    }
  }

  // Stream of chat messages
  Stream<List<MessageModel>> getChatMessagesStream(String rideId) {
    return _dbRef.child('chats/$rideId')
        .orderByChild('timestamp')
        .onValue
        .map((event) {
          final data = event.snapshot.value;
          if (data == null || data is! Map) return [];

          final List<MessageModel> messages = [];
          data.forEach((key, value) {
             messages.add(MessageModel.fromMap(value as Map<dynamic, dynamic>, key.toString()));
          });

          messages.sort((a, b) => a.timestamp.compareTo(b.timestamp));
          return messages;
        });
  }
}
