import 'dart:math';
import 'package:flutter/material.dart';
import '../logic/home_controller.dart';
import '../widgets/common.dart';
import '../logic/analytics.dart';

class StatisticsScreen extends StatelessWidget {
  final HomeController c;
  const StatisticsScreen({super.key, required this.c});

  Widget _bar(String label, int count, int maxCount, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(children: [
        SizedBox(width: 110, child: Text(label)),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: maxCount == 0 ? 0 : count / maxCount,
              minHeight: 14,
              color: color,
              backgroundColor: color.withValues(alpha: 0.15),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text('$count مرة'),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (c.statsLoading) return const Center(child: CircularProgressIndicator());
    final list = c.filtered;
    final now = DateTime.now();
    final today = c.history
        .where((e) =>
            (e['ts'] as num) >=
            DateTime(now.year, now.month, now.day).millisecondsSinceEpoch)
        .toList();
    final week = c.history
        .where((e) =>
            (e['ts'] as num) >=
            now.subtract(const Duration(days: 7)).millisecondsSinceEpoch)
        .toList();
    final dists = list
        .map((e) => (e['distance'] as num?)?.toDouble() ?? -1)
        .where((d) => d >= 0)
        .toList();
    final counts = <String, int>{
      'فتح الباب': c.countOn(list, 'doorOpen'),
      'تشغيل المروحة': c.countOn(list, 'fan'),
      'تشغيل النور': c.countOn(list, 'led'),
      'إنذار حريق': c.countOn(list, 'fire'),
      'إنذار غاز': c.countOn(list, 'gas'),
    };
    final maxCount = counts.values.fold(0, max);
    final sinceMs = c.period == 0
        ? DateTime(now.year, now.month, now.day).millisecondsSinceEpoch
        : c.period == 1
            ? now.subtract(const Duration(days: 7)).millisecondsSinceEpoch
            : 0;
    final cmds =
        c.commands.where((e) => (e['ts'] as num) >= sinceMs).toList();
    final recent = list.reversed.take(10).toList();

    return ListView(padding: const EdgeInsets.all(16), children: [
      Row(children: [
        const Expanded(
            child: Text('الإحصائيات',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold))),
        IconButton(icon: const Icon(Icons.refresh), onPressed: c.fetchStats),
      ]),
      SegmentedButton<int>(
        segments: const [
          ButtonSegment(value: 0, label: Text('النهارده')),
          ButtonSegment(value: 1, label: Text('آخر 7 أيام')),
          ButtonSegment(value: 2, label: Text('الكل')),
        ],
        selected: {c.period},
        onSelectionChanged: (s) => c.selectPeriod(s.first),
      ),
      const SizedBox(height: 14),
      if (c.statsError != null) ...[
        Card(
            color: Colors.orange.withValues(alpha: 0.18),
            child: ListTile(
                leading: const Icon(Icons.wifi_off),
                title: Text(c.statsError!))),
        const SizedBox(height: 14),
      ],
      if (list.isEmpty) ...[
        const Card(
            child: ListTile(
                leading: Icon(Icons.info),
                title: Text(
                    'لسه مفيش قرايات متسجلة في الفترة دي، سيب الـ ESP شغال شوية وحدّث'))),
        const SizedBox(height: 14),
      ],
      GridView.extent(
        maxCrossAxisExtent: 240,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 1.05,
        padding: EdgeInsets.zero,
        children: [
          StatCard(Icons.straighten, 'متوسط المسافة',
              '${c.fmt(c.avgDist(list))} سم', Colors.blue),
          StatCard(Icons.today, 'متوسط النهارده',
              '${c.fmt(c.avgDist(today))} سم', Colors.indigo),
          StatCard(Icons.date_range, 'متوسط الأسبوع',
              '${c.fmt(c.avgDist(week))} سم', Colors.purple),
          StatCard(Icons.swap_vert, 'أقل / أكبر مسافة',
              dists.isEmpty
                  ? '---'
                  : '${dists.reduce(min).round()} / ${dists.reduce(max).round()} سم',
              Colors.cyan),
          StatCard(Icons.air, 'المروحة شغالة', '${c.percent(list, 'fan')}٪',
              Colors.teal),
          StatCard(Icons.lightbulb, 'النور منور', '${c.percent(list, 'led')}٪',
              Colors.amber),
          StatCard(Icons.door_front_door, 'الباب مفتوح',
              '${c.percent(list, 'doorOpen')}٪', Colors.orange),
          StatCard(Icons.storage, 'قرايات متسجلة', '${list.length}', Colors.grey),
        ],
      ),
      const SizedBox(height: 16),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('عدد مرات التشغيل',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            _bar('فتح الباب', counts['فتح الباب']!, maxCount, Colors.orange),
            _bar('المروحة', counts['تشغيل المروحة']!, maxCount, Colors.teal),
            _bar('النور', counts['تشغيل النور']!, maxCount, Colors.amber),
            _bar('إنذار حريق', counts['إنذار حريق']!, maxCount, Colors.red),
            _bar('إنذار غاز', counts['إنذار غاز']!, maxCount, Colors.deepOrange),
            const Divider(),
            Text('أوامر من التطبيق في الفترة: ${cmds.length} '
                '(نور ${cmds.where((e) => e['device'] == 'led').length}، '
                'مروحة ${cmds.where((e) => e['device'] == 'fan').length}، '
                'ضبط حدود ${cmds.where((e) => e['device'] == 'doorCm' || e['device'] == 'fanHoldSec').length})'),
          ]),
        ),
      ),
      const SizedBox(height: 16),
      SectionTitle(Icons.history, 'آخر القرايات'),
      ...recent.map((e) {
        final t = DateTime.fromMillisecondsSinceEpoch((e['ts'] as num).toInt());
        final hh = t.hour.toString().padLeft(2, '0');
        final mm = t.minute.toString().padLeft(2, '0');
        final ss = t.second.toString().padLeft(2, '0');
        final alarm = e['fire'] == true || e['gas'] == true;
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Card(
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor:
                    (alarm ? Colors.red : Colors.teal).withValues(alpha: 0.15),
                child: Icon(alarm ? Icons.warning : Icons.sensors,
                    color: alarm ? Colors.red : Colors.teal),
              ),
              title: Text(
                  'مسافة ${e['distance']} سم - باب ${e['doorOpen'] == true ? 'مفتوح' : 'مقفول'}'),
              subtitle: Text(
                  '$hh:$mm:$ss - حريق ${e['fire'] == true ? 'أيوه' : 'لا'}، '
                  'غاز ${e['gas'] == true ? 'أيوه' : 'لا'}، '
                  'مروحة ${e['fan'] == true ? 'شغالة' : 'واقفة'}، '
                  'نور ${e['led'] == true ? 'منور' : 'مطفي'}'),
            ),
          ),
        );
      }),
    ]);
  }
}
