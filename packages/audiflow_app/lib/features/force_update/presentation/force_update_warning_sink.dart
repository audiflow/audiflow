import 'dart:async';

import 'package:audiflow_domain/audiflow_domain.dart';
import 'package:logger/logger.dart';

import '../../monitoring/services/failure_classification.dart';
import 'force_update_reporter.dart';

/// Builds the production [ForceUpdateWarningSink]: every warning is logged,
/// and warnings carrying an error are captured through [reporter].
///
/// Expected failures ([isExpectedFailure]: offline, timeouts, a connection
/// dropped mid-request) are only logged. The repository already falls back
/// to the cache, so capturing them would bury real config problems (bad
/// status, bad payload, bad certificate) under noise.
ForceUpdateWarningSink buildForceUpdateWarningSink({
  required Logger logger,
  required ForceUpdateReporter reporter,
}) {
  return (String message, {Object? error, StackTrace? stackTrace}) {
    logger.w(message, error: error, stackTrace: stackTrace);
    if (error == null || isExpectedFailure(error)) return;
    unawaited(
      reporter.captureException(
        error,
        stackTrace: stackTrace,
        message: message,
      ),
    );
  };
}
