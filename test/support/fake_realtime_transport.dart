import 'dart:async';

import 'package:fleet_platform_mobile/core/realtime/realtime_transport.dart';

/// A scripted socket. Tests push server frames with [receive], drop the link with [drop], and read what the client
/// sent from [sent].
class FakeRealtimeTransport implements RealtimeTransport {
  FakeRealtimeTransport({this.refuse = false});

  /// When true, [connect] fails the way an unreachable or refused upgrade does.
  final bool refuse;

  final StreamController<String> _frames = StreamController<String>();
  final List<String> sent = [];
  Uri? connectedTo;
  Map<String, String> headers = const {};
  bool closed = false;
  int? _closeCode;

  @override
  Future<void> connect(
    Uri uri, {
    Map<String, String> headers = const {},
  }) async {
    if (refuse) {
      throw StateError('connection refused');
    }
    connectedTo = uri;
    this.headers = headers;
  }

  @override
  Stream<String> get frames => _frames.stream;

  @override
  int? get closeCode => _closeCode;

  @override
  void send(String text) => sent.add(text);

  void receive(String text) => _frames.add(text);

  /// The server closed the connection, optionally with a close [code] (1008, 4500, …).
  Future<void> drop([int? code]) {
    _closeCode = code;
    return _frames.close();
  }

  @override
  Future<void> close() async {
    closed = true;
    if (!_frames.isClosed) {
      _frames.close();
    }
  }
}
