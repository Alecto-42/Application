import 'package:flutter/material.dart';

import '../db/app_db.dart';

class WeighCageScreen extends StatefulWidget {
  const WeighCageScreen({super.key, required this.db});

  final AppDb db;

  @override
  State<WeighCageScreen> createState() => _WeighCageScreenState();
}

class _WeighCageScreenState extends State<WeighCageScreen> {
  late Future<List<Cage>> _future;
  int? _sessionId;

  @override
  void initState() {
    super.initState();
    _future = _load();
    widget.db.startSession('weigh').then((id) => _sessionId = id);
  }

  Future<List<Cage>> _load() async {
    await widget.db.seedCagesIfEmpty();
    final cages = await widget.db.getCages();
    for (final c in cages) {
      await widget.db.ensureAnimalsForCage(c.id);
    }
    return widget.db.getCages();
  }

  @override
  void dispose() {
    final id = _sessionId;
    if (id != null) widget.db.endSession(id);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pesée par cage')),
      body: FutureBuilder<List<Cage>>(
        future: _future,
        builder: (context, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final cages = snap.data!;
          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: cages.length,
            itemBuilder: (_, i) => _CageWeighCard(db: widget.db, cage: cages[i], sessionId: _sessionId),
          );
        },
      ),
    );
  }
}

class _CageWeighCard extends StatefulWidget {
  const _CageWeighCard({required this.db, required this.cage, required this.sessionId});

  final AppDb db;
  final Cage cage;
  final int? sessionId;

  @override
  State<_CageWeighCard> createState() => _CageWeighCardState();
}

class _CageWeighCardState extends State<_CageWeighCard> {
  late Future<List<Animal>> _animals;
  final Map<int, TextEditingController> _ctrls = {};

  @override
  void initState() {
    super.initState();
    _animals = widget.db.getAnimalsForCage(widget.cage.id);
  }

  @override
  void dispose() {
    for (final c in _ctrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ExpansionTile(
        title: Text(widget.cage.id),
        children: [
          FutureBuilder<List<Animal>>(
            future: _animals,
            builder: (context, snap) {
              if (!snap.hasData) return const Padding(
                padding: EdgeInsets.all(12),
                child: CircularProgressIndicator(),
              );
              final animals = snap.data!.where((a) => a.status == 'active').toList();
              for (final a in animals) {
                _ctrls.putIfAbsent(a.id, () => TextEditingController());
              }
              return Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    ...animals.map(
                      (a) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: TextField(
                          controller: _ctrls[a.id],
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: InputDecoration(
                            labelText: '${a.mouseLabel} poids (g)',
                            hintText: 'ex: 24.1',
                            border: const OutlineInputBorder(),
                          ),
                        ),
                      ),
                    ),
                    FilledButton(
                      onPressed: widget.sessionId == null
                          ? null
                          : () async {
                              var saved = 0;
                              for (final a in animals) {
                                final raw = _ctrls[a.id]!.text.trim().replaceAll(',', '.');
                                if (raw.isEmpty) continue;
                                final w = double.tryParse(raw);
                                if (w == null || w <= 0) continue;
                                await widget.db.recordWeight(widget.sessionId!, a.id, w);
                                saved += 1;
                              }
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('$saved pesées enregistrées pour ${widget.cage.id}')),
                              );
                            },
                      child: const Text('Enregistrer cette cage'),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
