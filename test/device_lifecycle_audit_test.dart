import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:kids_toybox/core/audio/audio_manager.dart';
import 'package:kids_toybox/games/whack_a_mole/whack_a_mole_game.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  for (final channel in [
    'xyz.luan/audioplayers.global',
    'xyz.luan/audioplayers.global/events',
  ]) {
    messenger.setMockMethodCallHandler(MethodChannel(channel), (_) async => 1);
  }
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
    GoogleFonts.config.allowRuntimeFetching = false;
    final font = FontLoader('Jua')
      ..addFont(rootBundle.load('assets/fonts/Jua-Regular.ttf'));
    await font.load();
    if (AudioManager.instance.soundEnabled) AudioManager.instance.toggleSound();
  });
  testWidgets('Game countdown should pause while app is backgrounded', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(600, 960);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MaterialApp(home: WhackAMoleGame()));
    await tester.pump();
    await tester.tap(find.text('Lv1 · 아기'));
    await tester.pump();
    final before = find.text('30초').evaluate().isNotEmpty;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump(const Duration(seconds: 5));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    final after = tester
        .widgetList<Text>(find.byType(Text))
        .map((w) => w.data)
        .where((s) => s != null && RegExp(r'^\d+초$').hasMatch(s))
        .toList();
    Directory('build/device_audit').createSync(recursive: true);
    File('build/device_audit/background_timer.json').writeAsStringSync(
      jsonEncode({'started_at_30': before, 'after_5_seconds_paused': after}),
    );
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 3));
    expect(before, isTrue);
    expect(
      after,
      contains('30초'),
      reason: 'Backgrounding should preserve remaining game time.',
    );
  });
}
