import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// LAN discovery of the relay via UDP broadcast.
///
/// The phone sends `ABDF-AGENT-DISCOVER` to 255.255.255.255:41234.
/// A relay replies with a JSON message:
///   {"type":"ABDF-AGENT-RELAY","name":"...","version":"0.1.0",
///    "httpPort":8787,"host":"192.168.1.10"}
///
/// No personal data is sent in the probe. The reply is validated
/// (must carry the exact type string) before it is trusted.
class DiscoveredRelay {
  final String name;
  final String host;
  final int httpPort;
  final String version;

  const DiscoveredRelay({
    required this.name,
    required this.host,
    required this.httpPort,
    required this.version,
  });

  String get baseUrl => 'http://$host:$httpPort';

  factory DiscoveredRelay.fromJson(Map<String, dynamic> json,
          {String? fallbackHost}) =>
      DiscoveredRelay(
        name: json['name'] as String? ?? 'relay',
        host: (json['host'] as String?) ?? fallbackHost ?? '127.0.0.1',
        httpPort: (json['httpPort'] as num?)?.toInt() ?? 8787,
        version: json['version'] as String? ?? '',
      );
}

class RelayDiscovery {
  static const int discoveryPort = 41234;
  static const String probe = 'ABDF-AGENT-DISCOVER';
  static const String replyType = 'ABDF-AGENT-RELAY';

  /// Broadcast once and collect replies for [timeout].
  Future<List<DiscoveredRelay>> discover({
    Duration timeout = const Duration(seconds: 3),
  }) async {
    final found = <String, DiscoveredRelay>{};
    RawDatagramSocket? socket;
    try {
      socket = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
      socket.broadcastEnabled = true;

      final completer = Completer<void>();
      socket.listen((event) {
        if (event != RawSocketEvent.read) return;
        final datagram = socket?.receive();
        if (datagram == null) return;
        try {
          final text = utf8.decode(datagram.data);
          final json = jsonDecode(text) as Map<String, dynamic>;
          if (json['type'] != replyType) return;
          final relay = DiscoveredRelay.fromJson(
            json,
            fallbackHost: datagram.address.address,
          );
          found[relay.baseUrl] = relay;
        } catch (_) {
          // Ignore malformed replies — they are not our relay.
        }
      });

      socket.send(
        utf8.encode(probe),
        InternetAddress('255.255.255.255'),
        discoveryPort,
      );

      await Future.delayed(timeout);
      completer.complete();
      await completer.future;
    } catch (_) {
      // No network / no permission: return whatever was found (likely none).
    } finally {
      socket?.close();
    }
    return found.values.toList();
  }
}
