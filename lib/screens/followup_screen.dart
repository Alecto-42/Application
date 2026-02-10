import 'package:flutter/material.dart';

import '../db/app_db.dart';

class FollowUpScreen extends StatefulWidget {
  const FollowUpScreen({super.key, required this.db});

  final AppDb db;

  @override
  State<FollowUpScreen> createState() => _FollowUpScreenState();
}

class _FollowUpScreenState extends State<FollowUpScreen> {
  late Future<List<Cage>> _cagesFuture;
  String? selectedCage;

  @override
  void initState() {
    super.initState();
    _cagesFuture = _load();
  }

  Future<List<Cage>> _load() async {
    final cages = await widget.db.getCages();
    if (cages.isNotEmpty) {
      selectedCage ??= cages.first.id;
    }
    return cages;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Suivi des poids'),
        actions: [
          IconButton(
            onPressed: () async {
              await widget.db.shareCsvExport();
            },
            icon: const Icon(Icons.ios_share),
            tooltip: 'Exporter CSV (Nextcloud)',
          ),
        ],
      ),
      body: FutureBuilder<List<Cage>>(
        future: _cagesFuture,
        builder: (context, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final cages = snap.data!;
          if (cages.isEmpty) {
            return const Center(child: Text('Aucune cage.'));
          }
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    const Text('Cage: '),
                    DropdownButton<String>(
                      value: selectedCage,
                      items: cages
                          .map((c) => DropdownMenuItem(value: c.id, child: Text(c.id)))
                          .toList(),
                      onChanged: (v) => setState(() => selectedCage = v),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: FutureBuilder<List<WeightPoint>>(
                  future: widget.db.getWeightEvolutionForCage(selectedCage!),
                  builder: (context, data) {
                    final points = data.data ?? const <WeightPoint>[];
                    return Column(
                      children: [
                        Expanded(
                          child: Card(
                            margin: const EdgeInsets.all(12),
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: points.length < 2
                                  ? const Center(child: Text('Pas assez de données de pesée'))
                                  : CustomPaint(
                                      painter: _WeightChartPainter(points),
                                      child: const SizedBox.expand(),
                                    ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: FutureBuilder<List<Map<String, Object?>>>(
                            future: widget.db.getLastEvents(limit: 30),
                            builder: (context, evSnap) {
                              final events = evSnap.data ?? const <Map<String, Object?>>[];
                              return ListView(
                                children: events
                                    .map(
                                      (e) => ListTile(
                                        dense: true,
                                        title: Text('${e['type']} • ${e['cage_id']}-S${e['slot']}'),
                                        subtitle: Text('${e['ts']}\n${e['payload_json']}'),
                                      ),
                                    )
                                    .toList(),
                              );
                            },
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _WeightChartPainter extends CustomPainter {
  _WeightChartPainter(this.points);

  final List<WeightPoint> points;

  @override
  void paint(Canvas canvas, Size size) {
    final min = points.map((p) => p.value).reduce((a, b) => a < b ? a : b);
    final max = points.map((p) => p.value).reduce((a, b) => a > b ? a : b);
    final span = (max - min).abs() < 0.0001 ? 1.0 : (max - min);

    final paint = Paint()
      ..color = Colors.teal
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;
    final path = Path();

    for (var i = 0; i < points.length; i++) {
      final x = (i / (points.length - 1)) * size.width;
      final y = size.height - (((points[i].value - min) / span) * size.height);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _WeightChartPainter oldDelegate) {
    return oldDelegate.points != points;
  }
}
