import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'interface.dart';
import 'night.dart';
import 'privacy.dart';
import 'scene.dart';
import 'sound.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  unawaited(
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]),
  );
  unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky));
  runApp(const EyeClose());
}

class EyeClose extends StatelessWidget {
  const EyeClose({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: '눈감아',
    theme: ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: Colors.black,
      fontFamily: 'GowunDodum',
      colorSchemeSeed: red,
    ),
    home: const Game(),
  );
}

enum Mode { home, guide, active, paused, choice, reveal, result }

class Game extends StatefulWidget {
  const Game({super.key, this.loadArtwork = loadArt});
  final Future<Artwork> Function() loadArtwork;
  @override
  State<Game> createState() => _GameState();
}

class _GameState extends State<Game>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final Ticker _ticker;
  final sound = Sound(true);
  SharedPreferences? _prefs;
  Artwork? art;
  bool loadError = false;
  Mode mode = Mode.home;
  Night night = Night();
  bool easy = false;
  int easyBest = 0, hardBest = 0;
  int get best => easy ? easyBest : hardBest;
  String get _scoreKey => easy ? 'easyBestMs' : 'endlessBestMs';

  void _toggleEasy(bool value) {
    setState(() {
      easy = value;
    });
    unawaited(_prefs?.setBool('easyMode', easy));
  }

  bool record = false;
  int? pointer;
  int previous = 0;
  double time = 0, lift = 0, sinceEnd = 0;
  int pulseAt = 0;
  static const _exitToast = MethodChannel('com.deershop.eye_close/exit_toast');
  Timer? _exitWindow;

  bool get _androidApp =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  void _cancelExit() {
    if (_exitWindow == null) return;
    _exitWindow!.cancel();
    _exitWindow = null;
    unawaited(_exitToast.invokeMethod<void>('cancel'));
  }

  void _back(bool didPop, Object? result) {
    if (didPop) return;
    switch (mode) {
      case Mode.home:
        if (!_androidApp) return;
        if (_exitWindow?.isActive ?? false) {
          _cancelExit();
          unawaited(SystemNavigator.pop());
          return;
        }
        _exitWindow = Timer(const Duration(seconds: 2), _cancelExit);
        unawaited(_exitToast.invokeMethod<void>('show'));
      case Mode.active:
        _pause();
      case Mode.choice:
        return;
      case Mode.guide || Mode.paused || Mode.reveal || Mode.result:
        _home();
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _ticker = createTicker(_tick);
    _load();
  }

  Future<void> _load() async {
    try {
      _prefs = await SharedPreferences.getInstance();
      easy = _prefs?.getBool('easyMode') ?? false;
      easyBest = _prefs?.getInt('easyBestMs') ?? 0;
      hardBest = _prefs?.getInt('endlessBestMs') ?? 0;
      sound.enabled = _prefs?.getBool('sound') ?? true;
    } catch (e) {
      debugPrint('Local settings unavailable: $e');
    }
    try {
      final loaded = await widget.loadArtwork();
      if (!mounted) {
        for (final im in loaded.values) {
          im.dispose();
        }
        return;
      }
      setState(() => art = loaded);
      _ticker.start();
    } catch (e) {
      debugPrint('Artwork loading failed: $e');
      if (mounted) setState(() => loadError = true);
    }
  }

  @override
  void dispose() {
    _cancelExit();
    WidgetsBinding.instance.removeObserver(this);
    _ticker.dispose();
    sound.dispose();
    art?.values.forEach((image) => image.dispose());
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      _cancelExit();
      if (mode == Mode.active) _pause();
      sound.stop();
    }
  }

  void _tick(Duration stamp) {
    final ms = stamp.inMilliseconds;
    final delta = ms - previous;
    previous = ms;
    if (mode == Mode.active && delta > 260) {
      _pause();
      return;
    }
    if (mode != Mode.home && mode != Mode.active && mode != Mode.reveal) return;
    setState(() {
      time += delta / 1000;
      if (mode == Mode.active) {
        final phase = night.phase;
        final dodges = night.escaped;
        night.advance(delta);
        lift = (lift + (night.covered ? delta / 255 : -delta / 330)).clamp(
          0,
          1,
        );
        if (night.ending != null) {
          _finish();
        } else if (night.choosing) {
          pointer = null;
          lift = 0;
          mode = Mode.choice;
          sound.stop();
          _saveBest();
        } else if (phase != night.phase) {
          if (night.phase == Phase.lean) {
            sound.play(switch (night.origin) {
              Origin.bed => 'knock',
              Origin.ceiling => 'scratch',
              Origin.wardrobe => 'creak',
            }, volume: .42);
          } else if (night.phase == Phase.grip) {
            sound.vibrate();
          } else if (night.pulling) {
            pointer = null;
            sound.play('scratch', volume: .65);
            sound.vibrate(strong: true);
          } else if (night.escaped > dodges) {
            sound.vibrate();
          }
        }
        if (mode == Mode.active &&
            night.covered &&
            !night.resisting &&
            night.elapsed >= pulseAt) {
          sound.play('pulse', volume: .24 + .5 * (1 - night.breath));
          pulseAt = night.elapsed + 760 + (night.breath * 340).round();
        }
      } else if (mode == Mode.reveal) {
        sinceEnd += delta / 1000;
        if (sinceEnd > 1.15) mode = Mode.result;
      }
    });
  }

  void _start() {
    _cancelExit();
    sound.stop();
    setState(() {
      night = Night(easy: easy);
      record = false;
      pointer = null;
      pulseAt = 0;
      lift = 0;
      sinceEnd = 0;
      mode = Mode.active;
    });
    sound.play('night');
  }

  void _saveBest() {
    record = record || night.elapsed > best;
    if (night.elapsed > best) {
      if (easy) {
        easyBest = night.elapsed;
      } else {
        hardBest = night.elapsed;
      }
      unawaited(_prefs?.setInt(_scoreKey, best));
    }
  }

  void _finish() {
    mode = Mode.reveal;
    pointer = null;
    _saveBest();
    sound.stop();
    sound.play(night.ending == Ending.dawn ? 'day' : 'caught');
    sound.vibrate(strong: true);
  }

  void _pause() {
    pointer = null;
    sound.stop();
    setState(() => mode = Mode.paused);
  }

  void _wake() {
    setState(() {
      night.wake();
      _finish();
    });
  }

  void _home() {
    if (mode == Mode.paused || mode == Mode.choice) _saveBest();
    sound.stop();
    setState(() {
      mode = Mode.home;
      lift = 0;
      pointer = null;
    });
  }

  void _down(PointerDownEvent e) {
    if (e.buttons != 1 || pointer != null) return;
    if (night.resisting) {
      if (mode == Mode.active && night.pulling) {
        setState(night.tapQuilt);
        if (!night.pulling) {
          sound.play('cloth');
          sound.vibrate();
        }
      }
      return;
    }
    if (mode == Mode.paused && night.covered) {
      pointer = e.pointer;
      _resume();
    } else if (mode == Mode.active) {
      pointer = e.pointer;
      night.hold(true);
      sound.play('cloth');
    }
  }

  void _up(PointerEvent e) {
    if (mode != Mode.active || pointer != e.pointer) return;
    pointer = null;
    night.hold(false);
    if (night.ending != null) {
      setState(_finish);
    } else {
      sound.play('cloth');
    }
  }

  void _resume() {
    night.continueNight();
    setState(() => mode = Mode.active);
    sound.play('night');
  }

  Widget _volume() => smallButton(
    sound.enabled ? Icons.volume_up_outlined : Icons.volume_off_outlined,
    sound.enabled ? '소리 끄기' : '소리 켜기',
    () {
      setState(() => sound.enabled = !sound.enabled);
      unawaited(_prefs?.setBool('sound', sound.enabled));
      if (sound.enabled) {
        sound.play('cloth');
      } else {
        sound.stop();
      }
    },
  );

  Widget _pauseMenu() => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        caption('${night.clock}  생존'),
        const SizedBox(height: 16),
        Text('일시정지', style: type(36, serif: true, space: 4)),
        const SizedBox(height: 44),
        _volume(),
        const SizedBox(height: 46),
        if (night.covered && !night.resisting)
          IgnorePointer(
            child: Column(
              children: [
                const Icon(Icons.touch_app_outlined, size: 40),
                const SizedBox(height: 14),
                Text('화면을 꾹 눌러서 계속하기', style: type(21, serif: true)),
              ],
            ),
          )
        else
          ActionButton('계속하기', _resume),
        const SizedBox(height: 20),
        if (night.canWake) minor('아침 맞이하기', Icons.wb_sunny_outlined, _wake),
        minor('처음으로', Icons.home_outlined, _home),
      ],
    ),
  );

  Widget _interface() => switch (mode) {
    Mode.home => Home(
      art!,
      easyBest,
      hardBest,
      _start,
      () {
        _cancelExit();
        setState(() => mode = Mode.guide);
      },
      _volume(),
      easy,
      _toggleEasy,
      onPrivacy: () {
        _cancelExit();
        Navigator.of(
          context,
        ).push(MaterialPageRoute<void>(builder: (_) => const PrivacyPage()));
      },
    ),
    Mode.guide => Guide(_home, _start),
    Mode.active => Hud(night, _pause, easy: easy),
    Mode.paused => _pauseMenu(),
    Mode.choice => DawnChoice(night, _wake, _resume, easy: easy),
    Mode.reveal => const SizedBox.shrink(),
    Mode.result => Result(night, best, record, _start, _home, easy: easy),
  };

  @override
  Widget build(BuildContext context) {
    if (art == null) {
      return Scaffold(
        body: Center(
          child: loadError
              ? TextButton(
                  onPressed: () {
                    setState(() => loadError = false);
                    _load();
                  },
                  child: const Text('장면을 불러오지 못했습니다. 다시 시도'),
                )
              : const SizedBox.square(
                  dimension: 28,
                  child: CircularProgressIndicator(color: red, strokeWidth: 2),
                ),
        ),
      );
    }
    final menu = mode == Mode.home || mode == Mode.guide;
    final shade = switch (mode) {
      Mode.paused || Mode.guide => .85,
      Mode.choice => .68,
      Mode.result => night.ending == Ending.dawn ? 0.46 : 0.70,
      _ => .0,
    };
    return PopScope(
      canPop: mode == Mode.home && !_androidApp,
      onPopInvokedWithResult: _back,
      child: Scaffold(
        body: LayoutBuilder(
          builder: (context, box) {
            final width = min(box.maxWidth, box.maxHeight * .62);
            return Stack(
              fit: StackFit.expand,
              children: [
                Center(
                  child: SizedBox(
                    width: width,
                    height: box.maxHeight,
                    child: CustomPaint(
                      painter: Bedroom(
                        art!,
                        time,
                        menu ? null : night,
                        lift,
                        sinceEnd,
                        width < box.maxWidth,
                      ),
                    ),
                  ),
                ),
                if (shade > 0)
                  ColoredBox(color: Colors.black.withValues(alpha: shade)),
                Listener(
                  behavior: HitTestBehavior.opaque,
                  onPointerDown: _down,
                  onPointerUp: _up,
                  onPointerCancel: (e) {
                    if (e.pointer == pointer) _pause();
                  },
                  child: const SizedBox.expand(),
                ),
                SafeArea(
                  child: Center(
                    child: SizedBox(
                      width: width,
                      child: LayoutBuilder(
                        builder: (context, b) {
                          final scale = min(
                            b.maxWidth / 366,
                            b.maxHeight / 806,
                          );
                          return FittedBox(
                            fit: BoxFit.contain,
                            child: SizedBox(
                              width: min(470, b.maxWidth / scale),
                              height: b.maxHeight / scale,
                              child: MediaQuery.withClampedTextScaling(
                                maxScaleFactor: 1.1,
                                child: _interface(),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
