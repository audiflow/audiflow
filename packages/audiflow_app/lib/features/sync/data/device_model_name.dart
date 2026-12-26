import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';

/// What to call this device in the sync device list before the user names
/// it, or null when the platform gives nothing usable.
///
/// iOS shares the user's own device name only with an entitlement this app
/// does not have, so the model stands in ("iPhone 16 Pro"). Android shares
/// the name set in the system settings, which tells two phones of one
/// model apart; the model is the fallback.
Future<String?> lookUpDeviceModelName() async {
  final info = DeviceInfoPlugin();
  if (Platform.isIOS) return _orNull((await info.iosInfo).modelName);
  if (Platform.isAndroid) {
    final android = await info.androidInfo;
    return _orNull(android.name) ?? _orNull(android.model);
  }
  return null;
}

String? _orNull(String value) => value.trim().isEmpty ? null : value.trim();
