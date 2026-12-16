import 'dart:math';

enum Origin { bed, ceiling, wardrobe }

enum Ghost { woman, mask, crone, weaver }

enum AttackStyle { normal, hesitation, burst, followUp, bait, freeze }

enum Phase {
  stalking,
  lean,
  recoil,
  vanish,
  decoy,
  reach,
  rush,
  grip,
  pull,
  secured,
}

enum Ending { caught, uncovered, suffocated, stripped, dawn }

/// Fixed millisecond deadlines keep scoring independent of frame rate.
/// Only forward movement commits the attack. Outstretched hands can be bait.
class Night {
  Night({Random? random, this.easy = false}) : _random = random ?? Random() {
    _planAttack();
  }

  static const capacity = 3100;
  static const goal = 5;
  final bool easy;
  final Random _random;
  int elapsed = 0;
  int air = capacity;
  int escaped = 0;
  int lights = 0;
  late int _next;
  final _locations = Origin.values.toList();
  final _cast = <Ghost>[Ghost.mask, Ghost.crone, Ghost.woman];
  Ghost ghost = Ghost.woman;
  Origin origin = Origin.bed;
  AttackStyle style = AttackStyle.normal;
  int _phaseStart = 0;
  int _feints = 0;
  int _decoys = 0;
  int _lastRelease = -1000;
  int _nextPull = 2;
  int _taps = 0;
  int _lastTap = -1000;
  bool _timed = false;
  bool covered = false;
  bool choosing = false;
  bool fromLeft = true;
  double lane = 0;
  Phase phase = Phase.stalking;
  Ending? ending;

  bool get canWake => lights == goal;
  bool get pulling => phase == Phase.pull;
  bool get resisting => pulling || phase == Phase.secured;
  int get taps => _taps;
  int get tapGoal => easy ? 4 : (tier < 3 ? 5 : 6);
  int get pullDuration => easy ? 2600 : 2300 - tier * 100;
  double get tapKick => (1 - (elapsed - _lastTap) / 170).clamp(0, 1);
  bool get reaching =>
      phase == Phase.decoy || phase == Phase.reach || phase == Phase.rush;
  bool get handOnQuilt => covered && (reaching || phase == Phase.grip);
  double get breath => air / capacity;
  int get phaseTime => elapsed - _phaseStart;
  double get phaseProgress => phaseTime / (_next - _phaseStart);
  // Steep first minute, then converge towards a playable speed limit.
  double get pressure => elapsed / (elapsed + 42000);
  // Hard mode changes every two dodges. Never shorten an attack in progress.
  int get tier => easy ? 0 : min(4, escaped ~/ 2);
  int get rushMs => tier == 0
      ? (630 - 350 * pressure).round()
      : max(300, (510 - 115 * pressure - 32 * tier).round());
  int get reachMs => (420 - 260 * pressure).round();
  double get feintChance => min(.76, .24 + .45 * pressure + .055 * tier);

  String get clock {
    final minutes = elapsed ~/ 60000;
    final seconds = (elapsed ~/ 1000) % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  void hold(bool down) {
    if (ending != null || choosing || resisting || down == covered) return;
    covered = down;
    if (down) {
      // A quick release and re-grab under the blanket is not a perfect dodge.
      _timed = phase == Phase.rush && elapsed - _lastRelease >= 330;
    } else {
      _lastRelease = elapsed;
      if (phase == Phase.grip) ending = Ending.uncovered;
    }
  }

  // Only fresh presses count. Lifting a finger during the struggle is safe.
  void tapQuilt() {
    if (!pulling || ending != null) return;
    _lastTap = elapsed;
    _taps++;
    if (_taps == tapGoal) _enter(Phase.secured, 400);
  }

  void continueNight() {
    if (!choosing) return;
    choosing = false;
  }

  void wake() {
    if (!canWake || ending != null) return;
    choosing = false;
    ending = Ending.dawn;
  }

  void advance(int ms) {
    while (ms > 0 && ending == null && !choosing) {
      var step = min(ms, _next - elapsed);
      if (covered && !resisting) step = min(air, step);
      elapsed += step;
      ms -= step;
      // A pull replaces the breath deadline with its own countdown.
      if (!resisting) {
        air = covered ? air - step : min(capacity, air + 2 * step);
      }
      if (air == 0) {
        ending = Ending.suffocated;
      } else if (elapsed == _next) {
        _changePhase();
      }
    }
  }

  void _enter(Phase next, int length) {
    _phaseStart = elapsed;
    phase = next;
    _next = elapsed + length;
  }

  // Introduce all three, then keep the most recent at the back of the list.
  // Favour the least recent location without making every third one predictable.
  void _planAttack() {
    if (escaped == 0) {
      _locations.shuffle(_random);
      _cast.shuffle(_random);
    }
    final revisit = escaped >= _locations.length && _random.nextDouble() < .42;
    origin = _locations.removeAt(revisit ? 1 : 0);
    _locations.add(origin);
    if (origin == Origin.ceiling) {
      ghost = escaped < 3 || ghost == Ghost.woman || _random.nextDouble() < .65
          ? Ghost.weaver
          : Ghost.woman;
    } else {
      // Rotate the upright figures, giving unseen ones priority in the opening.
      final index =
          escaped >= 3 &&
              (_cast.first == ghost ||
                  (_random.nextBool() && _cast[1] != ghost))
          ? 1
          : 0;
      ghost = _cast.removeAt(index);
      _cast.add(ghost);
    }
    fromLeft = origin != Origin.wardrobe && _random.nextBool();
    lane = _random.nextDouble() * 2 - 1;
    _feints = 0;
    style = _pickStyle();
    _decoys = style == AttackStyle.bait
        ? (tier >= 2 && _random.nextDouble() < .45 ? 2 : 1)
        : 0;
    // Even after a long hold, a prompt release can refill the breath meter.
    final rest = switch (style) {
      AttackStyle.followUp => 980 + _random.nextInt(200),
      AttackStyle.burst =>
        1480 + _random.nextInt(630) - (pressure * 410).round(),
      _ => 2100 + _random.nextInt(1080) - (pressure * 1150).round(),
    };
    final delay = max(960, rest - tier * 215);
    _enter(Phase.stalking, escaped == 0 ? 2000 + _random.nextInt(610) : delay);
  }

  AttackStyle _pickStyle() {
    if (escaped == 0) return AttackStyle.normal;
    if (tier > 0 && (escaped == 2 || _random.nextDouble() < .28 + .05 * tier)) {
      if (style == AttackStyle.freeze) return AttackStyle.bait;
      if (style == AttackStyle.bait) return AttackStyle.freeze;
      return _random.nextBool() ? AttackStyle.bait : AttackStyle.freeze;
    }
    final roll = _random.nextDouble();
    final rapid =
        escaped >= 3 &&
        !choosing &&
        style != AttackStyle.followUp &&
        roll < .1 + .25 * pressure;
    return rapid
        ? AttackStyle.followUp
        : roll < .52
        ? AttackStyle.hesitation
        : roll < .80
        ? AttackStyle.burst
        : AttackStyle.normal;
  }

  int get _windUp {
    final base = switch (origin) {
      Origin.bed => 520,
      Origin.ceiling => 750,
      Origin.wardrobe => 600,
    };
    return switch (style) {
      AttackStyle.bait => _decoys > 0 ? base : 240 + _random.nextInt(190),
      AttackStyle.freeze => 350 + _random.nextInt(350),
      AttackStyle.hesitation => base + 440 + _random.nextInt(570),
      AttackStyle.burst || AttackStyle.followUp => 320 + _random.nextInt(160),
      AttackStyle.normal =>
        base + _random.nextInt(330) - (pressure * 230).round(),
    };
  }

  void _reach() {
    if (_decoys > 0) {
      _decoys--;
      _enter(Phase.decoy, 300 + _random.nextInt(360));
      return;
    }
    // Reveal the grasping hand even on fast attacks.
    final length = switch (style) {
      AttackStyle.freeze => 950 + _random.nextInt(440),
      AttackStyle.bait => 160 + _random.nextInt(190),
      AttackStyle.hesitation => reachMs + 180,
      AttackStyle.burst => max(170, reachMs - 115),
      _ => reachMs,
    };
    _enter(Phase.reach, max(150, length - tier * 24));
  }

  void _changePhase() {
    final p = pressure;
    switch (phase) {
      case Phase.stalking:
        _enter(Phase.lean, _windUp);
      case Phase.lean:
        if (style == AttackStyle.bait || style == AttackStyle.freeze) {
          _reach();
          break;
        }
        final maxFeints = elapsed < 30000 ? 1 : 2;
        if (escaped > 0 &&
            style != AttackStyle.followUp &&
            _feints < maxFeints &&
            _random.nextDouble() < feintChance) {
          _feints++;
          _enter(Phase.recoil, 440 + _random.nextInt(450) - (p * 200).round());
        } else if (origin == Origin.wardrobe && style != AttackStyle.burst) {
          // The door can slam shut before the ghost leaps out.
          _enter(Phase.vanish, 180 + _random.nextInt(510));
        } else {
          _reach();
        }
      case Phase.recoil:
        if (origin != Origin.wardrobe) fromLeft = !fromLeft;
        _enter(Phase.stalking, 300 + _random.nextInt(500));
      case Phase.vanish:
        _reach();
      case Phase.decoy:
        _enter(Phase.recoil, 250 + _random.nextInt(230));
      case Phase.reach:
        _enter(
          Phase.rush,
          max(
            290,
            rushMs -
                (tier > 0 ? _random.nextInt(50) : 0) +
                switch (origin) {
                  Origin.bed => 0,
                  Origin.ceiling => -60,
                  Origin.wardrobe => 40,
                },
          ),
        );
      case Phase.rush:
        if (!covered) {
          ending = Ending.caught;
        } else {
          final duration = switch (origin) {
            Origin.bed => 840 + _random.nextInt(480),
            Origin.ceiling => 650 + _random.nextInt(390),
            Origin.wardrobe => 1060 + _random.nextInt(410),
          };
          final grip = style == AttackStyle.freeze
              ? 2020 + _random.nextInt(210)
              : duration + (p * 320).round() + tier * 70;
          _enter(Phase.grip, grip);
        }
      case Phase.grip:
        if (escaped == _nextPull) {
          _taps = 0;
          _enter(Phase.pull, pullDuration);
        } else {
          _escape();
        }
      case Phase.pull:
        ending = Ending.stripped;
      case Phase.secured:
        covered = false;
        _lastRelease = elapsed;
        _nextPull = escaped + 2 + _random.nextInt(easy ? 4 : 3);
        _escape();
    }
  }

  void _escape() {
    escaped++;
    if (_timed && !canWake) {
      lights++;
      if (canWake) {
        choosing = true;
        covered = false;
      }
    }
    _timed = false;
    _planAttack();
  }
}
