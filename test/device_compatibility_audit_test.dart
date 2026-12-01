// Repeatable device-layout audit. Audio platform calls are mocked; hardware is not tested.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:kids_toybox/core/audio/audio_manager.dart';
import 'package:kids_toybox/core/data/player_data_manager.dart';
import 'package:kids_toybox/core/theme/kids_theme.dart';
import 'package:kids_toybox/lobby/lobby_screen.dart';
import 'package:kids_toybox/games/balloon_pop/balloon_pop_game.dart';
import 'package:kids_toybox/games/block_builder/block_builder_game.dart';
import 'package:kids_toybox/games/brick_breaker/brick_breaker_game.dart';
import 'package:kids_toybox/games/bubble_pop/bubble_pop_game.dart';
import 'package:kids_toybox/games/car_builder/car_builder_game.dart';
import 'package:kids_toybox/games/car_wash/car_wash_game.dart';
import 'package:kids_toybox/games/claw_machine/claw_machine_game.dart';
import 'package:kids_toybox/games/color_mixing/color_mixing_game.dart';
import 'package:kids_toybox/games/connect_dots/connect_dots_game.dart';
import 'package:kids_toybox/games/cooking/cooking_game.dart';
import 'package:kids_toybox/games/cotton_candy/cotton_candy_game.dart';
import 'package:kids_toybox/games/decalcomania/decalcomania_game.dart';
import 'package:kids_toybox/games/dino_jump/dino_jump_game.dart';
import 'package:kids_toybox/games/egg_surprise/egg_surprise_game.dart';
import 'package:kids_toybox/games/feed_animals/feed_animals_game.dart';
import 'package:kids_toybox/games/firefighter/firefighter_game.dart';
import 'package:kids_toybox/games/fishing_game/fishing_game_game.dart';
import 'package:kids_toybox/games/fossil_dig/fossil_dig_game.dart';
import 'package:kids_toybox/games/fruit_slicer/fruit_slicer_game.dart';
import 'package:kids_toybox/games/hidden_object/hidden_object_game.dart';
import 'package:kids_toybox/games/ice_cream_tower/ice_cream_tower_game.dart';
import 'package:kids_toybox/games/jigsaw_puzzle/jigsaw_puzzle_game.dart';
import 'package:kids_toybox/games/maze_escape/maze_escape_game.dart';
import 'package:kids_toybox/games/memory_match/memory_match_game.dart';
import 'package:kids_toybox/games/mini_racing/mini_racing_game.dart';
import 'package:kids_toybox/games/pacman/pacman_game.dart';
import 'package:kids_toybox/games/pet_hospital/pet_hospital_game.dart';
import 'package:kids_toybox/games/shape_coloring/shape_coloring_game.dart';
import 'package:kids_toybox/games/shape_sorting/shape_sorting_game.dart';
import 'package:kids_toybox/games/slide_puzzle/slide_puzzle_game.dart';
import 'package:kids_toybox/games/snake/snake_game.dart';
import 'package:kids_toybox/games/spot_difference/spot_difference_game.dart';
import 'package:kids_toybox/games/tooth_brushing/tooth_brushing_game.dart';
import 'package:kids_toybox/games/tower_builder/tower_builder_game.dart';
import 'package:kids_toybox/games/tracing/tracing_game.dart';
import 'package:kids_toybox/games/whack_a_mole/whack_a_mole_game.dart';
import 'package:kids_toybox/games/xylophone/xylophone_game.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final results = <Map<String, Object?>>[];
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(
    const MethodChannel('xyz.luan/audioplayers.global'),
    (_) async => 1,
  );
  messenger.setMockMethodCallHandler(
    const MethodChannel('xyz.luan/audioplayers.global/events'),
    (_) async => null,
  );
  messenger.setMockMethodCallHandler(
    const MethodChannel('xyz.luan/audioplayers'),
    (call) async {
      if (call.method == 'create') {
        final id = (call.arguments as Map)['playerId'];
        messenger.setMockMethodCallHandler(
          MethodChannel('xyz.luan/audioplayers/events/$id'),
          (_) async => null,
        );
      }
      return 1;
    },
  );
  late Directory hiveDir;
  setUpAll(() async {
    hiveDir = Directory.systemTemp.createTempSync('kids-device-audit-');
    Hive.init(hiveDir.path);
    await Hive.openBox('high_scores_box');
    await PlayerDataManager.instance.init();
    GoogleFonts.config.allowRuntimeFetching = false;
    final font = FontLoader('Jua')
      ..addFont(rootBundle.load('assets/fonts/Jua-Regular.ttf'));
    await font.load();
    if (AudioManager.instance.soundEnabled) AudioManager.instance.toggleSound();
  });
  tearDownAll(() async {
    // Test-only Hive files stay in the temporary directory; the test process releases them.
    Directory('build/device_audit').createSync(recursive: true);
    File(
      'build/device_audit/layout_results.json',
    ).writeAsStringSync(const JsonEncoder.withIndent('  ').convert(results));
    if (!AudioManager.instance.soundEnabled) {
      AudioManager.instance.toggleSound();
    }
  });

  final games = <String, Widget Function()>{
    'lobby': () => const LobbyScreen(),
    'balloon_pop': () => const BalloonPopGame(),
    'block_builder': () => const BlockBuilderGame(),
    'brick_breaker': () => const BrickBreakerGame(),
    'bubble_pop': () => const BubblePopGame(),
    'car_builder': () => const CarBuilderGame(),
    'car_wash': () => const CarWashGame(),
    'claw_machine': () => const ClawMachineGame(),
    'color_mixing': () => const ColorMixingGame(),
    'connect_dots': () => const ConnectDotsGame(),
    'cooking': () => const CookingGame(),
    'cotton_candy': () => const CottonCandyGame(),
    'decalcomania': () => const DecalcomaniaGame(),
    'dino_jump': () => const DinoJumpGame(),
    'egg_surprise': () => const EggSurpriseGame(),
    'feed_animals': () => const FeedAnimalsGame(),
    'firefighter': () => const FirefighterGame(),
    'fishing_game': () => const FishingGame(),
    'fossil_dig': () => const FossilDigGame(),
    'fruit_slicer': () => const FruitSlicerGame(),
    'hidden_object': () => const HiddenObjectGame(),
    'ice_cream_tower': () => const IceCreamTowerGame(),
    'jigsaw_puzzle': () => const JigsawPuzzleGame(),
    'maze_escape': () => const MazeEscapeGame(),
    'memory_match': () => const MemoryMatchGame(),
    'mini_racing': () => const MiniRacingGame(),
    'pacman': () => const PacmanGame(),
    'pet_hospital': () => const PetHospitalGame(),
    'shape_coloring': () => const ShapeColoringGame(),
    'shape_sorting': () => const ShapeSortingGame(),
    'slide_puzzle': () => const SlidePuzzleGame(),
    'snake': () => const SnakeGame(),
    'spot_difference': () => const SpotDifferenceGame(),
    'tooth_brushing': () => const ToothBrushingGame(),
    'tower_builder': () => const TowerBuilderGame(),
    'tracing': () => const TracingGame(),
    'whack_a_mole': () => const WhackAMoleGame(),
    'xylophone': () => const XylophoneGame(),
  };
  final profiles = <String, Size>{
    'small_320x568': const Size(320, 568),
    'android_360x640': const Size(360, 640),
    'notch_390x844': const Size(390, 844),
    'tablet_600x960': const Size(600, 960),
    'tablet_800x1280': const Size(800, 1280),
    'landscape_1024x768': const Size(1024, 768),
    'split_320x640': const Size(320, 640),
    'short_window_600x400': const Size(600, 400),
    'live_rotate_800x1280': const Size(800, 1280),
  };
  for (final entry in games.entries) {
    testWidgets('device audit ${entry.key}', (tester) async {
      final failures = <String>[];
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      for (final profile in profiles.entries) {
        tester.view.physicalSize = profile.value;
        final errors = <String>[];
        final previous = FlutterError.onError;
        FlutterError.onError = (details) {
          errors.add(details.toString());
        };
        try {
          await tester.pumpWidget(
            MaterialApp(
              theme: KidsTheme.lightTheme.copyWith(
                platform: profile.key.startsWith('notch')
                    ? TargetPlatform.iOS
                    : TargetPlatform.android,
              ),
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  padding: profile.key.startsWith('notch')
                      ? const EdgeInsets.only(top: 47, bottom: 34)
                      : const EdgeInsets.only(top: 24, bottom: 24),
                  textScaler: TextScaler.linear(1.0),
                ),
                child: child!,
              ),
              home: RepaintBoundary(
                key: const Key('audit-screen'),
                child: entry.value(),
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 100));
          await tester.pump(const Duration(seconds: 3));
          if (profile.key.startsWith('live_rotate')) {
            tester.view.physicalSize = const Size(1024, 768);
            await tester.pump(const Duration(milliseconds: 100));
          }
          if ((entry.key == 'tower_builder' || entry.key == 'whack_a_mole') &&
              profile.key == 'small_320x568') {
            await tester.runAsync(() async {
              final boundary = tester.renderObject<RenderRepaintBoundary>(
                find.byKey(const Key('audit-screen')),
              );
              final image = await boundary.toImage(pixelRatio: 2);
              final bytes = await image.toByteData(
                format: ui.ImageByteFormat.png,
              );
              Directory('build/device_audit').createSync(recursive: true);
              File(
                'build/device_audit/${entry.key}_small.png',
              ).writeAsBytesSync(bytes!.buffer.asUint8List());
              image.dispose();
            });
          }
          tester.binding.handleAppLifecycleStateChanged(
            AppLifecycleState.inactive,
          );
          tester.binding.handleAppLifecycleStateChanged(
            AppLifecycleState.paused,
          );
          await tester.pump(const Duration(milliseconds: 300));
          tester.binding.handleAppLifecycleStateChanged(
            AppLifecycleState.resumed,
          );
          await tester.pump(const Duration(milliseconds: 100));
          await tester.pumpWidget(const SizedBox());
          await tester.pump(const Duration(seconds: 8));
        } catch (error, stack) {
          errors.add('$error\n$stack');
        } finally {
          FlutterError.onError = previous;
        }
        results.add({
          'game': entry.key,
          'profile': profile.key,
          'errors': errors,
        });
        Directory('build/device_audit').createSync(recursive: true);
        File('build/device_audit/layout_results.json').writeAsStringSync(
          const JsonEncoder.withIndent('  ').convert(results),
        );
        if (errors.isNotEmpty) {
          failures.add('${profile.key}: ${errors.length} errors');
        }
      }
      expect(failures, isEmpty, reason: failures.join('\n'));
    });
  }
}
