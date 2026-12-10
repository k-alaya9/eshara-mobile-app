import 'dart:convert';

import '../network/json_reader.dart';

/// One frame pushed by realtime-service (REALTIME_CONTRACT §4).
sealed class RealtimeFrame {
  const RealtimeFrame();

  /// Parses one text frame. Returns null for frames that are not JSON objects, so a malformed frame never breaks
  /// the connection.
  static RealtimeFrame? parse(String raw) {
    final Object? decoded;
    try {
      decoded = jsonDecode(raw);
    } on FormatException {
      return null;
    }
    if (decoded is! JsonMap) {
      return null;
    }
    return switch (JsonReader.string(decoded, 'type')) {
      'connected' => ConnectedFrame(JsonReader.string(decoded, 'sessionId')),
      'subscribed' => const SubscribedFrame(),
      'unsubscribed' => const UnsubscribedFrame(),
      'pong' => const PongFrame(),
      'error' => ErrorFrame(
        code: JsonReader.string(decoded, 'code'),
        message: JsonReader.string(decoded, 'message'),
      ),
      'dashboard.subscribed' => DashboardSubscribedFrame(
        JsonReader.string(decoded, 'period'),
      ),
      'dashboard.unsubscribed' => const DashboardUnsubscribedFrame(),
      'dashboard.summary' => DashboardSummaryFrame.tryParse(decoded),
      'vehicle.location.updated' => VehicleLocationFrame.tryParse(decoded),
      final String type => UnknownFrame(type),
      null => null,
    };
  }
}

/// Sent right after the handshake. Subscriptions are sent only after it (REALTIME_CONTRACT §6).
final class ConnectedFrame extends RealtimeFrame {
  const ConnectedFrame([this.sessionId]);

  final String? sessionId;
}

/// The map subscription is active. The latest known position of every matching vehicle follows at once.
final class SubscribedFrame extends RealtimeFrame {
  const SubscribedFrame();
}

final class UnsubscribedFrame extends RealtimeFrame {
  const UnsubscribedFrame();
}

final class PongFrame extends RealtimeFrame {
  const PongFrame();
}

/// A message was refused. The connection stays open. Codes: `INVALID_MESSAGE`, `INVALID_SUBSCRIPTION`, `FORBIDDEN`.
final class ErrorFrame extends RealtimeFrame {
  const ErrorFrame({this.code, this.message});

  final String? code;
  final String? message;
}

final class DashboardSubscribedFrame extends RealtimeFrame {
  const DashboardSubscribedFrame(this.period);

  final String? period;
}

final class DashboardUnsubscribedFrame extends RealtimeFrame {
  const DashboardUnsubscribedFrame();
}

/// The dashboard summary, pushed every 5 s. [summary] is exactly the body of `GET /dashboard/api/v1/dashboard/summary`.
final class DashboardSummaryFrame extends RealtimeFrame {
  const DashboardSummaryFrame({required this.period, required this.summary});

  static DashboardSummaryFrame? tryParse(JsonMap json) {
    final summary = JsonReader.optionalObject(json, 'summary');
    if (summary == null) {
      return null;
    }
    return DashboardSummaryFrame(
      period: JsonReader.string(json, 'period') ?? 'today',
      summary: summary,
    );
  }

  final String period;
  final JsonMap summary;
}

/// A frame type the client does not handle yet. Nothing else is pushed today (REALTIME_CONTRACT §8).
final class UnknownFrame extends RealtimeFrame {
  const UnknownFrame(this.type);

  final String type;
}

/// A position update for one vehicle (REALTIME_CONTRACT §4, `vehicle.location.updated`).
final class VehicleLocationFrame extends RealtimeFrame {
  const VehicleLocationFrame({
    required this.vehicleId,
    required this.latitude,
    required this.longitude,
    this.eventId,
    this.fleetId,
    this.driverId,
    this.speedKmh,
    this.heading,
    this.status,
    this.ignition,
    this.recordedAt,
  });

  /// Returns null unless the frame carries a vehicle id and a valid coordinate pair.
  static VehicleLocationFrame? tryParse(JsonMap json) {
    final vehicleId = JsonReader.string(json, 'vehicleId');
    final latitude = JsonReader.number(json, 'latitude');
    final longitude = JsonReader.number(json, 'longitude');
    if (vehicleId == null || latitude == null || longitude == null) {
      return null;
    }
    if (latitude < -90 ||
        latitude > 90 ||
        longitude < -180 ||
        longitude > 180) {
      return null;
    }
    return VehicleLocationFrame(
      vehicleId: vehicleId,
      latitude: latitude,
      longitude: longitude,
      eventId: JsonReader.string(json, 'eventId'),
      fleetId: JsonReader.string(json, 'fleetId'),
      driverId: JsonReader.string(json, 'driverId'),
      speedKmh: JsonReader.number(json, 'speed'),
      heading: JsonReader.number(json, 'heading'),
      status: JsonReader.string(json, 'status'),
      ignition: JsonReader.boolean(json, 'ignition'),
      recordedAt:
          JsonReader.dateTime(json, 'timestamp') ??
          JsonReader.dateTime(json, 'recordedAt'),
    );
  }

  final String vehicleId;
  final double latitude;
  final double longitude;

  /// Unique per position; a redelivered event keeps its id.
  final String? eventId;
  final String? fleetId;
  final String? driverId;
  final double? speedKmh;

  /// Degrees clockwise from north. Null when the device does not report it.
  final double? heading;

  /// `MOVING` or `STOPPED`, as sent.
  final String? status;
  final bool? ignition;

  /// The GPS fix time (`timestamp`), in UTC.
  final DateTime? recordedAt;
}
