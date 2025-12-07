import 'package:flutter/material.dart';
import '../services/notification_service.dart';

class NotificationProvider with ChangeNotifier {
  final NotificationService _notificationService;

  NotificationProvider(this._notificationService);

  NotificationService get notificationService => _notificationService;

  // Send notification when user joins a ride
  Future<void> notifyRideJoin({
    required String rideId,
    required String rideCreatorId,
    required String joinerName,
    required String destination,
  }) async {
    await _notificationService.sendRideJoinNotification(
      rideId: rideId,
      rideCreatorId: rideCreatorId,
      joinerName: joinerName,
      destination: destination,
    );
  }

  // Send notification when user leaves a ride
  Future<void> notifyRideLeave({
    required String rideId,
    required String rideCreatorId,
    required String leaverName,
    required String destination,
  }) async {
    await _notificationService.sendRideLeaveNotification(
      rideId: rideId,
      rideCreatorId: rideCreatorId,
      leaverName: leaverName,
      destination: destination,
    );
  }

  // Send notification for new chat message
  Future<void> notifyNewMessage({
    required String rideId,
    required List<String> participantIds,
    required String senderName,
    required String message,
  }) async {
    await _notificationService.sendNewMessageNotification(
      rideId: rideId,
      participantIds: participantIds,
      senderName: senderName,
      message: message,
    );
  }

  // Send ride reminder
  Future<void> notifyRideReminder({
    required String rideId,
    required List<String> participantIds,
    required String destination,
    required DateTime rideTime,
  }) async {
    await _notificationService.sendRideReminderNotification(
      rideId: rideId,
      participantIds: participantIds,
      destination: destination,
      rideTime: rideTime,
    );
  }

  // Subscribe to ride notifications
  Future<void> subscribeToRide(String rideId) async {
    await _notificationService.subscribeToRide(rideId);
  }

  // Unsubscribe from ride notifications
  Future<void> unsubscribeFromRide(String rideId) async {
    await _notificationService.unsubscribeFromRide(rideId);
  }

  String? get fcmToken => _notificationService.fcmToken;
}
