// In-memory stand-ins for the Hive repositories, so widget tests need no files.
// (Real Hive is used in the unit tests that check saving and restarting.)
import 'package:hive/hive.dart';
import 'package:supervisor_dashboard/models/conflict_record.dart';
import 'package:supervisor_dashboard/models/household.dart';
import 'package:supervisor_dashboard/models/sync_queue_item.dart';
import 'package:supervisor_dashboard/models/visit.dart';
import 'package:supervisor_dashboard/repositories/conflict_log_repository.dart';
import 'package:supervisor_dashboard/repositories/household_repository.dart';
import 'package:supervisor_dashboard/repositories/settings_repository.dart';
import 'package:supervisor_dashboard/repositories/sync_queue_repository.dart';
import 'package:supervisor_dashboard/repositories/visit_repository.dart';

class MemoryHouseholdRepository implements HouseholdRepository {
  final Map<String, Household> _items = {};

  MemoryHouseholdRepository([Iterable<Household> initial = const []]) {
    for (final household in initial) {
      _items[household.id] = household;
    }
  }

  @override
  Box<String> get box => throw UnimplementedError();

  @override
  Future<void> add(Household household) async {
    _items[household.id] = household;
  }

  @override
  List<Household> getAll() => _items.values.toList();

  @override
  Household? getById(String id) => _items[id];

  @override
  Future<void> update(Household household) async {
    _items[household.id] = household;
  }

  @override
  Future<void> delete(String id) async {
    _items.remove(id);
  }
}

class MemoryVisitRepository implements VisitRepository {
  final Map<String, Visit> _items = {};

  MemoryVisitRepository([Iterable<Visit> initial = const []]) {
    for (final visit in initial) {
      _items[visit.id] = visit;
    }
  }

  @override
  Box<String> get box => throw UnimplementedError();

  @override
  Future<void> add(Visit visit) async {
    _items[visit.id] = visit;
  }

  @override
  List<Visit> getAll() => _items.values.toList();

  @override
  Visit? getById(String id) => _items[id];

  @override
  Future<void> update(Visit visit) async {
    _items[visit.id] = visit;
  }

  @override
  Future<void> delete(String id) async {
    _items.remove(id);
  }
}

class MemorySyncQueueRepository implements SyncQueueRepository {
  final Map<String, SyncQueueItem> _items = {};

  @override
  Box<String> get box => throw UnimplementedError();

  @override
  Future<void> save(SyncQueueItem item) async {
    _items[item.id] = item;
  }

  @override
  Future<void> delete(String id) async {
    _items.remove(id);
  }

  @override
  List<SyncQueueItem> getAll() => _items.values.toList();
}

class MemoryConflictLogRepository implements ConflictLogRepository {
  final Map<String, ConflictRecord> _items = {};

  @override
  Box<String> get box => throw UnimplementedError();

  @override
  Future<void> save(ConflictRecord record) async {
    _items[record.id] = record;
  }

  @override
  List<ConflictRecord> getAll() => _items.values.toList();
}

class MemorySettingsRepository implements SettingsRepository {
  String? _language;

  MemorySettingsRepository([this._language]);

  @override
  Box<String> get box => throw UnimplementedError();

  @override
  String? get language => _language;

  @override
  Future<void> saveLanguage(String code) async {
    _language = code;
  }
}
