import 'dart:async';

import 'package:web_socket_channel/io.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

/// One WebSocket connection. The realtime client creates a fresh transport for every attempt, so a failed socket
/// cannot leak into the next one.
abstract interface class RealtimeTransport {
  /// Opens the connection with [headers] on the handshake. Throws when the server cannot be reached or refuses the
  /// upgrade (401 / 403 / 503 before the upgrade).
  Future<void> connect(Uri uri, {Map<String, String> headers});

  /// Text frames from the server. The stream closes when the connection ends, for any reason.
  Stream<String> get frames;

  /// The close code the server sent (1008, 4500, …), once [frames] is done. Null when there was none.
  int? get closeCode;

  /// Sends a text frame. Ignored when the connection is already closed.
  void send(String text);

  Future<void> close();
}

/// [RealtimeTransport] over `dart:io` WebSockets, which can send the `Authorization` header on the handshake
/// (REALTIME_CONTRACT §1: mobile clients never put the token in the URL).
class WebSocketRealtimeTransport implements RealtimeTransport {
  final StreamController<String> _frames = StreamController<String>();
  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _subscription;

  @override
  Future<void> connect(
    Uri uri, {
    Map<String, String> headers = const {},
  }) async {
    final channel = IOWebSocketChannel.connect(uri, headers: headers);
    await channel.ready;
    _channel = channel;
    _subscription = channel.stream.listen(
      (data) {
        if (data is String && !_frames.isClosed) {
          _frames.add(data);
        }
      },
      onError: (Object _) => _closeFrames(),
      onDone: _closeFrames,
      cancelOnError: true,
    );
  }

  @override
  Stream<String> get frames => _frames.stream;

  @override
  int? get closeCode => _channel?.closeCode;

  @override
  void send(String text) {
    try {
      _channel?.sink.add(text);
    } on StateError {
      // The socket closed between the check and the send; the client reconnects on its own.
    }
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    await _channel?.sink.close();
    _closeFrames();
  }

  void _closeFrames() {
    if (!_frames.isClosed) {
      _frames.close();
    }
  }
}
