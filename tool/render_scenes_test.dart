// Renders every scene, shot and vignette to PNG, to look at without playing.
// Not part of the suite (`flutter test` only runs test/):
//
//   flutter test tool/render_scenes_test.dart --dart-define=OUT=<folder>
//
// Add --dart-define=ONLY=<text> to render only the pictures whose names
// contain it, such as ONLY=reception or ONLY=vignette.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luncheon_crawler/game/story.dart';
import 'package:luncheon_crawler/ui/office_scene.dart';

const out = String.fromEnvironment('OUT');
const only = String.fromEnvironment('ONLY');

Future<void> font(String family, List<String> files) async {
  final loader = FontLoader(family);
  for (final f in files) {
    final bytes = File(f).readAsBytesSync();
    loader.addFont(Future.value(ByteData.sublistView(bytes)));
  }
  await loader.load();
}

void main() {
  setUpAll(() async {
    await font('YoungSerif', ['assets/fonts/YoungSerif-Regular.ttf']);
    await font('LibreBaskerville', [
      'assets/fonts/LibreBaskerville.ttf',
      'assets/fonts/LibreBaskerville-Italic.ttf',
    ]);
    await font('CourierPrime', [
      'assets/fonts/CourierPrime-Regular.ttf',
      'assets/fonts/CourierPrime-Bold.ttf',
      'assets/fonts/CourierPrime-Italic.ttf',
    ]);
    // Signs in the scenes are set in Roboto, which ships with Flutter.
    final root = Platform.environment['FLUTTER_ROOT'] ?? '';
    final sdk = '$root/bin/cache/artifacts/material_fonts';
    if (!File('$sdk/roboto-regular.ttf').existsSync()) {
      debugPrint('Roboto not found under FLUTTER_ROOT; signs render as boxes.');
      return;
    }
    await font('Roboto', [
      '$sdk/roboto-regular.ttf',
      '$sdk/roboto-medium.ttf',
      '$sdk/roboto-bold.ttf',
      '$sdk/roboto-black.ttf',
    ]);
  });

  Future<void> shoot(
    WidgetTester tester,
    String name,
    Widget child, {
    double width = 780,
  }) async {
    if (only.isNotEmpty && !name.contains(only)) return;
    final key = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Align(
          alignment: Alignment.topLeft,
          child: RepaintBoundary(
            key: key,
            child: SizedBox(width: width, child: child),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 1400));
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 1.5);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      File('$out/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
    });
  }

  testWidgets('render', (tester) async {
    CutoutMotion.enabled.value = false;
    tester.view.physicalSize = const Size(1600, 1200);
    tester.view.devicePixelRatio = 1;
    final rooms = {
      'reception': ('marlene', 'EMPLOYEES MUST BE ACCOMPANIED BY EMPLOYEES', 1),
      'it': ('gary', 'HAVE YOU TRIED LOWERING YOUR EXPECTATIONS?', 1),
      'accounting': (
        'judy',
        'THE ANSWER IS IN THE FILE. THE FILE IS IN THE OTHER FILE.',
        2,
      ),
      'strategy': ('priya', 'EVERY VOICE MATTERS. SUBMIT IN WRITING.', 3),
    };
    for (final MapEntry(key: scene, value: (npc, sign, day)) in rooms.entries) {
      await shoot(
        tester,
        'room-$scene',
        OfficeScene(scene: scene, cast: [npc], sign: sign, day: day),
      );
      await shoot(
        tester,
        'room-$scene-wide',
        OfficeScene(
          scene: scene,
          cast: [npc],
          sign: sign,
          day: day,
          framing: Framing.wide,
        ),
      );
      await shoot(
        tester,
        'close-$scene',
        OfficeScene(
          scene: scene,
          cast: [npc],
          sign: sign,
          day: day,
          expression: EmployeeExpression.amused,
          shot: Shot(Framing.close, npc),
        ),
      );
      for (final prop in sceneProps[scene]!) {
        await shoot(
          tester,
          'insert-$scene-$prop',
          OfficeScene(
            scene: scene,
            cast: [npc],
            sign: sign,
            day: day,
            shot: Shot(Framing.insert, prop),
          ),
        );
      }
      await shoot(
        tester,
        'phone-$scene',
        OfficeScene(scene: scene, cast: [npc], sign: sign, day: day),
        width: 340,
      );
    }
    const all = ['priya', 'marlene', 'gary', 'judy', 'keith'];
    for (final scene in ['conference', 'conference_call', 'whiteboard']) {
      await shoot(
        tester,
        'room-$scene',
        OfficeScene(
          scene: scene,
          cast: scene == 'whiteboard' ? const [] : all,
          sign: scene == 'whiteboard'
              ? 'LUNCHEON STATUS'
              : 'WELCOME TO LUNCH! ATTENDANCE IS BEING RECORDED',
          day: 3,
          framing: Framing.wide,
        ),
      );
    }
    await shoot(
      tester,
      'insert-call-screen',
      const OfficeScene(
        scene: 'conference_call',
        cast: all,
        sign: 'X',
        day: 3,
        framing: Framing.wide,
        shot: Shot(Framing.insert, 'screen'),
      ),
    );
    await shoot(
      tester,
      'close-call-gary',
      const OfficeScene(
        scene: 'conference_call',
        cast: all,
        sign: 'X',
        day: 3,
        framing: Framing.wide,
        reactions: {'gary': EmployeeExpression.dismayed},
        shot: Shot(Framing.close, 'gary'),
      ),
    );
    await shoot(
      tester,
      'close-call-keith',
      const OfficeScene(
        scene: 'conference_call',
        cast: all,
        sign: 'X',
        day: 3,
        framing: Framing.wide,
        reactions: {'keith': EmployeeExpression.amused},
        shot: Shot(Framing.close, 'keith'),
      ),
    );
    for (final v in vignettes) {
      await shoot(tester, 'vignette-$v', VignetteScene(scene: v), width: 420);
      await shoot(
        tester,
        'vignette-phone-$v',
        VignetteScene(scene: v),
        width: 320,
      );
    }
    for (final npc in all) {
      await shoot(
        tester,
        'portrait-$npc',
        SizedBox(height: 120, child: EmployeePortrait(npc: npc)),
        width: 90,
      );
    }
  });
}
