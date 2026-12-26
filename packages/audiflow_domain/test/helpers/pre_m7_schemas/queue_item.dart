// Test-only copy of lib/src/features/queue/models/queue_item.dart as of 2.4 (before M7 part 1, #782),
// so tests can write a database the way 2.4 left it. Do not edit; the
// generated part is the 2.4 output verbatim.
import 'package:isar_community/isar.dart';

part 'queue_item.g.dart';

@collection
class QueueItem {
  Id id = Isar.autoIncrement;

  @Index()
  late int episodeId;

  @Index()
  late int position;

  /// The id of this item's `QueueEntry`, the copy that syncs; null until
  /// its episode has a stable key.
  @Index()
  String? entryId;

  bool isAdhoc = false;
  String? sourceContext;
  late DateTime addedAt;
}
