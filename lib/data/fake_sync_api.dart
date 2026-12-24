// An in-memory SyncApi with switches, used by the unit tests (and handy for demos):
//   online = false   every upload fails like a dead network
//   rejectIds        uploads of these record ids are refused by the "server"
// `uploaded` lists what the "server" accepted, in the order it arrived.
import '../models/sync_queue_item.dart';
import 'sync_api.dart';

class FakeSyncApi implements SyncApi {
  bool online;
  Duration latency;
  final Set<String> rejectIds = {};
  final List<String> uploaded = [];

  FakeSyncApi({this.online = true, this.latency = Duration.zero});

  @override
  Future<void> upload(SyncRecordType type, Map<String, dynamic> record) async {
    if (latency > Duration.zero) await Future<void>.delayed(latency);
    if (!online) {
      throw const SyncFailure('No internet connection', isConnectionProblem: true);
    }
    final id = record['id'] as String;
    if (rejectIds.contains(id)) throw const SyncFailure('Rejected by server');
    uploaded.add('${type.name}:$id');
  }
}
