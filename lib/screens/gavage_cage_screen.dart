import 'package:flutter/material.dart';

import '../db/app_db.dart';

class GavageCageScreen extends StatefulWidget {
  const GavageCageScreen({super.key, required this.db});

  final AppDb db;

  @override
  State<GavageCageScreen> createState() => _GavageCageScreenState();
}

class _GavageCageScreenState extends State<GavageCageScreen> {
  late Future<List<Cage>> _future;
  int? _sessionId;

  @override
  void initState() {
    super.initState();
    _future = _load();
    widget.db.startSession('gavage').then((id) => _sessionId = id);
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
    if (id != null) {
      widget.db.endSession(id);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Gavage par cage')),
      body: FutureBuilder<List<Cage>>(
        future: _future,
        builder: (context, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final cages = snap.data!;
          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: cages.length,
            itemBuilder: (_, i) => _CageGavageCard(db: widget.db, cage: cages[i], sessionId: _sessionId),
          );
        },
      ),
    );
  }
}

class _CageGavageCard extends StatefulWidget {
  const _CageGavageCard({required this.db, required this.cage, required this.sessionId});

  final AppDb db;
  final Cage cage;
  final int? sessionId;

  @override
  State<_CageGavageCard> createState() => _CageGavageCardState();
}

class _CageGavageCardState extends State<_CageGavageCard> {
  late Future<List<Animal>> _animals;
  final Map<int, bool> _done = {};
  final Map<int, int> _slot = {};

  @override
  void initState() {
    super.initState();
    _animals = widget.db.getAnimalsForCage(widget.cage.id);
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ExpansionTile(
        title: Text(widget.cage.id),
        subtitle: Text('Traitement cage: ${widget.cage.treatment ?? "—"}'),
        children: [
          FutureBuilder<List<Animal>>(
            future: _animals,
            builder: (context, snap) {
              if (!snap.hasData) return const Padding(
                padding: EdgeInsets.all(12),
                child: CircularProgressIndicator(),
              );
              final animals = snap.data!.where((a) => a.status == 'active').toList();
              return Column(
                children: animals.map((a) {
                  _slot[a.id] ??= a.gavageMode;
                  _done[a.id] ??= false;
                  return CheckboxListTile(
                    value: _done[a.id],
                    title: Text(a.mouseLabel),
                    subtitle: Text('Traitements: ${a.treatments.isEmpty ? (a.treatment ?? "—") : a.treatments.join(', ')}'),
                    secondary: DropdownButton<int>(
                      value: _slot[a.id],
                      items: const [
                        DropdownMenuItem(value: 1, child: Text('#1')),
                        DropdownMenuItem(value: 2, child: Text('#2')),
                      ],
                      onChanged: (v) => setState(() => _slot[a.id] = v ?? 1),
                    ),
                    onChanged: (checked) async {
                      final value = checked ?? false;
                      setState(() => _done[a.id] = value);
                      if (value && widget.sessionId != null) {
                        await widget.db.recordGavage(widget.sessionId!, a.id, _slot[a.id] ?? a.gavageMode);
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Gavage enregistré ${a.mouseLabel}')),
                        );
                      }
                    },
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}
