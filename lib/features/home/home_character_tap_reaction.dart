import "dart:math" as math;

import "package:flutter/material.dart";
import "package:flutter/services.dart";

/// 홈 캐릭터를 탭하면 게임 캐릭터처럼 반응한다.
///
/// - 깡총: 살짝 움츠렸다가(찌그러짐) 위로 뛰어오르고(늘어남), 착지할 때 다시 찌그러진다.
/// - 도리도리: 좌우로 몸을 흔든다.
/// 탭할 때마다 두 반응을 번갈아 보여주고, 하트가 몇 개 떠오른다.
/// 기존 캐릭터 그림과 움직임(깜빡임·꼬리 등)은 그대로 두고 바깥에서 감싸기만 한다.
class HomeCharacterTapReaction extends StatefulWidget {
  const HomeCharacterTapReaction({
    super.key,
    required this.size,
    required this.child,
  });

  final double size;
  final Widget child;

  @override
  State<HomeCharacterTapReaction> createState() =>
      _HomeCharacterTapReactionState();
}

enum _Reaction { hop, wiggle }

class _HomeCharacterTapReactionState extends State<HomeCharacterTapReaction>
    with SingleTickerProviderStateMixin {
  static const Duration _duration = Duration(milliseconds: 720);

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: _duration,
  );
  final math.Random _random = math.Random();
  _Reaction _reaction = _Reaction.hop;
  int _tapCount = 0;
  List<_Heart> _hearts = const <_Heart>[];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleTap() {
    HapticFeedback.lightImpact();
    final bool reduceMotion =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduceMotion) {
      return;
    }
    setState(() {
      _reaction = _tapCount.isEven ? _Reaction.hop : _Reaction.wiggle;
      _tapCount += 1;
      _hearts = List<_Heart>.generate(3, (int i) {
        return _Heart(
          dx: (i - 1) * 0.22 + (_random.nextDouble() - 0.5) * 0.1,
          delay: i * 0.08,
          scale: 0.8 + _random.nextDouble() * 0.4,
          color: _heartColors[_random.nextInt(_heartColors.length)],
        );
      });
    });
    _controller.forward(from: 0);
  }

  static const List<Color> _heartColors = <Color>[
    Color(0xFFFF7A9A),
    Color(0xFFFFA3B8),
    Color(0xFFFF5C7C),
  ];

  /// 깡총: 움츠림(0~0.18) → 점프(0.18~0.55) → 착지 찌그러짐(0.55~0.75) → 원래대로.
  ({double dy, double sx, double sy, double angle}) _hopFrame(double t) {
    final double s = widget.size;
    if (t < 0.18) {
      final double p = Curves.easeOut.transform(t / 0.18);
      return (dy: 0, sx: 1 + 0.10 * p, sy: 1 - 0.14 * p, angle: 0);
    }
    if (t < 0.55) {
      final double p = (t - 0.18) / 0.37;
      final double height = math.sin(p * math.pi);
      final double stretch = (1 - p) * 0.12;
      return (
        dy: -s * 0.16 * height,
        sx: 1 - stretch * 0.6,
        sy: 1 + stretch,
        angle: 0,
      );
    }
    if (t < 0.75) {
      final double p = (t - 0.55) / 0.2;
      final double squash = math.sin(p * math.pi) * 0.10;
      return (dy: 0, sx: 1 + squash, sy: 1 - squash, angle: 0);
    }
    return (dy: 0, sx: 1, sy: 1, angle: 0);
  }

  /// 도리도리: 좌우로 세 번 흔들며 점점 잦아든다.
  ({double dy, double sx, double sy, double angle}) _wiggleFrame(double t) {
    final double angle = math.sin(t * 6 * math.pi) * 0.14 * (1 - t);
    return (dy: 0, sx: 1, sy: 1, angle: angle);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _handleTap,
      child: AnimatedBuilder(
        animation: _controller,
        child: widget.child,
        builder: (BuildContext context, Widget? child) {
          final double t = _controller.isAnimating ? _controller.value : 1;
          final frame = _reaction == _Reaction.hop
              ? _hopFrame(t)
              : _wiggleFrame(t);
          return Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: <Widget>[
              Transform.translate(
                offset: Offset(0, frame.dy),
                child: Transform.rotate(
                  alignment: const Alignment(0, 0.8),
                  angle: frame.angle,
                  // 발밑을 기준으로 늘어나고 찌그러져야 땅에 붙어 있는 느낌이 난다.
                  child: Transform.scale(
                    alignment: const Alignment(0, 0.8),
                    scaleX: frame.sx,
                    scaleY: frame.sy,
                    child: child,
                  ),
                ),
              ),
              if (_controller.isAnimating)
                for (final _Heart heart in _hearts)
                  _buildHeart(heart, _controller.value),
            ],
          );
        },
      ),
    );
  }

  Widget _buildHeart(_Heart heart, double t) {
    final double p = ((t - heart.delay) / (1 - heart.delay)).clamp(0.0, 1.0);
    if (p <= 0) {
      return const SizedBox.shrink();
    }
    final double s = widget.size;
    final double opacity = p < 0.2 ? p / 0.2 : (1 - p) / 0.8;
    final double iconSize = s * 0.11 * heart.scale;
    return Positioned(
      left: s / 2 + s * heart.dx - iconSize / 2,
      top: s * 0.42 - s * 0.26 * Curves.easeOut.transform(p),
      child: IgnorePointer(
        child: Opacity(
          opacity: opacity.clamp(0.0, 1.0),
          child: Transform.scale(
            scale: 0.6 + 0.4 * Curves.easeOutBack.transform(p),
            child: Icon(Icons.favorite, size: iconSize, color: heart.color),
          ),
        ),
      ),
    );
  }
}

class _Heart {
  const _Heart({
    required this.dx,
    required this.delay,
    required this.scale,
    required this.color,
  });

  final double dx;
  final double delay;
  final double scale;
  final Color color;
}
