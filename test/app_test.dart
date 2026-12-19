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

  // How far down the page the player is.
  double scrolled(WidgetTester tester) => tester
      .state<ScrollableState>(
        find
            .descendant(
              of: find.byType(SingleChildScrollView),
              matching: find.byType(Scrollable),
            )
            .first,
      )
      .position
      .pixels;

  testWidgets(
    'phone: complete Monday to Wednesday, inspect file, cancel reset',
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
      // The camera cuts to Marlene for the punchline, in the same frame.
      final cut = tester.widget<OfficeScene>(find.byType(OfficeScene));
      expect(cut.shot, const Shot(Framing.close, 'marlene'));
      expect(cut.framing, Framing.standard);
      // On the way to IT, the player passes the copier.
      expect(find.byType(VignetteScene), findsOneWidget);
      expect(find.text('Second floor, outside IT.'), findsOneWidget);
      await tapVisible(tester, find.text('On to Gary'));
      expect(tester.widget<OfficeScene>(find.byType(OfficeScene)).shot, isNull);
      expect(find.byType(VignetteScene), findsNothing);
      await tapVisible(tester, find.text('Explain the circular dependency.'));
      await tapVisible(tester, find.text('On to Judy'));
      await tapVisible(
        tester,
        find.text('Ask Judy to teach you the correct procedure.'),
      );
      await tapVisible(tester, find.text('Clock out · Read your report'));
      expect(find.text('Congratulations.\nStill employed.'), findsOneWidget);
      expect(controller.state!.dayComplete, isTrue);
      expect(controller.state!.trust['judy'], 2);
      final energyAfterMonday = controller.state!.energy;
      expect(
        find.text('Energy remaining: $energyAfterMonday/10'),
        findsOneWidget,
      );

      expect(find.text('Quick sync re: your onboarding'), findsOneWidget);
      expect(find.text('End of the playable week, so far'), findsNothing);

      // Tuesday. Judy's Monday trust opens her one locked choice.
      await tapVisible(tester, find.text('Start Tuesday'));
      // The report was scrolled to its button; the new day starts at the top.
      expect(scrolled(tester), 0);
      expect(controller.state!.energy, 10);
      expect(find.text('Tuesday · Other duties as assigned'), findsOneWidget);
      expect(find.text('ENCOUNTER 01 / 04'), findsOneWidget);
      await tapVisible(
        tester,
        find.text('Nod like you know exactly what it means.'),
      );
      await tapVisible(tester, find.text('On to Gary'));
      // No favor is owed on this path, so settling one is locked.
      expect(
        find.text('Not available · Only if Gary did you a favor yesterday.'),
        findsOneWidget,
      );
      await tapVisible(tester, find.text('Settle yesterday’s favor first.'));
      expect(controller.state!.pending, isNull);
      await tapVisible(tester, find.text('Ask to see the server closet.'));
      await tapVisible(tester, find.text('On to Judy'));
      await tapVisible(
        tester,
        find.text('Ask Judy to tell you the whole story.'),
      );
      expect(controller.state!.flags, contains('judy_confidant'));
      await tapVisible(tester, find.text('On to Marlene'));
      await tapVisible(
        tester,
        find.text('Water it properly, and repot it while you’re at it.'),
      );
      await tapVisible(tester, find.text('Clock out · Read your report'));
      expect(find.text('Two days in.\nStill employed.'), findsOneWidget);
      expect(find.text('Day 2 performance summary'), findsOneWidget);
      // Wednesday arrives as an invitation.
      expect(find.text('Mandatory Voluntary Luncheon'), findsOneWidget);
      expect(
        find.text('Accepted on your behalf'.toUpperCase()),
        findsOneWidget,
      );
      expect(find.text('End of the playable week, so far'), findsNothing);

      // Wednesday. Knowing the fern's story opens a card of its own.
      await tapVisible(tester, find.text('Start Wednesday'));
      expect(scrolled(tester), 0);
      expect(
        find.text('Wednesday · The mandatory voluntary luncheon'),
        findsOneWidget,
      );
      expect(find.text('ENCOUNTER 01 / 05'), findsOneWidget);
      await tapVisible(
        tester,
        find.text('Write down THE FERN. You have a story now.'),
      );
      await tapVisible(tester, find.text('Check your messages'));
      // Choosing what to fix first is a decision, not a check.
      expect(find.text('No check · Your call'), findsNWidgets(3));
      await tapVisible(
        tester,
        find.text('Take the projector. Go and see Gary.'),
      );
      await tapVisible(tester, find.text('On to Gary'));
      expect(find.text('ENCOUNTER 03 / 05'), findsOneWidget);
      await tapVisible(
        tester,
        find.text('Ask Gary to try turning it off and on again.'),
      );
      await tapVisible(tester, find.text('On to the luncheon'));
      await tapVisible(
        tester,
        find.text(
          'Give your turn to Marlene. Twenty-five years deserves more than '
          'a pause.',
        ),
      );
      expect(controller.state!.flags, contains('celebrated_marlene'));
      await tapVisible(tester, find.text('On to Keith'));
      await tapVisible(
        tester,
        find.text(
          'Mention that Keith’s background looks a lot like the lobby.',
        ),
      );
      expect(controller.state!.flags, contains('keith_in_building'));
      await tapVisible(tester, find.text('Clock out · Read your report'));
      expect(find.text('Lunch survived.\nStill employed.'), findsOneWidget);
      expect(find.text('Day 3 performance summary'), findsOneWidget);
      expect(find.text('Synergy Initiative: Kickoff'), findsOneWidget);
      expect(find.text('End of the playable week, so far'), findsOneWidget);
      expect(controller.state!.complete, isTrue);
      await tapVisible(tester, find.text('Personnel file'));
      expect(find.text('Your permanent record.'), findsOneWidget);
      expect(find.text('Institutional Ally'), findsOneWidget);
      expect(find.text('Root Cause Analysis'), findsOneWidget);
      expect(find.text('Off, and On Again'), findsOneWidget);
      // Only people you have met are listed; by now that includes Keith.
      expect(find.text('Priya'), findsOneWidget);
      expect(find.text('Keith'), findsOneWidget);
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
      await controller.beginDay();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      for (final id in [
        'visitor_log',
        'read_logs',
        'ask_plainly',
        'write_procedure',
      ]) {
        await controller.choose(id);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await controller.advance();
      }
      await tester.pumpAndSettle();
      expect(controller.state!.dayComplete, isTrue);
      expect(tester.takeException(), isNull);
      await controller.beginDay();
      // Doing every errand leaves too little energy to volunteer for more.
      for (final id in ['invent_fact', 'take_food', 'food_and_more']) {
        await controller.choose(id);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await controller.advance();
      }
      await controller.choose('share_card');
      await controller.advance();
      await tester.pumpAndSettle();
      expect(controller.state!.energy, lessThan(4));
      await tester.ensureVisible(
        find.text(
          'Not available · Needs 4 Energy. You are running on napkins.',
        ),
      );
      expect(tester.takeException(), isNull);
      await controller.choose('volunteer');
      expect(controller.state!.pending, isNull);
      await controller.choose('hold_still');
      await controller.advance();
      await tester.pumpAndSettle();
      expect(controller.state!.complete, isTrue);
      expect(tester.takeException(), isNull);
    },
  );
}
