import 'package:flutter/material.dart';
import '../logic/home_controller.dart';
import '../widgets/common.dart';
import '../logic/analytics.dart';
import '../theme.dart';

class AiScreen extends StatelessWidget {
  final HomeController c;
  const AiScreen({super.key, required this.c});

  Widget _probBar(String label, double p, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(children: [
        SizedBox(width: 150, child: Text(label)),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: p,
              minHeight: 14,
              color: color,
              backgroundColor: color.withValues(alpha: 0.15),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text('${(p * 100).round()}٪'),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (c.statsLoading) return const Center(child: CircularProgressIndicator());
    final anomalies = c.anomalies();
    final recs = c.recommendations();
    return ListView(padding: const EdgeInsets.all(16), children: [
      Row(children: [
        const Expanded(
            child: Text('الذكاء الاصطناعي',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold))),
        IconButton(icon: const Icon(Icons.refresh), onPressed: c.fetchStats),
      ]),
      const Text(
          'تحليل وتنبؤ على الجهاز من بيانات الحساسات المسجلة في السحابة',
          style: TextStyle(color: Colors.grey)),
      const SizedBox(height: 14),
      if (c.statsError != null) ...[
        Card(
            color: Colors.orange.withValues(alpha: 0.18),
            child: ListTile(
                leading: const Icon(Icons.wifi_off),
                title: Text(c.statsError!))),
        const SizedBox(height: 14),
      ],
      // درجة الخطورة الحالية
      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [c.riskColor.withValues(alpha: 0.85), kAccent],
          ),
        ),
        child: Row(children: [
          Stack(alignment: Alignment.center, children: [
            SizedBox(
              width: 84,
              height: 84,
              child: CircularProgressIndicator(
                value: c.riskScore / 100,
                strokeWidth: 9,
                color: Colors.white,
                backgroundColor: Colors.white24,
              ),
            ),
            Text('${c.riskScore}٪',
                style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.white)),
          ]),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('درجة الخطورة الحالية',
                      style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                          color: Colors.white)),
                  const SizedBox(height: 4),
                  Text(
                      'المستوى: ${c.riskLabel} • حريق ${c.fire ? 'موجود' : 'لا'} • غاز ${c.gas ? 'موجود' : 'لا'}',
                      style: const TextStyle(color: Colors.white70)),
                ]),
          ),
        ]),
      ),
      const SizedBox(height: 16),
      if (c.history.length < 12)
        const Card(
          child: ListTile(
            leading: Icon(Icons.hourglass_top, color: Colors.orange),
            title: Text('لسه بيجمع بيانات'),
            subtitle: Text(
                'التنبؤ والتحليل هيبقوا أدق كل ما الـ ESP يسجل قرايات أكتر في التاريخ.'),
          ),
        ),
      if (c.history.length < 12) const SizedBox(height: 16),
      // التنبؤ بالمخاطر
      SectionTitle(Icons.online_prediction, 'تنبؤ بالمخاطر'),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _probBar('حريق خلال 30 دقيقة', c.forecastAlarm('fire', 30),
                Colors.red),
            _probBar('حريق خلال 60 دقيقة', c.forecastAlarm('fire', 60),
                Colors.red),
            _probBar('غاز خلال 30 دقيقة', c.forecastAlarm('gas', 30),
                Colors.deepOrange),
            _probBar('غاز خلال 60 دقيقة', c.forecastAlarm('gas', 60),
                Colors.deepOrange),
            const Divider(),
            Text(
                'ثقة النموذج: ${c.confidence} • مبني على ${c.history.length} قراية على مدى ${c.spanHours.toStringAsFixed(1)} ساعة'),
          ]),
        ),
      ),
      const SizedBox(height: 16),
      // اتجاه النشاط
      SectionTitle(Icons.trending_up, 'اتجاه النشاط'),
      Card(
        child: ListTile(
          leading: const CircleAvatar(
            backgroundColor: Color(0x1F3949AB),
            child: Icon(Icons.show_chart, color: kAccent),
          ),
          title: Text(c.activityTrend()),
        ),
      ),
      const SizedBox(height: 16),
      // أنماط غير طبيعية
      SectionTitle(Icons.radar, 'أنماط غير طبيعية'),
      if (anomalies.isEmpty)
        const Card(
          child: ListTile(
            leading: Icon(Icons.check_circle, color: Colors.green),
            title: Text('مفيش أنماط غير طبيعية ملحوظة في آخر ساعة.'),
          ),
        )
      else
        ...anomalies.map((a) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                color: Colors.orange.withValues(alpha: 0.14),
                child: ListTile(
                  leading:
                      const Icon(Icons.warning_amber, color: Colors.orange),
                  title: Text(a),
                ),
              ),
            )),
      const SizedBox(height: 16),
      // توصيات
      SectionTitle(Icons.lightbulb_outline, 'توصيات ذكية'),
      ...recs.map((r) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Card(
              child: ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0x1F00897B),
                  child: Icon(Icons.auto_awesome, color: kSeed),
                ),
                title: Text(r),
              ),
            ),
          )),
      const SizedBox(height: 6),
      const Card(
        child: ListTile(
          leading: Icon(Icons.info_outline, color: Colors.grey),
          title: Text(
              'النموذج إحصائي خفيف شغال على الموبايل (معدلات إنذار + حداثة + اتجاه + z-score)، والحساسات boolean، فالتنبؤ مؤشر احتمالي يساعد على الانتباه المبكر، مش ضمان ولا بديل عن الحساسات والإنذار المباشر.'),
        ),
      ),
    ]);
  }
}
