import 'dart:io';

import 'package:isar_community/isar.dart';

/// Loads the Isar core library, fetching it when missing. Call from
/// `setUpAll`: widget tests replace the HTTP client with one that answers
/// 400 to everything.
///
/// Test files run in parallel processes and share one downloaded file, which
/// Isar writes in place. Without the lock a second download can rewrite the
/// library while another process runs from it, crashing that process.
Future<void> initializeIsarCoreForTest() async {
  final lock = await File(
    '${Directory.current.path}/.dart_tool/isar_core_download.lock',
  ).create(recursive: true).then((f) => f.open(mode: FileMode.append));
  try {
    await lock.lock(FileLock.blockingExclusive);
    await HttpOverrides.runWithHttpOverrides(
      () => Isar.initializeIsarCore(download: true),
      _RealHttp(),
    );
  } finally {
    await lock.close();
  }
}

class _RealHttp extends HttpOverrides {}
