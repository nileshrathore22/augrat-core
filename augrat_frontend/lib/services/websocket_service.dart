import 'dart:async';
import '../services/api_service.dart';

class WebSocketService {
  final String jobId;
  final Function(dynamic) onMessageReceived;
  final ApiService _api = ApiService();
  Timer? _pollTimer;
  String _lastStatus = '';

  WebSocketService({required this.jobId, required this.onMessageReceived});

  void connect() {
    // Poll every 2 seconds instead of WebSocket (works without stomp package)
    _pollTimer = Timer.periodic(const Duration(seconds: 2), (_) async {
      try {
        final data = await _api.checkJobStatus(jobId);
        final status = data['status'] as String? ?? '';
        if (status != _lastStatus) {
          _lastStatus = status;
          onMessageReceived(data);
        }
        if (status == 'COMPLETED' || status == 'FAILED') {
          disconnect();
        }
      } catch (_) {}
    });
  }

  void disconnect() {
    _pollTimer?.cancel();
    _pollTimer = null;
  }
}
