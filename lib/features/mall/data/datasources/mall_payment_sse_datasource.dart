import 'dart:async';
import 'dart:convert';
import 'dart:io';
import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/network/api_client.dart';
import '../../domain/entities/mall_entities.dart';

/// Parsed real-time SSE update from `GET /payments/:orderNumber/stream`.
class MallPaymentSseEvent {
  final String orderNumber;
  final MallPaymentStatus status;
  final bool isConnected;
  final bool isHeartbeat;

  const MallPaymentSseEvent({
    required this.orderNumber,
    required this.status,
    this.isConnected = false,
    this.isHeartbeat = false,
  });
}

abstract class IMallPaymentSseDataSource {
  Stream<MallPaymentSseEvent> subscribePayment(String orderNumber);
  void unsubscribe();
}

class MallPaymentSseDataSourceImpl implements IMallPaymentSseDataSource {
  final ApiClient apiClient;
  HttpClient? _client;
  HttpClientRequest? _activeRequest;
  StreamSubscription<String>? _streamSub;
  StreamController<MallPaymentSseEvent>? _controller;
  bool _disposed = false;

  MallPaymentSseDataSourceImpl(this.apiClient);

  @override
  Stream<MallPaymentSseEvent> subscribePayment(String orderNumber) {
    unsubscribe();
    _disposed = false;
    // Connect only once someone listens, so early errors (e.g. no session)
    // are never dropped by a listener-less stream.
    _controller = StreamController<MallPaymentSseEvent>(
      onListen: () => unawaited(_connect(orderNumber, 0)),
    );
    return _controller!.stream;
  }

  Future<void> _connect(String orderNumber, int attempt) async {
    if (_disposed || _controller == null || _controller!.isClosed) return;
    final token = apiClient.authInterceptor.currentToken;
    if (token == null || token.isEmpty) {
      _fail(const ServerException(message: 'Sesi berakhir. Silakan masuk kembali.', statusCode: 401));
      return;
    }

    try {
      _client = HttpClient();
      final uri = Uri.parse(
        '${apiClient.baseUrl}${ApiEndpoints.mallPaymentStream(orderNumber)}',
      );
      _activeRequest = await _client!.getUrl(uri);
      _activeRequest!.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
      _activeRequest!.headers.set(HttpHeaders.acceptHeader, 'text/event-stream');
      _activeRequest!.headers.set(HttpHeaders.cacheControlHeader, 'no-cache');

      final response = await _activeRequest!.close();
      if (response.statusCode == HttpStatus.unauthorized ||
          response.statusCode == HttpStatus.forbidden) {
        _fail(
          ServerException(
            message: 'Sesi berakhir. Silakan masuk kembali.',
            statusCode: response.statusCode,
          ),
        );
        return;
      }
      if (response.statusCode != HttpStatus.ok) {
        _scheduleReconnect(orderNumber, attempt + 1);
        return;
      }

      var currentEvent = 'message';
      _streamSub = response
          .transform(utf8.decoder)
          .transform(const LineSplitter())
          .listen(
            (line) => _handleLine(
              line: line,
              orderNumber: orderNumber,
              currentEvent: currentEvent,
              onEventChanged: (next) => currentEvent = next,
            ),
            onError: (_) => _scheduleReconnect(orderNumber, attempt + 1),
            onDone: () => _scheduleReconnect(orderNumber, attempt + 1),
            cancelOnError: true,
          );
    } on Object {
      _scheduleReconnect(orderNumber, attempt + 1);
    }
  }

  void _handleLine({
    required String line,
    required String orderNumber,
    required String currentEvent,
    required void Function(String) onEventChanged,
  }) {
    final trimmed = line.trim();
    if (trimmed.isEmpty) {
      onEventChanged('message');
      return;
    }
    if (trimmed.startsWith('event:')) {
      onEventChanged(trimmed.substring(6).trim());
      return;
    }
    if (trimmed.startsWith(':heartbeat') || currentEvent == 'heartbeat') {
      _controller?.add(
        MallPaymentSseEvent(
          orderNumber: orderNumber,
          status: MallPaymentStatus.waiting,
          isHeartbeat: true,
        ),
      );
      return;
    }
    if (currentEvent == 'connected') {
      _controller?.add(
        MallPaymentSseEvent(
          orderNumber: orderNumber,
          status: MallPaymentStatus.waiting,
          isConnected: true,
        ),
      );
      return;
    }
    if (!trimmed.startsWith('data:')) return;

    final rawJson = trimmed.substring(5).trim();
    try {
      final decoded = jsonDecode(rawJson);
      if (decoded is Map<String, dynamic>) {
        final rawStatus = (decoded['status'] ??
                decoded['transactionStatus'] ??
                'waiting')
            .toString();
        _controller?.add(
          MallPaymentSseEvent(
            orderNumber:
                decoded['orderNumber']?.toString() ?? orderNumber,
            status: MallPaymentStatus.fromApi(rawStatus),
          ),
        );
      }
    } on FormatException {
      // Ignore malformed SSE data payload.
    }
  }

  /// Reports a terminal error so the caller can fall back to polling.
  void _fail(Object error) {
    final controller = _controller;
    if (controller != null && !controller.isClosed) controller.addError(error);
  }

  void _scheduleReconnect(String orderNumber, int attempt) {
    if (_disposed) return;
    if (attempt >= 5) {
      _fail(const NetworkException('Koneksi status pembayaran terputus.'));
      return;
    }
    final delaySeconds = (1 << attempt).clamp(2, 15);
    unawaited(
      Future<void>.delayed(Duration(seconds: delaySeconds), () {
        if (!_disposed) {
          unawaited(_connect(orderNumber, attempt));
        }
      }),
    );
  }

  @override
  void unsubscribe() {
    _disposed = true;
    unawaited(_streamSub?.cancel());
    _streamSub = null;
    _activeRequest?.abort();
    _activeRequest = null;
    _client?.close(force: true);
    _client = null;
    unawaited(_controller?.close());
    _controller = null;
  }
}
