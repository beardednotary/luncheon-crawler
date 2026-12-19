import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luncheon_crawler/app.dart';
import 'package:luncheon_crawler/game/controller.dart';
import 'package:luncheon_crawler/game/engine.dart';
import 'package:luncheon_crawler/game/story.dart';
import 'package:luncheon_crawler/ui/creation_screen.dart';
import 'package:luncheon_crawler/ui/office_scene.dart';
import 'package:luncheon_crawler/ui/personnel_components.dart';
import 'package:luncheon_crawler/ui/theme.dart';

import 'support.dart';

void main() {
  // The cut-paper scenes loop forever; pumpAndSettle needs them still.
  CutoutMotion.enabled.value = false;

  Future<GameController> setup(WidgetTester tester, Size size) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final controller = GameController(
      GameEngine(loadStory(), rollD20: () => 20),
      MemoryStore(),
    );
    await controller.load();
    addTearDown(controller.dispose);
    await tester.pumpWidget(LuncheonApp(controller: controller));
    return controller;
  }

  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  testWidgets(
    'phone: create employee, complete Monday, inspect file, cancel reset',
    (tester) async {
      final controller = await setup(tester, const Size(390, 844));
      final start = find.widgetWithText(FilledButton, 'Report for duty');
      expect(tester.widget<FilledButton>(start).onPressed, isNull);
      await tester.enterText(find.byType(TextField), 'Alex');
      for (final attribute in Attribute.values) {
        await tapVisible(tester, find.byTooltip('Increase ${attribute.label}'));
      }
      await tapVisible(tester, start);
      expect(find.text('The Keeper of Credentials'), findsOneWidget);
      await tapVisible(
        tester,
        find.text('Ask about a temporary visitor badge.'),
      );
      expect(find.text('Consultant. Technically.'), findsOneWidget);
      await tapVisible(tester, find.text('On to Gary'));
      await tapVisible(tester, find.text('Explain the circular dependency.'));
      await tapVisible(tester, find.text('On to Judy'));
      await tapVisible(
        tester,
        find.text('Ask Judy to teach you the correct procedure.'),
      );
      await tapVisible(tester, find.text('Clock out · Read your report'));
      expect(find.text('Congratulations.\nStill employed.'), findsOneWidget);
      expect(controller.state!.complete, isTrue);
      expect(controller.state!.trust['judy'], 2);
      await tapVisible(tester, find.text('Personnel file'));
      expect(find.text('Your permanent record.'), findsOneWidget);
      expect(find.text('Institutional Ally'), findsOneWidget);
      await tapVisible(tester, find.byTooltip('Employee menu'));
      await tapVisible(tester, find.text('Start a new career'));
      await tapVisible(tester, find.text('Keep my career'));
      expect(controller.state!.complete, isTrue);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'mobile intake keeps skills and action reachable with stable draft allocation',
    (tester) async {
      await setup(tester, const Size(390, 844));
      final action = find.widgetWithText(FilledButton, 'Report for duty');
      final originalActionPosition = tester.getCenter(action);
      // Even with Flutter's unusually wide test font, one short scroll reaches
      // all four skills without displacing the primary action.
      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, -200),
      );
      await tester.pumpAndSettle();
      expect(
        tester.getBottomRight(find.byType(AttributeAllocationRow).last).dy,
        lessThan(tester.getTopLeft(action).dy),
      );
      for (final label in ['Increase Wits', 'Decrease Wits']) {
        final size = tester.getSize(find.byTooltip(label));
        expect(size.width, greaterThanOrEqualTo(48));
        expect(size.height, greaterThanOrEqualTo(48));
      }
      await tester.enterText(find.byType(TextField), 'Alex');
      await tapVisible(tester, find.byTooltip('Increase Wits'));
      await tapVisible(tester, find.byTooltip('Increase Wits'));
      expect(find.text('Process analyst'), findsOneWidget);
      expect(
        tester
            .widget<IconButton>(
              find.byWidgetPredicate(
                (widget) =>
                    widget is IconButton && widget.tooltip == 'Increase Wits',
              ),
            )
            .onPressed,
        isNull,
      );
      await tapVisible(tester, find.byTooltip('Increase Charm'));
      await tapVisible(tester, find.byTooltip('Increase Charm'));
      expect(find.text('Cross-functional hire'), findsOneWidget);
      expect(tester.widget<FilledButton>(action).onPressed, isNotNull);
      expect(
        tester
            .widget<EmployeePortrait>(find.byType(EmployeePortrait))
            .expression,
        EmployeeExpression.amused,
      );
      await tapVisible(tester, find.byTooltip('Decrease Wits'));
      expect(tester.widget<FilledButton>(action).onPressed, isNull);
      expect(find.text('Office diplomat'), findsOneWidget);
      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, -350),
      );
      await tester.pumpAndSettle();
      expect(tester.getCenter(action), originalActionPosition);
      tester.view.physicalSize = const Size(1200, 1000);
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        'Alex',
      );
      expect(
        tester.widget<EmployeeBadge>(find.byType(EmployeeBadge)).classification,
        'Office diplomat',
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('mobile keyboard leaves intake scrollable and submit reachable', (
    tester,
  ) async {
    await setup(tester, const Size(390, 844));
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    addTearDown(tester.view.resetViewInsets);
    await tester.tap(find.byType(TextField));
    await tester.enterText(find.byType(TextField), 'Alex');
    await tester.pumpAndSettle();
    final action = find.widgetWithText(FilledButton, 'Report for duty');
    expect(tester.getBottomRight(action).dy, lessThanOrEqualTo(544));
    await tapVisible(tester, find.byTooltip('Increase Grit'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('reduced motion disables allocation transitions', (tester) async {
    final controller = await setup(tester, const Size(390, 844));
    await tester.pumpWidget(
      MaterialApp(
        theme: appTheme(),
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(390, 844),
            disableAnimations: true,
          ),
          child: GameShell(controller: controller),
        ),
      ),
    );
    await tapVisible(tester, find.byTooltip('Increase Wits'));
    for (final widget in tester.widgetList<AnimatedContainer>(
      find.descendant(
        of: find.byType(AttributeAllocationRow),
        matching: find.byType(AnimatedContainer),
      ),
    )) {
      expect(widget.duration, Duration.zero);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('desktop: layout, handbook and debug inspector work', (
    tester,
  ) async {
    final controller = await setup(tester, const Size(1440, 1000));
    await controller.start('Long Employee Name', balanced());
    await tester.pumpAndSettle();
    expect(find.text('Current assignment'), findsOneWidget);
    await tapVisible(tester, find.byTooltip('Employee menu'));
    await tapVisible(tester, find.text('Employee handbook'));
    expect(find.text('The unofficial handbook'), findsOneWidget);
    await tapVisible(tester, find.text('Noted. Allegedly.'));
    await tapVisible(tester, find.byTooltip('Employee menu'));
    await tapVisible(tester, find.text('Developer inspector'));
    await tapVisible(tester, find.text('Deplete Energy'));
    expect(controller.state!.energy, 0);
    await tapVisible(tester, find.text('Back to work'));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'narrow phone and large text remain scrollable without overflow',
    (tester) async {
      final controller = await setup(tester, const Size(320, 740));
      await tester.pumpWidget(
        MaterialApp(
          theme: appTheme(),
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(320, 740),
              textScaler: TextScaler.linear(1.5),
            ),
            child: GameShell(controller: controller),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await controller.start('A very long employee name here', balanced());
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.text('Sit down. Become someone else\'s problem.'),
      );
      expect(tester.takeException(), isNull);
      await controller.choose('wait_patiently');
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await controller.advance();
      await controller.choose('paper_alternative');
      await controller.advance();
      await controller.choose('challenge_paperwork');
      await controller.advance();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );
}
