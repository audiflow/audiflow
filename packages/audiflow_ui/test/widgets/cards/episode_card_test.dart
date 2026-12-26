import 'package:audiflow_ui/audiflow_ui.dart';
import 'package:checks/checks.dart';
import 'package:extended_image/extended_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Widget buildSubject({
    String title = 'Test Episode',
    String pillLabel = '33m',
    String? dateLabel = 'Apr 29',
    String? numberLabel,
    String? description,
    String? thumbnailUrl,
    bool isPlaying = false,
    bool isLoading = false,
    bool isInProgress = false,
    bool isNew = false,
    bool isCompleted = false,
    bool isCurrentEpisode = false,
    double? progressFraction,
    VoidCallback? onPlayPause,
    VoidCallback? onTap,
    List<Widget> actionButtons = const [],
  }) {
    return MaterialApp(
      theme: AppTheme.light(),
      home: Scaffold(
        body: Align(
          alignment: Alignment.topCenter,
          child: EpisodeCard(
            title: title,
            pillLabel: pillLabel,
            dateLabel: dateLabel,
            numberLabel: numberLabel,
            description: description,
            thumbnailUrl: thumbnailUrl,
            isPlaying: isPlaying,
            isLoading: isLoading,
            isInProgress: isInProgress,
            isNew: isNew,
            isCompleted: isCompleted,
            isCurrentEpisode: isCurrentEpisode,
            progressFraction: progressFraction,
            onPlayPause: onPlayPause,
            onTap: onTap,
            actionButtons: actionButtons,
          ),
        ),
      ),
    );
  }

  group('EpisodeCard', () {
    testWidgets('number label takes the top line; date joins the pill', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildSubject(numberLabel: '#12', dateLabel: 'Mar 22'),
      );
      final number = tester.getRect(find.text('#12'));
      final date = tester.getRect(find.text('Mar 22'));
      final pill = tester.getRect(find.text('33m'));
      check(
        number.top,
      ).isLessThan(tester.getRect(find.text('Test Episode')).top);
      check(date.center.dy).isCloseTo(pill.center.dy, 1);
      check(pill.right).isLessThan(date.left);
    });

    group('action buttons', () {
      const actionKey = Key('action');
      const action = SizedBox(key: actionKey, width: 44, height: 44);
      const button = SizedBox(width: 44, height: 44);

      Future<Rect> actionRect(
        WidgetTester tester, {
        String pillLabel = '33m',
        String? numberLabel = '#1',
        String date = 'Mar 22',
      }) async {
        await tester.pumpWidget(
          buildSubject(
            numberLabel: numberLabel,
            pillLabel: pillLabel,
            dateLabel: date,
            actionButtons: const [action],
          ),
        );
        return tester.getRect(find.byKey(actionKey));
      }

      void useWidth(WidgetTester tester, double width) {
        tester.view
          ..physicalSize = Size(width, 800)
          ..devicePixelRatio = 1;
        // The test view outlives the test; without a reset the next test
        // inherits this surface and its result depends on the run order.
        addTearDown(tester.view.reset);
      }

      testWidgets('stay put whatever the pill says', (tester) async {
        useWidth(tester, 375);
        final short = await actionRect(tester, pillLabel: '8m');
        final long = await actionRect(tester, pillLabel: '1h 58m left');
        check(long.left).isCloseTo(short.left, 0.5);
      });

      testWidgets('stay put with or without a date', (tester) async {
        useWidth(tester, 375);
        final withDate = await actionRect(tester, date: 'Dec 28, 2025');
        final without = await actionRect(tester, numberLabel: null);
        check(without.left).isCloseTo(withDate.left, 0.5);
      });

      testWidgets('end at the right edge on a phone', (tester) async {
        useWidth(tester, 375);
        final rect = await actionRect(tester);
        check(375 - rect.right).isLessThan(Spacing.xl);
      });

      testWidgets('stop short of the far edge on a wide screen', (
        tester,
      ) async {
        useWidth(tester, 1024);
        final rect = await actionRect(tester);
        check(rect.right).isLessThan(1024 / 2 + Spacing.xl);
      });

      testWidgets('a short pill leaves the date all the room up to the '
          'buttons', (tester) async {
        useWidth(tester, 375);
        await tester.pumpWidget(
          buildSubject(
            numberLabel: '#1',
            pillLabel: '8m',
            dateLabel: 'Dec 28, 2025',
            actionButtons: const [action, button, button],
          ),
        );
        // The test font sets the date wider than the row has room for, so
        // it ellipsizes: it must reach the buttons rather than stop at a
        // fixed share with room left over.
        final date = tester.getRect(find.text('Dec 28, 2025'));
        final firstButton = tester.getRect(find.byKey(actionKey));
        check(date.right).isCloseTo(firstButton.left - Spacing.sm, 1);
      });

      testWidgets('a long pill gives way to the buttons on a wide screen', (
        tester,
      ) async {
        useWidth(tester, 1024);
        await tester.pumpWidget(
          buildSubject(
            numberLabel: '#1',
            pillLabel: 'A pill label far longer than any duration or state',
            dateLabel: 'Dec 28, 2025',
            actionButtons: const [button, button, action],
          ),
        );
        check(tester.takeException()).isNull();
        check(
          tester.getRect(find.byKey(actionKey)).right,
        ).isLessThan(1024 / 2 + Spacing.xl);
      });

      testWidgets('do not overflow on a narrow phone', (tester) async {
        // iPhone SE, the narrowest iOS 16 screen, in logical pixels.
        useWidth(tester, 375);
        await tester.pumpWidget(
          buildSubject(
            numberLabel: '#1',
            pillLabel: '1h 58m left',
            dateLabel: 'Dec 28, 2025',
            actionButtons: const [button, button, button],
          ),
        );
        check(tester.takeException()).isNull();
      });
    });

    testWidgets('renders title, pill, and date separately', (tester) async {
      await tester.pumpWidget(
        buildSubject(
          title: 'My Episode',
          pillLabel: '45m',
          dateLabel: 'Mar 22',
        ),
      );
      check(find.text('My Episode').evaluate().length).equals(1);
      check(find.text('45m').evaluate().length).equals(1);
      check(find.text('Mar 22').evaluate().length).equals(1);
    });

    testWidgets('omits date text when dateLabel is null', (tester) async {
      await tester.pumpWidget(buildSubject(dateLabel: null));
      check(find.text('Apr 29').evaluate().length).equals(0);
    });

    testWidgets('not played pill: play glyph, no progress line', (
      tester,
    ) async {
      await tester.pumpWidget(buildSubject());
      check(find.byIcon(Icons.play_arrow_rounded).evaluate().length).equals(1);
      check(find.byType(ProgressLine).evaluate().length).equals(0);
    });

    testWidgets('completed: check glyph and a full progress line', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildSubject(
          pillLabel: 'Completed',
          isCompleted: true,
          isInProgress: false,
          progressFraction: 0.99,
        ),
      );
      check(find.byIcon(Icons.check_rounded).evaluate().length).equals(1);
      check(find.text('Completed').evaluate().length).equals(1);
      final line = find.byType(ProgressLine);
      final fill = find.byKey(ProgressLine.fillKey);
      check(tester.getSize(fill).width).equals(tester.getSize(line).width);
      // Finished rows recede: the line uses the neutral fill, not accent.
      check(tester.widget<ProgressLine>(line).completed).isTrue();
      check(
        tester.widget<ColoredBox>(fill).color,
      ).equals(AppColors.light.inkTertiary);
    });

    testWidgets('playing: pause glyph, progress on the bottom edge', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildSubject(
          pillLabel: '12m left',
          isPlaying: true,
          isInProgress: true,
          progressFraction: 0.4,
        ),
      );
      check(find.byIcon(Icons.pause_rounded).evaluate().length).equals(1);
      check(find.byType(CircularProgressIndicator).evaluate().length).equals(0);
      final line = tester.widget<ProgressLine>(find.byType(ProgressLine));
      check(line.fraction).equals(0.4);
      final cardRect = tester.getRect(find.byType(EpisodeCard));
      final lineRect = tester.getRect(find.byType(ProgressLine));
      check(lineRect.bottom).equals(cardRect.bottom);
      // Inset like the row text rather than running edge to edge.
      check(lineRect.left).equals(cardRect.left + Spacing.screenHorizontal);
      check(lineRect.right).equals(cardRect.right - Spacing.screenHorizontal);
    });

    testWidgets('in-progress paused: play glyph and progress line', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildSubject(
          pillLabel: '12m left',
          isInProgress: true,
          progressFraction: 0.4,
        ),
      );
      check(find.byIcon(Icons.play_arrow_rounded).evaluate().length).equals(1);
      check(find.byType(ProgressLine).evaluate().length).equals(1);
      final fill = tester.widget<ColoredBox>(find.byKey(ProgressLine.fillKey));
      check(fill.color).equals(AppColors.light.accent);
    });

    testWidgets('height follows the content, leaving no gap', (tester) async {
      await tester.pumpWidget(buildSubject(title: 'Short'));
      final shortHeight = tester.getSize(find.byType(EpisodeCard)).height;
      await tester.pumpWidget(
        buildSubject(
          title: 'Short',
          description: 'A description that takes up a line of its own',
        ),
      );
      final withDescription = tester.getSize(find.byType(EpisodeCard)).height;
      check(shortHeight).isLessThan(withDescription);

      // The action row follows the text directly.
      final titleBottom = tester.getBottomLeft(find.text('Short')).dy;
      final pillTop = tester.getTopLeft(find.byType(EpisodePlayPill)).dy;
      check(pillTop - titleBottom).isLessThan(48);
    });

    testWidgets('loading pill: indeterminate spinner', (tester) async {
      await tester.pumpWidget(buildSubject(isLoading: true));
      final spinner = tester.widget<CircularProgressIndicator>(
        find.byType(CircularProgressIndicator),
      );
      check(spinner.value).isNull();
    });

    testWidgets('new episodes get an accent dot before the date', (
      tester,
    ) async {
      await tester.pumpWidget(buildSubject(isNew: true));
      final dot = find.byKey(EpisodeCard.newDotKey);
      check(dot.evaluate().length).equals(1);
      final decoration =
          tester.widget<DecoratedBox>(dot).decoration as BoxDecoration;
      check(decoration.color).equals(AppColors.light.accent);
      check(
        tester.getCenter(dot).dx,
      ).isLessThan(tester.getTopLeft(find.text('Apr 29')).dx);
    });

    testWidgets('no dot when the episode is not new', (tester) async {
      await tester.pumpWidget(buildSubject());
      check(find.byKey(EpisodeCard.newDotKey).evaluate()).isEmpty();
    });

    testWidgets('date sits above a three-line title', (tester) async {
      await tester.pumpWidget(buildSubject(title: 'My Episode'));
      check(
        tester.getTopLeft(find.text('Apr 29')).dy,
      ).isLessThan(tester.getTopLeft(find.text('My Episode')).dy);
      final title = tester.widget<Text>(find.text('My Episode'));
      check(title.maxLines).equals(3);
      check(title.style?.color).equals(AppColors.light.ink);
    });

    testWidgets('played episodes fade the title and artwork', (tester) async {
      await tester.pumpWidget(
        buildSubject(
          isCompleted: true,
          thumbnailUrl: 'https://example.com/art.jpg',
        ),
      );
      final title = tester.widget<Text>(find.text('Test Episode'));
      check(title.style?.color).equals(AppColors.light.inkTertiary);
      final artwork = tester.widget<Opacity>(
        find.ancestor(
          of: find.byType(ArtworkImage),
          matching: find.byType(Opacity),
        ),
      );
      check(artwork.opacity).isLessThan(1);
    });

    testWidgets('the playing episode title uses the accent', (tester) async {
      await tester.pumpWidget(buildSubject(isCurrentEpisode: true));
      final title = tester.widget<Text>(find.text('Test Episode'));
      check(title.style?.color).equals(AppColors.light.accent);
    });

    testWidgets('fires onPlayPause when pill tapped', (tester) async {
      var tapped = false;
      await tester.pumpWidget(buildSubject(onPlayPause: () => tapped = true));
      await tester.tap(find.byType(EpisodePlayPill));
      check(tapped).isTrue();
    });

    testWidgets('fires onTap when card body tapped', (tester) async {
      var tapped = false;
      await tester.pumpWidget(buildSubject(onTap: () => tapped = true));
      await tester.tap(find.text('Test Episode'));
      check(tapped).isTrue();
    });

    testWidgets('renders description when provided', (tester) async {
      await tester.pumpWidget(
        buildSubject(description: 'This is a test description'),
      );
      check(
        find.text('This is a test description').evaluate().length,
      ).equals(1);
    });

    testWidgets('description preview drops decorative rules', (tester) async {
      await tester.pumpWidget(
        buildSubject(
          description: '<p><b>::::::: Today :::::::</b></p><p>The story</p>',
        ),
      );
      check(find.text('Today The story').evaluate().length).equals(1);
    });

    testWidgets('rows end in a hairline starting at the text', (tester) async {
      await tester.pumpWidget(buildSubject());
      final divider = tester.widget<Divider>(find.byType(Divider));
      check(divider.color).equals(AppColors.light.hairline);
      check(divider.indent).equals(Spacing.screenHorizontal);
      check(
        tester.getTopLeft(find.text('Test Episode')).dx,
      ).equals(Spacing.screenHorizontal);
    });

    testWidgets('decodes thumbnail at display size to stay in memory cache', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildSubject(thumbnailUrl: 'https://example.com/art.jpg'),
      );

      final image = tester.widget<ExtendedImage>(find.byType(ExtendedImage));
      final expectedWidth = (56 * tester.view.devicePixelRatio).round();
      check(image.image).isA<ExtendedResizeImage>()
        ..has((it) => it.width, 'width').equals(expectedWidth)
        // Height stays null so non-square artwork keeps its aspect ratio.
        ..has((it) => it.height, 'height').isNull();
    });
  });
}
