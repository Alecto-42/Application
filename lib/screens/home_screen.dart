import 'package:flutter/material.dart';

import '../db/app_db.dart';
import 'followup_screen.dart';
import 'gavage_cage_screen.dart';
import 'settings_screen.dart';
import 'weigh_cage_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.db});

  final AppDb db;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Lab Mouse')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _BigButton(
              label: 'Gavage (vue cage + cases)',
              icon: Icons.medication_liquid,
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => GavageCageScreen(db: db)),
                );
              },
            ),
            const SizedBox(height: 12),
            _BigButton(
              label: 'Pesée (saisie par cage)',
              icon: Icons.monitor_weight,
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => WeighCageScreen(db: db)),
                );
              },
            ),
            const SizedBox(height: 12),
            _BigButton(
              label: 'Paramétrage',
              icon: Icons.settings,
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => SettingsScreen(db: db)),
                );
              },
            ),
            const SizedBox(height: 12),
            _BigButton(
              label: 'Suivi (courbes + export CSV)',
              icon: Icons.analytics,
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => FollowUpScreen(db: db)),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _BigButton extends StatelessWidget {
  const _BigButton({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 90,
      width: double.infinity,
      child: FilledButton(
        onPressed: onTap,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 28),
            const SizedBox(width: 12),
            Flexible(child: Text(label, style: const TextStyle(fontSize: 20))),
          ],
        ),
      ),
    );
  }
}
