import 'dart:async';
import 'dart:math';
import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/audio/audio_manager.dart';
import '../../core/widgets/boutique_game_chrome.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Magic Snow Globe Studio — 반짝반짝 마법 스노우볼 (4~6세 원터치 감성 놀이)
// 모드 전환·글자 읽기 없이 큰 아이콘 톡톡! 바로 흔들고 오르골 듣는 3D 크리스털 스노우볼
// ─────────────────────────────────────────────────────────────────────────────

enum _GlobeTheme {
  winter(
    id: 'winter',
    name: '겨울 마을',
    emoji: '❄️',
    skyTop: Color(0xFF1F3B6D),
    skyMid: Color(0xFF4B7BB6),
    skyBottom: Color(0xFFD6EEFF),
    groundTop: Color(0xFFFFFFFF),
    groundBottom: Color(0xFFCAE6FA),
    baseLight: Color(0xFFDF6C7D),
    baseDark: Color(0xFF9C2F43),
    accent: Color(0xFF4285F4),
    useLullaby: false,
  ),
  sakura(
    id: 'sakura',
    name: '벚꽃 숲',
    emoji: '🌸',
    skyTop: Color(0xFFFFB7D5),
    skyMid: Color(0xFFFFDCEB),
    skyBottom: Color(0xFFFFF6F9),
    groundTop: Color(0xFFFFF0F6),
    groundBottom: Color(0xFFF6C2D9),
    baseLight: Color(0xFFE789A9),
    baseDark: Color(0xFFB5486E),
    accent: Color(0xFFE91E63),
    useLullaby: true,
  ),
  ocean(
    id: 'ocean',
    name: '산호 바다',
    emoji: '🌊',
    skyTop: Color(0xFF0A6C86),
    skyMid: Color(0xFF28A4B8),
    skyBottom: Color(0xFFB6F0F2),
    groundTop: Color(0xFFFFF2D6),
    groundBottom: Color(0xFFE5C590),
    baseLight: Color(0xFF4FB8B0),
    baseDark: Color(0xFF1B7773),
    accent: Color(0xFF00897B),
    useLullaby: true,
  ),
  space(
    id: 'space',
    name: '별빛 성',
    emoji: '🌙',
    skyTop: Color(0xFF191645),
    skyMid: Color(0xFF47378C),
    skyBottom: Color(0xFFB39DDB),
    groundTop: Color(0xFFE1D5F7),
    groundBottom: Color(0xFF9C84D6),
    baseLight: Color(0xFF7B5FB8),
    baseDark: Color(0xFF422C78),
    accent: Color(0xFF7E57C2),
    useLullaby: false,
  );

  final String id;
  final String name;
  final String emoji;
  final Color skyTop;
  final Color skyMid;
  final Color skyBottom;
  final Color groundTop;
  final Color groundBottom;
  final Color baseLight;
  final Color baseDark;
  final Color accent;
  final bool useLullaby;

  const _GlobeTheme({
    required this.id,
    required this.name,
    required this.emoji,
    required this.skyTop,
    required this.skyMid,
    required this.skyBottom,
    required this.groundTop,
    required this.groundBottom,
    required this.baseLight,
    required this.baseDark,
    required this.accent,
    required this.useLullaby,
  });
}

enum _GlobeFigure {
  snowman('snowman', '눈사람', '⛄'),
  unicorn('unicorn', '유니콘', '🦄'),
  bear('bear', '곰돌이', '🐻'),
  penguin('penguin', '펭귄', '🐧'),
  dino('dino', '공룡', '🦖'),
  cat('cat', '고양이', '🐱');

  final String id;
  final String name;
  final String emoji;
  const _GlobeFigure(this.id, this.name, this.emoji);
}

enum _FlakeStyle {
  snow('snow', '눈송이', '❄️', [Color(0xFFFFFFFF), Color(0xFFE3F4FF)]),
  petal('petal', '벚꽃잎', '🌸', [Color(0xFFFFB7D5), Color(0xFFFFDCEB), Color(0xFFFFFFFF)]),
  star('star', '황금별', '⭐', [Color(0xFFFFE082), Color(0xFFFFCA28), Color(0xFFFFFFFF)]),
  heart('heart', '하트빛', '💖', [Color(0xFFFF80AB), Color(0xFFFFB2CE), Color(0xFFFFFFFF)]),
  rainbow('rainbow', '무지개', '🌈', [
    Color(0xFFFF8AB4),
    Color(0xFFFFDA6B),
    Color(0xFF6DD0FF),
    Color(0xFF68CEC1),
    Color(0xFFC98BDB),
  ]);

  final String id;
  final String name;
  final String emoji;
  final List<Color> colors;
  const _FlakeStyle(this.id, this.name, this.emoji, this.colors);
}

class _SnowFlake {
  double x; // normalized inside unit circle (-0.95 ~ 0.95)
  double y; // -0.95 ~ 0.72
  double vx;
  double vy;
  double size;
  double angle;
  double vAngle;
  double phase;
  int colorIdx;

  _SnowFlake({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.size,
    required this.angle,
    required this.vAngle,
    required this.phase,
    required this.colorIdx,
  });
}

class _WaterBubble {
  double x;
  double y;
  double r;
  double speed;

  _WaterBubble({
    required this.x,
    required this.y,
    required this.r,
    required this.speed,
  });
}

enum _CustomizeTab {
  figure('⛄', '친구'),
  theme('🌈', '배경'),
  flake('✨', '눈가루');

  final String emoji;
  final String label;
  const _CustomizeTab(this.emoji, this.label);
}

class SnowGlobeGame extends StatefulWidget {
  const SnowGlobeGame({super.key});

  @override
  State<SnowGlobeGame> createState() => _SnowGlobeGameState();
}

class _SnowGlobeGameState extends State<SnowGlobeGame>
    with TickerProviderStateMixin {
  final Random _rng = Random();
  final List<_SnowFlake> _flakes = [];
  final List<_WaterBubble> _bubbles = [];

  _GlobeTheme _theme = _GlobeTheme.winter;
  _GlobeFigure _figure = _GlobeFigure.snowman;
  _FlakeStyle _flakeStyle = _FlakeStyle.snow;
  _CustomizeTab _activeTab = _CustomizeTab.figure;

  bool _isLightOn = true;
  bool _isMusicPlaying = false;
  bool _hasHeardShakeVoice = false;
  bool _hasHeardMusicVoice = false;

  double _waterLevel = 0.0; // 입장 시 자동으로 찰랑이며 채워짐
  double _targetWaterLevel = 1.0;
  double _globeTilt = 0.0;
  double _globeTiltVel = 0.0;
  double _globeShiftX = 0.0;
  double _globeShiftVel = 0.0;
  double _figureBounce = 0.0;
  double _windupAngle = 0.0;
  double _swirlEnergy = 0.0;
  double _elapsed = 0.0;

  DateTime _lastShakeSound = DateTime.fromMillisecondsSinceEpoch(0);
  Timer? _introTimer;
  Timer? _musicStopTimer;

  late ConfettiController _confettiCtrl;
  late Ticker _ticker;

  @override
  void initState() {
    super.initState();
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

    _confettiCtrl = ConfettiController(duration: const Duration(seconds: 2));
    _initFlakes(settled: false);

    _ticker = createTicker((_) {
      _updatePhysics(0.016);
    })..start();

    _introTimer = Timer(const Duration(milliseconds: 350), () {
      if (mounted) {
        AudioManager.instance.playVoice('audio/voice_snowglobe_intro.wav');
        _applyShakeImpulse(18, -22, strong: false);
      }
    });
  }

  @override
  void dispose() {
    _introTimer?.cancel();
    _musicStopTimer?.cancel();
    AudioManager.instance.stopSnowGlobeMusicBox();
    _ticker.dispose();
    _confettiCtrl.dispose();
    super.dispose();
  }

  void _initFlakes({required bool settled}) {
    _flakes.clear();
    for (int i = 0; i < 105; i++) {
      final a = _rng.nextDouble() * 2 * pi;
      final r = sqrt(_rng.nextDouble()) * 0.86;
      final x = cos(a) * r;
      final y = settled
          ? (0.48 + _rng.nextDouble() * 0.20)
          : (sin(a) * r).clamp(-0.88, 0.66);
      _flakes.add(
        _SnowFlake(
          x: x.clamp(-0.78, 0.78),
          y: y,
          vx: 0,
          vy: 0,
          size: 2.2 + _rng.nextDouble() * 4.4,
          angle: _rng.nextDouble() * 2 * pi,
          vAngle: (_rng.nextDouble() - 0.5) * 2.4,
          phase: _rng.nextDouble() * 2 * pi,
          colorIdx: i % 5,
        ),
      );
    }
  }

  void _updatePhysics(double dt) {
    _elapsed += dt;

    // 1. 물 채우기 애니메이션 + 기포 상승
    if ((_targetWaterLevel - _waterLevel).abs() > 0.002) {
      _waterLevel += (_targetWaterLevel - _waterLevel) * min(1.0, 2.8 * dt);
      if (_waterLevel < _targetWaterLevel - 0.04 && _rng.nextDouble() < 0.42) {
        _bubbles.add(
          _WaterBubble(
            x: (_rng.nextDouble() - 0.5) * 1.1,
            y: 0.62,
            r: 2.0 + _rng.nextDouble() * 4.0,
            speed: 0.45 + _rng.nextDouble() * 0.45,
          ),
        );
      }
    } else {
      _waterLevel = _targetWaterLevel;
    }

    for (final b in _bubbles) {
      b.y -= b.speed * dt;
      b.x += sin(_elapsed * 5 + b.r) * 0.08 * dt;
    }
    _bubbles.removeWhere((b) => b.y < 0.72 - _waterLevel * 1.55);

    // 2. 유리구슬 탄성 복원 물리
    _globeTiltVel += (-36.0 * _globeTilt) * dt;
    _globeTiltVel *= 0.84;
    _globeTilt = (_globeTilt + _globeTiltVel * dt).clamp(-0.28, 0.28);

    _globeShiftVel += (-48.0 * _globeShiftX) * dt;
    _globeShiftVel *= 0.82;
    _globeShiftX = (_globeShiftX + _globeShiftVel * dt).clamp(-26.0, 26.0);

    // 3. 피규어 점프 감쇠 & 오르골 태엽 회전
    if (_figureBounce > 0.003) {
      _figureBounce *= 0.88;
    } else {
      _figureBounce = 0.0;
    }

    if (_isMusicPlaying) {
      _windupAngle += 3.2 * dt;
      if (_swirlEnergy < 0.28) {
        _swirlEnergy += 0.35 * dt;
      }
    } else if (_swirlEnergy > 0.002) {
      _swirlEnergy *= 0.985;
    }

    // 4. 유체 소용돌이 + 부력 눈보라 물리
    for (final f in _flakes) {
      final floorY = 0.60 + (1 - f.x * f.x).clamp(0.0, 1.0) * 0.12;
      if (_swirlEnergy > 0.05 || f.y < floorY - 0.01) {
        final swirlForce = _swirlEnergy * 1.45;
        f.vx += (-f.y * swirlForce + sin(_elapsed * 2.4 + f.phase) * 0.18) * dt;
        f.vy += (f.x * swirlForce * 0.55 - _swirlEnergy * 0.55) * dt;

        final gravity = _waterLevel > 0.5 ? 0.22 : 0.42;
        f.vy += gravity * dt;

        f.vx *= 0.965;
        f.vy *= 0.965;

        f.x += f.vx * dt;
        f.y += f.vy * dt;
        f.angle += f.vAngle * dt;

        final dist = sqrt(f.x * f.x + f.y * f.y);
        if (dist > 0.88) {
          final nx = f.x / dist;
          final ny = f.y / dist;
          f.x = nx * 0.88;
          f.y = ny * 0.88;
          final dot = f.vx * nx + f.vy * ny;
          if (dot > 0) {
            f.vx -= 1.6 * dot * nx;
            f.vy -= 1.6 * dot * ny;
          }
        }

        if (f.y > floorY) {
          f.y = floorY;
          f.vy = 0;
          f.vx *= 0.5;
        }
      }
    }

    if (mounted) setState(() {});
  }

  void _applyShakeImpulse(double dx, double dy, {bool strong = false}) {
    final power = strong ? 1.0 : ((dx.abs() + dy.abs()) / 38.0).clamp(0.25, 1.0);
    _swirlEnergy = (_swirlEnergy + power * 0.65).clamp(0.0, 1.0);
    _globeTiltVel += (dx.clamp(-40, 40) * 0.045);
    _globeShiftVel += (dx.clamp(-40, 40) * 1.1);

    for (final f in _flakes) {
      final boost = strong ? 1.55 : (0.75 + power * 0.95);
      f.vx += (dx * 0.015 + (_rng.nextDouble() - 0.5) * 1.4) * boost;
      f.vy += (-0.75 - _rng.nextDouble() * 1.35) * boost;
    }

    final now = DateTime.now();
    if (now.difference(_lastShakeSound).inMilliseconds >= 520) {
      _lastShakeSound = now;
      HapticFeedback.lightImpact();
      final shouldSpeak = !_hasHeardShakeVoice;
      if (shouldSpeak) _hasHeardShakeVoice = true;
      AudioManager.instance.playSnowGlobeShake(speak: shouldSpeak);
    }
  }

  void _triggerBigShake() {
    HapticFeedback.mediumImpact();
    _globeTiltVel += (_rng.nextBool() ? 1 : -1) * 2.4;
    _figureBounce = 0.95;
    _applyShakeImpulse(28, -32, strong: true);
  }

  void _triggerMusicBox() {
    HapticFeedback.mediumImpact();
    _musicStopTimer?.cancel();
    final shouldSpeak = !_hasHeardMusicVoice;
    _hasHeardMusicVoice = true;
    AudioManager.instance.playSnowGlobeMusicBox(
      useLullaby: _theme.useLullaby,
      speak: shouldSpeak,
    );
    setState(() {
      _isMusicPlaying = true;
      _figureBounce = 1.0;
      _swirlEnergy = max(_swirlEnergy, 0.55);
    });
    _applyShakeImpulse(14, -18, strong: false);

    _musicStopTimer = Timer(const Duration(milliseconds: 5800), () {
      if (mounted) setState(() => _isMusicPlaying = false);
    });
  }

  void _toggleMoodLight() {
    HapticFeedback.selectionClick();
    setState(() => _isLightOn = !_isLightOn);
    AudioManager.instance.playSnowGlobeLightToggle(isOn: _isLightOn);
  }

  void _triggerMagicSurprise() {
    HapticFeedback.heavyImpact();
    final nextThemes = _GlobeTheme.values.where((t) => t != _theme).toList();
    final nextFigures = _GlobeFigure.values.where((f) => f != _figure).toList();
    final nextFlakes = _FlakeStyle.values.where((fl) => fl != _flakeStyle).toList();

    setState(() {
      _theme = nextThemes[_rng.nextInt(nextThemes.length)];
      _figure = nextFigures[_rng.nextInt(nextFigures.length)];
      _flakeStyle = nextFlakes[_rng.nextInt(nextFlakes.length)];
      _waterLevel = 0.25;
      _targetWaterLevel = 1.0;
      _figureBounce = 1.0;
    });
    AudioManager.instance.playSnowGlobeWaterFill(speak: false);
    _confettiCtrl.play();
    _applyShakeImpulse(24, -28, strong: true);
  }

  void _onTapGlobeFigure() {
    HapticFeedback.lightImpact();
    AudioManager.instance.playSnowGlobeFigureTap(_figure.id);
    setState(() => _figureBounce = 1.0);
    _applyShakeImpulse(10, -16, strong: false);
  }

  @override
  Widget build(BuildContext context) {
    final bgColors = _isLightOn
        ? switch (_theme) {
            _GlobeTheme.winter => const [
                Color(0xFFDDF0FF),
                Color(0xFFF3F8FF),
                Color(0xFFFFF5E6),
              ],
            _GlobeTheme.sakura => const [
                Color(0xFFFFE4F0),
                Color(0xFFFFF3F8),
                Color(0xFFFFF6E8),
              ],
            _GlobeTheme.ocean => const [
                Color(0xFFD6F4F7),
                Color(0xFFEDFBF9),
                Color(0xFFFFF6E6),
              ],
            _GlobeTheme.space => const [
                Color(0xFFE5DDF7),
                Color(0xFFF3ECFF),
                Color(0xFFFFF4E6),
              ],
          }
        : const [
            Color(0xFF212442),
            Color(0xFF33365D),
            Color(0xFF474166),
          ];

    return PopScope(
      canPop: true,
      child: Scaffold(
        body: AnimatedContainer(
          duration: const Duration(milliseconds: 520),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: bgColors,
            ),
          ),
          child: Stack(
            children: [
              // 1. 아기자기한 동화 공방 창가 & 요정 전구 배경 일러스트
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: _WorkshopBackdropPainter(
                      accent: _theme.accent,
                      elapsed: _elapsed,
                      lightOn: _isLightOn,
                    ),
                  ),
                ),
              ),

              // 2. 군더더기 없는 3단 구조 (미니멀 상단바 · 커다란 스노우볼 · 큰 아이콘 하단 독)
              SafeArea(
                child: Column(
                  children: [
                    BoutiqueTopBar(
                      title: '마법 스노우볼',
                      emoji: '🔮',
                      accentColor: _theme.accent,
                      onBack: () => Navigator.of(context).pop(),
                      trailing: [
                        BoutiqueCircleIcon(
                          icon: _isLightOn
                              ? Icons.lightbulb_rounded
                              : Icons.lightbulb_outline_rounded,
                          iconColor: _isLightOn
                              ? const Color(0xFFE6A100)
                              : BoutiquePalette.cocoaSoft,
                          fillColor: _isLightOn
                              ? const Color(0xFFFFF8DC)
                              : BoutiquePalette.milky,
                          tooltip: '불 켜기/끄기',
                          size: 40,
                          onTap: _toggleMoodLight,
                        ),
                        BoutiqueCircleIcon(
                          icon: Icons.auto_awesome_rounded,
                          iconColor: const Color(0xFF9C27B0),
                          fillColor: const Color(0xFFF8ECFF),
                          tooltip: '마법 변신',
                          size: 40,
                          onTap: _triggerMagicSurprise,
                        ),
                      ],
                    ),

                    // 3. 중앙 커다란 3D 크리스털 스노우볼 (터치=점프, 문지르기=눈보라)
                    Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: _onTapGlobeFigure,
                        onPanUpdate: (details) {
                          _applyShakeImpulse(
                            details.delta.dx,
                            details.delta.dy,
                          );
                        },
                        child: CustomPaint(
                          painter: _SnowGlobePainter(
                            theme: _theme,
                            figure: _figure,
                            flakeStyle: _flakeStyle,
                            flakes: _flakes,
                            bubbles: _bubbles,
                            waterLevel: _waterLevel,
                            isLightOn: _isLightOn,
                            isMusicPlaying: _isMusicPlaying,
                            globeTilt: _globeTilt,
                            globeShiftX: _globeShiftX,
                            figureBounce: _figureBounce,
                            windupAngle: _windupAngle,
                            elapsed: _elapsed,
                          ),
                          child: const SizedBox.expand(),
                        ),
                      ),
                    ),

                    // 4. 4~6세 전용 원터치 큰 아이콘 독
                    _buildSimpleKidDock(),
                    const SizedBox(height: 10),
                  ],
                ),
              ),

              // 5. 마법 변신 컨페티
              Align(
                alignment: Alignment.topCenter,
                child: IgnorePointer(
                  child: ConfettiWidget(
                    confettiController: _confettiCtrl,
                    blastDirectionality: BlastDirectionality.explosive,
                    shouldLoop: false,
                    numberOfParticles: 30,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSimpleKidDock() {
    return BoutiqueBottomDock(
      accentColor: _theme.accent,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 11),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 1줄: 3개 큰 탭 (친구 / 배경 / 눈가루)
          Row(
            children: _CustomizeTab.values.map((tab) {
              final selected = _activeTab == tab;
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      AudioManager.instance.playClick();
                      setState(() => _activeTab = tab);
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(vertical: 7),
                      decoration: BoxDecoration(
                        color: selected
                            ? _theme.accent.withValues(alpha: 0.16)
                            : const Color(0xFFF7F4EF),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: selected
                              ? _theme.accent
                              : Colors.black.withValues(alpha: 0.06),
                          width: selected ? 2 : 1,
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(tab.emoji, style: const TextStyle(fontSize: 16)),
                          const SizedBox(width: 4),
                          Text(
                            tab.label,
                            style: GoogleFonts.jua(
                              fontSize: 13.5,
                              color: selected
                                  ? _theme.accent
                                  : BoutiquePalette.cocoaSoft,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 10),

          // 2줄: 선택된 탭의 커다란 동그라미 아이콘 버튼들 (글자 없이 직관적으로 톡톡!)
          SizedBox(
            height: 58,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: _buildRoundPickers(),
              ),
            ),
          ),
          const SizedBox(height: 10),

          // 3줄: 2개 핵심 놀이 버튼 (흔들기 + 오르골)
          Row(
            children: [
              Expanded(
                child: BoutiqueActionButton(
                  emoji: '🌪️',
                  label: '흔들기!',
                  startColor: const Color(0xFF64B5F6),
                  endColor: const Color(0xFF1E88E5),
                  expand: true,
                  padding: const EdgeInsets.symmetric(
                    vertical: 12,
                    horizontal: 10,
                  ),
                  fontSize: 16,
                  onTap: _triggerBigShake,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: BoutiqueActionButton(
                  emoji: '🎵',
                  label: _isMusicPlaying ? '노래 중~' : '오르골',
                  startColor: const Color(0xFFFF8BB5),
                  endColor: const Color(0xFFE91E63),
                  expand: true,
                  padding: const EdgeInsets.symmetric(
                    vertical: 12,
                    horizontal: 10,
                  ),
                  fontSize: 16,
                  onTap: _triggerMusicBox,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  List<Widget> _buildRoundPickers() {
    switch (_activeTab) {
      case _CustomizeTab.figure:
        return _GlobeFigure.values.map((f) {
          final selected = _figure == f;
          return _buildBigCircleTile(
            emoji: f.emoji,
            selected: selected,
            accent: _theme.accent,
            bgGradient: [
              Colors.white,
              _theme.accent.withValues(alpha: selected ? 0.22 : 0.08),
            ],
            onTap: () {
              HapticFeedback.selectionClick();
              AudioManager.instance.playSnowGlobeFigureTap(f.id);
              setState(() {
                _figure = f;
                _figureBounce = 1.0;
              });
              _applyShakeImpulse(10, -14, strong: false);
            },
          );
        }).toList();

      case _CustomizeTab.theme:
        return _GlobeTheme.values.map((t) {
          final selected = _theme == t;
          return _buildBigCircleTile(
            emoji: t.emoji,
            selected: selected,
            accent: t.accent,
            bgGradient: [t.skyBottom, t.skyMid],
            onTap: () {
              HapticFeedback.selectionClick();
              AudioManager.instance.playSnowGlobeGlitter();
              setState(() {
                _theme = t;
                _figureBounce = 0.85;
              });
              _applyShakeImpulse(16, -20, strong: false);
            },
          );
        }).toList();

      case _CustomizeTab.flake:
        return _FlakeStyle.values.map((fl) {
          final selected = _flakeStyle == fl;
          return _buildBigCircleTile(
            emoji: fl.emoji,
            selected: selected,
            accent: const Color(0xFFE5A93C),
            bgGradient: [
              const Color(0xFFFFFBF0),
              fl.colors.first.withValues(alpha: 0.45),
            ],
            onTap: () {
              HapticFeedback.selectionClick();
              AudioManager.instance.playSnowGlobeGlitter(pitch: 1.12);
              setState(() => _flakeStyle = fl);
              _applyShakeImpulse(22, -26, strong: true);
            },
          );
        }).toList();
    }
  }

  Widget _buildBigCircleTile({
    required String emoji,
    required bool selected,
    required Color accent,
    required List<Color> bgGradient,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 5),
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutBack,
          width: selected ? 56 : 48,
          height: selected ? 56 : 48,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: bgGradient,
            ),
            border: Border.all(
              color: selected ? accent : const Color(0xFFFFFDF8),
              width: selected ? 3.2 : 2.2,
            ),
            boxShadow: [
              if (selected)
                BoxShadow(
                  color: accent.withValues(alpha: 0.38),
                  offset: const Offset(0, 4),
                  blurRadius: 12,
                  spreadRadius: 0.5,
                )
              else
                BoxShadow(
                  color: const Color(0xFF5D4037).withValues(alpha: 0.11),
                  offset: const Offset(0, 3),
                  blurRadius: 6,
                ),
            ],
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              // 유리알 상단 광택 하이라이트
              Positioned(
                top: 4,
                child: Container(
                  width: selected ? 26 : 20,
                  height: selected ? 9 : 7,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              Text(
                emoji,
                style: TextStyle(fontSize: selected ? 27 : 22),
              ),
              if (selected)
                Positioned(
                  right: 3,
                  bottom: 3,
                  child: Container(
                    width: 11,
                    height: 11,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: accent,
                      border: Border.all(color: Colors.white, width: 1.5),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// 3D Crystal Snow Globe, Storybook Dioramas, Boutique Chibi Figures & Carousel Base
// ─────────────────────────────────────────────────────────────────────────────

class _SnowGlobePainter extends CustomPainter {
  final _GlobeTheme theme;
  final _GlobeFigure figure;
  final _FlakeStyle flakeStyle;
  final List<_SnowFlake> flakes;
  final List<_WaterBubble> bubbles;
  final double waterLevel;
  final bool isLightOn;
  final bool isMusicPlaying;
  final double globeTilt;
  final double globeShiftX;
  final double figureBounce;
  final double windupAngle;
  final double elapsed;

  _SnowGlobePainter({
    required this.theme,
    required this.figure,
    required this.flakeStyle,
    required this.flakes,
    required this.bubbles,
    required this.waterLevel,
    required this.isLightOn,
    required this.isMusicPlaying,
    required this.globeTilt,
    required this.globeShiftX,
    required this.figureBounce,
    required this.windupAngle,
    required this.elapsed,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final r = min(w * 0.41, h * 0.375).clamp(88.0, 178.0);
    final center = Offset(w * 0.5 + globeShiftX, h * 0.435);

    // 0. 받침대 아래 레이스 도일리 매트 + 부드러운 접지 그림자
    _drawLaceCoaster(canvas, Offset(center.dx, center.dy + r * 1.24), r);

    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(center.dx, center.dy + r * 1.24),
        width: r * 1.62,
        height: r * 0.22,
      ),
      Paint()
        ..color = (isLightOn ? const Color(0x285D4037) : const Color(0x550E0E24))
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9),
    );

    // 구슬 주변 따뜻한 크리스털 후광 (어두운 무드일수록 영롱하게 발광!)
    final auraAlpha = isLightOn ? 0.34 : 0.62;
    canvas.drawCircle(
      center,
      r * 1.24,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFFFF5B8).withValues(alpha: auraAlpha),
            theme.accent.withValues(alpha: isLightOn ? 0.14 : 0.28),
            Colors.transparent,
          ],
          stops: const [0.35, 0.72, 1.0],
        ).createShader(Rect.fromCircle(center: center, radius: r * 1.24)),
    );

    // 구슬 바깥에 은은히 반짝이는 작은 요정 별빛 4개
    for (int i = 0; i < 4; i++) {
      final angle = -2.4 + i * 1.55 + sin(elapsed * 0.9 + i) * 0.08;
      final dist = r * (1.13 + (i.isEven ? 0.04 : 0.0));
      final sp = center + Offset(cos(angle) * dist, sin(angle) * dist);
      final tw = 0.35 + 0.65 * ((sin(elapsed * 3.1 + i * 1.7) + 1) / 2);
      _drawFourPointSparkle(
        canvas,
        sp,
        (6.0 + (i % 2) * 3.0) * (0.75 + tw * 0.35),
        const Color(0xFFFFF4C2).withValues(alpha: tw * (isLightOn ? 0.85 : 0.95)),
      );
    }

    canvas.save();
    canvas.translate(center.dx, center.dy + r * 0.85);
    canvas.rotate(globeTilt);
    canvas.translate(-center.dx, -(center.dy + r * 0.85));

    // 1. 유리구슬 내부 클리핑 영역
    final globeRect = Rect.fromCircle(center: center, radius: r);
    final globeClip = Path()..addOval(globeRect);

    canvas.save();
    canvas.clipPath(globeClip);

    // 1-A. 테마별 깊은 파스텔 하늘 그라데이션
    canvas.drawRect(
      globeRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [theme.skyTop, theme.skyMid, theme.skyBottom],
          stops: const [0.0, 0.56, 1.0],
        ).createShader(globeRect),
    );

    // 1-B. 테마별 아기자기 동화 디오라마 배경
    _drawThemeDiorama(canvas, center, r);

    // 1-C. 몽글몽글 구슬 바닥 언덕 (뒤쪽 부드러운 이중 언덕 + 앞쪽 메인 설원/모래)
    final backHill = Path()
      ..moveTo(center.dx - r, center.dy + r * 0.50)
      ..quadraticBezierTo(
        center.dx - r * 0.32,
        center.dy + r * 0.31,
        center.dx + r * 0.25,
        center.dy + r * 0.48,
      )
      ..quadraticBezierTo(
        center.dx + r * 0.68,
        center.dy + r * 0.34,
        center.dx + r,
        center.dy + r * 0.48,
      )
      ..lineTo(center.dx + r, center.dy + r)
      ..lineTo(center.dx - r, center.dy + r)
      ..close();
    canvas.drawPath(
      backHill,
      Paint()..color = theme.groundBottom.withValues(alpha: 0.72),
    );

    final groundPath = Path()
      ..moveTo(center.dx - r, center.dy + r * 0.52)
      ..quadraticBezierTo(
        center.dx,
        center.dy + r * 0.36,
        center.dx + r,
        center.dy + r * 0.52,
      )
      ..lineTo(center.dx + r, center.dy + r)
      ..lineTo(center.dx - r, center.dy + r)
      ..close();
    canvas.drawPath(
      groundPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [theme.groundTop, theme.groundBottom],
        ).createShader(
          Rect.fromLTRB(
            center.dx - r,
            center.dy + r * 0.36,
            center.dx + r,
            center.dy + r,
          ),
        ),
    );
    // 바닥 언덕 위 반짝이는 서리·진주 글린트
    for (int i = 0; i < 7; i++) {
      final gx = center.dx + (-0.64 + i * 0.21) * r;
      final gy = center.dy + r * (0.50 + (i % 3) * 0.055);
      final tw = (sin(elapsed * 3.6 + i * 1.4) + 1) / 2;
      _drawFourPointSparkle(
        canvas,
        Offset(gx, gy),
        2.5 + tw * 2.5,
        Colors.white.withValues(alpha: 0.45 + tw * 0.50),
      );
    }

    // 1-D. 구슬 바닥 LED 무드등 상향 빛줄기
    canvas.drawCircle(
      center + Offset(0, r * 0.46),
      r * 0.88,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFFFF9C4).withValues(alpha: isLightOn ? 0.26 : 0.48),
            const Color(0x00FFF9C4),
          ],
        ).createShader(
          Rect.fromCircle(
            center: center + Offset(0, r * 0.46),
            radius: r * 0.88,
          ),
        ),
    );

    // 1-E. 피규어 바닥 접지 그림자 + 3D 부티크 치비 피규어
    final danceBob = isMusicPlaying ? sin(elapsed * 5.2).abs() * r * 0.08 : 0.0;
    final danceTilt = isMusicPlaying ? sin(elapsed * 2.6) * 0.10 : 0.0;
    final jumpLift = sin(figureBounce * pi) * r * 0.16;
    final shadowScale = (1.0 - (danceBob + jumpLift) / (r * 0.45)).clamp(0.55, 1.0);

    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(center.dx, center.dy + r * 0.465),
        width: r * 0.46 * shadowScale,
        height: r * 0.11 * shadowScale,
      ),
      Paint()
        ..color = theme.accent.withValues(alpha: 0.22 * shadowScale)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );

    canvas.save();
    canvas.translate(
      center.dx,
      center.dy + r * 0.45 - danceBob - jumpLift,
    );
    canvas.rotate(danceTilt);
    _drawCustomFigure(canvas, r * 0.35);
    canvas.restore();

    // 오르골 재생 시 피규어 위로 떠오르는 반짝 음표들
    if (isMusicPlaying) {
      for (int i = 0; i < 3; i++) {
        final t = (elapsed * 0.6 + i * 0.33) % 1.0;
        final nx = center.dx + sin(t * pi * 2 + i) * r * 0.30;
        final ny = center.dy + r * 0.02 - t * r * 0.65;
        final a = sin(t * pi);
        final tp = TextPainter(
          text: TextSpan(
            text: i.isEven ? '🎵' : '🎶',
            style: TextStyle(
              fontSize: (r * 0.145).clamp(15.0, 22.0),
              color: Colors.white.withValues(alpha: a),
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset(nx - tp.width / 2, ny - tp.height / 2));
      }
    }

    // 1-F. 찰랑이는 마법 물 오버레이 & 진주 기포
    if (waterLevel > 0.01) {
      final surfaceY = center.dy + r - (waterLevel * r * 2.02);
      final waterPath = Path()..moveTo(center.dx - r, center.dy + r);
      final waveLine = Path();
      bool started = false;
      for (double x = -r; x <= r; x += 6) {
        final wave = waterLevel < 0.98
            ? sin(x * 0.065 + elapsed * 6.5) * 4.5
            : 0.0;
        final pt = Offset(center.dx + x, surfaceY + wave);
        waterPath.lineTo(pt.dx, pt.dy);
        if (!started) {
          waveLine.moveTo(pt.dx, pt.dy);
          started = true;
        } else {
          waveLine.lineTo(pt.dx, pt.dy);
        }
      }
      waterPath
        ..lineTo(center.dx + r, center.dy + r)
        ..close();

      canvas.drawPath(
        waterPath,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              const Color(0x28B3E5FC),
              const Color(0x1481D4FA),
            ],
          ).createShader(globeRect),
      );
      if (waterLevel < 0.97) {
        canvas.drawPath(
          waveLine,
          Paint()
            ..color = Colors.white.withValues(alpha: 0.72)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.2,
        );
      }

      for (final b in bubbles) {
        final bp = center + Offset(b.x * r, b.y * r);
        canvas.drawCircle(
          bp,
          b.r,
          Paint()..color = Colors.white.withValues(alpha: 0.20),
        );
        canvas.drawCircle(
          bp,
          b.r,
          Paint()
            ..color = Colors.white.withValues(alpha: 0.65)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.3,
        );
        canvas.drawCircle(
          bp + Offset(-b.r * 0.32, -b.r * 0.32),
          b.r * 0.25,
          Paint()..color = Colors.white.withValues(alpha: 0.85),
        );
      }
    }

    // 1-G. 보석처럼 반짝이는 마법 눈송이·꽃잎·별빛·하트·무지개 버블
    _drawFlakes(canvas, center, r);

    // 1-H. 초고급 3D 크리스털 유리구슬 이중 굴절 림 & 광택 하이라이트
    // 내부 Fresnel 입체 음영 + 가장자리 크리스털 굴절광
    canvas.drawCircle(
      center,
      r,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.32, -0.36),
          radius: 1.0,
          colors: [
            Colors.white.withValues(alpha: 0.26),
            Colors.transparent,
            const Color(0x1464B5F6),
            Colors.white.withValues(alpha: 0.38),
          ],
          stops: const [0.0, 0.64, 0.88, 1.0],
        ).createShader(globeRect),
    );
    // 유리 두께 표현 안쪽 링
    canvas.drawCircle(
      center,
      r * 0.955,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.26)
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.032,
    );
    // 좌상단 크리스털 주 광택 아크
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: r * 0.855),
      -2.48,
      0.86,
      false,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.68)
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.068
        ..strokeCap = StrokeCap.round,
    );
    // 우하단 미세 역광 반사 아크
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: r * 0.88),
      0.32,
      0.58,
      false,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.34)
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.028
        ..strokeCap = StrokeCap.round,
    );
    // 둥근 캐치라이트 포인트 2개
    canvas.drawCircle(
      center + Offset(-r * 0.54, -r * 0.56),
      r * 0.048,
      Paint()..color = Colors.white.withValues(alpha: 0.85),
    );
    canvas.drawCircle(
      center + Offset(-r * 0.43, -r * 0.64),
      r * 0.022,
      Paint()..color = Colors.white.withValues(alpha: 0.72),
    );

    // 받침대와 맞닿는 구슬 하단 은은한 그림자
    canvas.drawRect(
      Rect.fromLTRB(center.dx - r, center.dy + r * 0.66, center.dx + r, center.dy + r),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.transparent, const Color(0x303E2723)],
        ).createShader(
          Rect.fromLTRB(center.dx - r, center.dy + r * 0.66, center.dx + r, center.dy + r),
        ),
    );

    canvas.restore(); // end globeClip

    // 유리구슬 얇은 진주빛 외곽 림
    canvas.drawCircle(
      center,
      r,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xF0FFFFFF), Color(0xA0FFE8C8), Color(0xD8FFFFFF)],
        ).createShader(globeRect)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.8,
    );

    // 2. 고급 앤티크 회전목마 오르골 받침대 & 하트 황금 태엽 키
    _drawMusicBoxPedestal(canvas, center, r);

    canvas.restore();
  }

  void _drawLaceCoaster(Canvas canvas, Offset center, double r) {
    final rx = r * 0.96;
    final ry = r * 0.16;
    // 도일리 바깥 스캘럽 레이스 18개
    final scallopPaint = Paint()
      ..color = Colors.white.withValues(alpha: isLightOn ? 0.72 : 0.28);
    for (int i = 0; i < 18; i++) {
      final a = (i / 18) * 2 * pi;
      final px = center.dx + cos(a) * rx;
      final py = center.dy + sin(a) * ry;
      canvas.drawCircle(Offset(px, py), r * 0.068, scallopPaint);
    }
    canvas.drawOval(
      Rect.fromCenter(center: center, width: rx * 1.96, height: ry * 1.96),
      Paint()..color = const Color(0xFFFFFBF4).withValues(alpha: isLightOn ? 0.82 : 0.32),
    );
    canvas.drawOval(
      Rect.fromCenter(center: center, width: rx * 1.72, height: ry * 1.66),
      Paint()
        ..color = theme.accent.withValues(alpha: isLightOn ? 0.22 : 0.30)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
  }

  void _drawFourPointSparkle(Canvas canvas, Offset c, double s, Color color) {
    final p = Path()
      ..moveTo(c.dx, c.dy - s)
      ..quadraticBezierTo(c.dx, c.dy, c.dx + s, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy + s)
      ..quadraticBezierTo(c.dx, c.dy, c.dx - s, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy - s)
      ..close();
    canvas.drawPath(p, Paint()..color = color);
  }

  void _drawThemeDiorama(Canvas canvas, Offset c, double r) {
    switch (theme) {
      case _GlobeTheme.winter:
        // 이중 파스텔 오로라 리본 (에메랄드 + 라벤더)
        canvas.drawArc(
          Rect.fromCenter(center: c + Offset(0, -r * 0.16), width: r * 1.65, height: r * 0.85),
          pi + 0.15,
          pi - 0.3,
          false,
          Paint()
            ..color = const Color(0x4A7CF7D8)
            ..style = PaintingStyle.stroke
            ..strokeWidth = r * 0.16
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9),
        );
        canvas.drawArc(
          Rect.fromCenter(center: c + Offset(r * 0.08, -r * 0.28), width: r * 1.4, height: r * 0.65),
          pi + 0.2,
          pi - 0.5,
          false,
          Paint()
            ..color = const Color(0x3AD09CFF)
            ..style = PaintingStyle.stroke
            ..strokeWidth = r * 0.10
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
        );
        // 겨울 하늘 작은 별빛
        for (int i = 0; i < 8; i++) {
          final sx = c.dx + sin(i * 2.1) * r * 0.68;
          final sy = c.dy - r * 0.30 - (i % 3) * r * 0.16;
          final tw = 0.4 + 0.6 * ((sin(elapsed * 2.8 + i) + 1) / 2);
          _drawFourPointSparkle(
            canvas,
            Offset(sx, sy),
            3.2,
            const Color(0xFFFFF8D6).withValues(alpha: tw),
          );
        }
        // 눈 덮인 설산 2겹 + 만년설 모자
        final mBack = Path()
          ..moveTo(c.dx - r * 0.15, c.dy + r * 0.55)
          ..lineTo(c.dx + r * 0.36, c.dy - r * 0.16)
          ..lineTo(c.dx + r * 0.95, c.dy + r * 0.55)
          ..close();
        canvas.drawPath(mBack, Paint()..color = const Color(0xFF7FA6D4));

        final mFront = Path()
          ..moveTo(c.dx - r * 0.96, c.dy + r * 0.55)
          ..lineTo(c.dx - r * 0.40, c.dy - r * 0.22)
          ..lineTo(c.dx + r * 0.16, c.dy + r * 0.55)
          ..close();
        canvas.drawPath(mFront, Paint()..color = const Color(0xFF96BCE6));
        final snowCap = Path()
          ..moveTo(c.dx - r * 0.40, c.dy - r * 0.22)
          ..lineTo(c.dx - r * 0.58, c.dy + r * 0.03)
          ..quadraticBezierTo(c.dx - r * 0.48, c.dy + r * 0.07, c.dx - r * 0.40, c.dy + r * 0.02)
          ..quadraticBezierTo(c.dx - r * 0.31, c.dy + r * 0.07, c.dx - r * 0.22, c.dy + r * 0.03)
          ..close();
        canvas.drawPath(snowCap, Paint()..color = Colors.white.withValues(alpha: 0.92));

        // 오른쪽 아기자기 장식 크리스마스트리
        final treeX = c.dx + r * 0.52;
        canvas.drawRect(
          Rect.fromCenter(center: Offset(treeX, c.dy + r * 0.40), width: r * 0.09, height: r * 0.14),
          Paint()..color = const Color(0xFF795548),
        );
        for (int tier = 0; tier < 3; tier++) {
          final ty = c.dy + r * (0.28 - tier * 0.13);
          final tw = r * (0.24 - tier * 0.048);
          final tp = Path()
            ..moveTo(treeX, ty - r * 0.18)
            ..lineTo(treeX - tw, ty + r * 0.08)
            ..quadraticBezierTo(treeX, ty + r * 0.12, treeX + tw, ty + r * 0.08)
            ..close();
          canvas.drawPath(
            tp,
            Paint()..color = tier.isEven ? const Color(0xFF398C66) : const Color(0xFF47A178),
          );
        }
        // 트리 오너먼트 3개 + 반짝 꼭대기 별
        const ornaments = [
          (dx: -0.08, dy: 0.24, c: Color(0xFFFF6E8D)),
          (dx: 0.07, dy: 0.14, c: Color(0xFFFFD54F)),
          (dx: -0.05, dy: 0.03, c: Color(0xFF64B5F6)),
        ];
        for (final o in ornaments) {
          canvas.drawCircle(
            Offset(treeX + o.dx * r, c.dy + o.dy * r),
            r * 0.032,
            Paint()..color = o.c,
          );
        }
        _drawFourPointSparkle(
          canvas,
          Offset(treeX, c.dy - r * 0.18),
          r * 0.085,
          const Color(0xFFFFE066),
        );

        // 왼쪽 따뜻한 동화 오두막 + 굴뚝 몽글 연기 + 눈 쌓인 지붕
        final house = RRect.fromRectAndRadius(
          Rect.fromLTWH(c.dx - r * 0.70, c.dy + r * 0.21, r * 0.30, r * 0.25),
          const Radius.circular(4),
        );
        // 굴뚝 + 연기
        canvas.drawRect(
          Rect.fromLTWH(c.dx - r * 0.48, c.dy + r * 0.04, r * 0.07, r * 0.14),
          Paint()..color = const Color(0xFFAD5D5D),
        );
        for (int s = 0; s < 3; s++) {
          final st = (elapsed * 0.45 + s * 0.33) % 1.0;
          canvas.drawCircle(
            Offset(c.dx - r * 0.44 + sin(st * pi * 2) * 4, c.dy + r * 0.02 - st * r * 0.18),
            r * (0.022 + st * 0.025),
            Paint()..color = Colors.white.withValues(alpha: (1 - st) * 0.65),
          );
        }
        canvas.drawRRect(house, Paint()..color = const Color(0xFFE3B680));
        final roof = Path()
          ..moveTo(house.left - 6, house.top + 2)
          ..lineTo(house.center.dx, house.top - r * 0.17)
          ..lineTo(house.right + 6, house.top + 2)
          ..close();
        canvas.drawPath(roof, Paint()..color = const Color(0xFFE2666B));
        // 지붕 위 소복한 눈
        canvas.drawPath(
          Path()
            ..moveTo(house.left - 5, house.top + 1)
            ..lineTo(house.center.dx, house.top - r * 0.17)
            ..lineTo(house.right + 5, house.top + 1),
          Paint()
            ..color = Colors.white
            ..style = PaintingStyle.stroke
            ..strokeWidth = 4.2
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round,
        );
        // 따뜻한 아치형 창문 + 십자 창살
        final winRect = RRect.fromRectAndCorners(
          Rect.fromCenter(center: house.center + Offset(0, r * 0.01), width: r * 0.11, height: r * 0.12),
          topLeft: Radius.circular(r * 0.06),
          topRight: Radius.circular(r * 0.06),
        );
        canvas.drawRRect(
          winRect,
          Paint()..color = const Color(0xFFFFF176),
        );
        canvas.drawLine(
          Offset(winRect.center.dx, winRect.top),
          Offset(winRect.center.dx, winRect.bottom),
          Paint()
            ..color = const Color(0xFF9C6B3C)
            ..strokeWidth = 1.2,
        );
        canvas.drawLine(
          Offset(winRect.left, winRect.center.dy),
          Offset(winRect.right, winRect.center.dy),
          Paint()
            ..color = const Color(0xFF9C6B3C)
            ..strokeWidth = 1.2,
        );

      case _GlobeTheme.sakura:
        // 따스한 파스텔 햇살 후광 + 몽실 솜사탕 구름
        canvas.drawCircle(
          c + Offset(0, -r * 0.34),
          r * 0.56,
          Paint()
            ..shader = const RadialGradient(
              colors: [Color(0x55FFF9DB), Color(0x00FFF9DB)],
            ).createShader(Rect.fromCircle(center: c + Offset(0, -r * 0.34), radius: r * 0.56)),
        );
        for (final cloud in [
          Offset(-0.46, -0.44),
          Offset(0.42, -0.36),
        ]) {
          final cc = c + Offset(cloud.dx * r + sin(elapsed * 0.7 + cloud.dx) * 4, cloud.dy * r);
          final cp = Paint()..color = Colors.white.withValues(alpha: 0.72);
          canvas.drawCircle(cc, r * 0.11, cp);
          canvas.drawCircle(cc + Offset(-r * 0.09, r * 0.02), r * 0.08, cp);
          canvas.drawCircle(cc + Offset(r * 0.09, r * 0.02), r * 0.085, cp);
        }
        // 5색 파스텔 무지개 아치
        const rb = [
          Color(0x55FF8AB4),
          Color(0x55FFB86C),
          Color(0x55FFE66D),
          Color(0x557CE2C4),
          Color(0x5584C8FF),
        ];
        for (int i = 0; i < rb.length; i++) {
          canvas.drawArc(
            Rect.fromCircle(center: c + Offset(0, r * 0.48), radius: r * (0.86 - i * 0.055)),
            pi,
            pi,
            false,
            Paint()
              ..color = rb[i]
              ..style = PaintingStyle.stroke
              ..strokeWidth = r * 0.048,
          );
        }
        // 풍성한 좌우 벚꽃 나무 (이중 톤 벚꽃 송이)
        for (final side in [-1.0, 1.0]) {
          final tx = c.dx + side * r * 0.56;
          canvas.drawLine(
            Offset(tx, c.dy + r * 0.48),
            Offset(tx - side * r * 0.06, c.dy + r * 0.04),
            Paint()
              ..color = const Color(0xFF8D6E63)
              ..strokeWidth = r * 0.065
              ..strokeCap = StrokeCap.round,
          );
          for (final puff in [
            (dx: 0.0, dy: -0.07, s: 0.20, c: const Color(0xFFFFA8CC)),
            (dx: -0.15, dy: 0.02, s: 0.16, c: const Color(0xFFFFC2DB)),
            (dx: 0.15, dy: 0.02, s: 0.16, c: const Color(0xFFFFB5D3)),
            (dx: -0.04, dy: -0.02, s: 0.13, c: const Color(0xFFFFE5F0)),
          ]) {
            canvas.drawCircle(
              Offset(tx + puff.dx * r, c.dy + puff.dy * r),
              r * puff.s,
              Paint()..color = puff.c.withValues(alpha: 0.94),
            );
          }
        }

      case _GlobeTheme.ocean:
        // 살랑이는 수중 햇살 빔 (God Rays)
        for (int i = -1; i <= 1; i++) {
          final sway = sin(elapsed * 1.2 + i) * r * 0.04;
          final ray = Path()
            ..moveTo(c.dx + i * r * 0.24 - r * 0.07 + sway, c.dy - r)
            ..lineTo(c.dx + i * r * 0.24 + r * 0.07 + sway, c.dy - r)
            ..lineTo(c.dx + i * r * 0.36 + r * 0.24 - sway, c.dy + r * 0.62)
            ..lineTo(c.dx + i * r * 0.36 - r * 0.20 - sway, c.dy + r * 0.62)
            ..close();
          canvas.drawPath(
            ray,
            Paint()..color = Colors.white.withValues(alpha: 0.12),
          );
        }
        // 살랑이는 물속 해초 리본
        for (final kx in [-0.74, 0.72]) {
          final sway = sin(elapsed * 2.2 + kx * 5) * r * 0.06;
          final kelp = Path()
            ..moveTo(c.dx + kx * r, c.dy + r * 0.55)
            ..quadraticBezierTo(
              c.dx + kx * r + sway,
              c.dy + r * 0.25,
              c.dx + kx * r - sway * 0.8,
              c.dy - r * 0.04,
            );
          canvas.drawPath(
            kelp,
            Paint()
              ..color = const Color(0xFF4DD0B8).withValues(alpha: 0.75)
              ..style = PaintingStyle.stroke
              ..strokeWidth = r * 0.055
              ..strokeCap = StrokeCap.round,
          );
        }
        // 헤엄치는 꼬마 열대어 2마리!
        for (final fish in [
          (y: -0.34, speed: 0.28, phase: 0.0, c: const Color(0xFFFFA726)),
          (y: -0.14, speed: -0.22, phase: 2.1, c: const Color(0xFFFF80AB)),
        ]) {
          final fx = c.dx + sin(elapsed * fish.speed * 3 + fish.phase) * r * 0.52;
          final fy = c.dy + fish.y * r + cos(elapsed * 2.4 + fish.phase) * r * 0.04;
          final dir = cos(elapsed * fish.speed * 3 + fish.phase) >= 0 ? 1.0 : -1.0;
          canvas.save();
          canvas.translate(fx, fy);
          canvas.scale(dir, 1.0);
          canvas.drawOval(
            Rect.fromCenter(center: Offset.zero, width: r * 0.14, height: r * 0.085),
            Paint()..color = fish.c,
          );
          final tail = Path()
            ..moveTo(-r * 0.06, 0)
            ..lineTo(-r * 0.12, -r * 0.045)
            ..lineTo(-r * 0.12, r * 0.045)
            ..close();
          canvas.drawPath(tail, Paint()..color = fish.c);
          canvas.drawCircle(Offset(r * 0.035, -r * 0.01), r * 0.014, Paint()..color = Colors.white);
          canvas.drawCircle(Offset(r * 0.038, -r * 0.01), r * 0.007, Paint()..color = const Color(0xFF263238));
          canvas.restore();
        }
        // 파스텔 산호초 + 진주 조개
        for (final coral in [
          (x: -0.56, color: const Color(0xFFFF8A80), h: 0.34),
          (x: 0.56, color: const Color(0xFFFFCA28), h: 0.30),
          (x: -0.34, color: const Color(0xFFCE93D8), h: 0.22),
        ]) {
          final base = c + Offset(coral.x * r, r * 0.48);
          final p = Paint()
            ..color = coral.color.withValues(alpha: 0.88)
            ..strokeWidth = r * 0.072
            ..strokeCap = StrokeCap.round;
          canvas.drawLine(base, base + Offset(0, -coral.h * r), p);
          canvas.drawLine(
            base + Offset(0, -coral.h * r * 0.45),
            base + Offset(-r * 0.10, -coral.h * r * 0.85),
            p,
          );
          canvas.drawLine(
            base + Offset(0, -coral.h * r * 0.50),
            base + Offset(r * 0.10, -coral.h * r * 0.85),
            p,
          );
        }
        // 작은 반짝 진주 조개
        final shellC = c + Offset(r * 0.42, r * 0.46);
        canvas.drawArc(
          Rect.fromCenter(center: shellC, width: r * 0.20, height: r * 0.16),
          pi,
          pi,
          true,
          Paint()..color = const Color(0xFFFFCDD2),
        );
        canvas.drawCircle(
          shellC + Offset(0, -r * 0.025),
          r * 0.036,
          Paint()..color = const Color(0xFFFFFBF0),
        );

      case _GlobeTheme.space:
        // 은하수 파스텔 성운 구름
        canvas.drawOval(
          Rect.fromCenter(center: c + Offset(0, -r * 0.12), width: r * 1.45, height: r * 0.45),
          Paint()
            ..color = const Color(0x30FF9AD5)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14),
        );
        // 발광 초승달
        final moonCenter = c + Offset(-r * 0.44, -r * 0.44);
        canvas.drawCircle(
          moonCenter,
          r * 0.24,
          Paint()
            ..shader = const RadialGradient(
              colors: [Color(0x55FFF59D), Color(0x00FFF59D)],
            ).createShader(Rect.fromCircle(center: moonCenter, radius: r * 0.24)),
        );
        canvas.drawCircle(moonCenter, r * 0.15, Paint()..color = const Color(0xFFFFF59D));
        canvas.drawCircle(
          moonCenter + Offset(r * 0.068, -r * 0.028),
          r * 0.125,
          Paint()..color = theme.skyTop,
        );
        // 고리 달린 파스텔 토성 행성
        final saturn = c + Offset(r * 0.44, -r * 0.46);
        canvas.drawOval(
          Rect.fromCenter(center: saturn, width: r * 0.28, height: r * 0.08),
          Paint()
            ..color = const Color(0xB0FFE082)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.6,
        );
        canvas.drawCircle(saturn, r * 0.085, Paint()..color = const Color(0xFFFFAB91));
        // 반짝이는 4각 다이아 별들
        for (int i = 0; i < 12; i++) {
          final sx = c.dx + sin(i * 1.9) * r * 0.72;
          final sy = c.dy - r * 0.12 - (i % 4) * r * 0.16;
          final tw = 0.35 + 0.65 * ((sin(elapsed * 3.5 + i) + 1) / 2);
          _drawFourPointSparkle(
            canvas,
            Offset(sx, sy),
            2.4 + (i % 3) * 1.4,
            const Color(0xFFFFF59D).withValues(alpha: tw),
          );
        }
        // 동화 속 다중 첨탑 별빛 성 (깃발 + 금빛 아치 창문)
        final castleBase = c + Offset(r * 0.50, r * 0.44);
        canvas.drawRect(
          Rect.fromLTRB(castleBase.dx - r * 0.20, castleBase.dy - r * 0.34, castleBase.dx + r * 0.20, castleBase.dy),
          Paint()..color = const Color(0xFF9C7FD4),
        );
        for (final tower in [
          (dx: -0.15, h: 0.44, w: 0.11, roof: const Color(0xFFFF80AB)),
          (dx: 0.0, h: 0.56, w: 0.14, roof: const Color(0xFFFFB74D)),
          (dx: 0.15, h: 0.42, w: 0.11, roof: const Color(0xFF64B5F6)),
        ]) {
          final tx = castleBase.dx + tower.dx * r;
          final ty = castleBase.dy - tower.h * r;
          canvas.drawRect(
            Rect.fromLTRB(tx - tower.w * r / 2, ty, tx + tower.w * r / 2, castleBase.dy),
            Paint()..color = const Color(0xFFB39DDB),
          );
          final spire = Path()
            ..moveTo(tx - tower.w * r * 0.62, ty)
            ..lineTo(tx, ty - r * 0.16)
            ..lineTo(tx + tower.w * r * 0.62, ty)
            ..close();
          canvas.drawPath(spire, Paint()..color = tower.roof);
        }
        // 성문 황금 아치 빛
        canvas.drawRRect(
          RRect.fromRectAndCorners(
            Rect.fromCenter(center: castleBase + Offset(0, -r * 0.09), width: r * 0.10, height: r * 0.14),
            topLeft: Radius.circular(r * 0.05),
            topRight: Radius.circular(r * 0.05),
          ),
          Paint()..color = const Color(0xFFFFF176),
        );
    }
  }

  /// 입체 파스텔 셰이딩 + 부드러운 코코아 윤곽선이 들어간 6종 부티크 피규어
  void _drawCustomFigure(Canvas canvas, double s) {
    final outline = Paint()
      ..color = const Color(0xFF5D4037).withValues(alpha: 0.38)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeJoin = StrokeJoin.round;

    Paint spherePaint(Offset c, double radius, Color light, Color dark) {
      return Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.35, -0.38),
          radius: 0.95,
          colors: [light, dark],
        ).createShader(Rect.fromCircle(center: c, radius: radius));
    }

    switch (figure) {
      case _GlobeFigure.snowman:
        // 살랑이는 나뭇가지 팔
        final armWave = sin(elapsed * 3.5) * 0.14;
        for (final side in [-1.0, 1.0]) {
          canvas.drawLine(
            Offset(side * s * 0.42, -s * 0.66),
            Offset(side * s * 0.78, -s * (0.84 + side * armWave)),
            Paint()
              ..color = const Color(0xFF795548)
              ..strokeWidth = s * 0.07
              ..strokeCap = StrokeCap.round,
          );
        }
        // 입체 눈사람 아랫몸통 & 머리
        final bodyC = Offset(0, -s * 0.50);
        canvas.drawCircle(bodyC, s * 0.56, spherePaint(bodyC, s * 0.56, Colors.white, const Color(0xFFDCEEFB)));
        canvas.drawCircle(bodyC, s * 0.56, outline);

        final headC = Offset(0, -s * 1.26);
        canvas.drawCircle(headC, s * 0.43, spherePaint(headC, s * 0.43, Colors.white, const Color(0xFFE3F2FD)));
        canvas.drawCircle(headC, s * 0.43, outline);

        // 포근한 빨간 줄무늬 목도리
        final scarf = RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(0, -s * 0.92), width: s * 0.80, height: s * 0.19),
          Radius.circular(s * 0.095),
        );
        canvas.drawRRect(scarf, Paint()..color = const Color(0xFFEF5350));
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(s * 0.12, -s * 0.90, s * 0.20, s * 0.44),
            Radius.circular(s * 0.08),
          ),
          Paint()..color = const Color(0xFFE53935),
        );
        // 목도리 노란 줄무늬
        canvas.drawLine(
          Offset(s * 0.14, -s * 0.62),
          Offset(s * 0.30, -s * 0.62),
          Paint()
            ..color = const Color(0xFFFFE082)
            ..strokeWidth = s * 0.045,
        );
        // 단추 2개 (반짝임 포함)
        for (final dy in [-0.62, -0.38]) {
          canvas.drawCircle(Offset(0, s * dy), s * 0.06, Paint()..color = const Color(0xFF4E342E));
          canvas.drawCircle(Offset(-s * 0.02, s * dy - s * 0.02), s * 0.018, Paint()..color = Colors.white);
        }
        // 초롱초롱 눈 + 핑크 볼터치 + 당근 코
        _drawSparkleEyesAndBlush(canvas, headC, s * 0.43, blush: const Color(0xFFFF8AB4), drawSmile: false);
        final carrot = Path()
          ..moveTo(0, -s * 1.23)
          ..lineTo(s * 0.27, -s * 1.18)
          ..lineTo(0, -s * 1.12)
          ..close();
        canvas.drawPath(carrot, Paint()..color = const Color(0xFFFF7043));
        // 털방울 니트 모자 + 하얀 퍼 테두리
        canvas.drawArc(
          Rect.fromCenter(center: Offset(0, -s * 1.54), width: s * 0.78, height: s * 0.58),
          pi,
          pi,
          true,
          Paint()..color = const Color(0xFFEF5350),
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(0, -s * 1.55), width: s * 0.84, height: s * 0.14),
            Radius.circular(s * 0.07),
          ),
          Paint()..color = Colors.white,
        );
        canvas.drawCircle(Offset(0, -s * 1.88), s * 0.125, Paint()..color = Colors.white);

      case _GlobeFigure.unicorn:
        // 살랑이는 꼬마 천사 날개
        final wingFlap = sin(elapsed * 5.0) * 0.16;
        for (final side in [-1.0, 1.0]) {
          canvas.save();
          canvas.translate(side * s * 0.36, -s * 0.62);
          canvas.rotate(side * (-0.35 + wingFlap));
          canvas.drawOval(
            Rect.fromCenter(center: Offset(side * s * 0.14, 0), width: s * 0.34, height: s * 0.18),
            Paint()..color = const Color(0xFFFFF8E1),
          );
          canvas.restore();
        }
        // 진주빛 몸통 + 파스텔 발굽
        final bodyR = Rect.fromCenter(center: Offset(0, -s * 0.48), width: s * 0.96, height: s * 0.76);
        canvas.drawOval(bodyR, spherePaint(bodyR.center, s * 0.52, Colors.white, const Color(0xFFFCE4EC)));
        canvas.drawOval(bodyR, outline);
        for (final dx in [-0.24, 0.24]) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromCenter(center: Offset(s * dx, -s * 0.12), width: s * 0.20, height: s * 0.16),
              Radius.circular(s * 0.07),
            ),
            Paint()..color = const Color(0xFFFFD54F),
          );
        }
        // 4색 파스텔 무지개 갈기
        const mane = [Color(0xFFFF8AB4), Color(0xFFFFDA6B), Color(0xFF7DE2C8), Color(0xFF81D4FA)];
        for (int i = 0; i < mane.length; i++) {
          canvas.drawCircle(
            Offset(-s * 0.42, -s * (1.36 - i * 0.17)),
            s * 0.155,
            Paint()..color = mane[i],
          );
        }
        // 쫑긋 귀 + 진주빛 머리
        for (final side in [-1.0, 1.0]) {
          final ear = Path()
            ..moveTo(side * s * 0.16, -s * 1.48)
            ..lineTo(side * s * 0.36, -s * 1.76)
            ..lineTo(side * s * 0.42, -s * 1.38)
            ..close();
          canvas.drawPath(ear, Paint()..color = Colors.white);
          canvas.drawPath(ear, outline);
        }
        final headC = Offset(0, -s * 1.16);
        canvas.drawCircle(headC, s * 0.49, spherePaint(headC, s * 0.49, Colors.white, const Color(0xFFFFF0F5)));
        canvas.drawCircle(headC, s * 0.49, outline);
        // 반짝이는 황금 나선 뿔
        final horn = Path()
          ..moveTo(-s * 0.11, -s * 1.56)
          ..lineTo(0, -s * 2.04)
          ..lineTo(s * 0.11, -s * 1.56)
          ..close();
        canvas.drawPath(
          horn,
          Paint()
            ..shader = const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFFFFF59D), Color(0xFFFFB300)],
            ).createShader(Rect.fromLTRB(-s * 0.12, -s * 2.04, s * 0.12, -s * 1.56)),
        );
        _drawFourPointSparkle(canvas, Offset(0, -s * 2.05), s * 0.12, const Color(0xFFFFF59D));
        _drawSparkleEyesAndBlush(canvas, headC, s * 0.48, blush: const Color(0xFFFF80AB));

      case _GlobeFigure.bear:
        const furLight = Color(0xFFDDA574);
        const furDark = Color(0xFFB57745);
        const belly = Color(0xFFF8E0C4);
        // 둥근 귀
        for (final dx in [-0.36, 0.36]) {
          final ec = Offset(s * dx, -s * 1.52);
          canvas.drawCircle(ec, s * 0.19, spherePaint(ec, s * 0.19, furLight, furDark));
          canvas.drawCircle(ec, s * 0.19, outline);
          canvas.drawCircle(ec, s * 0.105, Paint()..color = belly);
        }
        // 통통한 몸통 + 둥근 양팔
        for (final side in [-1.0, 1.0]) {
          final pawC = Offset(side * s * 0.46, -s * 0.62);
          canvas.drawCircle(pawC, s * 0.17, spherePaint(pawC, s * 0.17, furLight, furDark));
          canvas.drawCircle(pawC, s * 0.17, outline);
        }
        final bodyR = Rect.fromCenter(center: Offset(0, -s * 0.48), width: s * 0.96, height: s * 0.88);
        canvas.drawOval(bodyR, spherePaint(bodyR.center, s * 0.52, furLight, furDark));
        canvas.drawOval(bodyR, outline);
        canvas.drawOval(
          Rect.fromCenter(center: Offset(0, -s * 0.46), width: s * 0.54, height: s * 0.56),
          Paint()..color = belly,
        );
        // 빨간 나비넥타이
        for (final side in [-1.0, 1.0]) {
          canvas.drawOval(
            Rect.fromCenter(center: Offset(side * s * 0.13, -s * 0.80), width: s * 0.24, height: s * 0.14),
            Paint()..color = const Color(0xFFEF5350),
          );
        }
        canvas.drawCircle(Offset(0, -s * 0.80), s * 0.06, Paint()..color = const Color(0xFFFFD54F));

        // 곰돌이 머리 + 주둥이 + 반짝 코
        final headC = Offset(0, -s * 1.18);
        canvas.drawCircle(headC, s * 0.49, spherePaint(headC, s * 0.49, furLight, furDark));
        canvas.drawCircle(headC, s * 0.49, outline);
        canvas.drawOval(
          Rect.fromCenter(center: Offset(0, -s * 1.05), width: s * 0.44, height: s * 0.30),
          Paint()..color = belly,
        );
        canvas.drawOval(
          Rect.fromCenter(center: Offset(0, -s * 1.11), width: s * 0.14, height: s * 0.095),
          Paint()..color = const Color(0xFF4E342E),
        );
        _drawSparkleEyesAndBlush(canvas, headC, s * 0.47, blush: const Color(0xFFFF8A80));

      case _GlobeFigure.penguin:
        const bodyLight = Color(0xFF607D8B);
        const bodyDark = Color(0xFF37474F);
        // 귀여운 노란 물갈퀴 발 2개
        for (final dx in [-0.22, 0.22]) {
          canvas.drawOval(
            Rect.fromCenter(center: Offset(s * dx, -s * 0.08), width: s * 0.28, height: s * 0.14),
            Paint()..color = const Color(0xFFFFB300),
          );
        }
        // 팔딱이는 양쪽 날개
        final flap = sin(elapsed * 4.5) * 0.15;
        for (final side in [-1.0, 1.0]) {
          canvas.save();
          canvas.translate(side * s * 0.46, -s * 0.72);
          canvas.rotate(side * (-0.32 + flap));
          canvas.drawOval(
            Rect.fromCenter(center: Offset(side * s * 0.06, s * 0.14), width: s * 0.22, height: s * 0.46),
            Paint()..color = bodyDark,
          );
          canvas.restore();
        }
        final bodyR = Rect.fromCenter(center: Offset(0, -s * 0.76), width: s * 1.02, height: s * 1.36);
        canvas.drawOval(bodyR, spherePaint(bodyR.center, s * 0.72, bodyLight, bodyDark));
        canvas.drawOval(bodyR, outline);
        canvas.drawOval(
          Rect.fromCenter(center: Offset(0, -s * 0.66), width: s * 0.72, height: s * 1.04),
          Paint()..color = Colors.white,
        );
        // 포근한 핑크 귀마개
        canvas.drawArc(
          Rect.fromCenter(center: Offset(0, -s * 1.24), width: s * 0.92, height: s * 0.66),
          pi,
          pi,
          false,
          Paint()
            ..color = const Color(0xFFFF8AB4)
            ..style = PaintingStyle.stroke
            ..strokeWidth = s * 0.075,
        );
        for (final dx in [-0.46, 0.46]) {
          canvas.drawCircle(Offset(s * dx, -s * 1.22), s * 0.13, Paint()..color = const Color(0xFFFFB2CE));
        }
        // 핑크 목도리
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(0, -s * 0.90), width: s * 0.88, height: s * 0.18),
            Radius.circular(s * 0.09),
          ),
          Paint()..color = const Color(0xFFFF8AB4),
        );
        _drawSparkleEyesAndBlush(
          canvas,
          Offset(0, -s * 1.14),
          s * 0.45,
          blush: const Color(0xFFFF8AB4),
          drawSmile: false,
        );
        final beak = Path()
          ..moveTo(-s * 0.12, -s * 1.04)
          ..lineTo(s * 0.12, -s * 1.04)
          ..lineTo(0, -s * 0.91)
          ..close();
        canvas.drawPath(beak, Paint()..color = const Color(0xFFFFB300));

      case _GlobeFigure.dino:
        const mintLight = Color(0xFF81DBA9);
        const mintDark = Color(0xFF4EB37E);
        const belly = Color(0xFFFFF5CC);
        // 귀여운 말린 꼬리
        final tail = Path()
          ..moveTo(-s * 0.35, -s * 0.25)
          ..quadraticBezierTo(-s * 0.82, -s * 0.20, -s * 0.68, -s * 0.56)
          ..quadraticBezierTo(-s * 0.52, -s * 0.42, -s * 0.35, -s * 0.46)
          ..close();
        canvas.drawPath(tail, Paint()..color = mintDark);
        // 황금 등 골판 3개
        for (int i = 0; i < 3; i++) {
          canvas.drawCircle(
            Offset(-s * 0.42, -s * (0.56 + i * 0.30)),
            s * 0.135,
            Paint()..color = const Color(0xFFFFC14D),
          );
        }
        final bodyR = Rect.fromCenter(center: Offset(0, -s * 0.54), width: s * 0.96, height: s * 0.92);
        canvas.drawOval(bodyR, spherePaint(bodyR.center, s * 0.55, mintLight, mintDark));
        canvas.drawOval(bodyR, outline);
        canvas.drawOval(
          Rect.fromCenter(center: Offset(s * 0.10, -s * 0.50), width: s * 0.52, height: s * 0.58),
          Paint()..color = belly,
        );
        final headC = Offset(s * 0.08, -s * 1.24);
        canvas.drawCircle(headC, s * 0.48, spherePaint(headC, s * 0.48, mintLight, mintDark));
        canvas.drawCircle(headC, s * 0.48, outline);
        _drawSparkleEyesAndBlush(canvas, headC, s * 0.46, blush: const Color(0xFFFF8AB4));

      case _GlobeFigure.cat:
        const creamLight = Color(0xFFFFEBD0);
        const creamDark = Color(0xFFF5C996);
        const earIn = Color(0xFFFFAB91);
        // 살랑이는 고양이 꼬리
        final tailSway = sin(elapsed * 3.4) * s * 0.08;
        final tailPath = Path()
          ..moveTo(s * 0.34, -s * 0.24)
          ..quadraticBezierTo(s * 0.72 + tailSway, -s * 0.30, s * 0.64 + tailSway, -s * 0.68);
        canvas.drawPath(
          tailPath,
          Paint()
            ..color = creamDark
            ..style = PaintingStyle.stroke
            ..strokeWidth = s * 0.14
            ..strokeCap = StrokeCap.round,
        );
        // 쫑긋 귀
        for (final side in [-1.0, 1.0]) {
          final ear = Path()
            ..moveTo(side * s * 0.12, -s * 1.48)
            ..lineTo(side * s * 0.46, -s * 1.82)
            ..lineTo(side * s * 0.48, -s * 1.32)
            ..close();
          canvas.drawPath(ear, Paint()..color = creamLight);
          canvas.drawPath(ear, outline);
          final inner = Path()
            ..moveTo(side * s * 0.18, -s * 1.46)
            ..lineTo(side * s * 0.39, -s * 1.69)
            ..lineTo(side * s * 0.41, -s * 1.38)
            ..close();
          canvas.drawPath(inner, Paint()..color = earIn);
        }
        final bodyR = Rect.fromCenter(center: Offset(0, -s * 0.48), width: s * 0.88, height: s * 0.82);
        canvas.drawOval(bodyR, spherePaint(bodyR.center, s * 0.48, creamLight, creamDark));
        canvas.drawOval(bodyR, outline);
        final headC = Offset(0, -s * 1.18);
        canvas.drawCircle(headC, s * 0.49, spherePaint(headC, s * 0.49, creamLight, creamDark));
        canvas.drawCircle(headC, s * 0.49, outline);
        // 이마 치즈 줄무늬 3줄
        for (final dx in [-0.10, 0.0, 0.10]) {
          canvas.drawLine(
            Offset(s * dx, -s * 1.63),
            Offset(s * dx, -s * 1.50),
            Paint()
              ..color = const Color(0xFFD99B66)
              ..strokeWidth = s * 0.045
              ..strokeCap = StrokeCap.round,
          );
        }
        // 벨벳 리본 + 황금 방울
        for (final side in [-1.0, 1.0]) {
          canvas.drawOval(
            Rect.fromCenter(center: Offset(side * s * 0.14, -s * 0.78), width: s * 0.26, height: s * 0.15),
            Paint()..color = const Color(0xFFFF6E9D),
          );
        }
        canvas.drawCircle(Offset(0, -s * 0.78), s * 0.068, Paint()..color = const Color(0xFFFFD54F));
        // 수염
        for (final side in [-1.0, 1.0]) {
          for (final dy in [-0.04, 0.06]) {
            canvas.drawLine(
              Offset(side * s * 0.32, -s * (1.10 - dy)),
              Offset(side * s * 0.54, -s * (1.12 - dy * 1.4)),
              Paint()
                ..color = const Color(0xFF8D6E63).withValues(alpha: 0.65)
                ..strokeWidth = 1.4
                ..strokeCap = StrokeCap.round,
            );
          }
        }
        _drawSparkleEyesAndBlush(canvas, headC, s * 0.46, blush: const Color(0xFFFF8AB4));
    }
  }

  void _drawSparkleEyesAndBlush(
    Canvas canvas,
    Offset center,
    double r, {
    required Color blush,
    bool drawSmile = true,
  }) {
    const ink = Color(0xFF3E2723);
    for (final s in [-1.0, 1.0]) {
      final eye = center + Offset(s * r * 0.35, -r * 0.07);
      canvas.drawCircle(eye, r * 0.135, Paint()..color = ink);
      // 이중 별빛 캐치라이트
      canvas.drawCircle(
        eye + Offset(-r * 0.042, -r * 0.042),
        r * 0.048,
        Paint()..color = Colors.white,
      );
      canvas.drawCircle(
        eye + Offset(r * 0.04, r * 0.042),
        r * 0.022,
        Paint()..color = Colors.white.withValues(alpha: 0.85),
      );
      // 말랑한 복숭아빛 볼터치
      canvas.drawOval(
        Rect.fromCenter(
          center: center + Offset(s * r * 0.54, r * 0.15),
          width: r * 0.28,
          height: r * 0.15,
        ),
        Paint()..color = blush.withValues(alpha: 0.52),
      );
    }
    if (drawSmile) {
      canvas.drawArc(
        Rect.fromCenter(center: center + Offset(0, r * 0.17), width: r * 0.26, height: r * 0.16),
        0.15,
        pi - 0.3,
        false,
        Paint()
          ..color = ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.1
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  void _drawFlakes(Canvas canvas, Offset center, double r) {
    final palette = flakeStyle.colors;
    for (int i = 0; i < flakes.length; i++) {
      final f = flakes[i];
      final pos = center + Offset(f.x * r, f.y * r);
      final c = palette[f.colorIdx % palette.length];
      final paint = Paint()..color = c.withValues(alpha: 0.92);

      switch (flakeStyle) {
        case _FlakeStyle.snow:
          if (i % 5 == 0) {
            // 6각 눈결정 크리스털
            canvas.save();
            canvas.translate(pos.dx, pos.dy);
            canvas.rotate(f.angle);
            final arm = f.size * 0.95;
            final sp = Paint()
              ..color = Colors.white.withValues(alpha: 0.95)
              ..strokeWidth = 1.3
              ..strokeCap = StrokeCap.round;
            for (int a = 0; a < 3; a++) {
              canvas.drawLine(Offset(-arm, 0), Offset(arm, 0), sp);
              canvas.rotate(pi / 3);
            }
            canvas.restore();
          } else {
            canvas.drawCircle(pos, f.size * 0.72, paint);
          }
        case _FlakeStyle.petal:
          canvas.save();
          canvas.translate(pos.dx, pos.dy);
          canvas.rotate(f.angle);
          final pw = f.size * 1.45;
          final ph = f.size * 0.88;
          canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: pw, height: ph), paint);
          canvas.restore();
        case _FlakeStyle.star:
          canvas.save();
          canvas.translate(pos.dx, pos.dy);
          canvas.rotate(f.angle);
          _drawFourPointSparkle(canvas, Offset.zero, f.size * 1.15, c);
          canvas.restore();
        case _FlakeStyle.heart:
          canvas.save();
          canvas.translate(pos.dx, pos.dy);
          canvas.rotate(f.angle * 0.3);
          final hr = f.size * 0.72;
          final hp = Path()
            ..moveTo(0, hr * 0.7)
            ..cubicTo(-hr * 1.1, hr * 0.1, -hr * 0.9, -hr * 0.8, 0, -hr * 0.28)
            ..cubicTo(hr * 0.9, -hr * 0.8, hr * 1.1, hr * 0.1, 0, hr * 0.7)
            ..close();
          canvas.drawPath(hp, paint);
          canvas.restore();
        case _FlakeStyle.rainbow:
          canvas.drawCircle(pos, f.size * 0.88, Paint()..color = c.withValues(alpha: 0.62));
          canvas.drawCircle(
            pos,
            f.size * 0.88,
            Paint()
              ..color = Colors.white.withValues(alpha: 0.82)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.1,
          );
          canvas.drawCircle(
            pos + Offset(-f.size * 0.28, -f.size * 0.28),
            f.size * 0.24,
            Paint()..color = Colors.white.withValues(alpha: 0.90),
          );
      }
    }
  }

  void _drawMusicBoxPedestal(Canvas canvas, Offset center, double r) {
    final topY = center.dy + r * 0.76;
    final botY = center.dy + r * 1.24;

    // 우측 옆면 앤티크 하트 황금 태엽 키 (Wind-up Key)
    final keyCenter = Offset(center.dx + r * 0.79, (topY + botY) * 0.54);
    final keyScaleY = cos(windupAngle).abs().clamp(0.28, 1.0);
    canvas.drawLine(
      Offset(center.dx + r * 0.56, keyCenter.dy),
      keyCenter,
      Paint()
        ..color = const Color(0xFFC99320)
        ..strokeWidth = 5.4
        ..strokeCap = StrokeCap.round,
    );
    canvas.save();
    canvas.translate(keyCenter.dx, keyCenter.dy);
    canvas.scale(1.0, keyScaleY);
    for (final dy in [-9.5, 9.5]) {
      canvas.drawCircle(
        Offset(8.5, dy),
        9.0,
        Paint()
          ..color = const Color(0xFFC99320)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4.8,
      );
      canvas.drawCircle(
        Offset(8.5, dy),
        9.0,
        Paint()
          ..color = const Color(0xFFFFE57F)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6,
      );
    }
    canvas.restore();

    // 받침대 본체 (부드러운 도자기 곡선 + 3D 광택 그라데이션)
    final pedPath = Path()
      ..moveTo(center.dx - r * 0.62, topY)
      ..lineTo(center.dx + r * 0.62, topY)
      ..quadraticBezierTo(center.dx + r * 0.73, (topY + botY) * 0.52, center.dx + r * 0.80, botY)
      ..lineTo(center.dx - r * 0.80, botY)
      ..quadraticBezierTo(center.dx - r * 0.73, (topY + botY) * 0.52, center.dx - r * 0.62, topY)
      ..close();

    canvas.drawPath(
      pedPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            theme.baseDark,
            theme.baseLight,
            Color.lerp(theme.baseLight, Colors.white, 0.35)!,
            theme.baseLight,
            theme.baseDark,
          ],
          stops: const [0.0, 0.28, 0.45, 0.72, 1.0],
        ).createShader(Rect.fromLTRB(center.dx - r, topY, center.dx + r, botY)),
    );

    // 상단·하단 샴페인 골드 링 몰딩
    for (final ring in [
      (y: topY + 2, w: r * 1.28, h: 10.5),
      (y: botY - 2, w: r * 1.64, h: 11.5),
    ]) {
      final rr = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(center.dx, ring.y), width: ring.w, height: ring.h),
        const Radius.circular(6),
      );
      canvas.drawRRect(
        rr,
        Paint()
          ..shader = const LinearGradient(
            colors: [Color(0xFFC89220), Color(0xFFFFF5C0), Color(0xFFE5B33A), Color(0xFFC89220)],
          ).createShader(rr.outerRect),
      );
    }

    // 상단 골드 링 아래 아기자기한 진주알 비딩 장식
    for (int i = -5; i <= 5; i++) {
      final px = center.dx + i * r * 0.11;
      canvas.drawCircle(
        Offset(px, topY + 11.5),
        2.5,
        Paint()..color = const Color(0xFFFFF3C4),
      );
    }

    // 전면 도자기 골드 명판
    final plaqueRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(center.dx, (topY + botY) * 0.54),
        width: r * 0.90,
        height: (botY - topY) * 0.45,
      ),
      const Radius.circular(12),
    );
    canvas.drawRRect(
      plaqueRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFFCF0), Color(0xFFFFE79A)],
        ).createShader(plaqueRect.outerRect),
    );
    canvas.drawRRect(
      plaqueRect,
      Paint()
        ..color = const Color(0xFFC8962E)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );
    // 명판 양옆 골드 리벳 포인트
    for (final side in [-1.0, 1.0]) {
      canvas.drawCircle(
        Offset(plaqueRect.center.dx + side * (plaqueRect.width * 0.40), plaqueRect.center.dy),
        2.2,
        Paint()..color = const Color(0xFFC8962E),
      );
    }

    final tp = TextPainter(
      text: TextSpan(
        text: '${theme.emoji} ${figure.name}',
        style: GoogleFonts.jua(
          fontSize: (r * 0.118).clamp(11.5, 16.0),
          color: const Color(0xFF5D4037),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(
      canvas,
      plaqueRect.outerRect.center - Offset(tp.width / 2, tp.height / 2),
    );
  }

  @override
  bool shouldRepaint(covariant _SnowGlobePainter oldDelegate) => true;
}

class _WorkshopBackdropPainter extends CustomPainter {
  final Color accent;
  final double elapsed;
  final bool lightOn;

  _WorkshopBackdropPainter({
    required this.accent,
    required this.elapsed,
    required this.lightOn,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // 1. 공방 뒤편 우아한 아치형 창문 실루엣
    final archRect = Rect.fromCenter(
      center: Offset(w * 0.5, h * 0.40),
      width: min(w * 0.84, 380),
      height: h * 0.58,
    );
    final archPath = Path()
      ..addRRect(
        RRect.fromRectAndCorners(
          archRect,
          topLeft: Radius.circular(archRect.width * 0.5),
          topRight: Radius.circular(archRect.width * 0.5),
          bottomLeft: const Radius.circular(18),
          bottomRight: const Radius.circular(18),
        ),
      );
    canvas.drawPath(
      archPath,
      Paint()
        ..color = lightOn
            ? Colors.white.withValues(alpha: 0.32)
            : const Color(0xFF1A1D38).withValues(alpha: 0.45),
    );
    canvas.drawPath(
      archPath,
      Paint()
        ..color = Colors.white.withValues(alpha: lightOn ? 0.55 : 0.16)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );

    // 2. 상단 아기자기 요정 전구 가랜드 (Fairy Light Garland)
    final garlandY = h * 0.125;
    final cordPath = Path()
      ..moveTo(-10, garlandY - 12)
      ..quadraticBezierTo(w * 0.25, garlandY + 26, w * 0.50, garlandY + 4)
      ..quadraticBezierTo(w * 0.75, garlandY + 26, w + 10, garlandY - 12);
    canvas.drawPath(
      cordPath,
      Paint()
        ..color = (lightOn ? const Color(0xFFBFA58A) : const Color(0xFF7986CB))
            .withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );

    for (int i = 0; i < 7; i++) {
      final t = (i + 0.5) / 7;
      final bx = w * t;
      final dip = sin(t * pi * 2).abs() * 16;
      final by = garlandY + dip + 2;
      final glow = 0.55 + 0.45 * ((sin(elapsed * 2.5 + i * 1.1) + 1) / 2);

      // 전구 따뜻한 후광
      canvas.drawCircle(
        Offset(bx, by),
        lightOn ? 14 : 20,
        Paint()
          ..shader = RadialGradient(
            colors: [
              const Color(0xFFFFE57F).withValues(alpha: glow * (lightOn ? 0.42 : 0.65)),
              Colors.transparent,
            ],
          ).createShader(Rect.fromCircle(center: Offset(bx, by), radius: lightOn ? 14 : 20)),
      );
      canvas.drawCircle(
        Offset(bx, by),
        4.2,
        Paint()..color = const Color(0xFFFFF9C4).withValues(alpha: 0.75 + glow * 0.25),
      );
    }

    // 3. 몽환적 블러 보케(Bokeh) 빛망울
    for (int i = 0; i < 10; i++) {
      final bx = w * ((i * 0.19 + 0.08) % 0.92);
      final by = h * (0.16 + (i % 5) * 0.12) + sin(elapsed * 1.1 + i) * 7.0;
      final br = 16.0 + (i % 3) * 14.0;
      canvas.drawCircle(
        Offset(bx, by),
        br,
        Paint()
          ..shader = RadialGradient(
            colors: [
              (i.isEven ? Colors.white : accent)
                  .withValues(alpha: lightOn ? 0.22 : 0.16),
              Colors.transparent,
            ],
          ).createShader(Rect.fromCircle(center: Offset(bx, by), radius: br)),
      );
    }

    // 4. 하단 따뜻한 부티크 원목 선반 테이블
    final shelfTop = h * 0.69;
    canvas.drawRect(
      Rect.fromLTWH(0, shelfTop, w, h - shelfTop),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: lightOn
              ? const [Color(0x90F6E3C6), Color(0xB8E7C89E)]
              : const [Color(0x903E3556), Color(0xC02A243D)],
        ).createShader(Rect.fromLTWH(0, shelfTop, w, h - shelfTop)),
    );
    // 테이블 모서리 부드러운 광택선
    canvas.drawLine(
      Offset(0, shelfTop),
      Offset(w, shelfTop),
      Paint()
        ..color = Colors.white.withValues(alpha: lightOn ? 0.78 : 0.25)
        ..strokeWidth = 2.2,
    );
    canvas.drawLine(
      Offset(0, shelfTop + 14),
      Offset(w, shelfTop + 14),
      Paint()
        ..color = (lightOn ? const Color(0xFFBC8F5E) : Colors.black)
            .withValues(alpha: 0.12)
        ..strokeWidth = 1.5,
    );
  }

  @override
  bool shouldRepaint(covariant _WorkshopBackdropPainter oldDelegate) =>
      oldDelegate.elapsed != elapsed ||
      oldDelegate.accent != accent ||
      oldDelegate.lightOn != lightOn;
}
