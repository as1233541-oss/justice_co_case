// The endpoint that queued records are sent to.
// The app's default is the in-app mock server (fake_sync_api.dart), which keeps
// the versions it receives so conflicts can happen. HttpSyncApi posts to a free
// test API instead (jsonplaceholder.typicode.com); it keeps no state, so it
// never reports a conflict.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../models/sync_queue_item.dart';

class SyncFailure implements Exception {
  final String message;

  /// true when the network itself failed (no point trying the next record now).
  final bool isConnectionProblem;

  const SyncFailure(this.message, {this.isConnectionProblem = false});

  @override
  String toString() => message;
}

/// What the server answered to an upload.
class SyncUploadResult {
  /// The server's own version of the record, when it already held one that
  /// differs from ours; null when there was nothing to compare.
  final Map<String, dynamic>? serverVersion;

  /// true: the server stored our version. false: the server kept its own, newer one.
  final bool isAccepted;

  const SyncUploadResult.accepted({this.serverVersion}) : isAccepted = true;

  const SyncUploadResult.rejectedNewer(Map<String, dynamic> this.serverVersion)
      : isAccepted = false;
}

abstract class SyncApi {
  /// Completes when the server answered; throws [SyncFailure] if it could not be reached or refused.
  /// [baseUpdatedAt] is the updatedAt of the household version this device last synced (null if never).
  Future<SyncUploadResult> upload(
    SyncRecordType type,
    Map<String, dynamic> record, {
    DateTime? baseUpdatedAt,
  });
}

class HttpSyncApi implements SyncApi {
  final http.Client client;
  final Uri endpoint;
  final Duration timeout;

  HttpSyncApi({
    http.Client? client,
    Uri? endpoint,
    this.timeout = const Duration(seconds: 10),
  })  : client = client ?? http.Client(),
        endpoint = endpoint ?? Uri.parse('https://jsonplaceholder.typicode.com/posts');

  @override
  Future<SyncUploadResult> upload(
    SyncRecordType type,
    Map<String, dynamic> record, {
    DateTime? baseUpdatedAt,
  }) async {
    try {
      final response = await client
          .post(
            endpoint,
            headers: {'Content-Type': 'application/json; charset=UTF-8'},
            body: json.encode({'type': type.name, 'record': record}),
          )
          .timeout(timeout);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw SyncFailure('Server answered ${response.statusCode}');
      }
      return const SyncUploadResult.accepted();
    } on SocketException {
      throw const SyncFailure('No internet connection', isConnectionProblem: true);
    } on http.ClientException {
      throw const SyncFailure('No internet connection', isConnectionProblem: true);
    } on TimeoutException {
      throw const SyncFailure('The server took too long to answer',
          isConnectionProblem: true);
    }
  }
}
