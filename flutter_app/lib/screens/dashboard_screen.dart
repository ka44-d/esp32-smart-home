import 'package:flutter/material.dart';
import '../logic/home_controller.dart';
import '../widgets/common.dart';
import '../logic/analytics.dart';
import '../theme.dart';

class DashboardScreen extends StatelessWidget {
  final HomeController c;
  const DashboardScreen({super.key, required this.c});

  Widget _header() {
    final safe = !c.fire && !c.gas;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: safe
              ? const [Color(0xFF00695C), Color(0xFF00897B), kAccent]
              : const [Color(0xFFB71C1C), Color(0xFFD32F2F), Color(0xFFF57C00)],
        ),
      ),
      child: Row(children: [
        CircleAvatar(
          radius: 30,
          backgroundColor: Colors.white24,
          child: Icon(safe ? Icons.shield_rounded : Icons.warning_rounded,
              size: 32, color: Colors.white),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                    c.fire
                        ? 'تحذير: في حريق!'
                        : c.gas
                            ? 'تحذير: في تسرب غاز!'
                            : 'البيت آمن',
                    style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Colors.white)),
                const SizedBox(height: 4),
                Text(
                    'الـ ESP32 ${c.online ? 'متصل' : 'مش متصل'} • درجة خطورة AI: ${c.riskScore}٪ (${c.riskLabel})',
                    style: const TextStyle(color: Colors.white70)),
              ]),
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (c.loading) return const Center(child: CircularProgressIndicator());
    return ListView(padding: const EdgeInsets.all(16), children: [
      _header(),
      const SizedBox(height: 14),
      if (c.error != null) ...[
        Card(
            color: Colors.orange.withValues(alpha: 0.18),
            child: ListTile(
                leading: const Icon(Icons.wifi_off), title: Text(c.error!))),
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
          StatCard(Icons.local_fire_department, 'حريق', c.fire ? 'في حريق!' : 'آمن',
              c.fire ? Colors.red : Colors.green),
          StatCard(Icons.gas_meter, 'غاز', c.gas ? 'في تسرب!' : 'آمن',
              c.gas ? Colors.red : Colors.green),
          StatCard(Icons.straighten, 'المسافة (Ultrasonic)',
              c.distance < 0 ? '---' : '${c.distance} سم', Colors.blue),
          StatCard(Icons.door_front_door, 'الباب', c.doorOpen ? 'مفتوح' : 'مقفول',
              c.doorOpen ? Colors.orange : Colors.grey),
          StatCard(Icons.lightbulb, 'النور', c.ledState ? 'منور' : 'مطفي',
              c.ledState ? Colors.amber : Colors.grey),
          StatCard(Icons.air, 'المروحة', c.fanState ? 'شغالة' : 'واقفة',
              c.fanState ? Colors.teal : Colors.grey),
          StatCard(Icons.volume_up, 'البازر', c.buzzer ? 'بيزمر' : 'ساكت',
              c.buzzer ? Colors.red : Colors.grey),
          StatCard(Icons.router, 'الـ ESP32', c.online ? 'متصل' : 'مش متصل',
              c.online ? Colors.green : Colors.grey),
        ],
      ),
    ]);
  }
}
