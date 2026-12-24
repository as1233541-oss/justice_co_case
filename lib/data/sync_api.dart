// The endpoint that queued records are sent to.
// HttpSyncApi posts them to a free test API (jsonplaceholder.typicode.com, which
// accepts any JSON). FakeSyncApi (fake_sync_api.dart) is the offline stand-in.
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

abstract class SyncApi {
  /// Completes normally when the server accepted the record; throws [SyncFailure] otherwise.
  Future<void> upload(SyncRecordType type, Map<String, dynamic> record);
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
  Future<void> upload(SyncRecordType type, Map<String, dynamic> record) async {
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
