import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kids_toybox/core/audio/audio_manager.dart';
import 'package:kids_toybox/games/fossil_dig/fossil_dig_game.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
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
  setUpAll(() async {
    final font = FontLoader('Jua')
      ..addFont(rootBundle.load('assets/fonts/Jua-Regular.ttf'));
    await font.load();
    if (AudioManager.instance.soundEnabled) AudioManager.instance.toggleSound();
  });
  tearDownAll(() {
    if (!AudioManager.instance.soundEnabled) {
      AudioManager.instance.toggleSound();
    }
  });

  testWidgets('Find six bones, awaken each species, then restart cleanly', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(600, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      const MaterialApp(
        home: RepaintBoundary(key: Key('capture'), child: FossilDigGame()),
      ),
    );
    final seen = <String>{};
    for (var round = 0; round < 12; round++) {
      final board = find.byKey(const Key('fossil-sand'));
      final rect = tester.getRect(board);
      // Covered bones cannot be collected by a single tap.
      await tester.tapAt(
        rect.topLeft + Offset(rect.width * .24, rect.height * .25),
      );
      await tester.pump();
      expect(find.text('0 / 6'), findsOneWidget);
      for (double y = 15; y < rect.height; y += 30) {
        final gesture = await tester.startGesture(rect.topLeft + Offset(5, y));
        await gesture.moveTo(rect.topRight + Offset(-5, y));
        await gesture.up();
        await tester.pump();
      }
      for (final spot in [
        const Offset(.24, .25),
        const Offset(.62, .23),
        const Offset(.43, .49),
        const Offset(.79, .53),
        const Offset(.22, .76),
        const Offset(.62, .79),
      ]) {
        await tester.tapAt(
          rect.topLeft + Offset(spot.dx * rect.width, spot.dy * rect.height),
        );
        await tester.pump();
      }
      expect(find.byKey(const Key('fossil-complete')), findsOneWidget);
      final title = tester
          .widget<Text>(find.byKey(const Key('fossil-species-title')))
          .data!;
      final name = title.replaceAll(' 깨어났어요!', '');
      if (const bool.fromEnvironment('CAPTURE_FOSSILS')) {
        await tester.pump(const Duration(milliseconds: 100));
        await tester.runAsync(() async {
          final boundary = tester.renderObject<RenderRepaintBoundary>(
            find.byKey(const Key('capture')),
          );
          final image = await boundary.toImage();
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          Directory('build/fossil_previews').createSync(recursive: true);
          File(
            'build/fossil_previews/species_$name.png',
          ).writeAsBytesSync(bytes!.buffer.asUint8List());
          image.dispose();
        });
      }
      expect(find.text('6 / 6'), findsOneWidget);
      expect(find.text('내 공룡 도감  ${round + 1} / 12'), findsOneWidget);
      expect(
        seen.add(name),
        isTrue,
        reason: 'Every dinosaur appears once per shuffled batch',
      );
      final albumChip = find.widgetWithText(ActionChip, name);
      await tester.ensureVisible(albumChip);
      await tester.tap(albumChip);
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(AlertDialog), findsOneWidget);
      await tester.tap(find.text('닫기'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.ensureVisible(find.byKey(const Key('fossil-next')));
      await tester.tap(find.byKey(const Key('fossil-next')));
      await tester.pump();
      expect(find.text('0 / 6'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Helper reveals one bone but lets the child collect it', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      const MaterialApp(
        home: RepaintBoundary(key: Key('capture'), child: FossilDigGame()),
      ),
    );
    await tester.pump(const Duration(seconds: 8));
    expect(find.text('0 / 6'), findsOneWidget);
    await tester.tap(find.text('도와줘!'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('내가 모래를 치웠어! 반짝이는 뼈를 톡!'), findsOneWidget);
    expect(find.text('0 / 6'), findsOneWidget);
    if (const bool.fromEnvironment('CAPTURE_FOSSILS')) {
      await tester.runAsync(() async {
        final boundary = tester.renderObject<RenderRepaintBoundary>(
          find.byKey(const Key('capture')),
        );
        final image = await boundary.toImage(pixelRatio: 2);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        Directory('build/fossil_previews').createSync(recursive: true);
        File(
          'build/fossil_previews/helper.png',
        ).writeAsBytesSync(bytes!.buffer.asUint8List());
        image.dispose();
      });
    }
    final rect = tester.getRect(find.byKey(const Key('fossil-sand')));
    final target = rect.topLeft + Offset(rect.width * .24, rect.height * .25);
    // A touch slightly away from the bone still collects it.
    await tester.tapAt(target + const Offset(18, 5));
    await tester.pump();
    expect(find.text('1 / 6'), findsOneWidget);
    await tester.tapAt(target);
    await tester.pump();
    expect(find.text('1 / 6'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  for (final size in [const Size(320, 568), const Size(1024, 768)]) {
    testWidgets('Fits $size without overflow', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        const MaterialApp(
          home: RepaintBoundary(key: Key('capture'), child: FossilDigGame()),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('fossil-sand')), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });
  }
}
