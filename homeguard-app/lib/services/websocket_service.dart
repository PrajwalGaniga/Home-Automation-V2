import 'dart:async';
import 'dart:convert';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../config/app_config.dart';
import '../models/alert_model.dart';

typedef AlertCallback = void Function(AlertModel alert);

class WebSocketService {
  WebSocketChannel? _channel;
  StreamSubscription? _subscription;
  Timer? _reconnectTimer;
  bool _intentionalClose = false;

  final List<AlertCallback> _listeners = [];

  static final WebSocketService _instance = WebSocketService._internal();
  factory WebSocketService() => _instance;
  WebSocketService._internal();

  void addListener(AlertCallback cb) => _listeners.add(cb);
  void removeListener(AlertCallback cb) => _listeners.remove(cb);

  void connect(String token) {
    _intentionalClose = false;
    _connectInternal(token);
  }

  void _connectInternal(String token) {
    try {
      final uri = Uri.parse('${AppConfig.wsUrl}/alerts/live?token=$token');
      _channel = WebSocketChannel.connect(uri);

      _subscription = _channel!.stream.listen(
        (data) {
          try {
            final json = jsonDecode(data as String);
            if (json['event'] == 'new_alert') {
              final alert = AlertModel.fromJson(json['alert']);
              for (final cb in _listeners) {
                cb(alert);
              }
            }
          } catch (_) {}
        },
        onDone: _onDisconnect,
        onError: (_) => _onDisconnect(),
      );
    } catch (e) {
      _scheduleReconnect(token);
    }
  }

  void _onDisconnect() {
    if (!_intentionalClose) {
      _scheduleReconnect(null);
    }
  }

  void _scheduleReconnect(String? token) {
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(const Duration(seconds: 5), () {
      if (!_intentionalClose) {
        // Re-read token from storage and reconnect
        _connectInternal(token ?? '');
      }
    });
  }

  void disconnect() {
    _intentionalClose = true;
    _reconnectTimer?.cancel();
    _subscription?.cancel();
    _channel?.sink.close();
  }
}
