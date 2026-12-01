import 'dart:async';
import 'dart:math';
import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'fossil_deck.dart';
import '../../core/audio/audio_manager.dart';

const _ink = Color(0xFF344D45);
const _albumHiveKey = 'fossil_dig_album_v1';

const _spots = [
  Offset(.24, .25),
  Offset(.62, .23),
  Offset(.43, .49),
  Offset(.79, .53),
  Offset(.22, .76),
  Offset(.62, .79),
];

const _names = [
  '티라노사우루스',
  '트리케라톱스',
  '브라키오사우루스',
  '스테고사우루스',
  '안킬로사우루스',
  '스피노사우루스',
  '파라사우롤로푸스',
  '파키케팔로사우루스',
  '디플로도쿠스',
  '카르노타우루스',
  '딜로포사우루스',
  '테리지노사우루스',
];

const _facts = [
  '튼튼한 두 다리로 성큼성큼!',
  '멋진 뿔 세 개와 넓은 머리 장식!',
  '긴 목을 쭉 뻗어 인사해요!',
  '등에 나란히 솟은 골판을 찾아봐요!',
  '단단한 갑옷과 둥근 꼬리가 멋져요!',
  '등에 커다란 돛 모양 장식이 있어요!',
  '머리 뒤로 길게 뻗은 볏이 보여요!',
  '둥글고 두툼한 머리가 멋진 친구예요!',
  '긴 목과 기다란 꼬리를 가진 친구예요!',
  '눈 위에 뿔이 하나씩 솟아 있어요!',
  '머리 위에 나란히 솟은 볏 두 개!',
  '앞발의 길쭉한 발톱을 찾아봐요!',
];

const _diets = [
  '🍖 육식 공룡',
  '🌿 초식 공룡',
  '🌿 초식 공룡',
  '🌿 초식 공룡',
  '🌿 초식 공룡',
  '🐟 육식 공룡',
  '🌿 초식 공룡',
  '🌿 초식 공룡',
  '🌿 초식 공룡',
  '🍖 육식 공룡',
  '🍖 육식 공룡',
  '🌿 초식 공룡',
];

const _parts = ['머리뼈', '갈비뼈', '척추', '꼬리뼈', '다리뼈', '발뼈'];

const _colors = [
  Color(0xFF6FBF97),
  Color(0xFFE9A16C),
  Color(0xFF94A4DC),
  Color(0xFFE0A45B),
  Color(0xFF82AD89),
  Color(0xFF68B3C6),
  Color(0xFFD58FB3),
  Color(0xFFB29AD5),
  Color(0xFF75B9B0),
  Color(0xFFD48069),
  Color(0xFF8CB870),
  Color(0xFFD7B65F),
];

enum _DigTool { brush, hammer }

class _DigParticle {
  double x;
  double y;
  double vx;
  double vy;
  double life;
  final double size;
  final Color color;
  final bool isStar;

  _DigParticle({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.size,
    required this.color,
    this.isStar = false,
  }) : life = 1.0;
}

class _FloatingLabel {
  double x;
  double y;
  double life;
  final String text;
  final Color color;

  _FloatingLabel({
    required this.x,
    required this.y,
    required this.text,
    required this.color,
  }) : life = 1.0;
}

/// Bounded sand grid: continuous strokes uncover cells without storing paths.
class FossilDigGame extends StatefulWidget {
  const FossilDigGame({super.key});
  @override
  State<FossilDigGame> createState() => _FossilDigGameState();
}

class _FossilDigGameState extends State<FossilDigGame>
    with TickerProviderStateMixin {
  static const _columns = 24;
  static const _rows = 24;

  final Random _rng = Random();
  final Set<int> _cleared = {};
  final Set<int> _collected = {};
  final Set<int> _exposedAnnounced = {};
  final Set<int> _album = {};

  final List<_DigParticle> _particles = [];
  final List<_FloatingLabel> _labels = [];

  late final AnimationController _dance = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );
  late final AnimationController _fxCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  )..addListener(_tickEffects);
  late final ConfettiController _confettiCtrl = ConfettiController(
    duration: const Duration(seconds: 2),
  );

  final _deck = FossilDeck(_names.length);
  late int _species = _deck.draw();
  int _expedition = 1;
  int? _lastFound;
  int? _hintBone;
  double _hintStrength = 0.0;
  double _roarPulse = 0.0;

  _DigTool _tool = _DigTool.brush;
  bool _isTouchingSand = false;
  Offset? _lastPoint;
  Offset? _brush;

  final Stopwatch _soundClock = Stopwatch()..start();
  int _lastSound = -1000;
  Timer? _introTimer;
  Timer? _idleHintTimer;
  bool _helperUsed = false;

  bool get _complete => _collected.length == 6;

  @override
  void initState() {
    super.initState();
    _loadAlbum();
    _scheduleGentleHint();
    _fxCtrl.repeat();
    if (AudioManager.instance.soundEnabled) {
      _introTimer = Timer(const Duration(milliseconds: 350), () {
        if (mounted) {
          AudioManager.instance.playVoice('audio/voice_fossil_intro.wav');
        }
      });
    }
  }

  @override
  void dispose() {
    _introTimer?.cancel();
    _idleHintTimer?.cancel();
    _dance.dispose();
    _fxCtrl.dispose();
    _confettiCtrl.dispose();
    super.dispose();
  }

  void _scheduleGentleHint() {
    _idleHintTimer?.cancel();
    if (_complete) return;
    _idleHintTimer = Timer(const Duration(seconds: 7), () {
      if (!mounted || _complete || _isTouchingSand) return;
      final remaining = [
        for (var i = 0; i < 6; i++)
          if (!_collected.contains(i)) i,
      ];
      final exposed = remaining.where(_exposed);
      setState(() {
        _hintBone = exposed.isNotEmpty ? exposed.first : remaining.first;
        _hintStrength = 1;
      });
    });
  }

  void _loadAlbum() {
    try {
      if (Hive.isBoxOpen('high_scores_box')) {
        final box = Hive.box('high_scores_box');
        final saved = box.get(_albumHiveKey);
        if (saved is List) {
          for (final item in saved) {
            if (item is int && item >= 0 && item < _names.length) {
              _album.add(item);
            }
          }
        }
      }
    } catch (_) {}
  }

  void _saveAlbum() {
    try {
      if (Hive.isBoxOpen('high_scores_box')) {
        Hive.box('high_scores_box').put(_albumHiveKey, _album.toList());
      }
    } catch (_) {}
  }

  void _tickEffects() {
    var dirty = false;
    if (_particles.isNotEmpty) {
      for (final p in _particles) {
        p.x += p.vx * 0.016;
        p.y += p.vy * 0.016;
        p.vy += 0.95 * 0.016;
        p.life -= 0.036;
      }
      _particles.removeWhere((p) => p.life <= 0);
      dirty = true;
    }
    if (_labels.isNotEmpty) {
      for (final l in _labels) {
        l.y -= 0.14 * 0.016;
        l.life -= 0.022;
      }
      _labels.removeWhere((l) => l.life <= 0);
      dirty = true;
    }
    if (_hintStrength > 0) {
      _hintStrength = max(0.0, _hintStrength - 0.008);
      if (_hintStrength == 0) _hintBone = null;
      dirty = true;
    }
    if (_roarPulse > 0) {
      _roarPulse = max(0.0, _roarPulse - 0.035);
      dirty = true;
    }
    if (dirty && mounted) {
      setState(() {});
    }
  }

  bool _exposed(int bone) {
    final spot = _spots[bone];
    var total = 0;
    var uncovered = 0;
    for (var row = 0; row < _rows; row++) {
      for (var col = 0; col < _columns; col++) {
        if ((Offset((col + .5) / _columns, (row + .5) / _rows) - spot)
                .distance <
            .115) {
          total++;
          if (_cleared.contains(row * _columns + col)) uncovered++;
        }
      }
    }
    return uncovered >= total * .55;
  }

  void _spawnDustParticles(Offset normPos, {required bool isHammer}) {
    final count = isHammer ? 8 : 4;
    const sandColors = [
      Color(0xFFEAC68F),
      Color(0xFFD4A36A),
      Color(0xFFB57D50),
      Color(0xFFFFE9AE),
    ];
    for (var i = 0; i < count; i++) {
      final angle = _rng.nextDouble() * 2 * pi;
      final speed = (isHammer ? 0.25 : 0.14) + _rng.nextDouble() * 0.24;
      _particles.add(
        _DigParticle(
          x: normPos.dx,
          y: normPos.dy,
          vx: cos(angle) * speed,
          vy: sin(angle) * speed - (isHammer ? 0.22 : 0.12),
          size: (isHammer ? 3.5 : 2.4) + _rng.nextDouble() * 2.5,
          color: sandColors[_rng.nextInt(sandColors.length)],
        ),
      );
    }
    if (_particles.length > 90) {
      _particles.removeRange(0, _particles.length - 90);
    }
  }

  void _spawnStarBurst(Offset normPos, {int count = 14}) {
    const starColors = [
      Color(0xFFFFD54F),
      Color(0xFFFFF59D),
      Color(0xFFFF8A65),
      Color(0xFF81C784),
    ];
    for (var i = 0; i < count; i++) {
      final angle = (i / count) * 2 * pi + _rng.nextDouble() * 0.3;
      final speed = 0.20 + _rng.nextDouble() * 0.34;
      _particles.add(
        _DigParticle(
          x: normPos.dx,
          y: normPos.dy,
          vx: cos(angle) * speed,
          vy: sin(angle) * speed - 0.16,
          size: 4.0 + _rng.nextDouble() * 3.5,
          color: starColors[i % starColors.length],
          isStar: true,
        ),
      );
    }
  }

  void _sweep(Offset point, Size size) {
    if (_complete || size.isEmpty) return;
    _scheduleGentleHint();
    final previous = _lastPoint ?? point;
    final steps = max(1, ((point - previous).distance / 10).ceil());
    final isHammer = _tool == _DigTool.hammer;
    final radius = size.shortestSide * (isHammer ? .18 : .145);
    final before = _cleared.length;
    var newlyExposedBone = -1;

    setState(() {
      for (var step = 0; step <= steps; step++) {
        final p = Offset.lerp(previous, point, step / steps)!;
        for (var row = 0; row < _rows; row++) {
          for (var col = 0; col < _columns; col++) {
            final cell = Offset(
              (col + .5) * size.width / _columns,
              (row + .5) * size.height / _rows,
            );
            if ((cell - p).distance <= radius) {
              _cleared.add(row * _columns + col);
            }
          }
        }
      }
      _lastPoint = point;
      _brush = point;

      if (before != _cleared.length) {
        final norm = Offset(
          (point.dx / size.width).clamp(0.0, 1.0),
          (point.dy / size.height).clamp(0.0, 1.0),
        );
        _spawnDustParticles(norm, isHammer: isHammer);

        for (var i = 0; i < 6; i++) {
          if (!_collected.contains(i) &&
              !_exposedAnnounced.contains(i) &&
              _exposed(i)) {
            _exposedAnnounced.add(i);
            newlyExposedBone = i;
            _spawnStarBurst(_spots[i], count: 8);
            if (_hintBone == i) {
              _hintBone = null;
              _hintStrength = 0;
            }
          }
        }
      }
    });

    if (newlyExposedBone != -1) {
      HapticFeedback.selectionClick();
      AudioManager.instance.playFossilBoneExposed();
    } else if (before != _cleared.length &&
        _soundClock.elapsedMilliseconds - _lastSound > (isHammer ? 240 : 300)) {
      _lastSound = _soundClock.elapsedMilliseconds;
      if (isHammer) {
        HapticFeedback.lightImpact();
        AudioManager.instance.playFossilHammer();
      } else {
        AudioManager.instance.playFossilBrush();
      }
    }
  }

  void _tap(Offset p, Size size) {
    if (_complete || size.isEmpty) return;
    _scheduleGentleHint();
    // Prefer the nearest exposed bone when generous touch targets overlap.
    final candidates = List.generate(6, (i) => i)
      ..sort((a, b) {
        final pa = Offset(
          _spots[a].dx * size.width,
          _spots[a].dy * size.height,
        );
        final pb = Offset(
          _spots[b].dx * size.width,
          _spots[b].dy * size.height,
        );
        return (p - pa).distanceSquared.compareTo((p - pb).distanceSquared);
      });
    for (final i in candidates) {
      final center = Offset(
        _spots[i].dx * size.width,
        _spots[i].dy * size.height,
      );
      if (!_collected.contains(i) &&
          _exposed(i) &&
          (p - center).distance < size.shortestSide * .18) {
        setState(() {
          _collected.add(i);
          _lastFound = i;
          _helperUsed = false;
          if (_hintBone == i) {
            _hintBone = null;
            _hintStrength = 0;
          }
          _spawnStarBurst(_spots[i], count: 16);
          _labels.add(
            _FloatingLabel(
              x: _spots[i].dx,
              y: _spots[i].dy - 0.04,
              text: '+${_parts[i]}! ✨',
              color: const Color(0xFF2E7D32),
            ),
          );
          if (_complete) {
            _idleHintTimer?.cancel();
            _album.add(_species);
            _saveAlbum();
            _roarPulse = 1.0;
            _dance.repeat();
            _confettiCtrl.play();
          }
        });

        if (_complete) {
          HapticFeedback.heavyImpact();
          AudioManager.instance.playFossilAwake(_species);
        } else {
          HapticFeedback.mediumImpact();
          AudioManager.instance.playFossilBoneCollect(
            partIndex: i,
            collectedCount: _collected.length,
          );
        }
        return;
      }
    }
    _lastPoint = null;
    _sweep(p, size);
    _lastPoint = null;
    setState(() => _brush = null);
  }

  void _triggerRadarHint() {
    if (_complete) return;
    final remaining = [
      for (var i = 0; i < 6; i++)
        if (!_collected.contains(i)) i,
    ];
    if (remaining.isEmpty) return;

    // Help one bone at a time; leave the rewarding collection tap to the child.
    final visible = remaining.where(_exposed).toList();
    final target = visible.isNotEmpty ? visible.first : remaining.first;

    HapticFeedback.selectionClick();
    AudioManager.instance.playFossilRadar(speak: true);
    setState(() {
      _hintBone = target;
      _hintStrength = 1.0;
      _helperUsed = true;
      for (var row = 0; row < _rows; row++) {
        for (var col = 0; col < _columns; col++) {
          final cell = Offset((col + .5) / _columns, (row + .5) / _rows);
          if ((cell - _spots[target]).distance < .15) {
            _cleared.add(row * _columns + col);
          }
        }
      }
      _exposedAnnounced.add(target);
      _spawnStarBurst(_spots[target], count: 8);
    });
  }

  void _onTapAwakenedDino() {
    if (!_complete) return;
    HapticFeedback.mediumImpact();
    AudioManager.instance.playFossilDinoTap(_species);
    setState(() {
      _roarPulse = 1.0;
    });
  }

  void _next() {
    HapticFeedback.selectionClick();
    AudioManager.instance.playClick();
    setState(() {
      _dance.stop();
      _dance.reset();
      _species = _deck.draw();
      _expedition++;
      _collected.clear();
      _exposedAnnounced.clear();
      _particles.clear();
      _labels.clear();
      _lastFound = null;
      _helperUsed = false;
      _hintBone = null;
      _hintStrength = 0;
      _roarPulse = 0;
      _cleared.clear();
      _lastPoint = null;
      _brush = null;
    });
    _scheduleGentleHint();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF8E8),
      body: Stack(
        children: [
          // 1. 아기자기한 선사시대 공룡 발굴 캠프 일러스트 배경
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _DinoCampBackgroundPainter(phase: _fxCtrl.value),
              ),
            ),
          ),

          // 2. 메인 반응형 콘텐츠
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final compact =
                    constraints.maxHeight < 780 || constraints.maxWidth < 400;
                return SingleChildScrollView(
                  physics: _isTouchingSand
                      ? const NeverScrollableScrollPhysics()
                      : const BouncingScrollPhysics(),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 620),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                        child: Column(
                          children: [
                            _buildHeader(context),
                            const SizedBox(height: 2),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.72),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Text(
                                '작은 탐험가의 화석 연구소 · 공룡 ${_names.length}종',
                                style: const TextStyle(
                                  fontFamily: 'Jua',
                                  color: Color(0xFF5D7663),
                                  fontSize: 13,
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            _buildResearchBoard(compact),
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              child: _buildLittleGuide(),
                            ),
                            if (!_complete) ...[
                              _buildToolBar(),
                              const SizedBox(height: 10),
                              _buildExcavationSite(compact),
                            ] else
                              _buildCompleteCard(),
                            const SizedBox(height: 16),
                            _buildAlbumSection(),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          // 3. 발굴 완성 축하 폭죽
          Align(
            alignment: Alignment.topCenter,
            child: IgnorePointer(
              child: ConfettiWidget(
                confettiController: _confettiCtrl,
                blastDirectionality: BlastDirectionality.explosive,
                shouldLoop: false,
                numberOfParticles: 32,
                colors: const [
                  Color(0xFF6FBF97),
                  Color(0xFFFFD54F),
                  Color(0xFFFF8A65),
                  Color(0xFF64B5F6),
                  Color(0xFFBA68C8),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.94),
            shape: BoxShape.circle,
            border: Border.all(
              color: const Color(0xFF477F64).withValues(alpha: 0.24),
              width: 1.4,
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x164E342E),
                offset: Offset(0, 4),
                blurRadius: 10,
              ),
            ],
          ),
          child: IconButton(
            padding: EdgeInsets.zero,
            tooltip: '돌아가기',
            onPressed: () {
              AudioManager.instance.playClick();
              Navigator.of(context).pop();
            },
            icon: const Icon(
              Icons.arrow_back_ios_new_rounded,
              color: Color(0xFF477F64),
              size: 18,
            ),
          ),
        ),
        const SizedBox(width: 10),
        const Expanded(
          child: Text(
            '🦴 쓱쓱! 공룡 발굴',
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: 'Jua',
              fontSize: 20,
              color: _ink,
              shadows: [
                Shadow(
                  color: Colors.white,
                  offset: Offset(0, 1.5),
                  blurRadius: 4,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.94),
            shape: BoxShape.circle,
            border: Border.all(
              color: const Color(0xFF477F64).withValues(alpha: 0.24),
              width: 1.4,
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x164E342E),
                offset: Offset(0, 4),
                blurRadius: 10,
              ),
            ],
          ),
          child: IconButton(
            padding: EdgeInsets.zero,
            tooltip: '소리 켜기 또는 끄기',
            onPressed: () =>
                setState(() => AudioManager.instance.toggleSound()),
            icon: Icon(
              AudioManager.instance.soundEnabled
                  ? Icons.volume_up_rounded
                  : Icons.volume_off_rounded,
              color: const Color(0xFF477F64),
              size: 20,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildResearchBoard(bool compact) {
    return GestureDetector(
      onTap: _complete ? _onTapAwakenedDino : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 350),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: _complete
                ? const [Color(0xFFD9F3F8), Color(0xFFE7F5D9)]
                : const [Color(0xFFF4F8ED), Color(0xFFE4EEDD)],
          ),
          borderRadius: BorderRadius.circular(26),
          border: Border.all(
            color: _complete
                ? const Color(0xFF66BB6A)
                : const Color(0xFFBBD0AE),
            width: 1.5,
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x18344D45),
              offset: Offset(0, 5),
              blurRadius: 12,
            ),
          ],
        ),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: _complete
                        ? const Color(0xFFFFF3C4)
                        : Colors.white.withValues(alpha: 0.7),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    _complete ? Icons.celebration_rounded : Icons.auto_awesome,
                    color: const Color(0xFFAA863C),
                    size: 18,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _complete
                        ? '${_names[_species]} 깨어났어요!'
                        : '탐험 $_expedition · 어떤 공룡일까?',
                    key: const Key('fossil-species-title'),
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'Jua',
                      fontSize: 17,
                      color: _ink,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: _complete
                        ? const Color(0xFF477F64)
                        : Colors.white.withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    '${_collected.length} / 6',
                    key: const Key('fossil-progress'),
                    style: TextStyle(
                      fontFamily: 'Jua',
                      fontSize: 16,
                      color: _complete ? Colors.white : _ink,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(
              height: compact ? 82 : 130,
              child: AnimatedBuilder(
                animation: Listenable.merge([_dance, _fxCtrl]),
                builder: (context, _) => CustomPaint(
                  painter: _DinosaurPainter(
                    species: _species,
                    collected: Set.of(_collected),
                    lastFound: _lastFound,
                    alive: _complete,
                    phase: _dance.value,
                    ambientPhase: _fxCtrl.value,
                    roarPulse: _roarPulse,
                  ),
                  child: const SizedBox.expand(),
                ),
              ),
            ),
            const SizedBox(height: 4),
            Row(
              children: List.generate(6, (i) {
                final found = _collected.contains(i);
                final isRecent = _lastFound == i;
                return Expanded(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    decoration: BoxDecoration(
                      color: found
                          ? (isRecent
                                ? const Color(0xFFFFF3C4)
                                : Colors.white.withValues(alpha: 0.82))
                          : Colors.white.withValues(alpha: 0.32),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isRecent
                            ? const Color(0xFFFFB74D)
                            : found
                            ? const Color(0xFF81C784)
                            : Colors.transparent,
                        width: 1.5,
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 26,
                          height: 22,
                          child: CustomPaint(
                            painter: _PartIcon(i, _species, found),
                          ),
                        ),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            _parts[i],
                            style: TextStyle(
                              fontFamily: 'Jua',
                              fontSize: 10,
                              color: found ? _ink : const Color(0xFF7B8E74),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLittleGuide() {
    final ready = [
      for (var i = 0; i < 6; i++)
        if (!_collected.contains(i) && _exposed(i)) i,
    ];
    final step = _complete
        ? 2
        : ready.isNotEmpty
        ? 1
        : 0;
    final message = _complete
        ? '안녕, 친구야! 공룡을 톡 눌러 봐요'
        : _helperUsed
        ? '내가 모래를 치웠어! 반짝이는 뼈를 톡!'
        : ready.isNotEmpty
        ? '뼈를 찾았어요! 반짝이는 곳을 톡!'
        : _lastFound != null
        ? '${_parts[_lastFound!]} 쏙! 다음 뼈도 찾아볼까?'
        : '반짝이는 모래를 손가락으로 쓱쓱!';
    return Container(
      key: const Key('fossil-guide'),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFCF4),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFE7D9BF)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D735A3A),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: Color(0xFFE7EFDC),
              shape: BoxShape.circle,
            ),
            child: const Text('🦕', style: TextStyle(fontSize: 29)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  message,
                  style: const TextStyle(
                    fontFamily: 'Jua',
                    fontSize: 14,
                    color: _ink,
                  ),
                ),
                const SizedBox(height: 7),
                Row(
                  children: List.generate(
                    3,
                    (i) => Expanded(
                      child: Container(
                        margin: EdgeInsets.only(right: i == 2 ? 0 : 5),
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        decoration: BoxDecoration(
                          color: i == step
                              ? const Color(0xFF577F65)
                              : const Color(0xFFF0EBDF),
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            ['1 쓱쓱', '2 톡!', '3 짠!'][i],
                            style: TextStyle(
                              fontFamily: 'Jua',
                              fontSize: 12,
                              color: i == step
                                  ? Colors.white
                                  : const Color(0xFF8B8D7A),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildToolBar() {
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: const Color(0xFFD6C7AD).withValues(alpha: 0.60),
          width: 1.4,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x144E342E),
            offset: Offset(0, 4),
            blurRadius: 10,
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: _ToolChipButton(
              emoji: '🖌️',
              label: '쓱쓱 붓',
              selected: _tool == _DigTool.brush,
              activeColor: const Color(0xFF5D9C76),
              onTap: () {
                HapticFeedback.selectionClick();
                AudioManager.instance.playClick();
                setState(() => _tool = _DigTool.brush);
              },
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: _ToolChipButton(
              emoji: '⛏️',
              label: '톡톡 망치',
              selected: _tool == _DigTool.hammer,
              activeColor: const Color(0xFFD98245),
              onTap: () {
                HapticFeedback.selectionClick();
                AudioManager.instance.playClick();
                setState(() => _tool = _DigTool.hammer);
              },
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: _ToolChipButton(
              emoji: '🔍',
              label: '도와줘!',
              selected: _hintStrength > 0,
              activeColor: const Color(0xFF4D96C9),
              onTap: _triggerRadarHint,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExcavationSite(bool compact) {
    return Container(
      padding: const EdgeInsets.all(7),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFC49769), Color(0xFF9C714C)],
        ),
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: const Color(0xFF8D694C), width: 1.5),
        boxShadow: const [
          BoxShadow(
            color: Color(0x334E342E),
            offset: Offset(0, 7),
            blurRadius: 14,
          ),
        ],
      ),
      child: AspectRatio(
        aspectRatio: compact ? 1.16 : 1.12,
        child: LayoutBuilder(
          builder: (context, box) {
            final size = box.biggest;
            return Semantics(
              label: '모래를 문질러 뼈 여섯 개를 찾는 발굴판',
              child: Listener(
                onPointerDown: (_) {
                  if (!_isTouchingSand) {
                    setState(() => _isTouchingSand = true);
                  }
                },
                onPointerUp: (_) {
                  if (_isTouchingSand) {
                    setState(() => _isTouchingSand = false);
                  }
                },
                onPointerCancel: (_) {
                  if (_isTouchingSand) {
                    setState(() => _isTouchingSand = false);
                  }
                },
                child: GestureDetector(
                  key: const Key('fossil-sand'),
                  behavior: HitTestBehavior.opaque,
                  onPanDown: (d) => _lastPoint = d.localPosition,
                  onPanStart: (d) => _sweep(d.localPosition, size),
                  onPanUpdate: (d) => _sweep(d.localPosition, size),
                  onPanEnd: (_) => setState(() {
                    _lastPoint = null;
                    _brush = null;
                  }),
                  onPanCancel: () => setState(() {
                    _lastPoint = null;
                    _brush = null;
                  }),
                  onTapUp: (d) => _tap(d.localPosition, size),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(24),
                    child: CustomPaint(
                      painter: _SandPainter(
                        species: _species,
                        cleared: Set.of(_cleared),
                        collected: Set.of(_collected),
                        exposed: {
                          for (var i = 0; i < 6; i++)
                            if (_exposed(i)) i,
                        },
                        tool: _tool,
                        brush: _brush,
                        particles: List.of(_particles),
                        labels: List.of(_labels),
                        hintBone: _hintBone,
                        hintStrength: _hintStrength,
                        ambientPhase: _fxCtrl.value,
                      ),
                      child: const SizedBox.expand(),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildCompleteCard() {
    return Container(
      key: const Key('fossil-complete'),
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: const Color(0xFF81C784), width: 3),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1C2E7D32),
            offset: Offset(0, 6),
            blurRadius: 14,
          ),
        ],
      ),
      child: Column(
        children: [
          const Text(
            '🌿  발굴 성공!  🌿',
            style: TextStyle(fontFamily: 'Jua', fontSize: 26, color: _ink),
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF8E1),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFFFCC80), width: 1.5),
            ),
            child: Text(
              _diets[_species],
              style: const TextStyle(
                fontFamily: 'Jua',
                fontSize: 13.5,
                color: Color(0xFF795548),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            _facts[_species],
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'Jua',
              fontSize: 18,
              color: _ink,
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 10,
            runSpacing: 10,
            children: [
              OutlinedButton.icon(
                onPressed: _onTapAwakenedDino,
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF477F64),
                  side: const BorderSide(color: Color(0xFF477F64), width: 2),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 14,
                  ),
                ),
                icon: const Icon(Icons.volume_up_rounded),
                label: const Text(
                  '울음소리 듣기',
                  style: TextStyle(fontFamily: 'Jua', fontSize: 17),
                ),
              ),
              FilledButton.icon(
                key: const Key('fossil-next'),
                onPressed: _next,
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF477F64),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 14,
                  ),
                ),
                icon: const Icon(Icons.explore_rounded),
                label: const Text(
                  '다음 공룡 찾기',
                  style: TextStyle(fontFamily: 'Jua', fontSize: 19),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAlbumSection() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFDDE6CE), width: 2),
      ),
      child: Column(
        children: [
          Text(
            '내 공룡 도감  ${_album.length} / ${_names.length}',
            style: const TextStyle(
              fontFamily: 'Jua',
              color: _ink,
              fontSize: 17,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: List.generate(_names.length, (i) {
              final unlocked = _album.contains(i);
              return ActionChip(
                onPressed: unlocked
                    ? () {
                        AudioManager.instance.playFossilDinoTap(i);
                        showDialog<void>(
                          context: context,
                          builder: (context) => AlertDialog(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(24),
                            ),
                            title: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    _names[i],
                                    style: const TextStyle(
                                      fontFamily: 'Jua',
                                      color: _ink,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  tooltip: '울음소리 듣기',
                                  onPressed: () => AudioManager.instance
                                      .playFossilDinoTap(i),
                                  icon: const Icon(
                                    Icons.volume_up_rounded,
                                    color: Color(0xFF477F64),
                                  ),
                                ),
                              ],
                            ),
                            content: SizedBox(
                              width: 300,
                              child: SingleChildScrollView(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    GestureDetector(
                                      onTap: () => AudioManager.instance
                                          .playFossilDinoTap(i),
                                      child: Container(
                                        height: 150,
                                        decoration: BoxDecoration(
                                          gradient: const LinearGradient(
                                            begin: Alignment.topCenter,
                                            end: Alignment.bottomCenter,
                                            colors: [
                                              Color(0xFFD9F3F8),
                                              Color(0xFFE7F5D9),
                                            ],
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            18,
                                          ),
                                        ),
                                        child: CustomPaint(
                                          painter: _DinosaurPainter(
                                            species: i,
                                            collected: const {0, 1, 2, 3, 4, 5},
                                            alive: true,
                                            phase: 0,
                                          ),
                                          child: const SizedBox.expand(),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFFFF8E1),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        _diets[i],
                                        style: const TextStyle(
                                          fontFamily: 'Jua',
                                          fontSize: 13,
                                          color: Color(0xFF795548),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      _facts[i],
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        fontFamily: 'Jua',
                                        fontSize: 15.5,
                                        color: _ink,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(context),
                                child: const Text(
                                  '닫기',
                                  style: TextStyle(fontFamily: 'Jua'),
                                ),
                              ),
                            ],
                          ),
                        );
                      }
                    : null,
                avatar: Icon(
                  unlocked ? Icons.check_circle : Icons.pets,
                  size: 18,
                  color: unlocked
                      ? const Color(0xFF477F64)
                      : Colors.brown.shade200,
                ),
                label: Text(
                  _names[i],
                  style: const TextStyle(fontFamily: 'Jua', fontSize: 12),
                ),
                backgroundColor: unlocked
                    ? const Color(0xFFDDF0D5)
                    : const Color(0xFFF3EBD9),
                side: unlocked
                    ? const BorderSide(color: Color(0xFF81C784), width: 1.2)
                    : BorderSide.none,
              );
            }),
          ),
        ],
      ),
    );
  }
}

class _ToolChipButton extends StatelessWidget {
  final String emoji;
  final String label;
  final bool selected;
  final Color activeColor;
  final VoidCallback onTap;

  const _ToolChipButton({
    required this.emoji,
    required this.label,
    required this.selected,
    required this.activeColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          constraints: const BoxConstraints(minHeight: 48),
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          decoration: BoxDecoration(
            color: selected
                ? activeColor
                : Colors.white.withValues(alpha: 0.92),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected ? Colors.white : const Color(0xFFD6C7AD),
              width: 2,
            ),
            boxShadow: [
              BoxShadow(
                color: selected
                    ? activeColor.withValues(alpha: 0.32)
                    : const Color(0x14000000),
                offset: const Offset(0, 3),
                blurRadius: 6,
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(emoji, style: const TextStyle(fontSize: 16)),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Jua',
                    fontSize: 12.5,
                    color: selected ? Colors.white : _ink,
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
// Prehistoric Dinosaur Excavation Camp Background Painter
// ─────────────────────────────────────────────────────────────────────────────

class _DinoCampBackgroundPainter extends CustomPainter {
  final double phase;
  _DinoCampBackgroundPainter({required this.phase});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // 1. 따뜻한 선사시대 하늘-모래 그라데이션
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFDDF5EC), Color(0xFFFFF8E8), Color(0xFFFBECD2)],
          stops: [0.0, 0.55, 1.0],
        ).createShader(Offset.zero & size),
    );

    // 2. 둥실둥실 뭉게구름
    final drift = sin(phase * 2 * pi) * 8.0;
    _drawCloud(canvas, Offset(w * 0.16 + drift, h * 0.08), 24);
    _drawCloud(canvas, Offset(w * 0.84 - drift, h * 0.11), 20);

    // 3. 멀리 보이는 아기자기한 공룡 화산 & 모락모락 연기
    final vx = w * 0.86;
    final vy = h * 0.24;
    final volcano = Path()
      ..moveTo(vx - 52, vy + 46)
      ..lineTo(vx - 14, vy)
      ..lineTo(vx + 14, vy)
      ..lineTo(vx + 52, vy + 46)
      ..close();
    canvas.drawPath(
      volcano,
      Paint()..color = const Color(0xFFB3C9AF).withValues(alpha: 0.42),
    );
    final puffY = vy - 10 - sin(phase * 2 * pi) * 4;
    canvas.drawCircle(
      Offset(vx, puffY),
      9,
      Paint()..color = Colors.white.withValues(alpha: 0.55),
    );
    canvas.drawCircle(
      Offset(vx + 10, puffY - 8),
      7,
      Paint()..color = Colors.white.withValues(alpha: 0.45),
    );

    // 4. 부드러운 정글 언덕 & 하단 모래 둔덕
    final backHill = Path()
      ..moveTo(0, h)
      ..lineTo(0, h * 0.78)
      ..quadraticBezierTo(w * 0.30, h * 0.72, w * 0.62, h * 0.79)
      ..quadraticBezierTo(w * 0.84, h * 0.83, w, h * 0.76)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(
      backHill,
      Paint()..color = const Color(0xFFCDE6C5).withValues(alpha: 0.48),
    );

    final frontDune = Path()
      ..moveTo(0, h)
      ..lineTo(0, h * 0.88)
      ..quadraticBezierTo(w * 0.5, h * 0.83, w, h * 0.89)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(
      frontDune,
      Paint()..color = const Color(0xFFEBD3AE).withValues(alpha: 0.45),
    );

    // 5. 좌우 가장자리 고사리 잎 실루엣
    _drawFern(canvas, Offset(10, h * 0.62), 1.0);
    _drawFern(canvas, Offset(w - 10, h * 0.54), -1.0);
  }

  void _drawCloud(Canvas canvas, Offset c, double r) {
    final p = Paint()..color = Colors.white.withValues(alpha: 0.68);
    canvas.drawCircle(c, r, p);
    canvas.drawCircle(c + Offset(-r * 0.72, r * 0.14), r * 0.72, p);
    canvas.drawCircle(c + Offset(r * 0.72, r * 0.16), r * 0.68, p);
  }

  void _drawFern(Canvas canvas, Offset origin, double dir) {
    final leafPaint = Paint()
      ..color = const Color(0xFF7DAE81).withValues(alpha: 0.22);
    canvas.save();
    canvas.translate(origin.dx, origin.dy);
    canvas.scale(dir, 1.0);
    for (var i = 0; i < 4; i++) {
      canvas.save();
      canvas.rotate(-0.5 + i * 0.32);
      canvas.drawOval(const Rect.fromLTWH(0, -6, 36, 12), leafPaint);
      canvas.restore();
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _DinoCampBackgroundPainter oldDelegate) =>
      oldDelegate.phase != phase;
}

void _bone(
  Canvas canvas,
  Offset center,
  double length,
  double angle,
  Color color,
) {
  canvas.save();
  canvas.translate(center.dx, center.dy);
  canvas.rotate(angle);
  final paint = Paint()
    ..color = color
    ..strokeWidth = length * .22
    ..strokeCap = StrokeCap.round;
  canvas.drawLine(Offset(-length * .32, 0), Offset(length * .32, 0), paint);
  for (final x in [-.36, .36]) {
    for (final y in [-.08, .08]) {
      canvas.drawCircle(Offset(length * x, length * y), length * .13, paint);
    }
  }
  canvas.restore();
}

// ─────────────────────────────────────────────────────────────────────────────
// High-Performance Precomputed Sand Excavation Painter
// ─────────────────────────────────────────────────────────────────────────────

class _SandPainter extends CustomPainter {
  static const _cols = 24;
  static const _rows = 24;

  // Precomputed grid data & reused Paint objects (zero per-frame GC churn)
  static final List<Paint> _shadePaints = [
    Paint()..color = const Color(0xFFEAC68F),
    Paint()..color = const Color(0xFFEAC68F),
    Paint()..color = const Color(0xFFECCA95),
    Paint()..color = const Color(0xFFE9C48D),
  ];
  static final Paint _grainPaint = Paint()..color = const Color(0x559E7342);
  static final Paint _pebblePaint = Paint()..color = const Color(0x33704D2B);
  static final List<int> _cellShadeIdx = _initCellShades();
  static final List<Offset> _cellGrainPos = _initCellGrains();

  static List<int> _initCellShades() {
    final r = Random(17);
    return List.generate(_cols * _rows, (_) => r.nextInt(_shadePaints.length));
  }

  static List<Offset> _initCellGrains() {
    final r = Random(31);
    return List.generate(
      _cols * _rows,
      (_) => Offset(r.nextDouble(), r.nextDouble()),
    );
  }

  final int species;
  final Set<int> cleared, collected, exposed;
  final _DigTool tool;
  final Offset? brush;
  final List<_DigParticle> particles;
  final List<_FloatingLabel> labels;
  final int? hintBone;
  final double hintStrength;
  final double ambientPhase;

  _SandPainter({
    required this.species,
    required this.cleared,
    required this.collected,
    required this.exposed,
    required this.tool,
    this.brush,
    required this.particles,
    required this.labels,
    this.hintBone,
    required this.hintStrength,
    required this.ambientPhase,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // 1. 깊이감 있는 지층 바닥 (적갈색 황토 그라데이션 + 고대 화석 문양 + 자갈)
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFC2895B), Color(0xFFB3794C), Color(0xFF9F683F)],
        ).createShader(Offset.zero & size),
    );

    // 지층 속 장식 암모나이트 소용돌이 (아이들이 모래를 파면 발견하는 아기자기한 디테일)
    _drawMiniAmmonite(canvas, Offset(w * 0.14, h * 0.50), 14);
    _drawMiniAmmonite(canvas, Offset(w * 0.86, h * 0.24), 12);
    _drawMiniAmmonite(canvas, Offset(w * 0.44, h * 0.85), 11);

    // 2. 숨어있는 6개의 공룡 화석 뼈 렌더링
    final pulse = 0.5 + 0.5 * sin(ambientPhase * 2 * pi);
    for (var i = 0; i < 6; i++) {
      if (collected.contains(i)) continue;
      final p = Offset(_spots[i].dx * w, _spots[i].dy * h);
      final isExposed = exposed.contains(i);

      if (isExposed) {
        canvas.drawCircle(
          p,
          size.shortestSide * (.105 + pulse * .018),
          Paint()
            ..color = Color.lerp(
              const Color(0x44FFF4B5),
              const Color(0x88FFE082),
              pulse,
            )!,
        );
      }

      _fossil(
        canvas,
        i,
        species,
        p + const Offset(0, 3.5),
        size.shortestSide * .19,
        (i % 3 - 1) * .25,
        const Color(0xFF7D5236),
      );
      _fossil(
        canvas,
        i,
        species,
        p,
        size.shortestSide * .19,
        (i % 3 - 1) * .25,
        isExposed ? const Color(0xFFFFFBF0) : const Color(0xFFFFF3D5),
      );
    }

    // 3. 모래 지층 셀 렌더링 (캐시된 Paint & 사전 계산 좌표 사용)
    final cw = w / _cols;
    final ch = h / _rows;
    for (var row = 0; row < _rows; row++) {
      for (var col = 0; col < _cols; col++) {
        final idx = row * _cols + col;
        if (cleared.contains(idx)) continue;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(col * cw - 1.5, row * ch - 1.5, cw + 3, ch + 3),
            const Radius.circular(3),
          ),
          _shadePaints[_cellShadeIdx[idx]],
        );
        final g = _cellGrainPos[idx];
        canvas.drawCircle(
          Offset((col + g.dx) * cw, (row + g.dy) * ch),
          1.25,
          _grainPaint,
        );
        if (idx % 19 == 0) {
          canvas.drawOval(
            Rect.fromCenter(
              center: Offset((col + 0.5) * cw, (row + 0.5) * ch),
              width: 4.5,
              height: 3.0,
            ),
            _pebblePaint,
          );
        }
      }
    }

    // 4. 숨겨진 뼈 반짝임(Glint) & 노출된 뼈 "톡!" 힌트 배지
    for (var i = 0; i < 6; i++) {
      if (collected.contains(i)) continue;
      final p = Offset(_spots[i].dx * w, _spots[i].dy * h);
      final isExposed = exposed.contains(i);
      final glintScale = 0.75 + 0.45 * sin((ambientPhase + i * 0.17) * 2 * pi);
      final paint = Paint()
        ..color = const Color(0xFFFFFBE0)
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round;
      final offset = isExposed ? Offset(cw * 1.7, -ch * 1.7) : Offset.zero;
      final arm = 4.5 * glintScale;
      canvas.drawLine(
        p + offset - Offset(arm, 0),
        p + offset + Offset(arm, 0),
        paint,
      );
      canvas.drawLine(
        p + offset - Offset(0, arm),
        p + offset + Offset(0, arm),
        paint,
      );

      if (isExposed) {
        final badgeCenter = Offset(p.dx, p.dy - size.shortestSide * .105);
        final pill = RRect.fromRectAndRadius(
          Rect.fromCenter(center: badgeCenter, width: 34, height: 18),
          const Radius.circular(9),
        );
        canvas.drawRRect(
          pill,
          Paint()..color = const Color(0xFFFFB74D).withValues(alpha: 0.94),
        );
        final tp = TextPainter(
          text: const TextSpan(
            text: '톡!',
            style: TextStyle(
              fontFamily: 'Jua',
              fontSize: 11,
              color: Colors.white,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, badgeCenter - Offset(tp.width / 2, tp.height / 2));
      }
    }

    // 5. 🔍 화석 탐지기 레이더 파동 링
    if (hintBone != null && hintStrength > 0 && !collected.contains(hintBone)) {
      final hp = Offset(_spots[hintBone!].dx * w, _spots[hintBone!].dy * h);
      final wave = (ambientPhase * 2) % 1.0;
      for (var k = 0; k < 2; k++) {
        final t = (wave + k * 0.5) % 1.0;
        final r = size.shortestSide * (0.05 + t * 0.16);
        final alpha = ((1.0 - t) * hintStrength).clamp(0.0, 1.0);
        canvas.drawCircle(
          hp,
          r,
          Paint()
            ..color = const Color(0xFF4FC3F7).withValues(alpha: alpha * 0.85)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3.2,
        );
      }
    }

    // 6. 실시간 모래알 / 자갈 / 황금 별빛 파티클
    for (final pt in particles) {
      final alpha = pt.life.clamp(0.0, 1.0);
      final pos = Offset(pt.x * w, pt.y * h);
      if (pt.isStar) {
        final sPaint = Paint()
          ..color = pt.color.withValues(alpha: alpha)
          ..strokeWidth = 2.2
          ..strokeCap = StrokeCap.round;
        final arm = pt.size * alpha;
        canvas.drawLine(pos - Offset(arm, 0), pos + Offset(arm, 0), sPaint);
        canvas.drawLine(pos - Offset(0, arm), pos + Offset(0, arm), sPaint);
      } else {
        canvas.drawCircle(
          pos,
          pt.size * alpha,
          Paint()..color = pt.color.withValues(alpha: alpha),
        );
      }
    }

    // 7. 플로팅 텍스트 ("+머리뼈! ✨")
    for (final lbl in labels) {
      final alpha = lbl.life.clamp(0.0, 1.0);
      final tp = TextPainter(
        text: TextSpan(
          text: lbl.text,
          style: TextStyle(
            fontFamily: 'Jua',
            fontSize: 15,
            color: lbl.color.withValues(alpha: alpha),
            shadows: [
              Shadow(
                color: Colors.white.withValues(alpha: alpha),
                offset: const Offset(0, 1.5),
                blurRadius: 2,
              ),
            ],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(lbl.x * w - tp.width / 2, lbl.y * h));
    }

    // 8. 현재 선택된 도구 3D 커서 (부드러운 붓 / 튼튼 돌망치)
    if (brush != null) {
      canvas.save();
      canvas.translate(brush!.dx, brush!.dy);
      if (tool == _DigTool.brush) {
        canvas.rotate(-.45);
        // 붓 손잡이
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(-7, -58, 14, 42),
            const Radius.circular(7),
          ),
          Paint()..color = const Color(0xFF7A5843),
        );
        // 금속 페룰
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(-12, -20, 24, 9),
            const Radius.circular(3),
          ),
          Paint()..color = const Color(0xFFD4AF37),
        );
        // 부드러운 붓모
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(-18, -12, 36, 23),
            const Radius.circular(7),
          ),
          Paint()..color = const Color(0xFFFFE9AE),
        );
      } else {
        canvas.rotate(-.38);
        // 돌망치 나무 자루
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(-6, -10, 12, 46),
            const Radius.circular(6),
          ),
          Paint()..color = const Color(0xFF8D5B3A),
        );
        // 금속 곡괭이/망치 헤드
        final headPath = Path()
          ..moveTo(-24, -18)
          ..quadraticBezierTo(0, -28, 26, -14)
          ..lineTo(18, -4)
          ..lineTo(-18, -6)
          ..close();
        canvas.drawPath(headPath, Paint()..color = const Color(0xFF607D8B));
        canvas.drawPath(
          headPath,
          Paint()
            ..color = const Color(0xFF37474F)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
      }
      canvas.restore();
    }
  }

  void _drawMiniAmmonite(Canvas canvas, Offset center, double radius) {
    final p = Paint()
      ..color = const Color(0x385D3A22)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;
    final path = Path();
    for (var i = 0; i <= 28; i++) {
      final t = i / 28.0;
      final a = t * 4.2 * pi;
      final r = radius * t;
      final pt = center + Offset(cos(a) * r, sin(a) * r);
      if (i == 0) {
        path.moveTo(pt.dx, pt.dy);
      } else {
        path.lineTo(pt.dx, pt.dy);
      }
    }
    canvas.drawPath(path, p);
  }

  @override
  bool shouldRepaint(covariant _SandPainter oldDelegate) => true;
}

// ─────────────────────────────────────────────────────────────────────────────
// Detailed 12-Species Dinosaur & Skeleton Assembly Painter
// ─────────────────────────────────────────────────────────────────────────────

class _DinosaurPainter extends CustomPainter {
  final int species;
  final Set<int> collected;
  final int? lastFound;
  final bool alive;
  final double phase;
  final double ambientPhase;
  final double roarPulse;

  _DinosaurPainter({
    required this.species,
    required this.collected,
    this.lastFound,
    required this.alive,
    required this.phase,
    this.ambientPhase = 0.0,
    this.roarPulse = 0.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // 깨어난 공룡 뒤로 퍼지는 따뜻한 황금 햇살(Sunburst) & 초원
    if (alive) {
      final center = Offset(size.width / 2, size.height * 0.56);
      final rayPaint = Paint()
        ..color = const Color(0x28FFD54F)
        ..strokeWidth = 10
        ..strokeCap = StrokeCap.round;
      for (var i = 0; i < 8; i++) {
        final a = (i / 8) * 2 * pi + ambientPhase * 2 * pi * 0.25;
        canvas.drawLine(
          center + Offset(cos(a) * 28, sin(a) * 28),
          center + Offset(cos(a) * 86, sin(a) * 62),
          rayPaint,
        );
      }
    }

    canvas.save();
    final jumpLift = roarPulse > 0 ? sin(roarPulse * pi) * 14.0 : 0.0;
    canvas.translate(
      size.width / 2,
      size.height / 2 +
          (alive
              ? sin(phase * 2 * pi) *
                    (species == 4
                        ? 2
                        : species == 7
                        ? 9
                        : 5)
              : 0) -
          jumpLift,
    );
    final scale = min(size.width / 280, size.height / 150);
    canvas.scale(scale);
    if (alive) canvas.rotate(sin(phase * 2 * pi) * .04);

    final color = alive ? _colors[species] : const Color(0xFFCCD6C2);
    final paint = Paint()..color = color;

    if (alive) {
      canvas.drawOval(
        const Rect.fromLTWH(-90, 62, 185, 10),
        Paint()..color = const Color(0x28558B2F),
      );
      // 귀여운 초원 풀잎 장식
      for (final gx in [-85.0, 72.0]) {
        final grass = Path()
          ..moveTo(gx, 66)
          ..quadraticBezierTo(gx - 5, 53, gx - 9, 58)
          ..moveTo(gx, 66)
          ..quadraticBezierTo(gx + 4, 52, gx + 9, 58);
        canvas.drawPath(
          grass,
          Paint()
            ..color = const Color(0xFF81C784)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.5
            ..strokeCap = StrokeCap.round,
        );
      }
    }

    // Tail, body, legs and a species-specific head/neck silhouette.
    if (species != 8) {
      canvas.drawPath(
        Path()
          ..moveTo(-40, 0)
          ..quadraticBezierTo(-85, 22, -113, -18)
          ..quadraticBezierTo(-100, 48, -35, 30)
          ..close(),
        paint,
      );
    }
    if (species == 8) {
      canvas.drawPath(
        Path()
          ..moveTo(-53, 25)
          ..quadraticBezierTo(-105, 44, -132, -13),
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 10
          ..strokeCap = StrokeCap.round,
      );
    }
    if (species == 5) {
      canvas.drawPath(
        Path()
          ..moveTo(-67, 4)
          ..cubicTo(-55, -55, -21, -75, 9, -45)
          ..quadraticBezierTo(28, -21, 38, 3)
          ..close(),
        Paint()..color = alive ? const Color(0xFFE7A16B) : color,
      );
      if (alive) {
        for (var i = 0; i < 5; i++) {
          final x = -47.0 + i * 16;
          canvas.drawLine(
            Offset(x, 0),
            Offset(x - 3, -28 - sin(i / 4 * pi) * 25),
            Paint()
              ..color = const Color(0x66FFF0CC)
              ..strokeWidth = 3
              ..strokeCap = StrokeCap.round,
          );
        }
      }
    }
    if (species == 3) {
      for (var i = 0; i < 7; i++) {
        final x = -60.0 + i * 14;
        final height = 18 + sin(i / 6 * pi) * 12;
        canvas.drawPath(
          Path()
            ..moveTo(x - 9, 0)
            ..lineTo(x - 5, -height)
            ..lineTo(x + 4, -height - 6)
            ..lineTo(x + 12, 0)
            ..close(),
          Paint()..color = alive ? const Color(0xFFC67C67) : color,
        );
      }
    }

    canvas.drawOval(
      Rect.fromLTWH(-65, species == 4 ? -7 : -16, 115, species == 4 ? 54 : 65),
      paint,
    );

    // 살아있는 공룡 배 부분 밝은 크림 하이라이트
    if (alive) {
      canvas.drawOval(
        Rect.fromLTWH(-44, species == 4 ? 14 : 10, 74, 30),
        Paint()..color = Colors.white.withValues(alpha: 0.28),
      );
    }

    if (species == 4) {
      canvas.drawOval(const Rect.fromLTWH(-120, -13, 25, 23), paint);
      for (var i = 0; i < 6; i++) {
        final x = -53.0 + i * 17;
        canvas.drawOval(
          Rect.fromCenter(center: Offset(x, 0), width: 17, height: 18),
          Paint()
            ..color = alive ? const Color(0xFF5E8A6A) : const Color(0xFFBBC9AF),
        );
      }
    }
    for (final x in [-38.0, 20.0]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, 27, 20, 34),
          const Radius.circular(9),
        ),
        paint,
      );
    }

    final head = _headFor(species);
    canvas.drawLine(
      const Offset(22, 10),
      head,
      Paint()
        ..color = color
        ..strokeWidth = species == 2 || species == 8 ? 24 : 36
        ..strokeCap = StrokeCap.round,
    );
    if (species == 1) {
      canvas.drawOval(
        const Rect.fromLTWH(20, -46, 55, 68),
        Paint()..color = alive ? const Color(0xFFD48C5B) : color,
      );
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: head,
          width: species == 2 || species == 8
              ? 44
              : species == 5
              ? 79
              : species == 3 || species == 4
              ? 43
              : 66,
          height: 39,
        ),
        const Radius.circular(17),
      ),
      paint,
    );
    if (species == 9) {
      for (final x in [-15.0, 12.0]) {
        canvas.drawPath(
          Path()
            ..moveTo(head.dx + x - 6, head.dy - 14)
            ..lineTo(head.dx + x, head.dy - 37)
            ..lineTo(head.dx + x + 8, head.dy - 14)
            ..close(),
          Paint()..color = alive ? const Color(0xFFFFE5BA) : color,
        );
      }
    }
    if (species == 10) {
      for (final x in [-13.0, 7.0]) {
        canvas.drawOval(
          Rect.fromLTWH(head.dx + x, head.dy - 39, 14, 29),
          Paint()..color = alive ? const Color(0xFFD68563) : color,
        );
      }
    }
    if (species == 11) {
      canvas.drawLine(
        const Offset(14, 4),
        const Offset(48, 13),
        Paint()
          ..color = color
          ..strokeWidth = 12
          ..strokeCap = StrokeCap.round,
      );
      for (var i = 0; i < 3; i++) {
        canvas.drawPath(
          Path()
            ..moveTo(44 + i * 7.0, 12)
            ..quadraticBezierTo(63 + i * 7.0, 22, 47 + i * 7.0, 41),
          Paint()
            ..color = alive ? const Color(0xFFFFF2CA) : const Color(0xFFB4C2A8)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 4
            ..strokeCap = StrokeCap.round,
        );
      }
    }
    if (species == 6) {
      canvas.drawLine(
        head + const Offset(-5, -15),
        head + const Offset(-39, -37),
        Paint()
          ..color = color
          ..strokeWidth = 12
          ..strokeCap = StrokeCap.round,
      );
    }
    if (species == 7) {
      canvas.drawOval(
        Rect.fromCenter(
          center: head + const Offset(-1, -17),
          width: 40,
          height: 30,
        ),
        Paint()..color = alive ? const Color(0xFFE8C3E8) : color,
      );
    }
    if (species == 0 || species == 5 || species == 7) {
      canvas.drawLine(
        const Offset(28, 12),
        const Offset(48, 24),
        Paint()
          ..color = color
          ..strokeWidth = 10
          ..strokeCap = StrokeCap.round,
      );
    }
    if (species == 1) {
      for (final p in [
        head + const Offset(0, -17),
        head + const Offset(20, -14),
        head + const Offset(31, 0),
      ]) {
        canvas.drawPath(
          Path()
            ..moveTo(p.dx - 5, p.dy + 5)
            ..lineTo(p.dx + 9, p.dy - 16)
            ..lineTo(p.dx + 6, p.dy + 7)
            ..close(),
          Paint()..color = const Color(0xFFFFF1C9),
        );
      }
    }

    if (alive) {
      canvas.drawCircle(
        head + const Offset(10, -4),
        4.2,
        Paint()..color = _ink,
      );
      canvas.drawCircle(
        head + const Offset(11.3, -5.2),
        1.4,
        Paint()..color = Colors.white,
      );
      canvas.drawCircle(
        head + const Offset(7, 7),
        5.2,
        Paint()..color = const Color(0x99F19891),
      );
      if (roarPulse > 0.15) {
        // 신나게 포효하며 웃는 입 + 하트/음표
        canvas.drawOval(
          Rect.fromCenter(
            center: head + const Offset(22, 8),
            width: 12,
            height: 11 * roarPulse.clamp(0.4, 1.0),
          ),
          Paint()..color = const Color(0xFFE57373),
        );
        final noteTp = TextPainter(
          text: const TextSpan(text: '🎵💗', style: TextStyle(fontSize: 16)),
          textDirection: TextDirection.ltr,
        )..layout();
        noteTp.paint(canvas, head + Offset(28, -28 - (1 - roarPulse) * 16));
      } else {
        canvas.drawArc(
          Rect.fromCenter(
            center: head + const Offset(22, 5),
            width: 12,
            height: 10,
          ),
          0,
          pi,
          false,
          Paint()
            ..color = _ink
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.2,
        );
      }
      for (var i = 0; i < 5; i++) {
        canvas.drawCircle(
          Offset(-43 + i * 15, 4),
          4,
          Paint()..color = Colors.white.withValues(alpha: .32),
        );
      }
    } else {
      final points = [
        head,
        const Offset(-9, 15),
        const Offset(-25, -9),
        const Offset(-77, 19),
        const Offset(-29, 43),
        const Offset(33, 53),
      ];
      for (var i = 0; i < 6; i++) {
        if (lastFound == i && collected.contains(i)) {
          canvas.drawCircle(
            points[i],
            22,
            Paint()..color = const Color(0x55FFD54F),
          );
        }
        _fossil(
          canvas,
          i,
          species,
          points[i],
          i == 0
              ? 43
              : i == 1
              ? 48
              : i == 3
              ? 48
              : 34,
          0,
          collected.contains(i)
              ? const Color(0xFFFFF9E9)
              : const Color(0xFFB4C2A8),
        );
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _DinosaurPainter oldDelegate) => true;
}

Offset _headFor(int species) => switch (species) {
  2 => const Offset(46, -48),
  8 => const Offset(79, -43),
  9 => const Offset(64, -30),
  10 => const Offset(63, -24),
  11 => const Offset(51, -44),
  3 || 4 => const Offset(66, 14),
  5 => const Offset(66, -9),
  6 || 7 => const Offset(60, -30),
  _ => const Offset(67, -14),
};

class _PartIcon extends CustomPainter {
  final int part, species;
  final bool found;
  _PartIcon(this.part, this.species, this.found);
  @override
  void paint(Canvas canvas, Size size) => _fossil(
    canvas,
    part,
    species,
    size.center(Offset.zero),
    size.width * .85,
    0,
    found ? const Color(0xFF477F64) : const Color(0xFFB4C2A8),
  );
  @override
  bool shouldRepaint(covariant _PartIcon old) =>
      old.part != part || old.species != species || old.found != found;
}

// Playful anatomical silhouettes, shared by the excavation and assembly views.
void _fossil(
  Canvas canvas,
  int part,
  int species,
  Offset center,
  double length,
  double angle,
  Color color,
) {
  canvas.save();
  canvas.translate(center.dx, center.dy);
  canvas.rotate(angle);
  canvas.scale(length / 100);
  final fill = Paint()..color = color;
  final line = Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = 8
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;
  switch (part) {
    case 0:
      // Skull outline, eye socket, jaw and teeth. Clear holes reveal the soil.
      final longSnout = species == 5;
      final skull = Path()
        ..moveTo(-40, 18)
        ..lineTo(-42, -15)
        ..quadraticBezierTo(-36, -39, -5, -31)
        ..lineTo(longSnout ? 46 : 32, -19)
        ..lineTo(43, 4)
        ..lineTo(14, 14)
        ..lineTo(-2, 30)
        ..close();
      final eye = Path()..addOval(const Rect.fromLTWH(-28, -20, 20, 19));
      final nose = Path()..addOval(const Rect.fromLTWH(22, -10, 9, 7));
      canvas.drawPath(
        Path.combine(
          PathOperation.difference,
          Path.combine(PathOperation.difference, skull, eye),
          nose,
        ),
        fill,
      );
      canvas.drawPath(
        Path()
          ..moveTo(-31, 32)
          ..quadraticBezierTo(0, 41, 35, 20),
        line..strokeWidth = 6,
      );
      for (var i = 0; i < 3; i++) {
        final x = 6.0 + i * 11;
        canvas.drawPath(
          Path()
            ..moveTo(x, 12)
            ..lineTo(x + 4, 23)
            ..lineTo(x + 7, 10)
            ..close(),
          fill,
        );
      }
      if (species == 1 || species == 9) {
        for (final x in [-20.0, 2.0]) {
          canvas.drawPath(
            Path()
              ..moveTo(x - 6, -24)
              ..lineTo(x + 7, -52)
              ..lineTo(x + 8, -22)
              ..close(),
            fill,
          );
        }
      }
      if (species == 6) {
        canvas.drawLine(const Offset(-24, -30), const Offset(-48, -48), line);
      }
      if (species == 10) {
        for (final x in [-25.0, -3.0]) {
          canvas.drawOval(Rect.fromLTWH(x, -47, 13, 26), fill);
        }
      }
      if (species == 7) {
        canvas.drawArc(
          const Rect.fromLTWH(-37, -46, 46, 35),
          pi,
          pi,
          false,
          line,
        );
      }
    case 1:
      // Rib cage: a backbone and four open, curved rib pairs.
      canvas.drawLine(const Offset(0, -38), const Offset(0, 36), line);
      for (var i = 0; i < 4; i++) {
        final y = -29.0 + i * 17;
        final width = 31.0 - (i - 1).abs() * 3;
        for (final direction in [-1.0, 1.0]) {
          canvas.drawPath(
            Path()
              ..moveTo(0, y)
              ..cubicTo(
                direction * width,
                y - 6,
                direction * (width + 8),
                y + 14,
                direction * 13,
                y + 20,
              ),
            line..strokeWidth = 5.5,
          );
        }
      }
    case 2:
      // Articulated spine with separate vertebrae and neural spines.
      canvas.drawLine(
        const Offset(-40, 0),
        const Offset(40, 0),
        line..strokeWidth = 5,
      );
      for (var i = 0; i < 5; i++) {
        final x = -34.0 + i * 17;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(x, 0), width: 13, height: 22),
            const Radius.circular(4),
          ),
          fill,
        );
        canvas.drawLine(
          Offset(x, -9),
          Offset(x, species == 5 ? -36 : -22),
          line..strokeWidth = 5,
        );
        canvas.drawLine(Offset(x, 8), Offset(x, 17), line);
      }
    case 3:
      // A tapered chain of small tail vertebrae, with an ankylosaur club.
      final path = Path()
        ..moveTo(-44, -17)
        ..quadraticBezierTo(-5, 26, 44, -5);
      canvas.drawPath(path, line..strokeWidth = 4);
      for (var i = 0; i < 7; i++) {
        final t = i / 6;
        final x = -44 + 88 * t;
        final y = (1 - t) * (1 - t) * -17 + 2 * (1 - t) * t * 26 + t * t * -5;
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(x, y),
            width: 14.0 - i,
            height: 22.0 - i * 2,
          ),
          fill,
        );
      }
      if (species == 4) {
        canvas.drawOval(const Rect.fromLTWH(27, -16, 28, 22), fill);
      }
    case 4:
      // Bent thigh and paired lower-leg bones, visibly unlike the other parts.
      _bone(canvas, const Offset(-7, -18), 58, 1.12, color);
      canvas.drawLine(
        const Offset(4, 6),
        const Offset(-7, 40),
        line..strokeWidth = 8,
      );
      canvas.drawLine(
        const Offset(12, 8),
        const Offset(5, 40),
        line..strokeWidth = 5,
      );
      canvas.drawCircle(const Offset(-1, 41), 8, fill);
    case 5:
      // An ankle and three splayed, jointed toes.
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(-12, -37, 24, 28),
          const Radius.circular(7),
        ),
        fill,
      );
      for (var i = -1; i <= 1; i++) {
        final x = i * 24.0;
        canvas.drawLine(Offset(i * 7.0, -8), Offset(x, 12), line);
        canvas.drawLine(
          Offset(x, 17),
          Offset(x + 9, 32),
          line..strokeWidth = 7,
        );
        canvas.drawPath(
          Path()
            ..moveTo(x + 7, 31)
            ..quadraticBezierTo(x + 25, 29, x + 17, 43)
            ..lineTo(x + 10, 39)
            ..close(),
          fill,
        );
      }
  }
  canvas.restore();
}
