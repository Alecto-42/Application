import 'package:flutter/material.dart';

import '../db/app_db.dart';
import 'cage_settings_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.db});

  final AppDb db;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late Future<List<Cage>> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<List<Cage>> _load() async {
    await widget.db.seedCagesIfEmpty(cageCount: 24, defaultCapacity: 6);
    final cages = await widget.db.getCages();
    for (final c in cages) {
      await widget.db.ensureAnimalsForCage(c.id);
    }
    return widget.db.getCages();
  }

  Future<void> _refresh() async {
    setState(() => _future = _load());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Paramétrage des cages')),
      body: FutureBuilder<List<Cage>>(
        future: _future,
        builder: (context, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final cages = snap.data!;
          return ListView.separated(
            padding: const EdgeInsets.all(12),
            itemCount: cages.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (_, i) {
              final c = cages[i];
              return Card(
                child: ListTile(
                  title: Text(c.id, style: const TextStyle(fontSize: 18)),
                  subtitle: Text(
                    'Capacité: ${c.capacity} • MAJ: ${c.updatedAt.toLocal().toString().substring(0, 16)}',
                  ),
                  onTap: () async {
                    await Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => CageSettingsScreen(db: widget.db, cageId: c.id),
                      ),
                    );
                    await _refresh();
                  },
                  trailing: IconButton(
                    icon: const Icon(Icons.edit),
                    onPressed: () async {
                      final newCap = await _editCapacityDialog(context, c.capacity);
                      if (newCap == null) return;
                      await widget.db.updateCage(
                        c.id,
                        capacity: newCap,
                        treatment: c.treatment,
                        litter: c.litter,
                      );
                      await widget.db.ensureAnimalsForCage(c.id);
                      await _refresh();
                    },
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Future<int?> _editCapacityDialog(BuildContext context, int current) async {
    final ctrl = TextEditingController(text: current.toString());
    return showDialog<int>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Nombre de souris dans la cage'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(hintText: 'Ex: 6'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
          FilledButton(
            onPressed: () {
              final v = int.tryParse(ctrl.text.trim());
              if (v == null || v < 0 || v > 20) return;
              Navigator.pop(context, v);
            },
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
}
