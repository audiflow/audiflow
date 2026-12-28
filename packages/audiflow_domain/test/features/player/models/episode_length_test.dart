import 'package:audiflow_domain/audiflow_domain.dart';
import 'package:checks/checks.dart';
import 'package:flutter_test/flutter_test.dart';

/// The one rule every view of an episode's length follows (#842, #846).
void main() {
  Episode episode({int? feedMs}) => Episode()
    ..id = 1
    ..podcastId = 1
    ..guid = 'g1'
    ..title = 'Episode'
    ..audioUrl = 'https://example.com/1.mp3'
    ..durationMs = feedMs;

  const measured = Duration(minutes: 11, seconds: 24);

  test('the measured length wins over the feed length', () {
    check(episode(feedMs: 583000).lengthWith(measured)).equals(measured);
  });

  test('the feed length stands in before a play measured one', () {
    check(
      episode(feedMs: 583000).lengthWith(null),
    ).equals(const Duration(milliseconds: 583000));
  });

  test('a measured length still counts when the feed gives none', () {
    check(episode().lengthWith(measured)).equals(measured);
  });

  test('is null when neither is known', () {
    check(episode().lengthWith(null)).isNull();
  });
}
