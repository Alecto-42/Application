import 'package:flutter/material.dart';

import '../db/app_db.dart';

class SessionFocusScreen extends StatefulWidget {
  const SessionFocusScreen({
    super.key,
    required this.db,
    required this.sessionId,
    required this.sessionType,
  });

  final AppDb db;
  final int sessionId;
  final String sessionType;

  @override
  State<SessionFocusScreen> createState() => _SessionFocusScreenState();
}

class _SessionFocusScreenState extends State<SessionFocusScreen> {
  late Future<List<Animal>> _future;
  int index = 0;
  final weightCtrl = TextEditingController();

  bool get isWeigh => widget.sessionType == 'weigh';
  bool get isGavage1 => widget.sessionType == 'gavage_1';
  bool get isGavage2 => widget.sessionType == 'gavage_2';

  String get title {
    if (isWeigh) return 'Session Pesée';
    if (isGavage1) return 'Session Gavage #1';
    if (isGavage2) return 'Session Gavage #2';
    return 'Session';
  }

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<List<Animal>> _load() async {
    await widget.db.seedCagesIfEmpty(cageCount: 24, defaultCapacity: 6);
    for (var i = 1; i <= 24; i++) {
      await widget.db.ensureAnimalsForCage(widget.db.cageId(i));
    }
    return widget.db.getActiveAnimalsOrdered();
  }

  @override
  void dispose() {
    weightCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Animal>>(
      future: _future,
      builder: (context, snap) {
        if (!snap.hasData) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }

        final animals = snap.data!;
        if (animals.isEmpty) {
          return const Scaffold(body: Center(child: Text('Aucun animal actif.')));
        }

        final a = animals[index];

        return Scaffold(
          appBar: AppBar(
            title: Text('$title — ${index + 1}/${animals.length}'),
            actions: [
              FilledButton.tonal(
                onPressed: () async {
                  await widget.db.endSession(widget.sessionId);
                  if (!context.mounted) return;
                  Navigator.pop(context);
                },
                child: const Text('Fin session'),
              ),
              const SizedBox(width: 10),
            ],
          ),
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: _card(a),
          ),
          bottomNavigationBar: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: index > 0 ? () => setState(() => index--) : null,
                    child: const Text('Précédent'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: index < animals.length - 1
                        ? () => setState(() => index++)
                        : null,
                    child: const Text('Suivant'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _card(Animal a) {
    final slot = isGavage1 ? 1 : 2;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${a.cageId}-S${a.slot}',
              style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            if (isWeigh) ...[
              const Text('Pesée',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              TextField(
                controller: weightCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  labelText: 'Poids (g)',
                  hintText: 'ex: 24.1',
                ),
              ),
              const SizedBox(height: 10),
              FilledButton(
                onPressed: () async {
                  final raw = weightCtrl.text.trim().replaceAll(',', '.');
                  final w = double.tryParse(raw);
                  if (w == null || w <= 0) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Poids invalide')),
                    );
                    return;
                  }
                  await widget.db.recordWeight(widget.sessionId, a.id, w);
                  weightCtrl.clear();
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                        content:
                            Text('Poids enregistré: ${w.toStringAsFixed(1)} g')),
                  );
                },
                child: const Text('Valider'),
              ),
            ] else ...[
              Text('Gavage #$slot',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 10),
              FilledButton(
                onPressed: () async {
                  await widget.db.recordGavage(widget.sessionId, a.id, slot);
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Gavage #$slot enregistré')),
                  );
                },
                child: const Text('Fait (enregistrer)'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
