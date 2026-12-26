// Editing a household: stamps the edit time (updatedAt), saves it, and puts the
// household back in the sync queue as pending so the edit reaches the server.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/household.dart';
import '../models/sync_queue_item.dart';
import 'case_list_provider.dart' show clockProvider;
import 'household_provider.dart';
import 'sync_queue_provider.dart';

class HouseholdEditor {
  final Ref _ref;

  const HouseholdEditor(this._ref);

  Future<Household> edit(Household household, {String? name, String? address}) async {
    final updated = household.copyWith(
      name: name,
      address: address,
      updatedAt: _ref.read(clockProvider)(),
    );
    await _ref.read(householdProvider.notifier).update(updated);
    _ref.read(syncQueueProvider.notifier).markEdited(SyncRecordType.household, updated.id);
    return updated;
  }
}

final householdEditorProvider = Provider<HouseholdEditor>((ref) => HouseholdEditor(ref));
