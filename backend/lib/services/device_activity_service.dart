import 'dart:io';

const _xrayLogPath  = '/var/log/xray/access.log';
const _nginxLogPath = '/var/log/nginx/access.log';

const _monthMap = {
  'Jan': 1, 'Feb': 2, 'Mar': 3, 'Apr': 4, 'May': 5, 'Jun': 6,
  'Jul': 7, 'Aug': 8, 'Sep': 9, 'Oct': 10, 'Nov': 11, 'Dec': 12,
};

class DeviceActivity {
  final String uuid;
  final DateTime lastSeen;
  final int connectionCount;
  final List<String> uniqueIps;
  final bool isShared;

  const DeviceActivity({
    required this.uuid,
    required this.lastSeen,
    required this.connectionCount,
    required this.uniqueIps,
    required this.isShared,
  });

  Map<String, dynamic> toJson() => {
        'uuid': uuid,
        'last_seen': lastSeen.toIso8601String(),
        'connection_count': connectionCount,
        'unique_ip_count': uniqueIps.length,
        'unique_ips': uniqueIps,
        'is_shared': isShared,
      };
}

class DeviceActivityService {
  // V2Ray log: 2026/05/07 07:14:40 127.0.0.1:37938 accepted tcp:... email: {uuid}@nexvpn
  // Nginx log: 1.2.3.4 - - [07/May/2026:09:39:32 +0000] "GET /ws HTTP/1.1" 101 ...
  Future<Map<String, DeviceActivity>> getActivity() async {
    final v2rayEvents = await _parseXray();
    final nginxEvents = await _parseNginxWs();

    // Build connection count + lastSeen per UUID from V2Ray log
    final Map<String, _Accum> accum = {};
    for (final e in v2rayEvents) {
      final a = accum[e.uuid];
      if (a == null) {
        accum[e.uuid] = _Accum(e.epochSec, 1);
      } else {
        accum[e.uuid] = _Accum(
          e.epochSec > a.lastSec ? e.epochSec : a.lastSec,
          a.count + 1,
        );
      }
    }

    // Index V2Ray events by second for fast window lookup
    final v2rayBySecond = <int, Set<String>>{};
    for (final e in v2rayEvents) {
      v2rayBySecond.putIfAbsent(e.epochSec, () => {}).add(e.uuid);
    }

    // For each Nginx WebSocket connection, attribute the client IP to a UUID.
    // Only attribute when exactly 1 UUID is active in the ±10s window — this
    // avoids false "shared" flags when two devices are simultaneously online.
    final uuidIps = <String, Set<String>>{};
    for (final nginx in nginxEvents) {
      final candidates = <String>{};
      for (var s = nginx.epochSec - 10; s <= nginx.epochSec + 10; s++) {
        final uuids = v2rayBySecond[s];
        if (uuids != null) candidates.addAll(uuids);
      }
      if (candidates.length == 1) {
        uuidIps.putIfAbsent(candidates.first, () => {}).add(nginx.ip);
      }
    }

    return accum.map((uuid, a) {
      final ips = uuidIps[uuid]?.toList() ?? [];
      return MapEntry(
        uuid,
        DeviceActivity(
          uuid: uuid,
          lastSeen: DateTime.fromMillisecondsSinceEpoch(a.lastSec * 1000, isUtc: true),
          connectionCount: a.count,
          uniqueIps: ips,
          isShared: ips.length >= 2,
        ),
      );
    });
  }

  Future<List<_V2Event>> _parseXray() async {
    final file = File(_xrayLogPath);
    if (!await file.exists()) return [];

    final content = await file.readAsString();
    final events = <_V2Event>[];
    final uuidRe = RegExp(r'([0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12})@nexvpn');
    final tsRe = RegExp(r'^(\d{4})/(\d{2})/(\d{2}) (\d{2}):(\d{2}):(\d{2})');

    for (final line in content.split('\n')) {
      if (line.isEmpty || !line.contains('@nexvpn')) continue;
      final uuidMatch = uuidRe.firstMatch(line);
      if (uuidMatch == null) continue;
      final tsMatch = tsRe.firstMatch(line);
      if (tsMatch == null) continue;
      try {
        final ts = DateTime.utc(
          int.parse(tsMatch.group(1)!),
          int.parse(tsMatch.group(2)!),
          int.parse(tsMatch.group(3)!),
          int.parse(tsMatch.group(4)!),
          int.parse(tsMatch.group(5)!),
          int.parse(tsMatch.group(6)!),
        );
        events.add(_V2Event(ts.millisecondsSinceEpoch ~/ 1000, uuidMatch.group(1)!));
      } catch (_) {}
    }
    return events;
  }

  Future<List<_NginxEvent>> _parseNginxWs() async {
    final file = File(_nginxLogPath);
    if (!await file.exists()) return [];

    final content = await file.readAsString();
    final events = <_NginxEvent>[];
    // Nginx combined log: 1.2.3.4 - - [07/May/2026:09:39:32 +0000] "GET /ws HTTP/1.1" 101 ...
    final re = RegExp(
      r'^([\d.]+) - - \[(\d+)/(\w+)/(\d+):(\d+):(\d+):(\d+) [+-]\d+\] "GET /ws HTTP/1\.1" 101 ',
    );

    for (final line in content.split('\n')) {
      if (!line.contains('"GET /ws HTTP/1.1" 101')) continue;
      final m = re.firstMatch(line);
      if (m == null) continue;
      final month = _monthMap[m.group(3)];
      if (month == null) continue;
      try {
        final ts = DateTime.utc(
          int.parse(m.group(4)!),
          month,
          int.parse(m.group(2)!),
          int.parse(m.group(5)!),
          int.parse(m.group(6)!),
          int.parse(m.group(7)!),
        );
        events.add(_NginxEvent(ts.millisecondsSinceEpoch ~/ 1000, m.group(1)!));
      } catch (_) {}
    }
    return events;
  }
}

class _V2Event {
  final int epochSec;
  final String uuid;
  const _V2Event(this.epochSec, this.uuid);
}

class _NginxEvent {
  final int epochSec;
  final String ip;
  const _NginxEvent(this.epochSec, this.ip);
}

class _Accum {
  final int lastSec;
  final int count;
  const _Accum(this.lastSec, this.count);
}
