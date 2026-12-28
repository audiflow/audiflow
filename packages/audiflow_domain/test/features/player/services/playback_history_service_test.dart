import 'dart:async';

import 'package:audiflow_domain/audiflow_domain.dart';
import 'package:checks/checks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';

@GenerateMocks([PlaybackHistoryRepository])
import 'playback_history_service_test.mocks.dart';

class _FakeAutoDownloadPauseService implements AutoDownloadPauseService {
  final List<int> playedEpisodeIds = [];
  bool fail = false;

  @override
  Future<void> recordPlayback(int episodeId) async {
    if (fail) throw Exception('db unavailable');
    playedEpisodeIds.add(episodeId);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late MockPlaybackHistoryRepository mockRepository;
  late PlaybackHistoryService service;
  late DateTime now;

  DateTime clock() => now;

  setUp(() {
    mockRepository = MockPlaybackHistoryRepository();
    now = DateTime(2026, 1, 1, 12, 0, 0);
    service = PlaybackHistoryService(
      mockRepository,
      getCompletionThreshold: () => 0.95,
      clock: clock,
    );
    // No history yet unless a test says otherwise.
    when(mockRepository.getByEpisodeId(any)).thenAnswer((_) async => null);
  });

  group('onProgressUpdate', () {
    test('skips save when duration is zero (source not loaded)', () async {
      const episodeId = 1;
      final progress = PlaybackProgress(
        position: const Duration(seconds: 20),
        duration: Duration.zero,
        bufferedPosition: Duration.zero,
      );

      await service.onProgressUpdate(episodeId, progress);

      verifyNever(
        mockRepository.saveProgress(
          episodeId: anyNamed('episodeId'),
          positionMs: anyNamed('positionMs'),
          durationMs: anyNamed('durationMs'),
          listenedDeltaMs: anyNamed('listenedDeltaMs'),
          realtimeDeltaMs: anyNamed('realtimeDeltaMs'),
        ),
      );
      verifyNever(mockRepository.getByEpisodeId(any));
      verifyNever(mockRepository.finishListen(any));
    });

    test('saves progress when interval exceeded', () async {
      const episodeId = 1;
      final progress = PlaybackProgress(
        position: const Duration(seconds: 20),
        duration: const Duration(minutes: 30),
        bufferedPosition: const Duration(seconds: 25),
      );

      when(
        mockRepository.saveProgress(
          episodeId: anyNamed('episodeId'),
          positionMs: anyNamed('positionMs'),
          durationMs: anyNamed('durationMs'),
          listenedDeltaMs: anyNamed('listenedDeltaMs'),
          realtimeDeltaMs: anyNamed('realtimeDeltaMs'),
        ),
      ).thenAnswer((_) async {});

      await service.onProgressUpdate(episodeId, progress);

      verify(
        mockRepository.saveProgress(
          episodeId: episodeId,
          positionMs: 20000,
          durationMs: 1800000,
          listenedDeltaMs: 0,
          realtimeDeltaMs: 0,
        ),
      ).called(1);
    });

    test('does not save progress when interval not exceeded', () async {
      const episodeId = 1;
      // First call at 6 seconds will save (delta from 0 is 6000 >= 5000)
      final progress1 = PlaybackProgress(
        position: const Duration(seconds: 6),
        duration: const Duration(minutes: 30),
        bufferedPosition: const Duration(seconds: 10),
      );
      // Second call at 9 seconds won't save (delta from 6 is 3000 < 5000)
      final progress2 = PlaybackProgress(
        position: const Duration(seconds: 9),
        duration: const Duration(minutes: 30),
        bufferedPosition: const Duration(seconds: 14),
      );

      when(
        mockRepository.saveProgress(
          episodeId: anyNamed('episodeId'),
          positionMs: anyNamed('positionMs'),
          durationMs: anyNamed('durationMs'),
          listenedDeltaMs: anyNamed('listenedDeltaMs'),
          realtimeDeltaMs: anyNamed('realtimeDeltaMs'),
        ),
      ).thenAnswer((_) async {});

      await service.onProgressUpdate(episodeId, progress1);
      now = now.add(const Duration(seconds: 3));
      await service.onProgressUpdate(episodeId, progress2);

      // Only first call should save (second is within 5 second interval)
      verify(
        mockRepository.saveProgress(
          episodeId: episodeId,
          positionMs: 6000,
          durationMs: 1800000,
          listenedDeltaMs: anyNamed('listenedDeltaMs'),
          realtimeDeltaMs: anyNamed('realtimeDeltaMs'),
        ),
      ).called(1);
    });

    test('finishes the listen when threshold reached', () async {
      const episodeId = 1;
      final progress = PlaybackProgress(
        position: const Duration(seconds: 570), // 95% of 10 minutes
        duration: const Duration(minutes: 10),
        bufferedPosition: const Duration(minutes: 10),
      );

      when(
        mockRepository.saveProgress(
          episodeId: anyNamed('episodeId'),
          positionMs: anyNamed('positionMs'),
          durationMs: anyNamed('durationMs'),
          listenedDeltaMs: anyNamed('listenedDeltaMs'),
          realtimeDeltaMs: anyNamed('realtimeDeltaMs'),
        ),
      ).thenAnswer((_) async {});
      when(mockRepository.finishListen(any)).thenAnswer((_) async => true);
      final saved = <int>[];
      final subscription = service.progressSaved.listen(saved.add);
      addTearDown(subscription.cancel);

      await service.onProgressUpdate(episodeId, progress);
      await Future<void>.delayed(Duration.zero);

      verify(mockRepository.finishListen(episodeId)).called(1);
      verifyNever(mockRepository.markCompleted(any));
      check(saved).deepEquals([episodeId]);
    });

    test('does not notify when the listen already finished', () async {
      const episodeId = 1;
      final progress = PlaybackProgress(
        position: const Duration(seconds: 570), // 95% of 10 minutes
        duration: const Duration(minutes: 10),
        bufferedPosition: const Duration(minutes: 10),
      );

      when(
        mockRepository.saveProgress(
          episodeId: anyNamed('episodeId'),
          positionMs: anyNamed('positionMs'),
          durationMs: anyNamed('durationMs'),
          listenedDeltaMs: anyNamed('listenedDeltaMs'),
          realtimeDeltaMs: anyNamed('realtimeDeltaMs'),
        ),
      ).thenAnswer((_) async {});
      when(mockRepository.finishListen(any)).thenAnswer((_) async => false);
      final saved = <int>[];
      final subscription = service.progressSaved.listen(saved.add);
      addTearDown(subscription.cancel);

      await service.onProgressUpdate(episodeId, progress);
      await Future<void>.delayed(Duration.zero);

      check(saved).isEmpty();
    });
  });

  group('onPlaybackStarted', () {
    group('auto-download pause', () {
      late _FakeAutoDownloadPauseService pause;

      setUp(() {
        pause = _FakeAutoDownloadPauseService();
        service = PlaybackHistoryService(
          mockRepository,
          getCompletionThreshold: () => 0.95,
          autoDownloadPause: pause,
          clock: clock,
        );
        when(mockRepository.incrementPlayCount(any)).thenAnswer((_) async {});
      });

      test('records the play so a paused podcast resumes', () async {
        await service.onPlaybackStarted(7, 0);

        expect(pause.playedEpisodeIds, [7]);
      });

      test('keeps a bookkeeping failure from breaking playback', () async {
        pause.fail = true;

        await expectLater(service.onPlaybackStarted(7, 0), completes);
      });
    });

    test('increments play count when starting from beginning', () async {
      const episodeId = 1;
      const positionMs = 1000; // 1 second (under threshold)

      when(mockRepository.incrementPlayCount(any)).thenAnswer((_) async {});

      await service.onPlaybackStarted(episodeId, positionMs);

      verify(mockRepository.incrementPlayCount(episodeId)).called(1);
    });

    test('does not increment play count when resuming', () async {
      const episodeId = 1;
      const positionMs = 60000; // 1 minute (over threshold)

      await service.onPlaybackStarted(episodeId, positionMs);

      verifyNever(mockRepository.incrementPlayCount(any));
    });

    test('starts a replay without clearing the played status', () async {
      const episodeId = 1;
      const positionMs = 0;

      when(mockRepository.incrementPlayCount(any)).thenAnswer((_) async {});

      await service.onPlaybackStarted(episodeId, positionMs);

      verify(
        mockRepository.startReplay(
          episodeId,
          positionMs: positionMs,
          fromStart: true,
        ),
      ).called(1);
      verifyNever(mockRepository.markIncomplete(any));
    });
  });

  group('onPlaybackPaused', () {
    test('immediately saves progress on pause', () async {
      const episodeId = 1;
      final progress = PlaybackProgress(
        position: const Duration(seconds: 30),
        duration: const Duration(minutes: 30),
        bufferedPosition: const Duration(seconds: 35),
      );

      when(
        mockRepository.saveProgress(
          episodeId: anyNamed('episodeId'),
          positionMs: anyNamed('positionMs'),
          durationMs: anyNamed('durationMs'),
          listenedDeltaMs: anyNamed('listenedDeltaMs'),
          realtimeDeltaMs: anyNamed('realtimeDeltaMs'),
        ),
      ).thenAnswer((_) async {});

      await service.onPlaybackPaused(episodeId, progress);

      verify(
        mockRepository.saveProgress(
          episodeId: episodeId,
          positionMs: 30000,
          durationMs: 1800000,
          listenedDeltaMs: anyNamed('listenedDeltaMs'),
          realtimeDeltaMs: anyNamed('realtimeDeltaMs'),
        ),
      ).called(1);
    });
  });

  group('first measured length saved on pause or stop', () {
    late _RecordingReconciler reconciler;
    // Paused before the first throttled progress save (~5 s).
    final progress = PlaybackProgress(
      position: const Duration(seconds: 3),
      duration: const Duration(minutes: 42),
      bufferedPosition: const Duration(seconds: 10),
    );

    setUp(() {
      reconciler = _RecordingReconciler();
      service = PlaybackHistoryService(
        mockRepository,
        getCompletionThreshold: () => 0.95,
        reconcilerService: reconciler,
        clock: clock,
      );
      when(
        mockRepository.saveProgress(
          episodeId: anyNamed('episodeId'),
          positionMs: anyNamed('positionMs'),
          durationMs: anyNamed('durationMs'),
          listenedDeltaMs: anyNamed('listenedDeltaMs'),
          realtimeDeltaMs: anyNamed('realtimeDeltaMs'),
        ),
      ).thenAnswer((_) async {});
    });

    void storeLength(int? durationMs) {
      when(mockRepository.getByEpisodeId(any)).thenAnswer(
        (_) async => PlaybackHistory()
          ..episodeId = 1
          ..durationMs = durationMs,
      );
    }

    test('re-checks stations on pause when no length was stored', () async {
      await service.onPlaybackPaused(1, progress);

      check(reconciler.single).deepEquals([1]);
    });

    test('re-checks stations on stop when the length changed', () async {
      storeLength(30 * 60000);

      await service.onPlaybackStopped(1, progress);

      check(reconciler.single).deepEquals([1]);
    });

    test('does not re-check when the stored length stays', () async {
      // Within the tolerance a save leaves the stored length alone.
      storeLength(42 * 60000 + 500);

      await service.onPlaybackPaused(1, progress);
      await service.onPlaybackStopped(1, progress);

      check(reconciler.single).isEmpty();
    });

    test('does not re-check before the source has loaded', () async {
      await service.onPlaybackPaused(
        1,
        PlaybackProgress(
          position: Duration.zero,
          duration: Duration.zero,
          bufferedPosition: Duration.zero,
        ),
      );

      check(reconciler.single).isEmpty();
      verifyNever(mockRepository.getByEpisodeId(any));
    });

    test('a pause that re-checked spares the next progress save', () async {
      await service.onPlaybackPaused(1, progress);
      service.onPlaybackResumed();
      now = now.add(const Duration(seconds: 6));

      await service.onProgressUpdate(
        1,
        PlaybackProgress(
          position: const Duration(seconds: 9),
          duration: const Duration(minutes: 42),
          bufferedPosition: const Duration(seconds: 15),
        ),
      );

      check(reconciler.single).deepEquals([1]);
    });

    test('a pause that ends after the next episode starts leaves the next '
        'episode its own re-check', () async {
      // Holds episode 1's pause save until episode 2 is playing.
      final held = Completer<void>();
      when(
        mockRepository.saveProgress(
          episodeId: 1,
          positionMs: anyNamed('positionMs'),
          durationMs: anyNamed('durationMs'),
          listenedDeltaMs: anyNamed('listenedDeltaMs'),
          realtimeDeltaMs: anyNamed('realtimeDeltaMs'),
        ),
      ).thenAnswer((_) => held.future);
      when(
        mockRepository.startReplay(
          any,
          positionMs: anyNamed('positionMs'),
          fromStart: anyNamed('fromStart'),
        ),
      ).thenAnswer((_) async {});
      when(mockRepository.incrementPlayCount(any)).thenAnswer((_) async {});

      final pausing = service.onPlaybackPaused(1, progress);
      await service.onPlaybackStarted(2, 0);
      held.complete();
      await pausing;

      now = now.add(const Duration(seconds: 6));
      await service.onProgressUpdate(
        2,
        PlaybackProgress(
          position: const Duration(seconds: 6),
          duration: const Duration(minutes: 30),
          bufferedPosition: const Duration(seconds: 12),
        ),
      );

      check(reconciler.single).deepEquals([1, 2]);
    });
  });

  group('onUrgentSave', () {
    late int urgent;
    final progress = PlaybackProgress(
      position: const Duration(seconds: 30),
      duration: const Duration(minutes: 30),
      bufferedPosition: const Duration(seconds: 35),
    );

    setUp(() {
      urgent = 0;
      service = PlaybackHistoryService(
        mockRepository,
        getCompletionThreshold: () => 0.95,
        clock: clock,
        onUrgentSave: () => urgent++,
      );
      when(
        mockRepository.saveProgress(
          episodeId: anyNamed('episodeId'),
          positionMs: anyNamed('positionMs'),
          durationMs: anyNamed('durationMs'),
          listenedDeltaMs: anyNamed('listenedDeltaMs'),
          realtimeDeltaMs: anyNamed('realtimeDeltaMs'),
        ),
      ).thenAnswer((_) async {});
      when(mockRepository.markCompleted(any)).thenAnswer((_) async {});
    });

    test('fires on pause, stop, and marking played', () async {
      await service.onPlaybackPaused(1, progress);
      await service.onPlaybackStopped(1, progress);
      await service.markCompleted(1);

      check(urgent).equals(3);
    });

    test('a small seek is saved and sent on the next update', () async {
      await service.onProgressUpdate(1, progress);
      await service.onSeeked(
        1,
        from: const Duration(seconds: 30),
        to: const Duration(seconds: 31),
        duration: const Duration(minutes: 30),
      );
      check(urgent).equals(0);

      await service.onProgressUpdate(
        1,
        PlaybackProgress(
          position: const Duration(seconds: 31),
          duration: const Duration(minutes: 30),
          bufferedPosition: const Duration(seconds: 35),
        ),
      );

      check(urgent).equals(1);
      verify(
        mockRepository.saveProgress(
          episodeId: 1,
          positionMs: 31000,
          durationMs: anyNamed('durationMs'),
          listenedDeltaMs: anyNamed('listenedDeltaMs'),
          realtimeDeltaMs: anyNamed('realtimeDeltaMs'),
        ),
      ).called(1);
    });

    test('a steady progress save waits', () async {
      await service.onProgressUpdate(1, progress);

      check(urgent).equals(0);
    });

    test('fires once when a listen passes the threshold', () async {
      when(mockRepository.finishListen(any)).thenAnswer((_) async => true);
      final tail = PlaybackProgress(
        position: const Duration(minutes: 29),
        duration: const Duration(minutes: 30),
        bufferedPosition: const Duration(minutes: 29),
      );
      await service.onProgressUpdate(1, tail);
      when(mockRepository.finishListen(any)).thenAnswer((_) async => false);
      now = now.add(const Duration(seconds: 6));
      await service.onProgressUpdate(
        1,
        PlaybackProgress(
          position: const Duration(minutes: 29, seconds: 6),
          duration: const Duration(minutes: 30),
          bufferedPosition: const Duration(minutes: 29, seconds: 6),
        ),
      );

      check(urgent).equals(1);
    });
  });

  group('progressSaved', () {
    final progress = PlaybackProgress(
      position: const Duration(seconds: 30),
      duration: const Duration(minutes: 30),
      bufferedPosition: const Duration(seconds: 35),
    );

    void stubSave() {
      when(
        mockRepository.saveProgress(
          episodeId: anyNamed('episodeId'),
          positionMs: anyNamed('positionMs'),
          durationMs: anyNamed('durationMs'),
          listenedDeltaMs: anyNamed('listenedDeltaMs'),
          realtimeDeltaMs: anyNamed('realtimeDeltaMs'),
        ),
      ).thenAnswer((_) async {});
    }

    test('announces the episode once a pause has been saved', () async {
      stubSave();
      final saved = <int>[];
      final subscription = service.progressSaved.listen(saved.add);
      addTearDown(subscription.cancel);

      await service.onPlaybackPaused(7, progress);
      await Future<void>.delayed(Duration.zero);

      check(saved).deepEquals([7]);
    });

    test('announces the episode once a stop has been saved', () async {
      stubSave();
      final saved = <int>[];
      final subscription = service.progressSaved.listen(saved.add);
      addTearDown(subscription.cancel);

      await service.onPlaybackStopped(8, progress);
      await Future<void>.delayed(Duration.zero);

      check(saved).deepEquals([8]);
    });
  });

  group('onPlaybackStopped', () {
    test('saves progress and resets tracking state', () async {
      const episodeId = 1;
      final progress = PlaybackProgress(
        position: const Duration(seconds: 45),
        duration: const Duration(minutes: 30),
        bufferedPosition: const Duration(seconds: 50),
      );

      when(
        mockRepository.saveProgress(
          episodeId: anyNamed('episodeId'),
          positionMs: anyNamed('positionMs'),
          durationMs: anyNamed('durationMs'),
          listenedDeltaMs: anyNamed('listenedDeltaMs'),
          realtimeDeltaMs: anyNamed('realtimeDeltaMs'),
        ),
      ).thenAnswer((_) async {});

      await service.onPlaybackStopped(episodeId, progress);

      verify(
        mockRepository.saveProgress(
          episodeId: episodeId,
          positionMs: 45000,
          durationMs: 1800000,
          listenedDeltaMs: anyNamed('listenedDeltaMs'),
          realtimeDeltaMs: anyNamed('realtimeDeltaMs'),
        ),
      ).called(1);
    });
  });

  group('markCompleted', () {
    test('delegates to repository', () async {
      const episodeId = 1;

      when(mockRepository.markCompleted(any)).thenAnswer((_) async {});

      await service.markCompleted(episodeId);

      verify(mockRepository.markCompleted(episodeId)).called(1);
    });
  });

  group('markIncomplete', () {
    test('delegates to repository', () async {
      const episodeId = 1;

      when(mockRepository.markIncomplete(any)).thenAnswer((_) async {});

      await service.markIncomplete(episodeId);

      verify(mockRepository.markIncomplete(episodeId)).called(1);
    });
  });

  group('markAll', () {
    test('marks each episode completed and counts them', () async {
      when(
        mockRepository.markCompletedUnlessPlayed(any),
      ).thenAnswer((_) async => true);

      final count = await service.markAllCompleted([1, 2, 3]);

      check(count).equals(3);
      for (final id in [1, 2, 3]) {
        verify(mockRepository.markCompletedUnlessPlayed(id)).called(1);
      }
      verifyNever(mockRepository.markCompleted(any));
    });

    test('skips played episodes and counts only the marked', () async {
      final reconciler = _RecordingReconciler();
      service = PlaybackHistoryService(
        mockRepository,
        getCompletionThreshold: () => 0.95,
        reconcilerService: reconciler,
      );
      when(mockRepository.markCompletedUnlessPlayed(any)).thenAnswer(
        (invocation) async => invocation.positionalArguments.first != 2,
      );

      final count = await service.markAllCompleted([1, 2, 3]);

      check(count).equals(2);
      check(reconciler.batches).deepEquals([
        [1, 3],
      ]);
    });

    test('marks each episode not played and counts them', () async {
      when(mockRepository.markIncomplete(any)).thenAnswer((_) async {});

      final count = await service.markAllIncomplete([4, 5]);

      check(count).equals(2);
      verify(mockRepository.markIncomplete(4)).called(1);
      verify(mockRepository.markIncomplete(5)).called(1);
    });

    test('reconciles stations once for the whole batch', () async {
      final reconciler = _RecordingReconciler();
      service = PlaybackHistoryService(
        mockRepository,
        getCompletionThreshold: () => 0.95,
        reconcilerService: reconciler,
      );
      when(
        mockRepository.markCompletedUnlessPlayed(any),
      ).thenAnswer((_) async => true);

      await service.markAllCompleted([1, 2, 3]);

      check(reconciler.batches).deepEquals([
        [1, 2, 3],
      ]);
      check(reconciler.single).isEmpty();
    });

    test(
      'a failing write still reconciles what changed, then throws',
      () async {
        final reconciler = _RecordingReconciler();
        service = PlaybackHistoryService(
          mockRepository,
          getCompletionThreshold: () => 0.95,
          reconcilerService: reconciler,
        );
        when(mockRepository.markCompletedUnlessPlayed(any)).thenAnswer((
          invocation,
        ) async {
          if (invocation.positionalArguments.first == 3) {
            throw StateError('disk full');
          }
          return true;
        });

        await check(
          service.markAllCompleted([1, 2, 3, 4]),
        ).throws<StateError>();
        check(reconciler.batches).deepEquals([
          [1, 2],
        ]);
      },
    );
  });

  group('reset', () {
    test('resets tracking state allowing immediate save', () async {
      const episodeId = 1;
      // First call at 6 seconds will save (delta from 0 is 6000 >= 5000)
      final progress1 = PlaybackProgress(
        position: const Duration(seconds: 6),
        duration: const Duration(minutes: 30),
        bufferedPosition: const Duration(seconds: 10),
      );
      // After reset, _lastSavedPositionMs goes back to 0
      // So 6 seconds again will save (delta from 0 is 6000 >= 5000)
      final progress2 = PlaybackProgress(
        position: const Duration(seconds: 6),
        duration: const Duration(minutes: 30),
        bufferedPosition: const Duration(seconds: 10),
      );

      when(
        mockRepository.saveProgress(
          episodeId: anyNamed('episodeId'),
          positionMs: anyNamed('positionMs'),
          durationMs: anyNamed('durationMs'),
          listenedDeltaMs: anyNamed('listenedDeltaMs'),
          realtimeDeltaMs: anyNamed('realtimeDeltaMs'),
        ),
      ).thenAnswer((_) async {});

      // First update saves
      await service.onProgressUpdate(episodeId, progress1);

      // Reset state - _lastSavedPositionMs goes back to 0
      service.reset();

      now = now.add(const Duration(seconds: 10));

      // Second update should save because state was reset (delta from 0)
      await service.onProgressUpdate(episodeId, progress2);

      verify(
        mockRepository.saveProgress(
          episodeId: episodeId,
          positionMs: 6000,
          durationMs: 1800000,
          listenedDeltaMs: anyNamed('listenedDeltaMs'),
          realtimeDeltaMs: anyNamed('realtimeDeltaMs'),
        ),
      ).called(2);
    });
  });

  group('listen time accumulation', () {
    test('accumulates content and realtime at 1x speed', () async {
      const episodeId = 1;

      when(
        mockRepository.saveProgress(
          episodeId: anyNamed('episodeId'),
          positionMs: anyNamed('positionMs'),
          durationMs: anyNamed('durationMs'),
          listenedDeltaMs: anyNamed('listenedDeltaMs'),
          realtimeDeltaMs: anyNamed('realtimeDeltaMs'),
        ),
      ).thenAnswer((_) async {});
      when(mockRepository.incrementPlayCount(any)).thenAnswer((_) async {});

      // Start playback
      await service.onPlaybackStarted(episodeId, 0);

      // First save: 6s of wall-clock and 6s of content since onPlaybackStarted
      now = now.add(const Duration(seconds: 6));
      await service.onProgressUpdate(
        episodeId,
        PlaybackProgress(
          position: const Duration(seconds: 6),
          duration: const Duration(minutes: 30),
          bufferedPosition: const Duration(seconds: 10),
        ),
      );

      // Second save: 5s of wall-clock, 5s of content at 1x
      now = now.add(const Duration(seconds: 5));
      await service.onProgressUpdate(
        episodeId,
        PlaybackProgress(
          position: const Duration(seconds: 11),
          duration: const Duration(minutes: 30),
          bufferedPosition: const Duration(seconds: 15),
        ),
      );

      // Verify second save has deltas
      verify(
        mockRepository.saveProgress(
          episodeId: episodeId,
          positionMs: 11000,
          durationMs: 1800000,
          listenedDeltaMs: 5000,
          realtimeDeltaMs: 5000,
        ),
      ).called(1);
    });

    test('accumulates content and realtime at 1.5x speed', () async {
      const episodeId = 1;

      when(
        mockRepository.saveProgress(
          episodeId: anyNamed('episodeId'),
          positionMs: anyNamed('positionMs'),
          durationMs: anyNamed('durationMs'),
          listenedDeltaMs: anyNamed('listenedDeltaMs'),
          realtimeDeltaMs: anyNamed('realtimeDeltaMs'),
        ),
      ).thenAnswer((_) async {});
      when(mockRepository.incrementPlayCount(any)).thenAnswer((_) async {});

      await service.onPlaybackStarted(episodeId, 0);

      // First save establishes baseline
      now = now.add(const Duration(seconds: 6));
      await service.onProgressUpdate(
        episodeId,
        PlaybackProgress(
          position: const Duration(seconds: 9), // 6s wall * 1.5x = 9s content
          duration: const Duration(minutes: 30),
          bufferedPosition: const Duration(seconds: 15),
        ),
        speed: 1.5,
      );

      // Second save: 5s wall, 7.5s content at 1.5x
      now = now.add(const Duration(seconds: 5));
      await service.onProgressUpdate(
        episodeId,
        PlaybackProgress(
          position: const Duration(milliseconds: 16500), // 9000 + 7500
          duration: const Duration(minutes: 30),
          bufferedPosition: const Duration(seconds: 20),
        ),
        speed: 1.5,
      );

      // Content delta = 16500 - 9000 = 7500
      // Realtime delta = 5000
      verify(
        mockRepository.saveProgress(
          episodeId: episodeId,
          positionMs: 16500,
          durationMs: 1800000,
          listenedDeltaMs: 7500,
          realtimeDeltaMs: 5000,
        ),
      ).called(1);
    });

    test('does not accumulate on seek (large position jump)', () async {
      const episodeId = 1;

      when(
        mockRepository.saveProgress(
          episodeId: anyNamed('episodeId'),
          positionMs: anyNamed('positionMs'),
          durationMs: anyNamed('durationMs'),
          listenedDeltaMs: anyNamed('listenedDeltaMs'),
          realtimeDeltaMs: anyNamed('realtimeDeltaMs'),
        ),
      ).thenAnswer((_) async {});
      when(mockRepository.incrementPlayCount(any)).thenAnswer((_) async {});

      await service.onPlaybackStarted(episodeId, 0);

      // First save at 6s
      now = now.add(const Duration(seconds: 6));
      await service.onProgressUpdate(
        episodeId,
        PlaybackProgress(
          position: const Duration(seconds: 6),
          duration: const Duration(minutes: 30),
          bufferedPosition: const Duration(seconds: 10),
        ),
      );

      // Seek forward to 120s but only 5s of wall-clock passed
      now = now.add(const Duration(seconds: 5));
      await service.onProgressUpdate(
        episodeId,
        PlaybackProgress(
          position: const Duration(seconds: 120),
          duration: const Duration(minutes: 30),
          bufferedPosition: const Duration(seconds: 125),
        ),
      );

      // The 114s content delta is way more than 3x of (5s * 1.0) = 15s
      // So it should be detected as a seek with 0 deltas
      verify(
        mockRepository.saveProgress(
          episodeId: episodeId,
          positionMs: 120000,
          durationMs: 1800000,
          listenedDeltaMs: 0,
          realtimeDeltaMs: 0,
        ),
      ).called(1);
    });

    test('does not accumulate on backward seek', () async {
      const episodeId = 1;

      when(
        mockRepository.saveProgress(
          episodeId: anyNamed('episodeId'),
          positionMs: anyNamed('positionMs'),
          durationMs: anyNamed('durationMs'),
          listenedDeltaMs: anyNamed('listenedDeltaMs'),
          realtimeDeltaMs: anyNamed('realtimeDeltaMs'),
        ),
      ).thenAnswer((_) async {});
      when(mockRepository.incrementPlayCount(any)).thenAnswer((_) async {});

      await service.onPlaybackStarted(episodeId, 60000);

      // First save at 66s
      now = now.add(const Duration(seconds: 6));
      await service.onProgressUpdate(
        episodeId,
        PlaybackProgress(
          position: const Duration(seconds: 66),
          duration: const Duration(minutes: 30),
          bufferedPosition: const Duration(seconds: 70),
        ),
      );

      // Seek backward to 10s
      now = now.add(const Duration(seconds: 5));
      await service.onProgressUpdate(
        episodeId,
        PlaybackProgress(
          position: const Duration(seconds: 10),
          duration: const Duration(minutes: 30),
          bufferedPosition: const Duration(seconds: 15),
        ),
      );

      // Negative content delta -> 0 deltas
      verify(
        mockRepository.saveProgress(
          episodeId: episodeId,
          positionMs: 10000,
          durationMs: 1800000,
          listenedDeltaMs: 0,
          realtimeDeltaMs: 0,
        ),
      ).called(1);
    });

    test('accumulates on pause with speed', () async {
      const episodeId = 1;

      when(
        mockRepository.saveProgress(
          episodeId: anyNamed('episodeId'),
          positionMs: anyNamed('positionMs'),
          durationMs: anyNamed('durationMs'),
          listenedDeltaMs: anyNamed('listenedDeltaMs'),
          realtimeDeltaMs: anyNamed('realtimeDeltaMs'),
        ),
      ).thenAnswer((_) async {});
      when(mockRepository.incrementPlayCount(any)).thenAnswer((_) async {});

      await service.onPlaybackStarted(episodeId, 0);

      // 10s wall-clock, 20s content at 2x
      now = now.add(const Duration(seconds: 10));
      await service.onPlaybackPaused(
        episodeId,
        PlaybackProgress(
          position: const Duration(seconds: 20),
          duration: const Duration(minutes: 30),
          bufferedPosition: const Duration(seconds: 25),
        ),
        speed: 2.0,
      );

      verify(
        mockRepository.saveProgress(
          episodeId: episodeId,
          positionMs: 20000,
          durationMs: 1800000,
          listenedDeltaMs: 20000,
          realtimeDeltaMs: 10000,
        ),
      ).called(1);
    });

    test('accumulates on stop with speed', () async {
      const episodeId = 1;

      when(
        mockRepository.saveProgress(
          episodeId: anyNamed('episodeId'),
          positionMs: anyNamed('positionMs'),
          durationMs: anyNamed('durationMs'),
          listenedDeltaMs: anyNamed('listenedDeltaMs'),
          realtimeDeltaMs: anyNamed('realtimeDeltaMs'),
        ),
      ).thenAnswer((_) async {});
      when(mockRepository.incrementPlayCount(any)).thenAnswer((_) async {});

      await service.onPlaybackStarted(episodeId, 0);

      now = now.add(const Duration(seconds: 8));
      await service.onPlaybackStopped(
        episodeId,
        PlaybackProgress(
          position: const Duration(seconds: 12), // 8s wall * 1.5x = 12s
          duration: const Duration(minutes: 30),
          bufferedPosition: const Duration(seconds: 15),
        ),
        speed: 1.5,
      );

      verify(
        mockRepository.saveProgress(
          episodeId: episodeId,
          positionMs: 12000,
          durationMs: 1800000,
          listenedDeltaMs: 12000,
          realtimeDeltaMs: 8000,
        ),
      ).called(1);
    });

    test('first progress update after start has valid deltas', () async {
      const episodeId = 1;

      when(
        mockRepository.saveProgress(
          episodeId: anyNamed('episodeId'),
          positionMs: anyNamed('positionMs'),
          durationMs: anyNamed('durationMs'),
          listenedDeltaMs: anyNamed('listenedDeltaMs'),
          realtimeDeltaMs: anyNamed('realtimeDeltaMs'),
        ),
      ).thenAnswer((_) async {});
      when(mockRepository.incrementPlayCount(any)).thenAnswer((_) async {});

      await service.onPlaybackStarted(episodeId, 0);

      // 6s of content, 6s of wall — but this is the first save after start,
      // so _lastSaveTime was set during onPlaybackStarted
      now = now.add(const Duration(seconds: 6));
      await service.onProgressUpdate(
        episodeId,
        PlaybackProgress(
          position: const Duration(seconds: 6),
          duration: const Duration(minutes: 30),
          bufferedPosition: const Duration(seconds: 10),
        ),
      );

      // First save after onPlaybackStarted has valid deltas because
      // onPlaybackStarted sets _lastSaveTime
      verify(
        mockRepository.saveProgress(
          episodeId: episodeId,
          positionMs: 6000,
          durationMs: 1800000,
          listenedDeltaMs: 6000,
          realtimeDeltaMs: 6000,
        ),
      ).called(1);
    });
  });

  group('onPlaybackResumed', () {
    test('rebaselines lastSaveTime so pause duration is excluded', () async {
      const episodeId = 1;

      when(
        mockRepository.saveProgress(
          episodeId: anyNamed('episodeId'),
          positionMs: anyNamed('positionMs'),
          durationMs: anyNamed('durationMs'),
          listenedDeltaMs: anyNamed('listenedDeltaMs'),
          realtimeDeltaMs: anyNamed('realtimeDeltaMs'),
        ),
      ).thenAnswer((_) async {});
      when(mockRepository.incrementPlayCount(any)).thenAnswer((_) async {});

      // Start playback at position 0
      await service.onPlaybackStarted(episodeId, 0);

      // Play for 6s
      now = now.add(const Duration(seconds: 6));
      await service.onProgressUpdate(
        episodeId,
        PlaybackProgress(
          position: const Duration(seconds: 6),
          duration: const Duration(minutes: 30),
          bufferedPosition: const Duration(seconds: 10),
        ),
      );

      // Pause (saves at position 6s)
      await service.onPlaybackPaused(
        episodeId,
        PlaybackProgress(
          position: const Duration(seconds: 6),
          duration: const Duration(minutes: 30),
          bufferedPosition: const Duration(seconds: 10),
        ),
      );

      // Wait 60s while paused
      now = now.add(const Duration(seconds: 60));

      // Resume — rebaselines _lastSaveTime
      service.onPlaybackResumed();

      // Play for 6 more seconds after resume
      now = now.add(const Duration(seconds: 6));
      await service.onProgressUpdate(
        episodeId,
        PlaybackProgress(
          position: const Duration(seconds: 12),
          duration: const Duration(minutes: 30),
          bufferedPosition: const Duration(seconds: 20),
        ),
      );

      // The realtime delta should be ~6s (not 66s which includes pause)
      verify(
        mockRepository.saveProgress(
          episodeId: episodeId,
          positionMs: 12000,
          durationMs: 1800000,
          listenedDeltaMs: 6000,
          realtimeDeltaMs: 6000,
        ),
      ).called(1);
    });
  });
}

/// Records which episodes were reconciled, singly or as a batch.
class _RecordingReconciler implements StationReconcilerService {
  final single = <int>[];
  final batches = <List<int>>[];

  @override
  Future<void> onEpisodeChanged(int episodeId) async => single.add(episodeId);

  @override
  Future<void> onEpisodesChanged(Iterable<int> episodeIds) async =>
      batches.add(episodeIds.toList());

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
