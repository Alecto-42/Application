import 'package:flutter/material.dart';

import '../db/app_db.dart';

class CageSettingsScreen extends StatefulWidget {
  const CageSettingsScreen({super.key, required this.db, required this.cageId});

  final AppDb db;
  final String cageId;

  @override
  State<CageSettingsScreen> createState() => _CageSettingsScreenState();
}

class _CageSettingsScreenState extends State<CageSettingsScreen> {
  late Future<_Bundle> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<_Bundle> _load() async {
    final cage = await widget.db.getCageById(widget.cageId);
    await widget.db.ensureAnimalsForCage(widget.cageId);
    final animals = await widget.db.getAnimalsForCage(widget.cageId);
    return _Bundle(cage, animals.where((a) => a.slot <= cage.capacity).toList());
  }

  Future<void> _refresh() async => setState(() => _future = _load());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Paramétrage ${widget.cageId}')),
      body: FutureBuilder<_Bundle>(
        future: _future,
        builder: (context, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final cage = snap.data!.cage;
          final animals = snap.data!.animals;

          return ListView(
            padding: const EdgeInsets.all(12),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Cage ${cage.id}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 10),
                      Text('Capacité: ${cage.capacity}'),
                      Text('Créée: ${cage.createdAt.toLocal().toString().substring(0, 16)}'),
                      Text('MAJ: ${cage.updatedAt.toLocal().toString().substring(0, 16)}'),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton.tonal(
                              onPressed: () async {
                                final t = await _editText(context, 'Traitement cage', cage.treatment ?? '');
                                if (t == null) return;
                                await widget.db.updateCage(
                                  cage.id,
                                  capacity: cage.capacity,
                                  treatment: t.trim().isEmpty ? null : t.trim(),
                                  litter: cage.litter,
                                );
                                await _refresh();
                              },
                              child: Text('Traitement: ${cage.treatment ?? "—"}'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: FilledButton.tonal(
                              onPressed: () async {
                                final t = await _editText(context, 'Fratrie cage', cage.litter ?? '');
                                if (t == null) return;
                                await widget.db.updateCage(
                                  cage.id,
                                  capacity: cage.capacity,
                                  treatment: cage.treatment,
                                  litter: t.trim().isEmpty ? null : t.trim(),
                                );
                                await _refresh();
                              },
                              child: Text('Fratrie: ${cage.litter ?? "—"}'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      FilledButton(
                        onPressed: () async {
                          await widget.db.applyCageToAnimals(cage.id);
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Appliqué à toutes les souris')),
                          );
                          await _refresh();
                        },
                        child: const Text('Appliquer cage → toutes les souris'),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              const Text('Souris', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              for (final a in animals) _animalTile(cage, a),
            ],
          );
        },
      ),
    );
  }

  Widget _animalTile(Cage cage, Animal a) {
    final isSac = a.status == 'sacrificed';
    final date = a.sacrificedOn?.toIso8601String().split('T').first;
    final trt = a.treatments.isEmpty ? (a.treatment ?? cage.treatment ?? '—') : a.treatments.join(', ');

    return Card(
      child: ListTile(
        title: Text(
          a.mouseLabel,
          style: TextStyle(
            fontSize: 18,
            color: isSac ? Colors.grey : null,
            decoration: isSac ? TextDecoration.lineThrough : null,
          ),
        ),
        subtitle: Text(
          [
            'Arrivée: ${a.arrivalWeightG?.toStringAsFixed(1) ?? "—"} g',
            'Sexe: ${a.sex ?? "—"}',
            'Trt: $trt',
            'Gavage: #${a.gavageMode}',
            'Fratrie: ${a.litter ?? cage.litter ?? "—"}',
            if (isSac) 'Sacrifiée le ${date ?? "—"}',
            'MAJ: ${a.updatedAt.toLocal().toString().substring(0, 16)}',
          ].join(' • '),
          style: TextStyle(color: isSac ? Colors.grey : null),
        ),
        trailing: PopupMenuButton<String>(
          onSelected: (v) async {
            if (v == 'edit') {
              await _editAnimal(context, a);
            } else if (v == 'm') {
              await widget.db.updateAnimalSex(a.id, 'M');
            } else if (v == 'f') {
              await widget.db.updateAnimalSex(a.id, 'F');
            } else if (v == 'clear') {
              await widget.db.updateAnimalSex(a.id, null);
            } else if (v == 'sac') {
              await widget.db.markSacrificed(a.id);
            } else if (v == 'react') {
              await widget.db.reactivateAnimal(a.id);
            }
            await _refresh();
          },
          itemBuilder: (_) => [
            const PopupMenuItem(value: 'edit', child: Text('Éditer profil')), 
            const PopupMenuDivider(),
            const PopupMenuItem(value: 'm', child: Text('Sexe: M')),
            const PopupMenuItem(value: 'f', child: Text('Sexe: F')),
            const PopupMenuItem(value: 'clear', child: Text('Sexe: effacer')),
            const PopupMenuDivider(),
            PopupMenuItem(value: isSac ? 'react' : 'sac', child: Text(isSac ? 'Réactiver' : 'Marquer sacrifiée')),
          ],
        ),
      ),
    );
  }

  Future<void> _editAnimal(BuildContext context, Animal a) async {
    final arrivalCtrl = TextEditingController(text: a.arrivalWeightG?.toString() ?? '');
    final sexCtrl = TextEditingController(text: a.sex ?? '');
    final litterCtrl = TextEditingController(text: a.litter ?? '');
    final treatmentCtrl = TextEditingController(text: a.treatment ?? '');
    final multiTrtCtrl = TextEditingController(text: a.treatments.join(', '));
    var gavageMode = a.gavageMode;

    await showDialog<void>(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setStateDialog) => AlertDialog(
          title: Text('Profil ${a.mouseLabel}'),
          content: SingleChildScrollView(
            child: Column(
              children: [
                TextField(controller: arrivalCtrl, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Poids d’arrivée (g)')),
                TextField(controller: sexCtrl, decoration: const InputDecoration(labelText: 'Sexe (M/F)')),
                TextField(controller: litterCtrl, decoration: const InputDecoration(labelText: 'Fratrie')),
                TextField(controller: treatmentCtrl, decoration: const InputDecoration(labelText: 'Traitement principal')),
                TextField(controller: multiTrtCtrl, decoration: const InputDecoration(labelText: 'Traitements (séparés par virgule)')),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Text('Gavage: '),
                    DropdownButton<int>(
                      value: gavageMode,
                      items: const [
                        DropdownMenuItem(value: 1, child: Text('Gavage #1')),
                        DropdownMenuItem(value: 2, child: Text('Gavage #2')),
                      ],
                      onChanged: (v) => setStateDialog(() => gavageMode = v ?? 1),
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
            FilledButton(
              onPressed: () async {
                final arrival = double.tryParse(arrivalCtrl.text.trim().replaceAll(',', '.'));
                final trts = multiTrtCtrl.text
                    .split(',')
                    .map((e) => e.trim())
                    .where((e) => e.isNotEmpty)
                    .toList();
                await widget.db.updateAnimalProfile(
                  animalId: a.id,
                  sex: sexCtrl.text.trim().isEmpty ? null : sexCtrl.text.trim().toUpperCase(),
                  arrivalWeightG: arrival,
                  litter: litterCtrl.text.trim().isEmpty ? null : litterCtrl.text.trim(),
                  treatment: treatmentCtrl.text.trim().isEmpty ? null : treatmentCtrl.text.trim(),
                  treatments: trts,
                  gavageMode: gavageMode,
                );
                if (!context.mounted) return;
                Navigator.pop(context);
              },
              child: const Text('Enregistrer'),
            ),
          ],
        ),
      ),
    );
  }

  Future<String?> _editText(BuildContext context, String title, String initial) async {
    final ctrl = TextEditingController(text: initial);
    return showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(title),
        content: TextField(controller: ctrl),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
          FilledButton(onPressed: () => Navigator.pop(context, ctrl.text), child: const Text('OK')),
        ],
      ),
    );
  }
}

class _Bundle {
  _Bundle(this.cage, this.animals);

  final Cage cage;
  final List<Animal> animals;
}
