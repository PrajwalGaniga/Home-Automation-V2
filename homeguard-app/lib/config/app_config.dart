// App-wide configuration — change BASE_URL to your machine's ngrok URL
// when running on a physical device. Use 10.0.2.2 for Android emulator.

class AppConfig {
  // ── Backend URL ────────────────────────────────────────────────────────────
  // Local emulator:  http://10.0.2.2:8000
  // Physical device: http://<your-pc-lan-ip>:8000
  // Ngrok (public):  https://xxxx.ngrok.io
  static const String baseUrl = 'https://dawdlingly-pseudoinsane-pa.ngrok-free.dev';

  // ── WebSocket ──────────────────────────────────────────────────────────────
  // ws:// for local, wss:// for ngrok
  static String get wsUrl {
    final uri = Uri.parse(baseUrl);
    final scheme = uri.scheme == 'https' ? 'wss' : 'ws';
    return '$scheme://${uri.host}:${uri.port}';
  }

  // ── MJPEG stream ──────────────────────────────────────────────────────────
  static String get streamFeedUrl => '$baseUrl/stream/feed';

  // ── API timeouts ──────────────────────────────────────────────────────────
  static const int connectTimeoutMs = 10000;
  static const int receiveTimeoutMs = 30000;
}
