// The local mock endpoint: an in-memory "server" that keeps the households and
// visits it receives, so a household can already exist on the server in a
// different version (as if another device had edited it).
//   online / onlineCheck   false makes every upload fail like a dead network
//   rejectIds              uploads of these record ids are refused
//   setServerHousehold     puts a version on the server (the other device's edit)
// For a household the server applies the same rule as the app (ConflictRule):
// if it holds a version that differs and that this device did not sync itself,
// the newer edit is stored; if the server's version is the newer one it keeps it
// and sends it back.
import '../models/household.dart';
import '../models/sync_queue_item.dart';
import '../services/conflict_rule.dart';
import 'sync_api.dart';

class FakeSyncApi implements SyncApi {
  bool online;
  Duration latency;
  final bool Function()? onlineCheck;
  final Set<String> rejectIds = {};

  /// "type:id" of every record the server stored, in arrival order.
  final List<String> uploaded = [];
  final Map<String, Map<String, dynamic>> serverHouseholds = {};
  final Map<String, Map<String, dynamic>> serverVisits = {};

  FakeSyncApi({this.online = true, this.latency = Duration.zero, this.onlineCheck});

  bool get isOnline => onlineCheck?.call() ?? online;

  /// Simulates an edit made on another device that already reached the server.
  void setServerHousehold(Household household) {
    serverHouseholds[household.id] = household.toJson();
  }

  @override
  Future<SyncUploadResult> upload(
    SyncRecordType type,
    Map<String, dynamic> record, {
    DateTime? baseUpdatedAt,
  }) async {
    if (latency > Duration.zero) await Future<void>.delayed(latency);
    if (!isOnline) {
      throw const SyncFailure('No internet connection', isConnectionProblem: true);
    }
    final id = record['id'] as String;
    if (rejectIds.contains(id)) throw const SyncFailure('Rejected by server');

    if (type == SyncRecordType.visit) {
      serverVisits[id] = record;
      uploaded.add('visit:$id');
      return const SyncUploadResult.accepted();
    }

    final incoming = Household.fromJson(record);
    final existingJson = serverHouseholds[id];
    if (existingJson != null) {
      final existing = Household.fromJson(existingJson);
      // The server version is the one this device already synced: a normal
      // later edit, not a conflict.
      final isOwnVersion = baseUpdatedAt != null &&
          existing.updatedAt != null &&
          baseUpdatedAt.isAtSameMomentAs(existing.updatedAt!);
      if (!isOwnVersion && ConflictRule.isConflict(incoming, existing)) {
        final resolution = ConflictRule.resolve(local: incoming, server: existing);
        if (!resolution.keepsLocal) {
          return SyncUploadResult.rejectedNewer(existingJson); // server keeps its own
        }
        serverHouseholds[id] = record;
        uploaded.add('household:$id');
        return SyncUploadResult.accepted(serverVersion: existingJson);
      }
    }
    serverHouseholds[id] = record;
    uploaded.add('household:$id');
    return const SyncUploadResult.accepted();
  }
}
