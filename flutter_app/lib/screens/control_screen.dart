import 'package:flutter/material.dart';
import '../logic/home_controller.dart';
import '../widgets/common.dart';

class ControlScreen extends StatelessWidget {
  final HomeController c;
  const ControlScreen({super.key, required this.c});

  Widget _switchCard(BuildContext context, IconData icon, String title, String subtitle, bool value,
      Color color, ValueChanged<bool> onChanged) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(children: [
          CircleAvatar(
            radius: 28,
            backgroundColor: color.withValues(alpha: value ? 0.25 : 0.12),
            child: Icon(icon, size: 30, color: value ? color : Colors.grey),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                          fontSize: 20, fontWeight: FontWeight.bold)),
                  Text(subtitle,
                      style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurfaceVariant)),
                ]),
          ),
          Switch(value: value, onChanged: onChanged),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListView(padding: const EdgeInsets.all(16), children: [
      SectionTitle(Icons.settings_remote, 'التحكم في الأجهزة'),
      _switchCard(
          context,
          Icons.lightbulb,
          'النور',
          c.ledState ? 'منور دلوقتي' : 'مطفي دلوقتي',
          c.ledControl,
          Colors.amber,
          (v) => c.setControl('led', v)),
      const SizedBox(height: 12),
      _switchCard(
          context,
          Icons.air,
          'المروحة',
          c.gas
              ? 'شغالة إجباري عشان في غاز'
              : (c.fanState ? 'شغالة دلوقتي' : 'واقفة دلوقتي'),
          c.fanControl,
          Colors.teal,
          (v) => c.setControl('fan', v)),
      const SizedBox(height: 20),
      SectionTitle(Icons.tune, 'ضبط الحدود'),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Icon(Icons.door_front_door, color: Colors.orange),
              const SizedBox(width: 8),
              Expanded(child: Text('مسافة فتح الباب: ${c.doorCm.round()} سم')),
            ]),
            Slider(
              value: c.doorCm, min: 5, max: 50, divisions: 45,
              label: '${c.doorCm.round()} سم',
              onChangeStart: (_) => c.editing = true,
              onChanged: (v) => c.dragDoor(v),
              onChangeEnd: (v) { c.editing = false; c.setThreshold('doorCm', v); },
            ),
            Row(children: [
              const Icon(Icons.air, color: Colors.teal),
              const SizedBox(width: 8),
              Expanded(
                  child: Text(
                      'المروحة تفضل شغالة بعد الغاز: ${c.fanHoldSec.round()} ثانية')),
            ]),
            Slider(
              value: c.fanHoldSec, min: 0, max: 60, divisions: 60,
              label: '${c.fanHoldSec.round()} ثانية',
              onChangeStart: (_) => c.editing = true,
              onChanged: (v) => c.dragFan(v),
              onChangeEnd: (v) {
                c.editing = false;
                c.setThreshold('fanHoldSec', v);
              },
            ),
          ]),
        ),
      ),
      const SizedBox(height: 14),
      Card(
        color: Colors.orange.withValues(alpha: 0.14),
        child: const ListTile(
          leading: Icon(Icons.safety_check, color: Colors.orange),
          title: Text(
              'ملحوظة أمان: لو حساس الغاز لقط تسرب، المروحة هتشتغل لوحدها حتى لو الزرار مقفول، ومش هتطفي غير لما الغاز يروح وتعدي مدة الأمان اللي ظبطتها.'),
        ),
      ),
    ]);
  }
}
