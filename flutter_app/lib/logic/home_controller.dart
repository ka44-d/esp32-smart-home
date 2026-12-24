import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../config.dart';

/// بيجيب البيانات من Firebase ويبعت الأوامر.
class HomeController extends ChangeNotifier {
  int period = 0; // 0 اليوم، 1 أسبوع، 2 الكل
  int tab = 0;
  int _tick = 0, _writes = 0;
  Timer? _timer;
  bool _busy = false, _disposed = false;
  bool loading = true, statsLoading = true, editing = false;
  String? error, statsError;

  bool online = false, fire = false, gas = false, doorOpen = false;
  bool ledState = false, fanState = false, buzzer = false;
  int distance = -1;
  bool ledControl = false, fanControl = false;
  double doorCm = 15, fanHoldSec = 5;

  List<Map<String, dynamic>> history = [], commands = [];

  /// الشاشة بتعرض الرسالة دي في SnackBar.
  void Function(String)? onMessage;

  void start() {
    fetch();
    fetchStats();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      fetch();
      if (++_tick % 15 == 0 && tab >= 2) fetchStats();
    });
  }

  void _update(VoidCallback change) {
    if (_disposed) return;
    change();
    notifyListeners();
  }

  void selectTab(int i) {
    _update(() => tab = i);
    if (i >= 2) fetchStats();
  }

  void selectPeriod(int p) => _update(() => period = p);

  void dragDoor(double v) => _update(() => doorCm = v);

  void dragFan(double v) => _update(() => fanHoldSec = v);

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    super.dispose();
  }

  Future<void> fetch() async {
    if (_busy) return;
    _busy = true;
    final before = _writes;
    try {
      final res = await Future.wait([
        http.get(Uri.parse('$kDbUrl/smartHome/state.json')),
        http.get(Uri.parse('$kDbUrl/smartHome/controls.json')),
        http.get(Uri.parse(
            '$kDbUrl/smartHome/history.json?orderBy=%22%24key%22&limitToLast=1')),
      ]).timeout(const Duration(seconds: 5));
      if (res.any((r) => r.statusCode != 200)) {
        throw Exception('HTTP error');
      }
      // متصل = آخر قراية في التاريخ من أقل من 30 ثانية
      final last = jsonDecode(res[2].body);
      final lastTs = last is Map && last.isNotEmpty
          ? ((last.values.first as Map)['ts'] as num?)?.toInt() ?? 0
          : 0;
      final state = jsonDecode(res[0].body) as Map<String, dynamic>? ?? {};
      final controls =
          jsonDecode(res[1].body) as Map<String, dynamic>? ?? {};
      if (_disposed) return;
      _update(() {
        online = DateTime.now().millisecondsSinceEpoch - lastTs < 30000;
        fire = state['fire'] == true;
        gas = state['gas'] == true;
        doorOpen = state['doorOpen'] == true;
        ledState = state['led'] == true;
        fanState = state['fan'] == true;
        buzzer = state['buzzer'] == true;
        distance = (state['distance'] as num?)?.toInt() ?? -1;
        if (before == _writes) {
          ledControl = controls['led'] == true;
          fanControl = controls['fan'] == true;
          if (!editing) {
            // clamp عشان الـ Slider ما يقعش لو القيمة برا الحدود
            doorCm = ((controls['doorCm'] as num?)?.toDouble() ?? 15)
                .clamp(5.0, 50.0);
            fanHoldSec = ((controls['fanHoldSec'] as num?)?.toDouble() ?? 5)
                .clamp(0.0, 60.0);
          }
        }
        loading = false;
        error = null;
      });
    } catch (_) {
      if (_disposed) return;
      _update(() {
        online = false;
        loading = false;
        error = 'مش قادر أوصل للداتابيز، اتأكد من النت ورابط الداتابيز';
      });
    } finally {
      _busy = false;
    }
  }

  Future<List<Map<String, dynamic>>> _fetchList(String node, int limit) async {
    final res = await http
        .get(Uri.parse(
            '$kDbUrl/smartHome/$node.json?orderBy=%22%24key%22&limitToLast=$limit'))
        .timeout(const Duration(seconds: 8));
    if (res.statusCode != 200) throw Exception('HTTP ${res.statusCode}');
    final data = jsonDecode(res.body);
    if (data is! Map) return [];
    final list = data.values
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .where((e) => e['ts'] is num)
        .toList()
      ..sort((a, b) => (a['ts'] as num).compareTo(b['ts'] as num));
    return list;
  }

  Future<void> fetchStats() async {
    try {
      final h = await _fetchList('history', 1000);
      final c = await _fetchList('commands', 500)
          .catchError((_) => <Map<String, dynamic>>[]);
      if (_disposed) return;
      _update(() {
        history = h;
        commands = c;
        statsLoading = false;
        statsError = null;
      });
    } catch (_) {
      if (_disposed) return;
      _update(() {
        statsLoading = false;
        statsError = 'مش قادر أجيب التاريخ من الداتابيز';
      });
    }
  }

  Future<void> _logCommand(String device, Object value) async {
    try {
      await http
          .post(Uri.parse('$kDbUrl/smartHome/commands.json'),
              body: jsonEncode({
                'device': device,
                'value': value,
                'source': 'app',
                'ts': {'.sv': 'timestamp'}
              }))
          .timeout(const Duration(seconds: 5));
    } catch (_) {}
  }

  Future<void> _put(String key, Object value) async {
    final res = await http
        .put(Uri.parse('$kDbUrl/smartHome/controls/$key.json'),
            body: jsonEncode(value))
        .timeout(const Duration(seconds: 5));
    if (res.statusCode != 200) throw Exception('HTTP ${res.statusCode}');
  }

  Future<void> setControl(String key, bool value) async {
    _writes++;
    _update(() {
      if (key == 'led') ledControl = value;
      if (key == 'fan') fanControl = value;
    });
    try {
      await _put(key, value);
      _logCommand(key, value);
    } catch (_) {
      if (!_disposed) {
        _update(() {
          if (key == 'led') ledControl = !value;
          if (key == 'fan') fanControl = !value;
        });
        onMessage?.call('الأمر ما وصلش، جرّب تاني');
      }
    } finally {
      _writes++;
    }
    fetch();
  }

  Future<void> setThreshold(String key, double value) async {
    _writes++;
    try {
      await _put(key, value.round());
      _logCommand(key, value.round());
      onMessage?.call('اتحفظ الحد الجديد');
    } catch (_) {
      onMessage?.call('الحد ما اتحفظش، جرّب تاني');
    } finally {
      _writes++;
    }
  }
}
