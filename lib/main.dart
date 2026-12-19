import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app.dart';
import 'game/controller.dart';
import 'game/engine.dart';
import 'game/save_store.dart';
import 'game/story.dart';
import 'ui/theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const _Bootstrap());
}

class _Bootstrap extends StatefulWidget {
  const _Bootstrap();
  @override
  State<_Bootstrap> createState() => _BootstrapState();
}

class _BootstrapState extends State<_Bootstrap> {
  late Future<GameController> loading = _load();
  GameController? controller;

  Future<GameController> _load() async {
    final story = Story.decode(
      await rootBundle.loadString('assets/story/week_one.json'),
    );
    final next = GameController(GameEngine(story), PreferencesSaveStore());
    await next.load();
    if (!mounted) {
      next.dispose();
      throw StateError('App closed during loading.');
    }
    controller = next;
    return next;
  }

  @override
  void dispose() {
    controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<GameController>(
    future: loading,
    builder: (context, snapshot) {
      if (snapshot.hasData) return LuncheonApp(controller: snapshot.data!);
      return MaterialApp(
        theme: appTheme(),
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          body: Center(
            child: snapshot.hasError
                ? Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'The onboarding packet could not be loaded.',
                        ),
                        const SizedBox(height: 16),
                        FilledButton(
                          onPressed: () => setState(() => loading = _load()),
                          child: const Text('Try again'),
                        ),
                      ],
                    ),
                  )
                : const CircularProgressIndicator(),
          ),
        ),
      );
    },
  );
}
