import 'package:flutter/material.dart';
import '../config/app_config.dart';

class StreamViewer extends StatefulWidget {
  final double? height;
  const StreamViewer({super.key, this.height});

  @override
  State<StreamViewer> createState() => _StreamViewerState();
}

class _StreamViewerState extends State<StreamViewer> {
  bool _error = false;
  bool _loading = true;

  @override
  Widget build(BuildContext context) {
    final h = widget.height ?? 220.0;
    return Container(
      height: h,
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.black,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white10),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          children: [
            // MJPEG via Image.network with cache-busting
            Positioned.fill(
              child: _error
                  ? _errorPlaceholder()
                  : Image.network(
                      '${AppConfig.streamFeedUrl}?t=${DateTime.now().millisecondsSinceEpoch}',
                      fit: BoxFit.cover,
                      headers: const {'ngrok-skip-browser-warning': '1'},
                      loadingBuilder: (_, child, progress) {
                        if (progress == null) {
                          if (_loading) {
                            WidgetsBinding.instance.addPostFrameCallback((_) {
                              if (mounted) setState(() => _loading = false);
                            });
                          }
                          return child;
                        }
                        return _loadingIndicator();
                      },
                      errorBuilder: (_, __, ___) {
                        if (!_error) {
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            if (mounted) setState(() => _error = true);
                          });
                        }
                        return _errorPlaceholder();
                      },
                    ),
            ),
            // Live badge
            if (!_error && !_loading)
              Positioned(
                top: 12,
                left: 12,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: const BoxDecoration(
                          color: Color(0xFFFF4B4B),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 5),
                      const Text(
                        'LIVE',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _loadingIndicator() => const Center(
        child: CircularProgressIndicator(
          color: Color(0xFF6C63FF),
          strokeWidth: 2,
        ),
      );

  Widget _errorPlaceholder() => Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.videocam_off_rounded,
                color: Colors.white24, size: 40),
            const SizedBox(height: 8),
            Text(
              'Camera offline',
              style: TextStyle(
                color: Colors.white.withOpacity(0.4),
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Check IP Webcam + ngrok',
              style: TextStyle(
                color: Colors.white.withOpacity(0.25),
                fontSize: 11,
              ),
            ),
          ],
        ),
      );
}
