import 'dart:math';
import 'package:eye_close/night.dart';
import 'package:flutter_test/flutter_test.dart';

void until(Night n, Phase phase) {
  final start = n.elapsed;
  while (n.phase != phase &&
      n.elapsed - start < 18000 &&
      n.ending == null &&
      !n.choosing) {
    n.advance(10);
  }
  expect(n.phase, phase);
}

void dodge(Night n, {bool perfect = true}) {
  until(n, perfect ? Phase.rush : Phase.reach);
  n.hold(true);
  expect(n.handOnQuilt, isTrue);
  until(n, Phase.grip);
  while (n.phase == Phase.grip && n.ending == null) {
    n.advance(10);
  }
  while (n.pulling && n.ending == null) {
    n.advance(200);
    n.tapQuilt();
  }
  until(n, Phase.stalking);
  expect(n.handOnQuilt, isFalse);
  n.hold(false);
}

void main() {
  Night firstPull(bool easy) {
    final n = Night(easy: easy, random: Random(5));
    dodge(n);
    dodge(n);
    until(n, Phase.rush);
    n.hold(true);
    until(n, Phase.pull);
    return n;
  }

  test('pull starts after two dodges, holding alone loses at the deadline', () {
    final n = firstPull(false);
    final left = n.pullDuration - n.phaseTime;
    n.advance(left - 1);
    expect(n.ending, isNull);
    n.advance(1);
    expect(n.ending, Ending.stripped);
    n.tapQuilt();
    expect(n.taps, 0);
    expect(n.escaped, 2);
    expect(n.lights, 2);
  });
  test('releasing is safe during a pull and each tap counts exactly once', () {
    for (final easy in [true, false]) {
      final n = firstPull(easy);
      final air = n.air;
      n.hold(false);
      expect(n.covered, isTrue);
      expect(n.tapGoal, easy ? 4 : 5);
      for (int i = 0; i < n.tapGoal; i++) {
        n.advance(250);
        n.tapQuilt();
        expect(n.taps, i + 1);
      }
      n.tapQuilt();
      expect(n.phase, Phase.secured);
      expect(n.air, air);
      expect(n.taps, n.tapGoal);
      n.advance(400);
      expect(n.escaped, 3);
      expect(n.lights, 3);
      expect(n.covered, isFalse);
      expect(n.ending, isNull);
      expect(n.phase, Phase.stalking);
    }
  });

  test('a missed rush ends the run even in one large time step', () {
    final n = Night(random: Random(1))..advance(60000);
    final other = Night(random: Random(1));
    while (other.ending == null && other.elapsed < 60000) {
      other.advance(1);
    }
    expect(n.elapsed, other.elapsed);
    expect(n.ending, Ending.caught);
    expect(n.elapsed, inInclusiveRange(3400, 5600));
  });
  test('suffocation and early release have distinct outcomes', () {
    final n = Night()
      ..hold(true)
      ..advance(9000);
    expect(n.ending, Ending.suffocated);
    expect(n.elapsed, Night.capacity);
    final m = Night();
    until(m, Phase.reach);
    m.hold(true);
    until(m, Phase.grip);
    m.hold(false);
    expect(m.ending, Ending.uncovered);
  });
  test('safe early cover gives no light', () {
    final n = Night();
    dodge(n, perfect: false);
    expect(n.escaped, 1);
    expect(n.lights, 0);
    until(n, Phase.lean);
    expect(n.ending, isNull);
    expect(n.breath, 1);
    dodge(n);
    expect(n.lights, 1);
  });
  test(
    'attacks vary in timing and location with visible warnings before every rush',
    () {
      final combinations = <(Origin, AttackStyle)>{};
      final feints = <Origin>{};
      var slams = 0;
      var revisited = false;
      for (int seed = 0; seed < 20; seed++) {
        final n = Night(random: Random(seed));
        Origin? previous;
        final history = <Origin>[];
        for (int i = 0; i < 24; i++) {
          expect(n.origin, isNot(previous));
          previous = n.origin;
          history.add(n.origin);
          if (i == 2) expect(history.toSet().length, 3);
          if (i >= 3 && n.origin == history[i - 2]) revisited = true;
          combinations.add((n.origin, n.style));
          until(n, Phase.lean);
          final start = n.elapsed;
          while (n.phase != Phase.reach &&
              n.elapsed - start < 18000 &&
              n.ending == null) {
            if (n.phase == Phase.recoil) feints.add(n.origin);
            if (n.phase == Phase.vanish) {
              slams++;
              expect(n.origin, Origin.wardrobe);
            }
            n.advance(20);
          }
          expect(n.phase, Phase.reach);
          dodge(n);
          if (n.choosing) n.continueNight();
          expect(n.ending, isNull);
        }
      }
      expect(
        combinations.length,
        Origin.values.length * AttackStyle.values.length,
      );
      expect(feints, containsAll(Origin.values));
      expect(slams, greaterThan(0));
      expect(revisited, isTrue);
    },
  );
  test('hard mode changes on dodge two, easy never baits or freezes', () {
    final specials = <AttackStyle>{AttackStyle.bait, AttackStyle.freeze};
    final seen = <AttackStyle>{};
    final cast = <Ghost>{};
    for (final easy in [true, false]) {
      for (int seed = 0; seed < 25; seed++) {
        final n = Night(easy: easy, random: Random(seed));
        final opening = <Ghost>{};
        Ghost? previous;
        for (int i = 0; i < 14; i++) {
          expect(n.tier, easy ? 0 : min(4, i ~/ 2));
          expect(n.ghost, isNot(previous));
          previous = n.ghost;
          cast.add(n.ghost);
          if (i < 3) opening.add(n.ghost);
          if (easy || i < 2) expect(specials.contains(n.style), isFalse);
          if (!easy && i == 2) {
            seen.add(n.style);
            expect(specials, contains(n.style));
            expect(n.rushMs, lessThan(480));
          }
          if (n.style == AttackStyle.bait) {
            until(n, Phase.decoy);
            expect(n.reaching, isTrue);
            until(n, Phase.recoil);
            expect(n.escaped, i);
          }
          dodge(n);
          if (n.choosing) n.continueNight();
        }
        expect(opening.length, 3);
      }
    }
    expect(seen, specials);
    expect(cast, containsAll(Ghost.values));
  });
  test('covering at the first hand motion is too early for a freeze', () {
    for (var seed = 0; seed < 100; seed++) {
      final n = Night(random: Random(seed));
      dodge(n);
      dodge(n);
      if (n.style != AttackStyle.freeze) continue;
      until(n, Phase.reach);
      n.hold(true);
      n.advance(Night.capacity);
      expect(n.ending, Ending.suffocated);
      expect(n.escaped, 2);
      return;
    }
    fail('No freeze attack in sample');
  });
  test('five precise dodges freeze the clock and permit dawn', () {
    final n = Night();
    n.wake();
    expect(n.ending, isNull);
    for (int i = 0; i < Night.goal; i++) {
      dodge(n);
    }
    expect(n.choosing, isTrue);
    final at = n.elapsed;
    n.advance(60000);
    expect(n.elapsed, at);
    n.wake();
    expect(n.ending, Ending.dawn);
  });
  test(
    'continuing passes a minute, keeps the dawn option and never prompts again',
    () {
      final n = Night(random: Random(22));
      final first = n.reachMs + n.rushMs;
      for (int i = 0; i < Night.goal; i++) {
        dodge(n);
      }
      n.continueNight();
      while (n.elapsed < 120000) {
        dodge(n);
        expect(n.choosing, isFalse);
      }
      expect(n.clock, startsWith('02:'));
      expect(n.reachMs + n.rushMs, lessThan(first));
      n.wake();
      expect(n.ending, Ending.dawn);
    },
  );
  test(
    '200 seeded 5-minute runs with 220ms reaction can survive all patterns',
    () {
      for (var seed = 0; seed < 200; seed++) {
        final n = Night(random: Random(seed));
        var response = 0;
        var prompts = 0;
        while (n.elapsed < 300000 && n.ending == null) {
          n.advance(16);
          if (n.choosing) {
            prompts++;
            n.continueNight();
            response = 0;
          }
          if (n.resisting) {
            response += 16;
            if (response >= 220) {
              n.tapQuilt();
              response = 0;
            }
            continue;
          }
          final desired = n.phase == Phase.grip || n.phase == Phase.rush;
          if (desired != n.covered) {
            response += 16;
            if (response >= 220) {
              n.hold(desired);
              response = 0;
            }
          }
        }
        expect(n.ending, isNull, reason: 'seed $seed');
        expect(prompts, 1);
        expect(n.escaped, greaterThan(40));
      }
    },
  );
}
