import 'dart:math';
import 'package:flutter/material.dart';
import 'home_controller.dart';

/// الإحصائيات والتنبؤ: حسابات على بيانات الـ controller.
extension Analytics on HomeController {
  // ---------- إحصائيات ----------
  List<Map<String, dynamic>> get filtered {
    final now = DateTime.now();
    final since = period == 0
        ? DateTime(now.year, now.month, now.day)
        : period == 1
            ? now.subtract(const Duration(days: 7))
            : DateTime(2000);
    return history
        .where((e) => (e['ts'] as num) >= since.millisecondsSinceEpoch)
        .toList();
  }

  double? avgDist(List<Map<String, dynamic>> list) {
    final v = list
        .map((e) => (e['distance'] as num?)?.toDouble() ?? -1)
        .where((d) => d >= 0)
        .toList();
    return v.isEmpty ? null : v.reduce((a, b) => a + b) / v.length;
  }

  int countOn(List<Map<String, dynamic>> list, String key) {
    var n = 0;
    var prev = false;
    for (final e in list) {
      final cur = e[key] == true;
      if (cur && !prev) n++;
      prev = cur;
    }
    return n;
  }

  int percent(List<Map<String, dynamic>> list, String key) => list.isEmpty
      ? 0
      : (list.where((e) => e[key] == true).length * 100 / list.length).round();

  String fmt(double? v) => v == null ? '---' : v.toStringAsFixed(1);

  // ---------- AI: نموذج إحصائي خفيف على الجهاز ----------
  // الحساسات boolean، فالتنبؤ مؤشر احتمالي من التكرار والحداثة والاتجاه، مش ضمان.
  int get nowMs => DateTime.now().millisecondsSinceEpoch;

  List<Map<String, dynamic>> lastMinutes(int minutes) => history
      .where((e) => (e['ts'] as num) >= nowMs - minutes * 60000)
      .toList();

  double get spanHours {
    if (history.length < 2) return 0;
    final span =
        ((history.last['ts'] as num) - (history.first['ts'] as num)) / 3600000;
    return span.toDouble();
  }

  /// درجة خطورة حالية 0..100 من الحالة اللحظية + إنذارات آخر ساعة.
  int get riskScore {
    var s = 0.0;
    if (fire) s += 70;
    if (gas) s += 60;
    if (buzzer) s += 10;
    if (!online) s += 5;
    final lastHour = lastMinutes(60);
    s += min(20, countOn(lastHour, 'fire') * 8);
    s += min(15, countOn(lastHour, 'gas') * 6);
    return s.clamp(0, 100).round();
  }

  String get riskLabel =>
      riskScore >= 60 ? 'عالية' : riskScore >= 30 ? 'متوسطة' : 'منخفضة';

  Color get riskColor => riskScore >= 60
      ? Colors.red
      : riskScore >= 30
          ? Colors.orange
          : Colors.green;

  /// احتمال حدوث إنذار (fire/gas) خلال [minutes] دقيقة:
  /// نموذج بواسون بمعدل الإنذارات التاريخي، معدّل بالحداثة واتجاه التكرار.
  double forecastAlarm(String key, int minutes) {
    if (key == 'fire' && fire) return 1;
    if (key == 'gas' && gas) return 1;
    final span = max(spanHours, 0.25);
    final total = countOn(history, key);
    var lambdaPerHour = total / span; // معدل الإنذارات في الساعة
    // حداثة: إنذار قريب يرفع الاحتمال
    final last = history.lastWhere((e) => e[key] == true,
        orElse: () => const <String, dynamic>{});
    if (last.isNotEmpty) {
      final minsAgo = (nowMs - (last['ts'] as num)) / 60000;
      if (minsAgo < 15) {
        lambdaPerHour *= 2.5;
      } else if (minsAgo < 60) {
        lambdaPerHour *= 1.5;
      }
    }
    // اتجاه: مقارنة نصف الفترة الأخير بالأول
    if (history.length >= 20) {
      final half = history.length ~/ 2;
      final first = countOn(history.sublist(0, half), key);
      final second = countOn(history.sublist(half), key);
      if (second > first) lambdaPerHour *= 1.4;
      if (second < first) lambdaPerHour *= 0.7;
    }
    // حد أدنى صغير عشان ما نقولش صفر مطلق
    lambdaPerHour = max(lambdaPerHour, 0.005);
    return (1 - exp(-lambdaPerHour * minutes / 60)).clamp(0.0, 0.99);
  }

  String get confidence {
    if (history.length >= 300 && spanHours >= 6) return 'عالية';
    if (history.length >= 60 && spanHours >= 1) return 'متوسطة';
    return 'منخفضة (لسه بيجمع بيانات)';
  }

  /// كشف أنماط غير طبيعية: مقارنة آخر ساعة بخط الأساس (z-score لكل ساعة).
  List<String> anomalies() {
    final out = <String>[];
    final lastHour = lastMinutes(60);
    if (lastHour.isEmpty) return out;
    // خط أساس: تجميع التاريخ كله في فترات ساعة
    final buckets = <int, List<Map<String, dynamic>>>{};
    for (final e in history) {
      final h = ((e['ts'] as num) / 3600000).floor();
      buckets.putIfAbsent(h, () => []).add(e);
    }
    final hourly = buckets.values.where((b) => b.length >= 6).toList();
    void check(String key, String label, bool isCount) {
      if (hourly.length < 3) return;
      final vals = hourly
          .map((b) => isCount
              ? countOn(b, key).toDouble()
              : percent(b, key).toDouble())
          .toList();
      final mean = vals.reduce((a, b) => a + b) / vals.length;
      final sd = sqrt(
          vals.map((v) => pow(v - mean, 2)).reduce((a, b) => a + b) /
              vals.length);
      final cur = isCount
          ? countOn(lastHour, key).toDouble()
          : percent(lastHour, key).toDouble();
      if (sd > 0 && (cur - mean) / sd > 2 && cur > mean) {
        out.add(
            '$label في آخر ساعة (${cur.round()}${isCount ? ' مرة' : '٪'}) أعلى بكتير من المعتاد (${mean.toStringAsFixed(1)}) — نمط غير طبيعي يستاهل مراجعة.');
      }
    }

    check('doorOpen', 'فتح الباب', true);
    check('fan', 'تشغيل المروحة', false);
    check('led', 'النور المنور', false);
    check('fire', 'إنذارات الحريق', true);
    check('gas', 'إنذارات الغاز', true);
    // قواعد مباشرة
    if (countOn(lastHour, 'gas') >= 3) {
      out.add('إنذار الغاز اتكرر ${countOn(lastHour, 'gas')} مرات في آخر ساعة، راجع مصدر الغاز وحساسية الـ MQ-2.');
    }
    if (countOn(lastHour, 'fire') >= 3) {
      out.add('إنذار الحريق اتكرر ${countOn(lastHour, 'fire')} مرات في آخر ساعة، راجع حساس اللهب ومكانه.');
    }
    if (percent(lastHour, 'led') >= 90 && lastHour.length >= 30) {
      out.add('النور منور تقريبًا طول آخر ساعة، لو مش محتاجه اطفيه لتوفير الطاقة.');
    }
    if (percent(lastHour, 'doorOpen') >= 80 && lastHour.length >= 30) {
      out.add('الباب مفتوح أغلب آخر ساعة، ممكن حد واقف قدام الحساس أو مسافة الفتح كبيرة زيادة.');
    }
    return out;
  }

  /// اتجاه النشاط: انحدار خطي على فترات 10 دقائق (باب+مروحة+نور).
  String activityTrend() {
    if (history.length < 30) return 'لسه البيانات قليلة لحساب اتجاه النشاط.';
    final buckets = <int, List<Map<String, dynamic>>>{};
    for (final e in history) {
      final b = ((e['ts'] as num) / 600000).floor();
      buckets.putIfAbsent(b, () => []).add(e);
    }
    final keys = buckets.keys.toList()..sort();
    final ys = keys.map((k) {
      final b = buckets[k]!;
      final act = b
              .map((e) =>
                  (e['doorOpen'] == true ? 1 : 0) +
                  (e['fan'] == true ? 1 : 0) +
                  (e['led'] == true ? 1 : 0))
              .reduce((a, c) => a + c) /
          (b.length * 3);
      return act;
    }).toList();
    if (ys.length < 3) return 'لسه البيانات قليلة لحساب اتجاه النشاط.';
    final n = ys.length;
    final mx = (n - 1) / 2;
    final my = ys.reduce((a, b) => a + b) / n;
    var numer = 0.0, den = 0.0;
    for (var i = 0; i < n; i++) {
      numer += (i - mx) * (ys[i] - my);
      den += pow(i - mx, 2);
    }
    final slope = den == 0 ? 0.0 : numer / den;
    final nextHour = (my + slope * (n + 5)).clamp(0.0, 1.0);
    final dir = slope > 0.01
        ? 'النشاط بيزيد'
        : slope < -0.01
            ? 'النشاط بيقل'
            : 'النشاط مستقر';
    return '$dir، ونشاط الساعة الجاية المتوقع حوالي ${(nextHour * 100).round()}٪ من أقصى نشاط (باب/مروحة/نور).';
  }

  List<String> recommendations() {
    final out = <String>[];
    final lastHour = lastMinutes(60);
    if (countOn(history, 'gas') >= 2 && fanHoldSec < 10) {
      out.add('الغاز اتكرر قبل كده، جرّب تزود مدة المروحة بعد الغاز من ${fanHoldSec.round()} لـ 10-15 ثانية لتهوية أأمن.');
    }
    if (percent(history, 'led') >= 60) {
      out.add('النور شغال ${ percent(history, 'led')}٪ من الوقت المسجل، إطفاؤه وقت عدم الحاجة هيوفر طاقة.');
    }
    if (percent(history, 'fan') >= 60 && countOn(history, 'gas') == 0) {
      out.add('المروحة شغالة كتير من غير إنذارات غاز، ممكن تكون بتتنسى شغالة.');
    }
    final avg = avgDist(history);
    if (avg != null && (avg - doorCm).abs() < 3 && countOn(lastHour, 'doorOpen') >= 5) {
      out.add('متوسط المسافة (${avg.toStringAsFixed(0)} سم) قريب من حد فتح الباب (${doorCm.round()} سم) والباب بيفتح كتير، قلّل الحد شوية لتقليل الفتحات الغلط.');
    }
    if (countOn(history, 'fire') == 0 && countOn(history, 'gas') == 0 && history.length >= 60) {
      out.add('مفيش إنذارات حريق أو غاز في البيانات المسجلة، الوضع مستقر. كمّل مراقبة دورية للحساسات.');
    }
    if (out.isEmpty) {
      out.add('مفيش توصيات عاجلة دلوقتي، النظام شغال ضمن الأنماط المعتادة.');
    }
    return out;
  }
}
