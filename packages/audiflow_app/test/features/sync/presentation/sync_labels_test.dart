import 'package:audiflow_app/features/sync/presentation/widgets/sync_labels.dart';
import 'package:audiflow_app/l10n/app_localizations.dart';
import 'package:audiflow_domain/audiflow_domain.dart';
import 'package:checks/checks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart' hide expect;

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  test('a full account says to remove a device first', () {
    check(
      syncFailureText(l10n, RelayError.tooManyDevices),
    ).equals(l10n.syncFailedTooManyDevices);
  });

  test('a device listed under another key says to remove it first', () {
    check(
      syncFailureText(l10n, RelayError.deviceTaken),
    ).equals(l10n.syncFailedDeviceTaken);
  });

  test('an unknown code falls back to the generic message', () {
    check(syncFailureText(l10n, 'somethingNew')).equals(l10n.syncFailedOther);
  });
}
