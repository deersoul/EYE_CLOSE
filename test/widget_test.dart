import 'dart:ui' as ui;
import 'package:eye_close/interface.dart';
import 'package:eye_close/main.dart';
import 'package:eye_close/night.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<Map<String, ui.Image>> testArt() async {
  final art = <String, ui.Image>{};
  for (final key in [
    'room',
    'empty',
    'hang',
    'dive',
    'wardrobe',
    'mask',
    'crone',
    'pressure',
    'weaver',
    'stalk',
    'lean',
    'strike',
    'quilt',
    'inside',
    'face',
    'dawn',
    'logo',
  ]) {
    final recorder = ui.PictureRecorder();
    ui.Canvas(recorder);
    final picture = recorder.endRecording();
    art[key] = picture.toImageSync(4, 4);
    picture.dispose();
  }
  return art;
}

void main() {
  testWidgets('privacy opens offline, scrolls and returns to home on back', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'sound': false, 'easyMode': true});
    await tester.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      const MaterialApp(home: Game(loadArtwork: testArt)),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.text('개인정보처리방침'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.text('눈감아 개인정보처리방침'), findsOneWidget);
    expect(find.textContaining('deersoul6662@naver.com'), findsWidgets);
    final end = find.text('7. 방침 변경 안내');
    await tester.ensureVisible(end);
    await tester.pump();
    expect(end.hitTestable(), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.widget<Home>(find.byType(Home)).easy, isTrue);
    expect(find.text('게임 시작').hitTestable(), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'Android back confirms exit only on home and pauses a live run',
    (tester) async {
      SharedPreferences.setMockInitialValues({'sound': false});
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      const toast = MethodChannel('com.deershop.eye_close/exit_toast');
      final events = <String>[];
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(toast, (call) async {
        events.add(call.method);
        return null;
      });
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'SystemNavigator.pop') events.add('exit');
        return null;
      });
      addTearDown(() {
        messenger.setMockMethodCallHandler(toast, null);
        messenger.setMockMethodCallHandler(SystemChannels.platform, null);
      });
      Future<void> back() async {
        await tester.binding.handlePopRoute();
        await tester.pump();
      }

      await tester.pumpWidget(
        const MaterialApp(home: Game(loadArtwork: testArt)),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await back();
      expect(events, ['show']);
      await tester.pump(const Duration(milliseconds: 2100));
      await back();
      expect(events, ['show', 'cancel', 'show']);
      await tester.tap(find.text('게임 방법'));
      await tester.pump();
      await back();
      expect(find.byType(Home), findsOneWidget);
      await back();
      expect(events, ['show', 'cancel', 'show', 'cancel', 'show']);
      await tester.tap(find.text('게임 시작'));
      await tester.pump();
      expect(events.last, 'cancel');
      final night = tester.widget<Hud>(find.byType(Hud)).n;
      final finger = await tester.startGesture(const Offset(180, 390));
      await tester.pump(const Duration(milliseconds: 100));
      await back();
      expect(find.text('일시정지'), findsOneWidget);
      expect(find.text('화면을 꾹 눌러서 계속하기'), findsOneWidget);
      final elapsed = night.elapsed;
      final air = night.air;
      await finger.up();
      await tester.pump(const Duration(seconds: 4));
      expect(night.elapsed, elapsed);
      expect(night.air, air);
      await back();
      expect(find.byType(Home), findsOneWidget);
      expect(events, isNot(contains('exit')));
      events.clear();
      await back();
      await tester.pump(const Duration(milliseconds: 1500));
      await back();
      expect(events, ['show', 'cancel', 'exit']);
      await tester.pumpWidget(const SizedBox());
    },
    variant: TargetPlatformVariant.only(TargetPlatform.android),
  );

  testWidgets('only easy mode provides hide, hold and release instructions', (
    tester,
  ) async {
    final n = Night();
    while (n.phase != Phase.rush && n.elapsed < 6000) {
      n.advance(10);
    }
    Future<void> verify(String instruction) async {
      for (final easy in [true, false]) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(body: Hud(n, () {}, easy: easy)),
          ),
        );
        expect(find.text(instruction), easy ? findsOneWidget : findsNothing);
      }
    }

    await verify('꾹 눌러서 숨으세요');
    n.hold(true);
    n.advance(800);
    await verify('숨을 참으세요');
    n.advance(1550);
    await verify('손을 떼세요');
  });

  testWidgets(
    'mode selection, game over and relaunch preserve two independent best scores',
    (tester) async {
      SharedPreferences.setMockInitialValues({'bestMs': 60000, 'sound': false});
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      Future<void> tick(int steps) async {
        for (var i = 0; i < steps; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
      }

      Future<void> launch() async {
        await tester.pumpWidget(
          const MaterialApp(home: Game(loadArtwork: testArt)),
        );
        await tick(2);
      }

      await launch();
      Set<bool> selectedMode() => tester
          .widget<SegmentedButton<bool>>(find.byType(SegmentedButton<bool>))
          .selected;
      expect(selectedMode(), {false});
      expect(find.text('이지 모드'), findsOneWidget);
      expect(find.text('하드 모드'), findsOneWidget);
      expect(find.text('0.00초'), findsNWidgets(2));
      await tester.tap(find.text('게임 시작'));
      await tick(75);
      expect(find.text('하드 모드'), findsOneWidget);
      await tester.tap(find.text('처음으로'));
      await tick(2);
      await tester.tap(find.text('이지 모드'));
      await tick(4);
      expect(selectedMode(), {true});
      await tester.tap(find.text('게임 시작'));
      await tick(2);
      final gesture = await tester.startGesture(const Offset(190, 390));
      await tick(45);
      await gesture.up();
      expect(find.text('이지 모드'), findsOneWidget);
      final storage = await SharedPreferences.getInstance();
      final hard = storage.getInt('endlessBestMs')!;
      final easy = storage.getInt('easyBestMs')!;
      expect(hard, greaterThan(easy));
      expect(storage.getInt('bestMs'), 60000);
      await tester.pumpWidget(const SizedBox());
      await launch();
      expect(selectedMode(), {true});
      await tester.tap(find.text('하드 모드'));
      await tick(4);
      expect(selectedMode(), {false});
      expect(storage.getBool('easyMode'), isFalse);
      expect(find.text(score(hard)), findsOneWidget);
      expect(find.text(score(easy)), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    },
  );
  for (final easy in [true, false]) {
    final mode = easy ? '이지 모드' : '하드 모드';
    testWidgets(
      '$mode remains visible at dawn choice and final result with its own score',
      (tester) async {
        SharedPreferences.setMockInitialValues({
          'sound': false,
          'easyMode': easy,
        });
        await tester.binding.setSurfaceSize(const Size(360, 740));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.pumpWidget(
          const MaterialApp(home: Game(loadArtwork: testArt)),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        await tester.tap(find.text('게임 시작'));
        await tester.pump();
        final night = tester.widget<Hud>(find.byType(Hud)).n;
        TestGesture? finger;
        var testedPull = false;
        for (
          int i = 0;
          i < 800 && find.byType(DawnChoice).evaluate().isEmpty;
          i++
        ) {
          await tester.pump(const Duration(milliseconds: 100));
          if (night.pulling) {
            await finger?.up();
            finger = null;
            expect(find.text('화면을 연타하세요!'), findsOneWidget);
            expect(find.byIcon(Icons.touch_app_rounded), findsOneWidget);
            if (!testedPull) {
              testedPull = true;
              await tester.tap(find.byTooltip('일시정지'));
              await tester.pump();
              final before = night.phaseTime;
              await tester.pump(const Duration(seconds: 4));
              expect(night.phaseTime, before);
              await tester.tap(find.text('계속하기'));
              await tester.pump();
              expect(night.taps, 0);
            }
            final count = night.taps;
            await tester.tapAt(const Offset(182, 380));
            expect(night.taps, count + 1);
            continue;
          }
          final hide = easy
              ? find.text('꾹 눌러서 숨으세요').evaluate().isNotEmpty
              : night.phase == Phase.rush;
          final release = easy
              ? find.text('손을 떼세요').evaluate().isNotEmpty
              : !night.handOnQuilt;
          if (finger == null && hide) {
            finger = await tester.startGesture(const Offset(182, 380));
          } else if (finger != null && release) {
            await finger.up();
            finger = null;
          }
        }
        await finger?.up();
        expect(testedPull, isTrue);
        expect(find.byType(DawnChoice), findsOneWidget);
        expect(find.text(mode), findsOneWidget);
        final prefs = await SharedPreferences.getInstance();
        final atChoice = prefs.getInt(easy ? 'easyBestMs' : 'endlessBestMs')!;
        expect(prefs.getInt(easy ? 'endlessBestMs' : 'easyBestMs'), isNull);
        await tester.pump(const Duration(seconds: 5));
        await tester.tap(find.text('아침 맞이하기'));
        await tester.pump(const Duration(seconds: 2));
        expect(find.text('아침이 밝았다'), findsOneWidget);
        expect(find.text(mode), findsOneWidget);
        expect(find.text(score(atChoice)), findsOneWidget);
        await tester.pumpWidget(const SizedBox());
      },
    );
  }
}
