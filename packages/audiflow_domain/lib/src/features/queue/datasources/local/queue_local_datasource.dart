import 'package:isar_community/isar.dart';

import '../../models/queue_item.dart';

/// Local datasource for queue item persistence using Isar.
///
/// Provides low-level database operations for the QueueItem collection.
/// Used by QueueRepository to manage the play queue. The queue stays on
/// the device (decision Q1 of the user data sync design): it is not user
/// state, so writes are plain transactions that record no ops.
class QueueLocalDatasource {
  QueueLocalDatasource(this._isar);

  final Isar _isar;

  /// Inserts a new queue item. Returns the inserted item's ID.
  Future<int> insert(QueueItem item) =>
      _isar.writeTxn(() => _isar.queueItems.put(item));

  /// Inserts [episodeIds] as manual items before every existing item
  /// ([atFront]) or after them, keeping their order and [spacing] apart.
  ///
  /// The position lookup and all inserts share one transaction, so a queue
  /// change made meanwhile (e.g. a clear) cannot split the range.
  Future<void> insertManualRange(
    List<int> episodeIds, {
    required bool atFront,
    required int spacing,
  }) async {
    if (episodeIds.isEmpty) return;
    await _isar.writeTxn(() async {
      final firstPosition = atFront
          ? await getMinPosition() - spacing * episodeIds.length
          : await getMaxPosition() + spacing;
      final now = DateTime.now();
      final items = [
        for (var i = 0; i < episodeIds.length; i++)
          QueueItem()
            ..episodeId = episodeIds[i]
            ..position = firstPosition + spacing * i
            ..isAdhoc = false
            ..addedAt = now,
      ];
      await _isar.queueItems.putAll(items);
    });
  }

  /// Gets all queue items ordered by position; ties keep insertion order
  /// (the position index orders equal values by id).
  Future<List<QueueItem>> getAll() => _ordered().findAll();

  /// Watches all queue items ordered by position, ties as in [getAll].
  Stream<List<QueueItem>> watchAll() {
    return _ordered().watch(fireImmediately: true);
  }

  QueryBuilder<QueueItem, QueueItem, QAfterWhere> _ordered() =>
      _isar.queueItems.where().anyPosition();

  /// Gets the maximum position value in the queue.
  ///
  /// Returns -10 if no items exist (allows first item to use position 0).
  Future<int> getMaxPosition() async {
    final item = await _isar.queueItems
        .where()
        .sortByPositionDesc()
        .findFirst();
    return item?.position ?? -10;
  }

  /// Gets the minimum position value in the queue.
  ///
  /// Returns 10 if no items exist (allows first item to use position 0).
  Future<int> getMinPosition() async {
    final item = await _isar.queueItems.where().sortByPosition().findFirst();
    return item?.position ?? 10;
  }

  /// Updates the position of a queue item.
  ///
  /// Returns 1 if updated, 0 if not found.
  Future<int> updatePosition(int id, int newPosition) {
    // Read inside the transaction so a concurrent write is not undone.
    return _isar.writeTxn(() async {
      final item = await _isar.queueItems.get(id);
      if (item == null) return 0;
      item.position = newPosition;
      await _isar.queueItems.put(item);
      return 1;
    });
  }

  /// Deletes a queue item by ID.
  ///
  /// Returns 1 if deleted, 0 if not found.
  Future<int> deleteById(int id) {
    return _isar.writeTxn(() async {
      return await _isar.queueItems.delete(id) ? 1 : 0;
    });
  }

  /// Deletes all queue items.
  Future<int> deleteAll() async {
    await _isar.writeTxn(() => _isar.queueItems.clear());
    return 0;
  }

  /// Deletes all adhoc queue items.
  Future<int> deleteAllAdhoc() => _deleteWhere(adhoc: true);

  /// Deletes all manual (non-adhoc) queue items.
  Future<int> deleteAllManual() => _deleteWhere(adhoc: false);

  Future<int> _deleteWhere({required bool adhoc}) {
    return _isar.writeTxn(
      () => _isar.queueItems.filter().isAdhocEqualTo(adhoc).deleteAll(),
    );
  }

  /// Gets count of manual (non-adhoc) items.
  Future<int> getManualCount() {
    return _isar.queueItems.filter().isAdhocEqualTo(false).count();
  }

  /// Gets count of adhoc items.
  Future<int> getAdhocCount() {
    return _isar.queueItems.filter().isAdhocEqualTo(true).count();
  }

  /// Shifts all positions by a delta (used for Play Next insertion).
  Future<void> shiftPositions(int delta) {
    return _isar.writeTxn(() async {
      final items = await _isar.queueItems.where().findAll();
      for (final item in items) {
        item.position = item.position + delta;
      }
      await _isar.queueItems.putAll(items);
    });
  }

  /// Shifts positions of items at or after a given position.
  Future<void> shiftPositionsFrom(int fromPosition, int delta) {
    return _isar.writeTxn(() async {
      // fromPosition <= position (items at or after fromPosition)
      final items = await _isar.queueItems
          .filter()
          .positionGreaterThan(fromPosition - 1)
          .findAll();
      for (final item in items) {
        item.position = item.position + delta;
      }
      await _isar.queueItems.putAll(items);
    });
  }
}
