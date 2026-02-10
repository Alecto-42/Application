import 'dart:convert';
import 'dart:typed_data';

import 'package:csv/csv.dart';
import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

part 'app_db.g.dart';

class Cages extends Table {
  TextColumn get id => text()();
  IntColumn get capacity => integer().withDefault(const Constant(6))();
  TextColumn get treatment => text().nullable()();
  TextColumn get litter => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class Animals extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get cageId => text().references(Cages, #id)();
  IntColumn get slot => integer()();
  TextColumn get sex => text().nullable()();
  RealColumn get arrivalWeightG => real().nullable()();
  TextColumn get treatment => text().nullable()();
  TextColumn get treatmentsCsv => text().nullable()();
  IntColumn get gavageMode => integer().withDefault(const Constant(1))();
  TextColumn get litter => text().nullable()();
  TextColumn get status => text().withDefault(const Constant('active'))();
  DateTimeColumn get sacrificedOn => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  List<Set<Column<Object>>> get uniqueKeys => [
        {cageId, slot},
      ];
}

class Sessions extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get type => text()();
  DateTimeColumn get startedAt => dateTime()();
  DateTimeColumn get endedAt => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime()();
}

class Events extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get sessionId => integer().references(Sessions, #id)();
  IntColumn get animalId => integer().references(Animals, #id)();
  TextColumn get type => text()();
  DateTimeColumn get ts => dateTime()();
  TextColumn get payloadJson => text().withDefault(const Constant('{}'))();
  DateTimeColumn get createdAt => dateTime()();
}

class WeightPoint {
  WeightPoint({required this.date, required this.value});

  final DateTime date;
  final double value;
}

@DriftAccessor(tables: [Animals])
class AnimalDao extends DatabaseAccessor<AppDb> with _$AnimalDaoMixin {
  AnimalDao(super.db);

  Future<List<Animal>> activeAnimalsOrdered() {
    return (select(animals)
          ..where((a) => a.status.equals('active'))
          ..orderBy([
            (a) => OrderingTerm(expression: a.cageId),
            (a) => OrderingTerm(expression: a.slot),
          ]))
        .get();
  }
}

@DriftDatabase(tables: [Cages, Animals, Sessions, Events], daos: [AnimalDao])
class AppDb extends _$AppDb {
  AppDb() : super(driftDatabase(name: 'lab_mouse'));

  @override
  int get schemaVersion => 1;

  String cageId(int index) => 'C${index.toString().padLeft(2, '0')}';

  Future<void> seedCagesIfEmpty({int cageCount = 24, int defaultCapacity = 6}) async {
    final any = await (select(cages)..limit(1)).get();
    if (any.isNotEmpty) return;
    final now = DateTime.now();
    for (var i = 1; i <= cageCount; i++) {
      await into(cages).insert(
        CagesCompanion.insert(
          id: cageId(i),
          capacity: Value(defaultCapacity),
          createdAt: now,
          updatedAt: now,
        ),
      );
    }
  }

  Future<List<Cage>> getCages() {
    return (select(cages)..orderBy([(c) => OrderingTerm(expression: c.id)])).get();
  }

  Future<Cage> getCageById(String id) {
    return (select(cages)..where((c) => c.id.equals(id))).getSingle();
  }

  Future<void> updateCage(
    String cageKey, {
    int? capacity,
    String? treatment,
    String? litter,
  }) async {
    await (update(cages)..where((c) => c.id.equals(cageKey))).write(
      CagesCompanion(
        capacity: capacity == null ? const Value.absent() : Value(capacity),
        treatment: Value(treatment),
        litter: Value(litter),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> ensureAnimalsForCage(String cageKey) async {
    final cage = await getCageById(cageKey);
    for (var s = 1; s <= cage.capacity; s++) {
      final exists = await (select(animals)
            ..where((a) => a.cageId.equals(cageKey))
            ..where((a) => a.slot.equals(s)))
          .get();
      if (exists.isEmpty) {
        final now = DateTime.now();
        await into(animals).insert(
          AnimalsCompanion.insert(
            cageId: cageKey,
            slot: s,
            treatment: Value(cage.treatment),
            litter: Value(cage.litter),
            treatmentsCsv: Value(cage.treatment),
            createdAt: now,
            updatedAt: now,
          ),
        );
      }
    }
  }

  Future<List<Animal>> getAnimalsForCage(String cageKey) {
    return (select(animals)
          ..where((a) => a.cageId.equals(cageKey))
          ..orderBy([(a) => OrderingTerm(expression: a.slot)]))
        .get();
  }

  Future<List<Animal>> getActiveAnimalsOrdered() => animalDao.activeAnimalsOrdered();

  Future<void> updateAnimalProfile({
    required int animalId,
    required String? sex,
    required double? arrivalWeightG,
    required String? treatment,
    required String? litter,
    required List<String> treatments,
    required int gavageMode,
  }) async {
    await (update(animals)..where((a) => a.id.equals(animalId))).write(
      AnimalsCompanion(
        sex: Value(sex),
        arrivalWeightG: Value(arrivalWeightG),
        treatment: Value(treatment),
        litter: Value(litter),
        treatmentsCsv: Value(treatments.join(',')),
        gavageMode: Value(gavageMode),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> applyCageToAnimals(String cageKey) async {
    final cage = await getCageById(cageKey);
    await (update(animals)..where((a) => a.cageId.equals(cageKey))).write(
      AnimalsCompanion(
        treatment: Value(cage.treatment),
        litter: Value(cage.litter),
        treatmentsCsv: Value(cage.treatment),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> updateAnimalSex(int animalId, String? sex) async {
    await (update(animals)..where((a) => a.id.equals(animalId))).write(
      AnimalsCompanion(sex: Value(sex), updatedAt: Value(DateTime.now())),
    );
  }

  Future<void> markSacrificed(int animalId, {DateTime? when}) async {
    await (update(animals)..where((a) => a.id.equals(animalId))).write(
      AnimalsCompanion(
        status: const Value('sacrificed'),
        sacrificedOn: Value(when ?? DateTime.now()),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> reactivateAnimal(int animalId) async {
    await (update(animals)..where((a) => a.id.equals(animalId))).write(
      const AnimalsCompanion(status: Value('active'), sacrificedOn: Value(null)),
    );
  }

  Future<int> startSession(String type) {
    final now = DateTime.now();
    return into(sessions).insert(
      SessionsCompanion.insert(type: type, startedAt: now, createdAt: now),
    );
  }

  Future<void> endSession(int sessionIdValue) async {
    await (update(sessions)..where((s) => s.id.equals(sessionIdValue))).write(
      SessionsCompanion(endedAt: Value(DateTime.now())),
    );
  }

  Future<void> recordWeight(int sessionIdValue, int animalIdValue, double weightG) async {
    final now = DateTime.now();
    await into(events).insert(
      EventsCompanion.insert(
        sessionId: sessionIdValue,
        animalId: animalIdValue,
        type: 'weight',
        ts: now,
        createdAt: now,
        payloadJson: Value(jsonEncode({'weight_g': weightG})),
      ),
    );
  }

  Future<void> recordGavage(int sessionIdValue, int animalIdValue, int gavageSlot) async {
    final now = DateTime.now();
    await into(events).insert(
      EventsCompanion.insert(
        sessionId: sessionIdValue,
        animalId: animalIdValue,
        type: 'gavage',
        ts: now,
        createdAt: now,
        payloadJson: Value(jsonEncode({'slot': gavageSlot})),
      ),
    );
  }

  Future<List<WeightPoint>> getWeightEvolutionForCage(String cageKey) async {
    final rows = await customSelect(
      '''
      SELECT date(e.ts) as day, AVG(CAST(json_extract(e.payload_json, '$.weight_g') AS REAL)) AS avg_weight
      FROM events e
      JOIN animals a ON a.id = e.animal_id
      WHERE e.type = ? AND a.cage_id = ?
      GROUP BY date(e.ts)
      ORDER BY day ASC
      ''',
      variables: [Variable.withString('weight'), Variable.withString(cageKey)],
      readsFrom: {events, animals},
    ).get();

    return rows
        .where((r) => r.data['avg_weight'] != null)
        .map(
          (r) => WeightPoint(
            date: DateTime.parse((r.data['day'] as String)),
            value: (r.data['avg_weight'] as num).toDouble(),
          ),
        )
        .toList();
  }

  Future<List<Map<String, Object?>>> getLastEvents({int limit = 50}) async {
    final rows = await customSelect(
      '''
      SELECT e.id, e.type, e.ts, e.payload_json, a.cage_id, a.slot
      FROM events e
      JOIN animals a ON a.id = e.animal_id
      ORDER BY e.ts DESC
      LIMIT ?
      ''',
      variables: [Variable.withInt(limit)],
      readsFrom: {events, animals},
    ).get();

    return rows.map((e) => e.data).toList();
  }

  Future<XFile> exportEventsCsv() async {
    final rows = await getLastEvents(limit: 20000);
    final csvRows = [
      ['event_id', 'type', 'timestamp', 'mouse', 'payload_json'],
      ...rows.map(
        (r) => [
          r['id'],
          r['type'],
          r['ts'],
          '${r['cage_id']}-S${r['slot']}',
          r['payload_json'],
        ],
      ),
    ];

    final csv = const ListToCsvConverter().convert(csvRows);
    final dir = await getTemporaryDirectory();
    final filePath = p.join(dir.path, 'lab_mouse_export_${DateTime.now().millisecondsSinceEpoch}.csv');
    return XFile.fromData(
      Uint8List.fromList(csv.codeUnits),
      mimeType: 'text/csv',
      name: p.basename(filePath),
    );
  }

  Future<void> shareCsvExport() async {
    final file = await exportEventsCsv();
    await Share.shareXFiles(
      [file],
      text: 'Export CSV Lab Mouse (à envoyer vers Nextcloud Drive)',
      subject: 'Lab Mouse CSV export',
    );
  }
}


extension AnimalUiX on Animal {
  String get mouseLabel => '$cageId-S$slot';

  List<String> get treatments {
    final csv = treatmentsCsv?.trim();
    if (csv == null || csv.isEmpty) {
      return const [];
    }
    return csv.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
  }
}
