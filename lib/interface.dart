import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'night.dart';
import 'scene.dart';

const ivory = Color(0xfff5f0e7);
const red = Color(0xffff5a50);
const fog = Color(0xffc7cbcc);
const gold = Color(0xffffd592);

String score(int ms) {
  final seconds = ((ms % 60000) ~/ 10) / 100;
  if (ms < 60000) return '${seconds.toStringAsFixed(2)}초';
  return '${ms ~/ 60000}:${seconds.toStringAsFixed(2).padLeft(5, '0')}';
}

TextStyle type(
  double size, {
  Color color = ivory,
  double space = 0,
  bool serif = false,
}) => TextStyle(
  fontFamily: serif ? 'GowunBatang' : 'GowunDodum',
  color: color,
  fontSize: size,
  letterSpacing: space,
  fontWeight: serif ? FontWeight.w700 : FontWeight.normal,
  height: 1.3,
  shadows: const [Shadow(color: Colors.black, blurRadius: 6)],
);

Widget smallButton(IconData icon, String hint, VoidCallback onTap) =>
    IconButton(
      tooltip: hint,
      onPressed: onTap,
      icon: Icon(icon, size: 22, color: ivory),
      style: IconButton.styleFrom(
        backgroundColor: const Color(0x65000000),
        side: const BorderSide(color: Color(0x43ffffff)),
        minimumSize: const Size.square(42),
      ),
    );

class ActionButton extends StatelessWidget {
  const ActionButton(
    this.text,
    this.onTap, {
    this.icon = Icons.play_arrow_rounded,
    super.key,
  });
  final String text;
  final VoidCallback onTap;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Transform.rotate(
    angle: -.018,
    child: RepaintBoundary(
      child: CustomPaint(
        painter: const Brush(),
        child: SizedBox(
          width: 270,
          height: 56,
          child: TextButton(
            onPressed: onTap,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 26, color: ivory),
                const SizedBox(width: 10),
                Text(text, style: type(21, serif: true, space: 4)),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

Widget minor(String text, IconData icon, VoidCallback onTap) => TextButton.icon(
  onPressed: onTap,
  icon: Icon(icon, color: fog, size: 18),
  label: Text(text, style: type(15, space: 1.5, color: fog)),
);

Widget caption(String label, {Color color = red}) => Row(
  mainAxisSize: MainAxisSize.min,
  children: [
    for (final i in [0, 1]) ...[
      if (i == 1)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Text(
            label,
            style: type(12, color: color, space: 4, serif: true),
          ),
        ),
      ColoredBox(
        color: color.withValues(alpha: .65),
        child: const SizedBox(width: 26, height: 1),
      ),
    ],
  ],
);

class Home extends StatelessWidget {
  const Home(
    this.art,
    this.easyBest,
    this.hardBest,
    this.start,
    this.help,
    this.volume,
    this.easy,
    this.onEasy, {
    required this.onPrivacy,
    super.key,
  });
  final Artwork art;
  final int easyBest, hardBest;
  final bool easy;
  final ValueChanged<bool> onEasy;
  Widget _record(bool forEasy) {
    final selected = easy == forEasy;
    final color = selected ? gold : fog;
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.emoji_events_outlined, color: color, size: 15),
              const SizedBox(width: 5),
              Text(
                forEasy ? '이지 최고 기록' : '하드 최고 기록',
                style: type(12, color: color, space: .5),
              ),
            ],
          ),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              score(forEasy ? easyBest : hardBest),
              style: type(18, serif: true, color: selected ? ivory : fog),
            ),
          ),
        ],
      ),
    );
  }

  final VoidCallback start, help, onPrivacy;
  final Widget volume;
  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Positioned(
        left: 22,
        top: 20,
        right: 18,
        child: Row(children: [_record(true), _record(false), volume]),
      ),
      Positioned(
        top: 96,
        left: 0,
        right: 0,
        child: Column(
          children: [
            Semantics(
              label: '눈감아',
              image: true,
              child: CustomPaint(
                painter: TitlePaint(art['logo']!),
                size: const Size(268, 89),
              ),
            ),
            const SizedBox(height: 18),
            caption('CLOSE YOUR EYES'),
          ],
        ),
      ),
      Positioned(
        left: 0,
        right: 0,
        bottom: 6,
        child: Column(
          children: [
            SizedBox(
              width: 260,
              child: SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: true, label: Text('이지 모드')),
                  ButtonSegment(value: false, label: Text('하드 모드')),
                ],
                selected: {easy},
                onSelectionChanged: (selection) => onEasy(selection.single),
                selectedIcon: const Icon(Icons.check_rounded, size: 18),
                style: SegmentedButton.styleFrom(
                  backgroundColor: Colors.black87,
                  foregroundColor: fog,
                  selectedBackgroundColor: const Color(0xff49331f),
                  selectedForegroundColor: gold,
                  side: const BorderSide(color: Colors.white38),
                  minimumSize: const Size(0, 48),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  textStyle: type(16, serif: true),
                ),
              ),
            ),
            const SizedBox(height: 18),
            ActionButton('게임 시작', start),
            const SizedBox(height: 9),
            minor('게임 방법', Icons.help_outline_rounded, help),
            TextButton(
              onPressed: onPrivacy,
              child: Text(
                '개인정보처리방침',
                style: type(14, color: fog).copyWith(
                  decoration: TextDecoration.underline,
                  decorationColor: Colors.white54,
                ),
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

class Lights extends StatelessWidget {
  const Lights(this.count, {super.key});
  final int count;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: List.generate(
      Night.goal,
      (i) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 5),
        child: Icon(
          i < count ? Icons.wb_sunny_rounded : Icons.wb_sunny_outlined,
          color: i < count ? gold : Colors.white38,
          size: 17,
          shadows: i < count
              ? const [Shadow(color: Color(0xffffad45), blurRadius: 12)]
              : null,
        ),
      ),
    ),
  );
}

class Hud extends StatelessWidget {
  const Hud(this.n, this.pause, {this.easy = false, super.key});
  final Night n;
  final VoidCallback pause;
  final bool easy;
  String get hint {
    if (n.covered) return n.handOnQuilt ? '숨을 참으세요' : '손을 떼세요';
    if (n.phase == Phase.rush) return '꾹 눌러서 숨으세요';
    if (n.phase == Phase.lean ||
        n.phase == Phase.reach ||
        n.phase == Phase.vanish) {
      return '덮쳐올 때까지 기다리세요';
    }
    return switch (n.origin) {
      Origin.bed => '침대 끝을 살펴보세요',
      Origin.ceiling => '천장을 살펴보세요',
      Origin.wardrobe => '옷장 문을 지켜보세요',
    };
  }

  @override
  Widget build(BuildContext context) {
    final airColor = n.breath < .28 ? gold : const Color(0xffc7e6e9);
    return Stack(
      children: [
        Positioned(
          top: 20,
          right: 18,
          child: smallButton(Icons.pause_rounded, '일시정지', pause),
        ),
        if (!n.resisting)
          Positioned(
            top: 25,
            left: 0,
            right: 0,
            child: IgnorePointer(
              child: Column(
                children: [
                  Text(
                    easy ? '이지' : '하드',
                    style: type(13, space: 3, color: fog),
                  ),
                  Text(n.clock, style: type(34, space: 3, serif: true)),
                  const SizedBox(height: 10),
                  Lights(n.lights),
                ],
              ),
            ),
          ),
        if (n.resisting)
          Positioned.fill(child: IgnorePointer(child: QuiltPrompt(n)))
        else
          Positioned(
            left: 0,
            right: 0,
            bottom: 50,
            child: IgnorePointer(
              child: Column(
                children: [
                  if (easy && hint.isNotEmpty) ...[
                    Icon(
                      n.covered
                          ? (n.handOnQuilt
                                ? Icons.visibility_off_outlined
                                : Icons.keyboard_double_arrow_down_rounded)
                          : n.phase == Phase.rush
                          ? Icons.touch_app_outlined
                          : Icons.visibility_outlined,
                      color: ivory,
                      size: 28,
                    ),
                    const SizedBox(height: 8),
                    Text(hint, style: type(20, space: 1, serif: true)),
                    const SizedBox(height: 22),
                  ],
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.air_rounded, color: airColor, size: 21),
                      const SizedBox(width: 6),
                      Text('숨', style: type(15, color: airColor)),
                      const SizedBox(width: 12),
                      SizedBox(
                        width: 176,
                        child: LinearProgressIndicator(
                          value: n.breath,
                          minHeight: 4,
                          backgroundColor: Colors.white24,
                          color: airColor,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class QuiltPrompt extends StatelessWidget {
  const QuiltPrompt(this.n, {super.key});
  final Night n;

  @override
  Widget build(BuildContext context) {
    final beat = (1 - math.cos(n.phaseTime * math.pi / 165)) / 2;
    final color = n.pulling ? red : gold;
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.transparent, Color(0xd9000000), Color(0xe6000000)],
          stops: [.4, .68, 1],
        ),
      ),
      child: Align(
        alignment: const Alignment(0, .57),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox.square(
              dimension: 96,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Positioned.fill(
                    child: CircularProgressIndicator(
                      value: n.pulling ? 1 - n.phaseProgress : 1,
                      color: color,
                      strokeWidth: 4,
                      backgroundColor: Colors.white24,
                      strokeCap: StrokeCap.round,
                    ),
                  ),
                  if (n.pulling)
                    Container(
                      width: 54 + beat * 32,
                      height: 54 + beat * 32,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: red.withValues(alpha: .12 + .4 * n.tapKick),
                        border: Border.all(
                          color: red.withValues(alpha: 1 - beat),
                          width: 2,
                        ),
                      ),
                    ),
                  Transform.translate(
                    offset: Offset(0, n.pulling ? beat * 8 - 3 : 0),
                    child: Icon(
                      n.pulling ? Icons.touch_app_rounded : Icons.check_rounded,
                      size: 56 - n.tapKick * 8,
                      color: ivory,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Text(
              n.pulling ? '화면을 연타하세요!' : '이불을 지켰어요',
              style: type(25, serif: true, space: 1),
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(
                n.tapGoal,
                (i) => Container(
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: 28,
                  height: 6,
                  decoration: BoxDecoration(
                    color: i < n.taps ? gold : Colors.white24,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              '${n.taps} / ${n.tapGoal}',
              style: type(18, color: gold, serif: true),
            ),
          ],
        ),
      ),
    );
  }
}

class DawnChoice extends StatelessWidget {
  const DawnChoice(
    this.n,
    this.wake,
    this.stay, {
    required this.easy,
    super.key,
  });
  final Night n;
  final bool easy;
  final VoidCallback wake, stay;
  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Lights(n.lights),
        const SizedBox(height: 22),
        Text('창밖이 밝아진다', style: type(32, serif: true, space: 2)),
        const SizedBox(height: 18),
        caption(easy ? '이지 모드' : '하드 모드', color: gold),
        const SizedBox(height: 8),
        Text(
          '${score(n.elapsed)} 생존  ·  기록 저장 완료',
          style: type(16, color: gold),
        ),
        const SizedBox(height: 52),
        Text('이제 눈을 떠도 괜찮아.', style: type(20, serif: true)),
        const SizedBox(height: 32),
        ActionButton('아침 맞이하기', wake, icon: Icons.wb_sunny_outlined),
        const SizedBox(height: 22),
        minor('기록 도전 계속하기', Icons.timelapse, stay),
        const SizedBox(height: 20),
        Text('계속해도 일시정지에서 아침을 맞을 수 있어요.', style: type(14, color: fog)),
      ],
    ),
  );
}

class Guide extends StatelessWidget {
  const Guide(this.close, this.play, {super.key});
  final VoidCallback close, play;
  @override
  Widget build(BuildContext context) {
    Widget line(IconData icon, Color color, String heading, String body) =>
        Padding(
          padding: const EdgeInsets.only(bottom: 20),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: color, size: 29),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(heading, style: type(20, serif: true, color: color)),
                    const SizedBox(height: 8),
                    Text(
                      body,
                      style: type(16, color: fog).copyWith(height: 1.55),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
    return Stack(
      children: [
        Positioned(
          top: 20,
          right: 18,
          child: smallButton(Icons.close, '닫기', close),
        ),
        Positioned.fill(
          top: 54,
          bottom: 14,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                caption('ENDLESS'),
                const SizedBox(height: 16),
                Text('게임 방법', style: type(34, serif: true, space: 4)),
                const SizedBox(height: 26),
                SizedBox(
                  width: 310,
                  child: Column(
                    children: [
                      line(
                        Icons.touch_app_outlined,
                        red,
                        '몸이 덮쳐올 때 꾹 누르세요',
                        '침대 끝, 천장, 옷장을 살피세요.\n붉은빛과 손짓에 속지 마세요.',
                      ),
                      line(
                        Icons.keyboard_double_arrow_down_rounded,
                        ivory,
                        '손자국이 사라지면 떼세요',
                        '이불을 내려야 숨이 돌아와요.\n숨이 다하면 이불 안에서도 잡혀요.',
                      ),
                      line(
                        Icons.touch_app_rounded,
                        red,
                        '이불을 들추면 연타하세요',
                        '손가락 그림이 뜨면 손을 떼고\n붉은 원이 사라지기 전에 연타하세요.',
                      ),
                      line(
                        Icons.wb_sunny_outlined,
                        gold,
                        '빛 다섯 개로 아침을 여세요',
                        '손을 뻗은 뒤 덮쳐올 때 피하면 빛을\n얻어요. 계속 버텨도 시간제한은 없어요.',
                      ),
                    ],
                  ),
                ),
                Text(
                  '이지는 조작 안내가 나와요.\n하드는 두 번 피할 때마다 더 까다로워져요.',
                  textAlign: TextAlign.center,
                  style: type(15, color: fog),
                ),
                const SizedBox(height: 22),
                ActionButton('게임 시작', play),
                const SizedBox(height: 24),
                Text('갑자기 나타나는 공포 장면이 있습니다.', style: type(14, color: fog)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class Result extends StatelessWidget {
  const Result(
    this.n,
    this.best,
    this.record,
    this.retry,
    this.home, {
    this.easy = false,
    super.key,
  });
  final Night n;
  final int best;
  final bool record, easy;
  final VoidCallback retry, home;
  @override
  Widget build(BuildContext context) {
    final won = n.ending == Ending.dawn;
    final title = switch (n.ending!) {
      Ending.caught || Ending.uncovered => '들켰다',
      Ending.stripped => '이불을 빼앗겼다',
      Ending.suffocated => '이불 속에 있었다',
      Ending.dawn => '아침이 밝았다',
    };
    final detail = switch (n.ending!) {
      Ending.caught => '귀신이 덮쳐오는 순간 이불을 올리세요.',
      Ending.uncovered => '이불 위에 아직 손자국이 남아 있었어요.',
      Ending.stripped => '손가락 그림이 뜨면 화면을 빠르게 연타하세요.',
      Ending.suffocated => '숨이 다했어요. 너무 일찍 숨지 마세요.',
      Ending.dawn => '당신은 긴 악몽에서 깨어났다.',
    };
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          caption(easy ? '이지 모드' : '하드 모드', color: won ? gold : red),
          const SizedBox(height: 16),
          Text(title, style: type(38, serif: true, space: 3)),
          const SizedBox(height: 18),
          Text(detail, style: type(16, color: fog)),
          const SizedBox(height: 82),
          Text(
            record ? '최고 기록 경신' : '생존 시간',
            style: type(16, space: 2, color: record ? gold : fog),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: 320,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(score(n.elapsed), style: type(46, serif: true)),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            '최고 기록  ${score(best)}     ·     회피  ${n.escaped}회',
            style: type(16, color: fog),
          ),
          const SizedBox(height: 22),
          Lights(n.lights),
          const SizedBox(height: 58),
          ActionButton('다시 도전', retry, icon: Icons.replay_rounded),
          const SizedBox(height: 18),
          minor('처음으로', Icons.home_outlined, home),
        ],
      ),
    );
  }
}
