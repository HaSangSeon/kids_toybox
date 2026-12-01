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
// Cotton Candy Game — 빙글빙글 무지개 솜사탕 부티크! (3~5세 톡톡 쉬운 놀이)
// 프렌치 마카롱 파스텔 톤 + 3스텝 스마트 트레이 + 설탕 결정 낙하 + 3D 솜사탕 카트
// + 완성 후 손님에게 직접 끌어다 먹여주는 풀스크린 냠냠 인터랙션 씬
// ─────────────────────────────────────────────────────────────────────────────

enum CottonShapeType {
  cloud('☁️', '구름'),
  rabbit('🐰', '토끼'),
  bear('🐻', '곰돌이'),
  heart('💖', '하트'),
  star('⭐', '별');

  final String emoji;
  final String name;
  const CottonShapeType(this.emoji, this.name);
}

class _SugarFlavor {
  final String id;
  final String name;
  final String emoji;
  final Color color;
  final Color lightColor;
  final Color deepColor;

  const _SugarFlavor({
    required this.id,
    required this.name,
    required this.emoji,
    required this.color,
    required this.lightColor,
    required this.deepColor,
  });
}

class _BoutiqueCustomer {
  final String id;
  final String name;
  final String emoji;
  final String orderLine;
  final Color accent;

  const _BoutiqueCustomer({
    required this.id,
    required this.name,
    required this.emoji,
    required this.orderLine,
    required this.accent,
  });
}

class _SugarCrystal {
  double x; // -1.0 ~ 1.0 (relative to center)
  double y; // 0.0 ~ 1.0
  double vx;
  double vy;
  double size;
  double life;
  final Color color;

  _SugarCrystal({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.size,
    required this.color,
  }) : life = 1.0;
}

class _SugarThread {
  double angle;
  double radius;
  final Color color;
  double life = 1.0;

  _SugarThread({
    required this.angle,
    required this.radius,
    required this.color,
  });
}

class _SweetSparkle {
  double x, y, vx, vy, size, life, rotation, vRot;
  final Color color;
  final int kind; // 0: 4-point star, 1: heart, 2: puff dot

  _SweetSparkle({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.size,
    required this.life,
    required this.color,
    this.rotation = 0.0,
    this.vRot = 0.08,
    this.kind = 0,
  });
}

class CottonCandyGame extends StatefulWidget {
  const CottonCandyGame({super.key});

  @override
  State<CottonCandyGame> createState() => _CottonCandyGameState();
}

class _CottonCandyGameState extends State<CottonCandyGame>
    with TickerProviderStateMixin {
  static const Color _cocoa = Color(0xFF5D4037);
  static const Color _rose = Color(0xFFE91E63);
  static const Color _roseBorder = Color(0xFFF48FB1);
  static const Color _gold = Color(0xFFE0B253);

  static const List<_SugarFlavor> _flavors = [
    _SugarFlavor(
      id: 'strawberry',
      name: '딸기',
      emoji: '🍓',
      color: Color(0xFFFF8AB4),
      lightColor: Color(0xFFFFEDF4),
      deepColor: Color(0xFFD81B60),
    ),
    _SugarFlavor(
      id: 'lemon',
      name: '레몬',
      emoji: '🍋',
      color: Color(0xFFFFDA6B),
      lightColor: Color(0xFFFFFBE6),
      deepColor: Color(0xFFF57F17),
    ),
    _SugarFlavor(
      id: 'soda',
      name: '소다',
      emoji: '🐳',
      color: Color(0xFF6DD0FF),
      lightColor: Color(0xFFE8F7FF),
      deepColor: Color(0xFF0288D1),
    ),
    _SugarFlavor(
      id: 'grape',
      name: '포도',
      emoji: '🍇',
      color: Color(0xFFC98BDB),
      lightColor: Color(0xFFF7ECFA),
      deepColor: Color(0xFF7B1FA2),
    ),
    _SugarFlavor(
      id: 'mint',
      name: '민트',
      emoji: '🌿',
      color: Color(0xFF68CEC1),
      lightColor: Color(0xFFE5F9F6),
      deepColor: Color(0xFF00796B),
    ),
  ];

  static const List<_BoutiqueCustomer> _customers = [
    _BoutiqueCustomer(
      id: 'rabbit',
      name: '아기 토끼',
      emoji: '🐰',
      orderLine: '구름처럼 폭신한 솜사탕 주세요!',
      accent: Color(0xFFFF8AB4),
    ),
    _BoutiqueCustomer(
      id: 'bear',
      name: '아기 곰돌이',
      emoji: '🐻',
      orderLine: '달콤한 무지개 솜사탕이 좋아요!',
      accent: Color(0xFFFFB74D),
    ),
    _BoutiqueCustomer(
      id: 'dog',
      name: '아기 강아지',
      emoji: '🐶',
      orderLine: '토핑 가득 예쁜 솜사탕 만들어줘요!',
      accent: Color(0xFFE6A96B),
    ),
    _BoutiqueCustomer(
      id: 'cat',
      name: '아기 고양이',
      emoji: '🐱',
      orderLine: '야옹~ 귀여운 모양 솜사탕 기대돼요!',
      accent: Color(0xFFBA68C8),
    ),
    _BoutiqueCustomer(
      id: 'unicorn',
      name: '아기 유니콘',
      emoji: '🦄',
      orderLine: '반짝반짝 마법 솜사탕을 만들어 줄래요?',
      accent: Color(0xFF7E57C2),
    ),
    _BoutiqueCustomer(
      id: 'penguin',
      name: '아기 펭귄',
      emoji: '🐧',
      orderLine: '입에서 사르르 녹는 솜사탕 먹고 싶어요!',
      accent: Color(0xFF4FC3F7),
    ),
  ];

  static const List<({String emoji, String label})> _toppings = [
    (emoji: '🌈', label: '스프링클'),
    (emoji: '🍓', label: '생딸기'),
    (emoji: '⭐', label: '별사탕'),
    (emoji: '🍪', label: '마카롱'),
    (emoji: '🎀', label: '리본'),
  ];

  late ConfettiController _confettiCtrl;
  late AnimationController _autoSpinCtrl;
  late Ticker _ticker;

  final Random _rng = Random();
  final List<_SugarCrystal> _crystals = [];
  final List<_SugarThread> _threads = [];
  final List<_SweetSparkle> _sparkles = [];

  final List<_SugarFlavor> _fluffLayers = [_flavors[0]];
  _SugarFlavor _activeFlavor = _flavors[0];
  CottonShapeType _selectedShape = CottonShapeType.cloud;
  final Set<String> _equippedToppings = {'🌈'};

  int _customerIdx = 0;
  int _totalStars = 0;
  int _servedCount = 0;

  double _fluffProgress = 0.14; // 0.14 ~ 1.0
  bool _isFluffReady = false;
  bool _showingFeedScene = false;
  bool _hasHeardSugarHint = false;
  bool _hasHeardSpinHint = false;

  double _stickOrbitAngle = 0.0;
  bool _isSpinning = false;
  Offset? _dragHandPos;
  double _elapsed = 0.0;
  DateTime _lastSpinSoundTime = DateTime.fromMillisecondsSinceEpoch(0);
  Timer? _introTimer;

  _BoutiqueCustomer get _currentCustomer =>
      _customers[_customerIdx % _customers.length];

  @override
  void initState() {
    super.initState();
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

    _confettiCtrl = ConfettiController(duration: const Duration(seconds: 2));
    _autoSpinCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1450),
    )..addListener(() {
        _advanceSpin(0.0175);
      });

    _ticker = createTicker((_) {
      const dt = 0.016;
      _elapsed += dt;

      if (_crystals.isNotEmpty) {
        for (final c in _crystals) {
          c.x += c.vx * dt;
          c.y += c.vy * dt;
          c.vy += 1.6 * dt;
          c.life -= dt * 1.6;
        }
        _crystals.removeWhere((c) => c.life <= 0 || c.y > 0.68);
      }

      if (_threads.isNotEmpty) {
        for (final th in _threads) {
          th.angle += 0.25;
          th.radius += 1.3;
          th.life -= 0.042;
        }
        _threads.removeWhere((th) => th.life <= 0);
      }

      if (_sparkles.isNotEmpty) {
        for (final s in _sparkles) {
          s.x += s.vx;
          s.y += s.vy;
          s.vy += (s.kind == 1) ? -0.04 : 0.10;
          s.rotation += s.vRot;
          s.life -= 0.025;
        }
        _sparkles.removeWhere((s) => s.life <= 0);
      }

      if (mounted) setState(() {});
    })..start();

    _introTimer = Timer(const Duration(milliseconds: 350), () {
      if (mounted) {
        AudioManager.instance.playVoice('audio/voice_cotton_intro.wav');
      }
    });
  }

  @override
  void dispose() {
    _introTimer?.cancel();
    _ticker.dispose();
    _autoSpinCtrl.dispose();
    _confettiCtrl.dispose();
    super.dispose();
  }

  void _spawnSugarShower(List<Color> colors, {int count = 20}) {
    for (int i = 0; i < count; i++) {
      _crystals.add(
        _SugarCrystal(
          x: (_rng.nextDouble() - 0.5) * 0.28,
          y: 0.08 + _rng.nextDouble() * 0.16,
          vx: (_rng.nextDouble() - 0.5) * 0.26,
          vy: 0.35 + _rng.nextDouble() * 0.35,
          size: 3.0 + _rng.nextDouble() * 3.2,
          color: colors[i % colors.length],
        ),
      );
    }
  }

  void _selectFlavor(_SugarFlavor flavor) {
    HapticFeedback.selectionClick();
    AudioManager.instance.playCottonSugarPour(
      speak: !_isFluffReady && !_hasHeardSugarHint,
    );
    _hasHeardSugarHint = true;
    _spawnSugarShower([flavor.color, flavor.lightColor, Colors.white]);
    final size = MediaQuery.maybeOf(context)?.size ?? const Size(380, 760);
    _spawnSparkles(
      Offset(size.width / 2, size.height * 0.48),
      colorOverride: flavor.color,
      count: 10,
    );

    setState(() {
      _activeFlavor = flavor;
      if (_fluffLayers.last.id != flavor.id) {
        _fluffLayers.add(flavor);
        if (_fluffLayers.length > 5) {
          _fluffLayers.removeAt(0);
        }
      }
    });
  }

  void _addRainbowSugar() {
    HapticFeedback.mediumImpact();
    AudioManager.instance.playCottonMagic();
    _spawnSugarShower(
      _flavors.map((f) => f.color).toList(),
      count: 28,
    );
    final size = MediaQuery.maybeOf(context)?.size ?? const Size(380, 760);
    _spawnSparkles(
      Offset(size.width / 2, size.height * 0.46),
      includeHearts: true,
      count: 18,
    );
    setState(() {
      _fluffLayers
        ..clear()
        ..addAll(_flavors);
      _activeFlavor = _flavors[_rng.nextInt(_flavors.length)];
    });
  }

  void _advanceSpin(double deltaProgress) {
    if (_isFluffReady) return;

    _stickOrbitAngle += 0.26;
    _isSpinning = true;

    for (int i = 0; i < 3; i++) {
      final layerFlavor =
          _fluffLayers[(i + _threads.length) % _fluffLayers.length];
      _threads.add(
        _SugarThread(
          angle: _rng.nextDouble() * 2 * pi,
          radius: 14 + _rng.nextDouble() * 48,
          color: layerFlavor.color,
        ),
      );
    }

    final now = DateTime.now();
    if (now.difference(_lastSpinSoundTime).inMilliseconds >= 450) {
      _lastSpinSoundTime = now;
      HapticFeedback.selectionClick();
      final shouldSpeak =
          !_isFluffReady && !_hasHeardSpinHint && _fluffProgress > 0.45;
      if (shouldSpeak) _hasHeardSpinHint = true;
      AudioManager.instance.playCottonSpinStroke(speak: shouldSpeak);
    }

    _fluffProgress = (_fluffProgress + deltaProgress).clamp(0.14, 1.0);

    if (_fluffProgress >= 1.0) {
      _isFluffReady = true;
      _isSpinning = false;
      _dragHandPos = null;
      _autoSpinCtrl.stop();
      HapticFeedback.heavyImpact();
      AudioManager.instance.playCottonFluffReady();
      _confettiCtrl.play();
      final size = MediaQuery.maybeOf(context)?.size ?? const Size(380, 760);
      _spawnSparkles(
        Offset(size.width / 2, size.height * 0.45),
        includeHearts: true,
        count: 24,
      );
    }
  }

  void _triggerAutoSpin() {
    if (_isFluffReady) {
      _openFeedingScene();
      return;
    }
    _autoSpinCtrl.forward(from: 0.0).whenComplete(() {
      if (mounted) {
        setState(() {
          _isSpinning = false;
          _dragHandPos = null;
        });
      }
    });
  }

  void _openFeedingScene() {
    if (!_isFluffReady) return;
    HapticFeedback.mediumImpact();
    AudioManager.instance.playClick();
    setState(() => _showingFeedScene = true);
  }

  void _startNewCottonCandy({bool incrementServed = false}) {
    _autoSpinCtrl.stop();
    setState(() {
      _showingFeedScene = false;
      if (incrementServed) _servedCount++;
      _customerIdx++;
      _fluffProgress = 0.14;
      _isFluffReady = false;
      _isSpinning = false;
      _dragHandPos = null;
      _crystals.clear();
      _threads.clear();
      _fluffLayers
        ..clear()
        ..add(_activeFlavor);
    });
  }

  void _spawnSparkles(
    Offset center, {
    bool includeHearts = false,
    Color? colorOverride,
    int count = 16,
  }) {
    final palette = [
      colorOverride ?? _activeFlavor.color,
      const Color(0xFFFFDA6B),
      const Color(0xFFFF8AB4),
      const Color(0xFF6DD0FF),
      const Color(0xFF68CEC1),
    ];
    for (int i = 0; i < count; i++) {
      final angle = _rng.nextDouble() * 2 * pi;
      final speed = 1.8 + _rng.nextDouble() * 4.8;
      _sparkles.add(
        _SweetSparkle(
          x: center.dx,
          y: center.dy,
          vx: cos(angle) * speed,
          vy: sin(angle) * speed - 1.8,
          size: 7 + _rng.nextDouble() * 6,
          life: 1.0,
          color: palette[i % palette.length],
          rotation: _rng.nextDouble() * pi,
          vRot: (_rng.nextDouble() - 0.5) * 0.16,
          kind: includeHearts && (i % 2 == 0) ? 1 : (i % 3 == 0 ? 0 : 2),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: true,
      child: Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xFFFFF1F7),
                Color(0xFFF3FAFF),
                Color(0xFFFFFAEC),
              ],
            ),
          ),
          child: Stack(
            children: [
              // 1. 프렌치 디저트 부티크 배경
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: _SweetShopBackgroundPainter(elapsed: _elapsed),
                  ),
                ),
              ),

              // 2. 깔끔한 3단 레이아웃 (헤더 · 메인 부티크 스테이지 · 스마트 트레이)
              SafeArea(
                child: Column(
                  children: [
                    _buildHeader(context),
                    const SizedBox(height: 6),
                    _buildCustomerOrderRibbon(),
                    const SizedBox(height: 8),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        child: _buildBoutiqueStage(),
                      ),
                    ),
                    const SizedBox(height: 8),
                    _buildSmartBottomTray(),
                    const SizedBox(height: 10),
                  ],
                ),
              ),

              // 3. 파티클 오버레이
              if (_sparkles.isNotEmpty)
                Positioned.fill(
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: _SweetSparkleOverlayPainter(sparkles: _sparkles),
                    ),
                  ),
                ),

              // 4. 축하 컨페티
              Align(
                alignment: Alignment.topCenter,
                child: IgnorePointer(
                  child: ConfettiWidget(
                    confettiController: _confettiCtrl,
                    blastDirectionality: BlastDirectionality.explosive,
                    shouldLoop: false,
                    numberOfParticles: 34,
                  ),
                ),
              ),

              // 5. 풀스크린 솜사탕 냠냠 먹여주기 씬
              if (_showingFeedScene)
                Positioned.fill(
                  child: _CottonCustomerFeedingScene(
                    key: ValueKey('cotton_feed_$_customerIdx'),
                    customer: _currentCustomer,
                    fluffLayers: List.of(_fluffLayers),
                    activeFlavor: _activeFlavor,
                    shapeType: _selectedShape,
                    equippedToppings: _equippedToppings.toList(),
                    totalStars: _totalStars,
                    onStarsEarned: (n) => setState(() => _totalStars += n),
                    onBack: () => setState(() => _showingFeedScene = false),
                    onExitToLobby: () => Navigator.of(context).pop(),
                    onNextCustomer: (completed) =>
                        _startNewCottonCandy(incrementServed: completed),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return BoutiqueTopBar(
      title: '무지개 솜사탕',
      emoji: '🍭',
      accentColor: _rose,
      titleColor: const Color(0xFF7B2148),
      onBack: () => Navigator.of(context).pop(),
      trailing: [
        BoutiqueStatPill(
          label: '판매 $_servedCount',
          bgColor: const Color(0xFFFFFBF2),
          textColor: const Color(0xFF9C6615),
          borderColor: _gold.withValues(alpha: 0.45),
        ),
        BoutiqueStatPill(
          emoji: '⭐',
          label: '$_totalStars',
          bgColor: const Color(0xFFFFF0F6),
          textColor: _rose,
          borderColor: _roseBorder.withValues(alpha: 0.55),
        ),
      ],
    );
  }

  /// 손님 주문 카드 + 깔끔한 진행 스텝 리본
  Widget _buildCustomerOrderRibbon() {
    final cust = _currentCustomer;
    final pct = ((_fluffProgress - 0.14) / 0.86 * 100).round().clamp(0, 100);

    return BoutiqueSubStrip(
      accentColor: _isFluffReady ? const Color(0xFF66BB6A) : _roseBorder,
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: cust.accent.withValues(alpha: 0.14),
              shape: BoxShape.circle,
              border: Border.all(
                color: cust.accent.withValues(alpha: 0.5),
                width: 1.5,
              ),
            ),
            child: ClipOval(
              child: CustomPaint(
                painter: _MiniCustomerPortraitPainter(
                  customerId: cust.id,
                  happy: _isFluffReady,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${cust.name} 손님',
                  style: GoogleFonts.jua(fontSize: 13.5, color: _cocoa),
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  _isFluffReady
                      ? '모양과 토핑을 꾸며 먹여줘요!'
                      : '“${cust.orderLine}”',
                  style: GoogleFonts.jua(
                    fontSize: 11.5,
                    color: _isFluffReady
                        ? const Color(0xFF2E7D32)
                        : BoutiquePalette.cocoaSoft,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(
              color: _isFluffReady
                  ? const Color(0xFFE8F5E9)
                  : const Color(0xFFFFF0F6),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              _isFluffReady ? '✨ 완성!' : '$pct%',
              style: GoogleFonts.jua(
                fontSize: 11.5,
                color: _isFluffReady ? const Color(0xFF2E7D32) : _rose,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 중앙 3D 빈티지 솜사탕 부티크 카트 스테이지 (여유로운 풀사이즈)
  Widget _buildBoutiqueStage() {
    final pct = ((_fluffProgress - 0.14) / 0.86).clamp(0.0, 1.0);

    return LayoutBuilder(
      builder: (context, constraints) {
        final stageW = min(constraints.maxWidth, 420.0);
        final stageH = constraints.maxHeight;

        return Center(
          child: Container(
            width: stageW,
            height: stageH,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFFFFFFFF),
                  Color(0xFFFFF8FB),
                  Color(0xFFFFF1F6),
                ],
              ),
              borderRadius: BorderRadius.circular(34),
              border: Border.all(color: _roseBorder, width: 4),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x1F880E4F),
                  offset: Offset(0, 10),
                  blurRadius: 22,
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(30),
              child: Stack(
                children: [
                  // 메인 솜사탕 머신 터치/드래그 영역
                  Positioned.fill(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        if (_isFluffReady) {
                          _openFeedingScene();
                        } else {
                          _triggerAutoSpin();
                        }
                      },
                      onPanStart: (details) {
                        if (_isFluffReady) return;
                        setState(() {
                          _isSpinning = true;
                          _dragHandPos = details.localPosition;
                        });
                      },
                      onPanUpdate: (details) {
                        if (_isFluffReady) return;
                        setState(() => _dragHandPos = details.localPosition);
                        _advanceSpin(details.delta.distance * 0.0025);
                      },
                      onPanEnd: (_) => setState(() {
                        _isSpinning = false;
                        _dragHandPos = null;
                      }),
                      onPanCancel: () => setState(() {
                        _isSpinning = false;
                        _dragHandPos = null;
                      }),
                      child: CustomPaint(
                        painter: _CottonCandyMachinePainter(
                          fluffLayers: _fluffLayers,
                          activeFlavor: _activeFlavor,
                          shapeType: _selectedShape,
                          equippedToppings: _equippedToppings.toList(),
                          fluffProgress: _fluffProgress,
                          isFluffReady: _isFluffReady,
                          stickOrbitAngle: _stickOrbitAngle,
                          isSpinning: _isSpinning,
                          dragHandPos: _dragHandPos,
                          crystals: _crystals,
                          threads: _threads,
                          elapsed: _elapsed,
                        ),
                      ),
                    ),
                  ),

                  // 상단 부드러운 진행률 바 (만들기 중일 때만)
                  if (!_isFluffReady)
                    Positioned(
                      top: 12,
                      left: 18,
                      right: 18,
                      child: IgnorePointer(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: SizedBox(
                                height: 8,
                                child: Stack(
                                  children: [
                                    Container(color: const Color(0xFFFFE4EF)),
                                    FractionallySizedBox(
                                      alignment: Alignment.centerLeft,
                                      widthFactor: pct,
                                      child: Container(
                                        decoration: BoxDecoration(
                                          gradient: LinearGradient(
                                            colors: [
                                              _activeFlavor.color,
                                              _rose,
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              '👆 화면을 빙글빙글 문질러 솜사탕을 감아봐요!',
                              style: GoogleFonts.jua(
                                fontSize: 12,
                                color: const Color(0xFFAD1457),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                  // 완성 시 상단 우측 '새로 만들기' 미니 리셋 칩
                  if (_isFluffReady)
                    Positioned(
                      top: 12,
                      right: 12,
                      child: GestureDetector(
                        onTap: () {
                          AudioManager.instance.playClick();
                          _startNewCottonCandy();
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.94),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: const Color(0xFF81D4FA),
                              width: 1.6,
                            ),
                          ),
                          child: Text(
                            '🔄 새로 만들기',
                            style: GoogleFonts.jua(
                              fontSize: 11.5,
                              color: const Color(0xFF0277BD),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  /// 단계별 스마트 하단 트레이:
  /// - 만들기 중: 설탕 맛 팔레트 + 자동 감기 버튼
  /// - 완성 후: 모양·토핑 꾸미기 + 손님에게 냠냠 먹여주기 버튼
  Widget _buildSmartBottomTray() {
    return BoutiqueBottomDock(
      accentColor: _isFluffReady ? _gold : _roseBorder,
      padding: const EdgeInsets.fromLTRB(12, 9, 12, 10),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 240),
        child: !_isFluffReady
            ? Column(
                key: const ValueKey('tray_making'),
                mainAxisSize: MainAxisSize.min,
                children: [
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    child: Row(
                      children: [
                        ..._flavors.map((fl) {
                          final selected = _activeFlavor.id == fl.id;
                          return Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: BoutiqueSoftChip(
                              emoji: fl.emoji,
                              label: fl.name,
                              selected: selected,
                              activeColor: fl.color,
                              inactiveBg: fl.lightColor,
                              onTap: () => _selectFlavor(fl),
                            ),
                          );
                        }),
                        BoutiqueSoftChip(
                          emoji: '🌈',
                          label: '무지개',
                          selected: _fluffLayers.length >= 5,
                          activeColor: const Color(0xFFE91E63),
                          inactiveBg: const Color(0xFFFFF0F6),
                          onTap: _addRainbowSugar,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 9),
                  BoutiqueActionButton(
                    emoji: '🌪️',
                    label: '빙글빙글 솜사탕 감기!',
                    startColor: const Color(0xFFFF7EB0),
                    endColor: const Color(0xFFE91E63),
                    expand: true,
                    onTap: _triggerAutoSpin,
                  ),
                ],
              )
            : Column(
                key: const ValueKey('tray_decorate'),
                mainAxisSize: MainAxisSize.min,
                children: [
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    child: Row(
                      children: [
                        Text(
                          '모양 ',
                          style: GoogleFonts.jua(
                            fontSize: 12,
                            color: BoutiquePalette.cocoaSoft,
                          ),
                        ),
                        ...CottonShapeType.values.map((sh) {
                          return Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 3),
                            child: BoutiqueSoftChip(
                              emoji: sh.emoji,
                              label: sh.name,
                              selected: _selectedShape == sh,
                              activeColor: _rose,
                              inactiveBg: const Color(0xFFFFF7FA),
                              onTap: () {
                                HapticFeedback.selectionClick();
                                AudioManager.instance.playCottonDecorate();
                                setState(() => _selectedShape = sh);
                              },
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    child: Row(
                      children: [
                        Text(
                          '토핑 ',
                          style: GoogleFonts.jua(
                            fontSize: 12,
                            color: BoutiquePalette.cocoaSoft,
                          ),
                        ),
                        ..._toppings.map((tp) {
                          final active = _equippedToppings.contains(tp.emoji);
                          return Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 3),
                            child: BoutiqueSoftChip(
                              emoji: tp.emoji,
                              label: tp.label,
                              selected: active,
                              activeColor: const Color(0xFFE5A93C),
                              inactiveBg: const Color(0xFFFAF6F1),
                              onTap: () {
                                HapticFeedback.selectionClick();
                                AudioManager.instance.playCottonDecorate();
                                setState(() {
                                  if (active) {
                                    _equippedToppings.remove(tp.emoji);
                                  } else {
                                    _equippedToppings.add(tp.emoji);
                                  }
                                });
                              },
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                  const SizedBox(height: 9),
                  BoutiqueActionButton(
                    emoji: _currentCustomer.emoji,
                    label: '${_currentCustomer.name}에게 냠냠 먹여주기!',
                    startColor: const Color(0xFF6CC776),
                    endColor: const Color(0xFF3A9B4C),
                    expand: true,
                    onTap: _openFeedingScene,
                  ),
                ],
              ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Luxury 3D Cotton Candy Fluff Renderer (Shared by Machine & Feeding Scene)
// ─────────────────────────────────────────────────────────────────────────────

void _drawCottonCandyStickAndFluff(
  Canvas canvas, {
  required Offset center,
  required double baseRadius,
  required List<_SugarFlavor> fluffLayers,
  required _SugarFlavor activeFlavor,
  required CottonShapeType shapeType,
  required List<String> equippedToppings,
  required double fluffProgress,
  required int bitesTaken,
  double tilt = 0.0,
}) {
  canvas.save();
  canvas.translate(center.dx, center.dy);
  canvas.rotate(tilt);

  // 입체 파스텔 페이퍼 스트라이프 막대기
  final stickH = max(72.0, baseRadius * 1.45);
  final stickRect = RRect.fromRectAndRadius(
    Rect.fromCenter(
      center: Offset(0, baseRadius * 0.78 + stickH * 0.25),
      width: max(9.0, baseRadius * 0.14),
      height: stickH,
    ),
    const Radius.circular(6),
  );
  canvas.drawRRect(
    stickRect,
    Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFFFFF3E0), Color(0xFFE0B47C), Color(0xFFB5864D)],
      ).createShader(stickRect.outerRect),
  );
  // 귀여운 핑크 리본 매듭 (막대기 위)
  final knotY = baseRadius * 0.68;
  canvas.drawOval(
    Rect.fromCenter(
      center: Offset(-8, knotY),
      width: 14,
      height: 8,
    ),
    Paint()..color = const Color(0xFFFF80AB),
  );
  canvas.drawOval(
    Rect.fromCenter(
      center: Offset(8, knotY),
      width: 14,
      height: 8,
    ),
    Paint()..color = const Color(0xFFFF80AB),
  );
  canvas.drawCircle(
    Offset(0, knotY),
    4.5,
    Paint()..color = const Color(0xFFE91E63),
  );

  // 3입 다 먹었을 때: 빈 막대기 위 작은 솜털 부스러기
  if (bitesTaken >= 3) {
    for (final dy in [-12.0, 2.0, 14.0]) {
      canvas.drawCircle(
        Offset(0, dy),
        5.5,
        Paint()..color = activeFlavor.color.withValues(alpha: 0.72),
      );
    }
    canvas.restore();
    return;
  }

  // 외곽 몽실몽실 빛 번짐 (Cotton Halo)
  canvas.drawCircle(
    Offset.zero,
    baseRadius * 1.08,
    Paint()
      ..color = activeFlavor.color.withValues(alpha: 0.26)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
  );

  // 베어 문 이빨 자국(Scalloped Bite Cutout)
  if (bitesTaken > 0) {
    canvas.saveLayer(
      Rect.fromCircle(center: Offset.zero, radius: baseRadius * 2.1),
      Paint(),
    );
  }

  // 모양별 귀(토끼/곰돌이)
  _drawCottonEars(canvas, baseRadius, fluffLayers.first, shapeType);

  // 다층 파스텔 솜사탕 구름 레이어
  for (int l = 0; l < fluffLayers.length; l++) {
    final fl = fluffLayers[l];
    final ratio = 1.0 - (l * 0.13);
    _drawFluffyCloudLayer(
      canvas,
      baseRadius * ratio,
      fl.color,
      fl.lightColor,
      l,
      shapeType,
    );
  }

  // 섬세한 솜결 하이라이트 (Silk Sugar Fibers)
  final fiberPaint = Paint()
    ..color = Colors.white.withValues(alpha: 0.48)
    ..style = PaintingStyle.stroke
    ..strokeWidth = max(2.0, baseRadius * 0.04)
    ..strokeCap = StrokeCap.round;
  canvas.drawArc(
    Rect.fromCircle(center: Offset.zero, radius: baseRadius * 0.62),
    -2.3,
    1.7,
    false,
    fiberPaint,
  );
  canvas.drawArc(
    Rect.fromCircle(center: Offset.zero, radius: baseRadius * 0.44),
    0.4,
    1.3,
    false,
    fiberPaint..color = Colors.white.withValues(alpha: 0.32),
  );

  // 귀여운 솜사탕 표정
  if (fluffProgress >= 0.40) {
    _drawKawaiiCandyFace(canvas, baseRadius * 0.72);
  }

  // 스프링클 & 장식 토핑
  _drawCottonToppings(canvas, baseRadius, equippedToppings);

  if (bitesTaken > 0) {
    final clear = Paint()..blendMode = BlendMode.clear;
    // 1번째 한 입 (우상단)
    canvas.drawCircle(
      Offset(baseRadius * 0.56, -baseRadius * 0.46),
      baseRadius * 0.52,
      clear,
    );
    canvas.drawCircle(
      Offset(baseRadius * 0.30, -baseRadius * 0.70),
      baseRadius * 0.40,
      clear,
    );
    canvas.drawCircle(
      Offset(baseRadius * 0.78, -baseRadius * 0.16),
      baseRadius * 0.38,
      clear,
    );
    if (bitesTaken >= 2) {
      // 2번째 한 입 (좌상단까지 크게!)
      canvas.drawCircle(
        Offset(-baseRadius * 0.52, -baseRadius * 0.44),
        baseRadius * 0.56,
        clear,
      );
      canvas.drawCircle(
        Offset(-baseRadius * 0.22, -baseRadius * 0.72),
        baseRadius * 0.44,
        clear,
      );
      canvas.drawCircle(
        Offset(-baseRadius * 0.76, -baseRadius * 0.12),
        baseRadius * 0.42,
        clear,
      );
    }
    canvas.restore();
  }

  canvas.restore();
}

void _drawCottonEars(
  Canvas canvas,
  double r,
  _SugarFlavor mainFlavor,
  CottonShapeType shapeType,
) {
  final earPaint = Paint()..color = mainFlavor.color;
  final innerPaint = Paint()..color = mainFlavor.lightColor;

  if (shapeType == CottonShapeType.rabbit) {
    for (final s in [-1.0, 1.0]) {
      canvas.save();
      canvas.translate(s * r * 0.40, -r * 0.86);
      canvas.rotate(s * 0.12);
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: r * 0.42, height: r * 0.94),
        earPaint,
      );
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: r * 0.21, height: r * 0.62),
        innerPaint,
      );
      canvas.restore();
    }
  } else if (shapeType == CottonShapeType.bear) {
    for (final s in [-1.0, 1.0]) {
      final ep = Offset(s * r * 0.68, -r * 0.62);
      canvas.drawCircle(ep, r * 0.36, earPaint);
      canvas.drawCircle(ep, r * 0.19, innerPaint);
    }
  }
}

void _drawFluffyCloudLayer(
  Canvas canvas,
  double r,
  Color color,
  Color lightColor,
  int seedOffset,
  CottonShapeType shapeType,
) {
  final puffPaint = Paint()
    ..shader = RadialGradient(
      center: const Alignment(-0.28, -0.35),
      radius: 0.96,
      colors: [Colors.white.withValues(alpha: 0.96), lightColor, color],
    ).createShader(Rect.fromCircle(center: Offset.zero, radius: r * 1.15));

  if (shapeType == CottonShapeType.heart) {
    final path = Path()
      ..moveTo(0, r * 0.88)
      ..cubicTo(-r * 1.25, r * 0.15, -r * 1.0, -r * 0.95, 0, -r * 0.38)
      ..cubicTo(r * 1.0, -r * 0.95, r * 1.25, r * 0.15, 0, r * 0.88)
      ..close();
    canvas.drawPath(path, puffPaint);
    return;
  }

  if (shapeType == CottonShapeType.star) {
    final path = Path();
    for (int i = 0; i < 5; i++) {
      final a1 = -pi / 2 + (2 * pi * i / 5);
      final a2 = a1 + pi / 5;
      final p1 = Offset(cos(a1) * r * 1.08, sin(a1) * r * 1.08);
      final p2 = Offset(cos(a2) * r * 0.62, sin(a2) * r * 0.62);
      if (i == 0) {
        path.moveTo(p1.dx, p1.dy);
      } else {
        path.lineTo(p1.dx, p1.dy);
      }
      path.lineTo(p2.dx, p2.dy);
    }
    path.close();
    canvas.drawPath(path, puffPaint);
    return;
  }

  const int puffs = 9;
  for (int i = 0; i < puffs; i++) {
    final angle = (2 * pi * i / puffs) + seedOffset * 0.35;
    final px = cos(angle) * r * 0.52;
    final py = sin(angle) * r * 0.44;
    canvas.drawCircle(Offset(px, py), r * 0.53, puffPaint);
  }
  canvas.drawCircle(Offset.zero, r * 0.74, puffPaint);
}

void _drawKawaiiCandyFace(Canvas canvas, double r) {
  final chocoPaint = Paint()..color = const Color(0xFF4E342E);
  final blushPaint = Paint()
    ..color = const Color(0xFFFF6E9D).withValues(alpha: 0.42);
  final eyeX = r * 0.36;
  final eyeR = (r * 0.095).clamp(3.6, 6.2);

  canvas.drawCircle(Offset(-eyeX, -4), eyeR, chocoPaint);
  canvas.drawCircle(Offset(eyeX, -4), eyeR, chocoPaint);
  canvas.drawCircle(
    Offset(-eyeX - eyeR * 0.28, -4 - eyeR * 0.28),
    eyeR * 0.36,
    Paint()..color = Colors.white,
  );
  canvas.drawCircle(
    Offset(eyeX - eyeR * 0.28, -4 - eyeR * 0.28),
    eyeR * 0.36,
    Paint()..color = Colors.white,
  );

  canvas.drawOval(
    Rect.fromCenter(center: Offset(-eyeX * 1.35, 6), width: 13, height: 7),
    blushPaint,
  );
  canvas.drawOval(
    Rect.fromCenter(center: Offset(eyeX * 1.35, 6), width: 13, height: 7),
    blushPaint,
  );

  final smilePath = Path()
    ..moveTo(-6.5, 4)
    ..quadraticBezierTo(0, 11.5, 6.5, 4);
  canvas.drawPath(
    smilePath,
    Paint()
      ..color = const Color(0xFF4E342E)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.3
      ..strokeCap = StrokeCap.round,
  );
}

void _drawCottonToppings(Canvas canvas, double r, List<String> toppings) {
  if (toppings.contains('🌈')) {
    const spColors = [
      Color(0xFFFF6E9D),
      Color(0xFFFFCA28),
      Color(0xFF66BB6A),
      Color(0xFF4FC3F7),
      Color(0xFFBA68C8),
    ];
    for (int i = 0; i < 16; i++) {
      final a = i * 1.85;
      final dist = r * (0.28 + (i % 3) * 0.20);
      canvas.save();
      canvas.translate(cos(a) * dist, sin(a) * dist * 0.8);
      canvas.rotate(a);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: 8.5, height: 3.8),
          const Radius.circular(2),
        ),
        Paint()..color = spColors[i % spColors.length],
      );
      canvas.restore();
    }
  }

  final decorations = toppings.where((e) => e != '🌈').toList(growable: false);
  final offsets = [
    Offset(-r * 0.54, -r * 0.44),
    Offset(r * 0.54, -r * 0.44),
    Offset(-r * 0.58, r * 0.34),
    Offset(r * 0.58, r * 0.34),
  ];
  for (int i = 0; i < decorations.length && i < offsets.length; i++) {
    final tp = TextPainter(
      text: TextSpan(
        text: decorations[i],
        style: TextStyle(fontSize: (r * 0.29).clamp(16.0, 26.0)),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(
      canvas,
      Offset(offsets[i].dx - tp.width / 2, offsets[i].dy - tp.height / 2),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// 3D Vintage Brass & Enamel Cotton Candy Cart Painter
// ─────────────────────────────────────────────────────────────────────────────

class _CottonCandyMachinePainter extends CustomPainter {
  final List<_SugarFlavor> fluffLayers;
  final _SugarFlavor activeFlavor;
  final CottonShapeType shapeType;
  final List<String> equippedToppings;
  final double fluffProgress;
  final bool isFluffReady;
  final double stickOrbitAngle;
  final bool isSpinning;
  final Offset? dragHandPos;
  final List<_SugarCrystal> crystals;
  final List<_SugarThread> threads;
  final double elapsed;

  _CottonCandyMachinePainter({
    required this.fluffLayers,
    required this.activeFlavor,
    required this.shapeType,
    required this.equippedToppings,
    required this.fluffProgress,
    required this.isFluffReady,
    required this.stickOrbitAngle,
    required this.isSpinning,
    required this.dragHandPos,
    required this.crystals,
    required this.threads,
    required this.elapsed,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final unit = min(w, h);
    final bowlCenter = Offset(w * 0.5, h * 0.65);

    // 1. 투명 아크릴 보호 돔 가드
    final domeRect = Rect.fromCenter(
      center: Offset(w * 0.5, h * 0.55),
      width: unit * 0.86,
      height: unit * 0.54,
    );
    canvas.drawArc(
      domeRect,
      pi,
      pi,
      false,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(alpha: 0.62),
            const Color(0xFFE1F5FE).withValues(alpha: 0.16),
          ],
        ).createShader(domeRect),
    );
    canvas.drawArc(
      domeRect,
      pi,
      pi,
      false,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.9)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );

    // 2. 빈티지 솜사탕 카트 하단 본체 & 황금 마차 바퀴
    _drawVintageCartBase(canvas, w, h, unit);

    // 3. 3D 파스텔 에나멜 회전 볼
    final bowlOuterRect = Rect.fromCenter(
      center: bowlCenter,
      width: unit * 0.90,
      height: unit * 0.36,
    );
    canvas.drawOval(
      bowlOuterRect.shift(const Offset(0, 7)),
      Paint()..color = const Color(0xFFD81B60).withValues(alpha: 0.72),
    );
    canvas.drawOval(
      bowlOuterRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFFFFF), Color(0xFFFCE4EC), Color(0xFFF48FB1)],
        ).createShader(bowlOuterRect),
    );

    final innerBowlRect = Rect.fromCenter(
      center: bowlCenter,
      width: unit * 0.78,
      height: unit * 0.27,
    );
    canvas.drawOval(
      innerBowlRect,
      Paint()
        ..shader = const RadialGradient(
          colors: [Color(0xFF5E2370), Color(0xFF9C2760), Color(0xFFC2185B)],
        ).createShader(innerBowlRect),
    );

    // 볼 안쪽 파스텔 설탕 실 소용돌이
    for (int i = 1; i <= 3; i++) {
      final ringW = unit * (0.22 + i * 0.16);
      final ringH = unit * (0.07 + i * 0.052);
      final ringFlavor = fluffLayers[i % fluffLayers.length];
      canvas.drawArc(
        Rect.fromCenter(center: bowlCenter, width: ringW, height: ringH),
        elapsed * (isSpinning ? 6.5 : 3.2) + i * 1.2,
        2.2,
        false,
        Paint()
          ..color = ringFlavor.color.withValues(alpha: 0.50)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.0
          ..strokeCap = StrokeCap.round,
      );
    }

    canvas.drawOval(
      bowlOuterRect,
      Paint()
        ..color = const Color(0xFFE0B253)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0,
    );

    // 4. 중앙 샴페인 골드 설탕 회전 헤드
    final headRect = Rect.fromCenter(
      center: bowlCenter,
      width: unit * 0.18,
      height: unit * 0.09,
    );
    canvas.drawOval(
      headRect.shift(const Offset(0, 3)),
      Paint()..color = const Color(0xFFD68910),
    );
    canvas.drawOval(
      headRect,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFFFFF59D), Color(0xFFFFD54F), Color(0xFFE6A100)],
        ).createShader(headRect),
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: bowlCenter,
        width: unit * 0.09,
        height: unit * 0.045,
      ),
      Paint()..color = activeFlavor.color,
    );

    // 5. 설탕 선택 시 위에서 촤르르 떨어지는 설탕 결정
    for (final c in crystals) {
      final a = c.life.clamp(0.0, 1.0);
      canvas.drawCircle(
        Offset(w * 0.5 + c.x * unit, h * c.y),
        c.size * a,
        Paint()..color = c.color.withValues(alpha: a),
      );
    }

    // 6. 회전 중 뿜어져 나오는 명주실 설탕 가닥
    for (final th in threads) {
      final tx = bowlCenter.dx + cos(th.angle) * th.radius;
      final ty = bowlCenter.dy + sin(th.angle) * (th.radius * 0.45);
      canvas.drawArc(
        Rect.fromCenter(
          center: Offset(tx, ty),
          width: th.radius * 0.95,
          height: th.radius * 0.5,
        ),
        th.angle,
        1.5,
        false,
        Paint()
          ..color = th.color.withValues(alpha: (th.life * 0.80).clamp(0.0, 1.0))
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6
          ..strokeCap = StrokeCap.round,
      );
    }

    // 7. 빙글빙글 손가락 감기 원형 가이드 (아직 감기 전/도중일 때 은은하게 안내)
    if (!isFluffReady && !isSpinning) {
      final guideR = unit * 0.24;
      final guideCenter = Offset(w * 0.5, h * 0.44);
      final guideAngle = elapsed * 2.4;
      canvas.drawArc(
        Rect.fromCircle(center: guideCenter, radius: guideR),
        guideAngle,
        2.3,
        false,
        Paint()
          ..color = const Color(0xFFFF80AB).withValues(alpha: 0.45)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.0
          ..strokeCap = StrokeCap.round,
      );
      final tip = guideCenter +
          Offset(cos(guideAngle + 2.3) * guideR, sin(guideAngle + 2.3) * guideR);
      canvas.drawCircle(
        tip,
        5.0,
        Paint()..color = const Color(0xFFFF4081).withValues(alpha: 0.65),
      );
    }

    // 8. 나무 막대기 & 몽실몽실 3D 솜사탕 구름
    final orbitX = isFluffReady ? 0.0 : cos(stickOrbitAngle) * (unit * 0.075);
    final orbitY = isFluffReady
        ? sin(elapsed * 2.6) * 4.0 - 8.0
        : sin(stickOrbitAngle) * (unit * 0.028);
    final candyCenter = Offset(w * 0.5 + orbitX, h * 0.42 + orbitY);
    final baseRadius = unit * (0.08 + fluffProgress * 0.205);

    _drawCottonCandyStickAndFluff(
      canvas,
      center: candyCenter,
      baseRadius: baseRadius,
      fluffLayers: fluffLayers,
      activeFlavor: activeFlavor,
      shapeType: shapeType,
      equippedToppings: equippedToppings,
      fluffProgress: fluffProgress,
      bitesTaken: 0,
    );

    // 9. 감고 있을 때 따라다니는 손(👋) 커서
    if (dragHandPos != null && !isFluffReady) {
      final hp = dragHandPos!;
      final tp = TextPainter(
        text: const TextSpan(text: '👋', style: TextStyle(fontSize: 32)),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(hp.dx - tp.width / 2, hp.dy - tp.height / 2));
    }
  }

  void _drawVintageCartBase(Canvas canvas, double w, double h, double unit) {
    final baseRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(w * 0.5, h * 0.85),
        width: unit * 0.64,
        height: h * 0.22,
      ),
      const Radius.circular(18),
    );
    canvas.drawRRect(
      baseRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFF9BBF), Color(0xFFF06292), Color(0xFFD81B60)],
        ).createShader(baseRect.outerRect),
    );
    canvas.drawRRect(
      baseRect,
      Paint()
        ..color = const Color(0xFFE0B253)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.8,
    );

    // 골드 계기판
    final panelRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(w * 0.5, h * 0.86),
        width: unit * 0.42,
        height: h * 0.11,
      ),
      const Radius.circular(10),
    );
    canvas.drawRRect(panelRect, Paint()..color = const Color(0xFFFFFBF0));
    canvas.drawRRect(
      panelRect,
      Paint()
        ..color = const Color(0xFFE0B253)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );

    const lampColors = [
      Color(0xFFFF6E9D),
      Color(0xFFFFD54F),
      Color(0xFF66BB6A),
    ];
    for (int i = 0; i < 3; i++) {
      final lx = w * 0.5 + (i - 1) * (unit * 0.10);
      canvas.drawCircle(
        Offset(lx, h * 0.86),
        5.0,
        Paint()..color = lampColors[i],
      );
      canvas.drawCircle(
        Offset(lx - 1.4, h * 0.86 - 1.4),
        1.6,
        Paint()..color = Colors.white,
      );
    }

    // 좌·우 황금 마차 바퀴
    final wr = unit * 0.068;
    for (final wx in [w * 0.5 - unit * 0.34, w * 0.5 + unit * 0.34]) {
      final wc = Offset(wx, h * 0.89);
      canvas.drawCircle(
        wc,
        wr,
        Paint()
          ..color = const Color(0xFFE0B253)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.8,
      );
      for (int s = 0; s < 4; s++) {
        final a = s * pi / 4 + (isSpinning ? elapsed * 5.0 : 0);
        canvas.drawLine(
          Offset(wc.dx - cos(a) * wr, wc.dy - sin(a) * wr),
          Offset(wc.dx + cos(a) * wr, wc.dy + sin(a) * wr),
          Paint()
            ..color = const Color(0xFFFFD54F)
            ..strokeWidth = 1.8,
        );
      }
      canvas.drawCircle(wc, 4.5, Paint()..color = const Color(0xFFD81B60));
    }
  }

  @override
  bool shouldRepaint(covariant _CottonCandyMachinePainter oldDelegate) => true;
}

// ─────────────────────────────────────────────────────────────────────────────
// 🍭 풀스크린 솜사탕 냠냠 먹여주기 씬 (Cotton Candy Customer Feeding Scene)
// ─────────────────────────────────────────────────────────────────────────────

class _CottonFeedParticle {
  Offset pos;
  Offset vel;
  double life;
  final double size;
  final Color color;
  final int kind; // 0: 솜털 조각, 1: 하트, 2: 반짝이

  _CottonFeedParticle({
    required this.pos,
    required this.vel,
    required this.size,
    required this.color,
    required this.kind,
  }) : life = 1.0;
}

class _CottonFeedPopup {
  Offset pos;
  double life;
  final String text;
  final Color color;

  _CottonFeedPopup({
    required this.pos,
    required this.text,
    required this.color,
  }) : life = 1.0;
}

class _CottonCustomerFeedingScene extends StatefulWidget {
  final _BoutiqueCustomer customer;
  final List<_SugarFlavor> fluffLayers;
  final _SugarFlavor activeFlavor;
  final CottonShapeType shapeType;
  final List<String> equippedToppings;
  final int totalStars;
  final ValueChanged<int> onStarsEarned;
  final VoidCallback onBack;
  final VoidCallback onExitToLobby;
  final ValueChanged<bool> onNextCustomer;

  const _CottonCustomerFeedingScene({
    super.key,
    required this.customer,
    required this.fluffLayers,
    required this.activeFlavor,
    required this.shapeType,
    required this.equippedToppings,
    required this.totalStars,
    required this.onStarsEarned,
    required this.onBack,
    required this.onExitToLobby,
    required this.onNextCustomer,
  });

  @override
  State<_CottonCustomerFeedingScene> createState() =>
      _CottonCustomerFeedingSceneState();
}

class _CottonCustomerFeedingSceneState
    extends State<_CottonCustomerFeedingScene> with TickerProviderStateMixin {
  static const List<String> _biteWords = [
    '사르르~ 냠!',
    '구름처럼 달콤해!',
    '완식! 최고예요! 💗',
  ];

  final Random _rng = Random();
  final List<_CottonFeedParticle> _particles = [];
  final List<_CottonFeedPopup> _popups = [];
  final List<Color> _smudges = [];
  final Stopwatch _clock = Stopwatch()..start();

  late final AnimationController _ambient;
  late final AnimationController _chew;
  late final AnimationController _return;
  late final AnimationController _fly;
  late final ConfettiController _confetti;

  int _bites = 0; // 0 ~ 3
  bool _finished = false;
  Offset _offset = Offset.zero;
  Offset _returnFrom = Offset.zero;
  Offset _flyFrom = Offset.zero;
  Offset _flyTo = Offset.zero;
  bool _dragging = false;
  bool _ignorePan = false;
  bool _biteLock = false;
  bool _aahPlayed = false;
  int _lastTickMs = 0;
  double _heartTimer = 0;
  Size _stageSize = Size.zero;

  @override
  void initState() {
    super.initState();
    _ambient = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )
      ..addListener(_tick)
      ..repeat();
    _chew = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _return = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 480),
    )
      ..addListener(() {
        final t = Curves.elasticOut.transform(_return.value);
        setState(() => _offset = Offset.lerp(_returnFrom, Offset.zero, t)!);
      })
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted) {
          setState(() {
            _offset = Offset.zero;
            if (!_finished) _biteLock = false;
          });
        }
      });
    _fly = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    )
      ..addListener(() {
        final t = Curves.easeInOutCubic.transform(_fly.value);
        setState(() => _offset = Offset.lerp(_flyFrom, _flyTo, t)!);
      })
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed) _doBite();
      });
    _confetti = ConfettiController(duration: const Duration(seconds: 2));
  }

  @override
  void dispose() {
    _ambient.dispose();
    _chew.dispose();
    _return.dispose();
    _fly.dispose();
    _confetti.dispose();
    super.dispose();
  }

  ({Offset face, double faceR, Offset mouth, Offset candy, double candyR})
      _layout(Size s) {
    final w = max(s.width, 1.0);
    final h = max(s.height, 1.0);
    final faceR = min(w * 0.22, h * 0.16);
    final face = Offset(w / 2, faceR * 1.48);
    final mouth = face + Offset(0, faceR * 0.44);
    final candyR = min(w * 0.19, h * 0.145);
    final candy = Offset(w / 2, h * 0.72);
    return (
      face: face,
      faceR: faceR,
      mouth: mouth,
      candy: candy,
      candyR: candyR,
    );
  }

  void _tick() {
    final now = _clock.elapsedMilliseconds;
    final dt = ((now - _lastTickMs) / 1000.0).clamp(0.0, 0.05);
    _lastTickMs = now;

    for (final p in _particles) {
      p.pos += p.vel * dt;
      if (p.kind == 0) {
        p.vel += Offset(0, 420 * dt);
        p.life -= dt * 1.3;
      } else if (p.kind == 1) {
        p.vel = p.vel * 0.985;
        p.life -= dt * 0.75;
      } else {
        p.life -= dt * 1.5;
      }
    }
    _particles.removeWhere((p) => p.life <= 0);

    for (final pop in _popups) {
      pop.pos -= Offset(0, 44 * dt);
      pop.life -= dt * 0.85;
    }
    _popups.removeWhere((pop) => pop.life <= 0);

    if (_finished && _stageSize != Size.zero) {
      _heartTimer += dt;
      if (_heartTimer > 0.5) {
        _heartTimer = 0;
        final l = _layout(_stageSize);
        _particles.add(
          _CottonFeedParticle(
            pos: l.face +
                Offset((_rng.nextDouble() - 0.5) * l.faceR * 2.1, -l.faceR),
            vel: Offset(
              (_rng.nextDouble() - 0.5) * 35,
              -70 - _rng.nextDouble() * 35,
            ),
            size: 16 + _rng.nextDouble() * 10,
            color: Colors.pink,
            kind: 1,
          ),
        );
      }
    }

    if (mounted) setState(() {});
  }

  void _springBack() {
    _returnFrom = _offset;
    _return.forward(from: 0);
  }

  void _onPanStart(DragStartDetails d) {
    if (_finished || _biteLock || _fly.isAnimating) {
      _ignorePan = true;
      return;
    }
    _ignorePan = false;
    _return.stop();
    _dragging = true;
    _aahPlayed = false;
    HapticFeedback.selectionClick();
  }

  void _onPanUpdate(DragUpdateDetails d) {
    if (_ignorePan || !_dragging) return;
    setState(() => _offset += d.delta);
    final l = _layout(_stageSize);
    final dist = (l.candy + _offset - l.mouth).distance;
    if (!_aahPlayed && dist < l.faceR * 2.1) {
      _aahPlayed = true;
      AudioManager.instance.playIceCreamFeedAah();
    }
    if (dist < l.faceR * 0.65) {
      _dragging = false;
      _ignorePan = true;
      _doBite();
    }
  }

  void _onPanEnd() {
    if (_dragging) {
      _dragging = false;
      _springBack();
    }
    _ignorePan = false;
  }

  void _onStageTap(Offset p) {
    if (_stageSize == Size.zero) return;
    final l = _layout(_stageSize);
    if (_finished) {
      if ((p - l.face).distance < l.faceR * 1.4) {
        _chew.forward(from: 0);
        HapticFeedback.lightImpact();
        AudioManager.instance.playIceCreamCustomerHappy(widget.customer.id);
        for (var i = 0; i < 5; i++) {
          _particles.add(
            _CottonFeedParticle(
              pos: l.face +
                  Offset((_rng.nextDouble() - 0.5) * l.faceR, -l.faceR * 0.5),
              vel: Offset(
                (_rng.nextDouble() - 0.5) * 110,
                -85 - _rng.nextDouble() * 65,
              ),
              size: 18 + _rng.nextDouble() * 9,
              color: Colors.pink,
              kind: 1,
            ),
          );
        }
      }
      return;
    }
    if (_biteLock || _fly.isAnimating || _dragging) return;
    _return.stop();
    _flyFrom = _offset;
    _flyTo = l.mouth - l.candy + Offset(0, l.candyR * 0.25);
    AudioManager.instance.playIceCreamFeedAah();
    _fly.forward(from: 0);
  }

  void _doBite() {
    if (_finished || _biteLock || _stageSize == Size.zero) return;
    final l = _layout(_stageSize);
    _biteLock = true;
    final biteIdx = _bites;
    _bites++;
    final isFinal = _bites >= 3;
    widget.onStarsEarned(1);

    final smudgeColor =
        widget.fluffLayers[biteIdx % widget.fluffLayers.length].color;
    _smudges.add(smudgeColor);

    // 솜털 조각 + 하트 + 별빛 파티클
    for (var i = 0; i < 16; i++) {
      final a = _rng.nextDouble() * 2 * pi;
      final spd = 90 + _rng.nextDouble() * 190;
      _particles.add(
        _CottonFeedParticle(
          pos: l.mouth,
          vel: Offset(cos(a) * spd, sin(a) * spd - 80),
          size: 4 + _rng.nextDouble() * 5,
          color: i % 3 == 0 ? Colors.white : smudgeColor,
          kind: 0,
        ),
      );
    }
    for (var i = 0; i < 3; i++) {
      _particles.add(
        _CottonFeedParticle(
          pos: l.mouth + Offset((i - 1) * 18.0, -8),
          vel: Offset((i - 1) * 28.0, -100 - _rng.nextDouble() * 40),
          size: 18 + _rng.nextDouble() * 8,
          color: Colors.pink,
          kind: 1,
        ),
      );
    }

    _popups.add(
      _CottonFeedPopup(
        pos: l.mouth + Offset(l.faceR * 0.9, -l.faceR * 0.25),
        text: _biteWords[biteIdx.clamp(0, _biteWords.length - 1)],
        color: const Color(0xFFD81B60),
      ),
    );

    _chew.forward(from: 0);
    HapticFeedback.mediumImpact();
    AudioManager.instance.playCottonCustomerBite(isFinalBite: isFinal);

    if (isFinal) {
      _offset = Offset.zero;
      Future.delayed(const Duration(milliseconds: 550), () {
        if (!mounted) return;
        setState(() => _finished = true);
        _confetti.play();
        HapticFeedback.heavyImpact();
      });
    } else {
      Future.delayed(const Duration(milliseconds: 170), () {
        if (mounted) _springBack();
      });
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final cust = widget.customer;
    return Material(
      color: Colors.transparent,
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xF8FFF0F7), Color(0xF8FFF9E8), Color(0xF8EAF8FF)],
          ),
        ),
        child: Stack(
          children: [
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
                child: Column(
                  children: [
                    // 상단 배너 (뒤로가기 + 꾸미기로 돌아가기 + 별)
                    Row(
                      children: [
                        GestureDetector(
                          onTap: () {
                            AudioManager.instance.playClick();
                            widget.onExitToLobby();
                          },
                          child: Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.96),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: const Color(0xFFF48FB1),
                                width: 2,
                              ),
                            ),
                            child: const Center(
                              child: Icon(
                                Icons.arrow_back_ios_new_rounded,
                                color: Color(0xFFE91E63),
                                size: 18,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.96),
                              borderRadius: BorderRadius.circular(22),
                              border: Border.all(
                                color: const Color(0xFFF48FB1),
                                width: 2.2,
                              ),
                            ),
                            child: Row(
                              children: [
                                const Text('🍭', style: TextStyle(fontSize: 19)),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    '${cust.name} 냠냠 타임!',
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.jua(
                                      fontSize: 16.5,
                                      color: const Color(0xFF880E4F),
                                    ),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFFF8E1),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: const Color(0xFFFFB74D),
                                      width: 1.4,
                                    ),
                                  ),
                                  child: Text(
                                    '⭐ ${widget.totalStars}',
                                    style: GoogleFonts.jua(
                                      fontSize: 13,
                                      color: const Color(0xFFE65100),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.94),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: const Color(0xFFF48FB1),
                          width: 1.8,
                        ),
                      ),
                      child: Text(
                        _finished
                            ? '💖 ${cust.name}: "사르르 녹아요! 정말 고마워요!"'
                            : '🍭 솜사탕을 손님 입으로 쓱~ 끌어다 줘요! (${3 - _bites}입 남음)',
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.jua(
                          fontSize: 13.5,
                          color: const Color(0xFF880E4F),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),

                    // 중앙 인터랙션 스테이지
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          _stageSize = constraints.biggest;
                          final l = _layout(_stageSize);
                          final chewing = _chew.isAnimating;
                          var mouthOpen = 0.0;
                          if (!_finished &&
                              !chewing &&
                              (_dragging ||
                                  _fly.isAnimating ||
                                  _offset.distance > 6)) {
                            final dist = (l.candy + _offset - l.mouth).distance;
                            mouthOpen = (1 -
                                    (dist - l.faceR * 0.45) / (l.faceR * 2.4))
                                .clamp(0.0, 1.0);
                          }
                          return GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onPanStart: _onPanStart,
                            onPanUpdate: _onPanUpdate,
                            onPanEnd: (_) => _onPanEnd(),
                            onPanCancel: _onPanEnd,
                            onTapUp: (d) => _onStageTap(d.localPosition),
                            child: CustomPaint(
                              painter: _CottonFeedStagePainter(
                                face: l.face,
                                faceR: l.faceR,
                                mouth: l.mouth,
                                candy: l.candy,
                                candyR: l.candyR,
                                customerId: cust.id,
                                fluffLayers: widget.fluffLayers,
                                activeFlavor: widget.activeFlavor,
                                shapeType: widget.shapeType,
                                equippedToppings: widget.equippedToppings,
                                bites: _bites,
                                finished: _finished,
                                offset: _offset,
                                mouthOpen: mouthOpen,
                                chew: chewing ? _chew.value : 0.0,
                                phase: _ambient.value,
                                smudges: _smudges,
                                particles: _particles,
                                popups: _popups,
                                showGuide: !_finished &&
                                    !_dragging &&
                                    !_fly.isAnimating &&
                                    !_biteLock &&
                                    _offset.distance < 3,
                              ),
                              child: const SizedBox.expand(),
                            ),
                          );
                        },
                      ),
                    ),

                    const SizedBox(height: 6),
                    // 배부름 3입 하트 바
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.95),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: const Color(0xFFFFCA28),
                          width: 2,
                        ),
                      ),
                      child: Row(
                        children: [
                          Text(
                            '달콤 만족도',
                            style: GoogleFonts.jua(
                              fontSize: 13,
                              color: const Color(0xFF880E4F),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: SizedBox(
                                height: 10,
                                child: Stack(
                                  children: [
                                    Container(color: const Color(0xFFFFE4EF)),
                                    AnimatedFractionallySizedBox(
                                      duration: const Duration(
                                        milliseconds: 300,
                                      ),
                                      widthFactor: (_bites / 3).clamp(0.0, 1.0),
                                      child: Container(
                                        decoration: const BoxDecoration(
                                          gradient: LinearGradient(
                                            colors: [
                                              Color(0xFFFF80AB),
                                              Color(0xFFE91E63),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: List.generate(
                              3,
                              (i) => Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 1.5,
                                ),
                                child: Text(
                                  i < _bites ? '💖' : '🤍',
                                  style: const TextStyle(fontSize: 15),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),

                    if (_finished)
                      GestureDetector(
                        onTap: () {
                          AudioManager.instance.playClick();
                          widget.onNextCustomer(true);
                        },
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF66BB6A), Color(0xFF2E7D32)],
                            ),
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(color: Colors.white, width: 2),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x302E7D32),
                                offset: Offset(0, 4),
                                blurRadius: 8,
                              ),
                            ],
                          ),
                          child: Center(
                            child: Text(
                              '다음 손님 맞이하기! 🔔',
                              style: GoogleFonts.jua(
                                fontSize: 18,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      )
                    else
                      Row(
                        children: [
                          GestureDetector(
                            onTap: () {
                              AudioManager.instance.playClick();
                              widget.onBack();
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 11,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.94),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: const Color(0xFFF48FB1),
                                  width: 1.6,
                                ),
                              ),
                              child: Text(
                                '◀ 더 꾸미기',
                                style: GoogleFonts.jua(
                                  fontSize: 12,
                                  color: const Color(0xFFAD1457),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '👆 솜사탕을 톡 눌러도 먹여줄 수 있어요!',
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.jua(
                                fontSize: 11.5,
                                color: const Color(0xFF8D6E63),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          GestureDetector(
                            onTap: () {
                              AudioManager.instance.playClick();
                              widget.onNextCustomer(false);
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 11,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.94),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: const Color(0xFF80CBC4),
                                  width: 1.6,
                                ),
                              ),
                              child: Text(
                                '다음 손님 ▶',
                                style: GoogleFonts.jua(
                                  fontSize: 12,
                                  color: const Color(0xFF00796B),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
            Align(
              alignment: Alignment.topCenter,
              child: IgnorePointer(
                child: ConfettiWidget(
                  confettiController: _confetti,
                  blastDirectionality: BlastDirectionality.explosive,
                  shouldLoop: false,
                  numberOfParticles: 38,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CottonFeedStagePainter extends CustomPainter {
  final Offset face;
  final double faceR;
  final Offset mouth;
  final Offset candy;
  final double candyR;
  final String customerId;
  final List<_SugarFlavor> fluffLayers;
  final _SugarFlavor activeFlavor;
  final CottonShapeType shapeType;
  final List<String> equippedToppings;
  final int bites;
  final bool finished;
  final Offset offset;
  final double mouthOpen;
  final double chew;
  final double phase;
  final List<Color> smudges;
  final List<_CottonFeedParticle> particles;
  final List<_CottonFeedPopup> popups;
  final bool showGuide;

  _CottonFeedStagePainter({
    required this.face,
    required this.faceR,
    required this.mouth,
    required this.candy,
    required this.candyR,
    required this.customerId,
    required this.fluffLayers,
    required this.activeFlavor,
    required this.shapeType,
    required this.equippedToppings,
    required this.bites,
    required this.finished,
    required this.offset,
    required this.mouthOpen,
    required this.chew,
    required this.phase,
    required this.smudges,
    required this.particles,
    required this.popups,
    required this.showGuide,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // 1. 손님 뒤 부드러운 크림 스포트라이트
    final glowR = faceR * 2.0;
    canvas.drawCircle(
      face + Offset(0, faceR * 0.35),
      glowR,
      Paint()
        ..shader = RadialGradient(
          colors: [
            Colors.white.withValues(alpha: finished ? 0.92 : 0.72),
            Colors.white.withValues(alpha: 0.0),
          ],
        ).createShader(
          Rect.fromCircle(center: face + Offset(0, faceR * 0.35), radius: glowR),
        ),
    );

    // 2. 동물 손님 일러스트
    _drawBoutiqueAnimalFace(
      canvas,
      id: customerId,
      center: face,
      r: faceR,
      mouthOpen: mouthOpen,
      chew: chew,
      phase: phase,
      finished: finished,
      smudges: smudges,
      fullness: bites / 3.0,
      lookAt: candy + offset,
      withBib: true,
    );

    // 3. 입으로 가는 반짝 점선 가이드
    if (showGuide && bites < 3) {
      final from = candy + Offset(0, -candyR * 0.95);
      final to = mouth + Offset(0, faceR * 0.38);
      for (var i = 0; i < 6; i++) {
        final t = ((i / 6) + phase * 2) % 1.0;
        final p = Offset.lerp(from, to, t)!;
        final a = sin(t * pi);
        canvas.drawCircle(
          p,
          3.2 + 2.4 * a,
          Paint()
            ..color = const Color(0xFFFF4081).withValues(alpha: 0.22 + 0.5 * a),
        );
      }
    }

    // 4. 내가 꾸민 무지개 솜사탕
    final tilt = (offset.dx / max(1.0, faceR * 5.5)).clamp(-0.35, 0.35);
    _drawCottonCandyStickAndFluff(
      canvas,
      center: candy + offset,
      baseRadius: candyR,
      fluffLayers: fluffLayers,
      activeFlavor: activeFlavor,
      shapeType: shapeType,
      equippedToppings: equippedToppings,
      fluffProgress: 1.0,
      bitesTaken: bites,
      tilt: tilt,
    );

    // 5. "아~" 말풍선
    if (mouthOpen > 0.45 && !finished) {
      final bc = mouth + Offset(faceR * 1.18, -faceR * 0.85);
      final rr = RRect.fromRectAndRadius(
        Rect.fromCenter(center: bc, width: faceR * 0.92, height: faceR * 0.50),
        Radius.circular(faceR * 0.25),
      );
      canvas.drawRRect(rr, Paint()..color = Colors.white);
      canvas.drawRRect(
        rr,
        Paint()
          ..color = const Color(0xFFFF80AB)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4,
      );
      final tp = TextPainter(
        text: TextSpan(
          text: '아~',
          style: GoogleFonts.jua(
            fontSize: (faceR * 0.3).clamp(14.0, 26.0),
            color: const Color(0xFFD81B60),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, bc - Offset(tp.width / 2, tp.height / 2));
    }

    // 6. 솜털·하트 파티클
    for (final p in particles) {
      final a = p.life.clamp(0.0, 1.0);
      if (p.kind == 1) {
        final tp = TextPainter(
          text: TextSpan(
            text: '💗',
            style: TextStyle(fontSize: p.size * (0.6 + 0.4 * a)),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, p.pos - Offset(tp.width / 2, tp.height / 2));
      } else {
        canvas.drawCircle(
          p.pos,
          p.size * (0.5 + 0.5 * a),
          Paint()..color = p.color.withValues(alpha: a),
        );
      }
    }

    // 7. 플로팅 텍스트
    for (final pop in popups) {
      final a = pop.life.clamp(0.0, 1.0);
      final tp = TextPainter(
        text: TextSpan(
          text: pop.text,
          style: GoogleFonts.jua(
            fontSize: (faceR * 0.28).clamp(14.0, 24.0),
            color: pop.color.withValues(alpha: a),
            shadows: [
              Shadow(
                color: Colors.white.withValues(alpha: a),
                offset: const Offset(0, 2),
                blurRadius: 3,
              ),
            ],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, pop.pos - Offset(tp.width / 2, tp.height / 2));
    }
  }

  @override
  bool shouldRepaint(covariant _CottonFeedStagePainter oldDelegate) => true;
}

class _MiniCustomerPortraitPainter extends CustomPainter {
  final String customerId;
  final bool happy;

  _MiniCustomerPortraitPainter({required this.customerId, required this.happy});

  @override
  void paint(Canvas canvas, Size size) {
    _drawBoutiqueAnimalFace(
      canvas,
      id: customerId,
      center: Offset(size.width * 0.5, size.height * 0.58),
      r: size.width * 0.34,
      mouthOpen: 0,
      chew: 0,
      phase: 0,
      finished: happy,
      smudges: const [],
      fullness: happy ? 1.0 : 0.2,
      lookAt: Offset(size.width * 0.5, size.height),
      withBib: false,
    );
  }

  @override
  bool shouldRepaint(covariant _MiniCustomerPortraitPainter oldDelegate) =>
      oldDelegate.customerId != customerId || oldDelegate.happy != happy;
}

/// 6종 부티크 동물 손님 고퀄리티 벡터 일러스트 (미니 초상화 & 풀스크린 먹여주기 공용)
void _drawBoutiqueAnimalFace(
  Canvas canvas, {
  required String id,
  required Offset center,
  required double r,
  required double mouthOpen,
  required double chew,
  required double phase,
  required bool finished,
  required List<Color> smudges,
  required double fullness,
  required Offset lookAt,
  required bool withBib,
}) {
  const ink = Color(0xFF4E342E);
  final chewing = !finished && chew > 0 && chew < 1;
  final chewWave = chewing ? sin(chew * pi * 6).abs() : 0.0;
  final bob = withBib
      ? sin(phase * 2 * pi * 2) * r * 0.025 -
          (finished ? sin(phase * 2 * pi * 3).abs() * r * 0.07 : 0.0)
      : 0.0;
  final c = center + Offset(0, bob);

  final (Color face, Color faceDark, Color earInner, Color muzzle) =
      switch (id) {
    'rabbit' => (
        const Color(0xFFFFFFFF),
        const Color(0xFFF3E5EC),
        const Color(0xFFFFB6C9),
        const Color(0xFFFFF6F9),
      ),
    'bear' => (
        const Color(0xFFC88F5E),
        const Color(0xFFAB7243),
        const Color(0xFFE8BC90),
        const Color(0xFFEFCEAB),
      ),
    'penguin' => (
        const Color(0xFF455A64),
        const Color(0xFF37474F),
        const Color(0xFF455A64),
        const Color(0xFFFFFFFF),
      ),
    'dog' => (
        const Color(0xFFF6DAA6),
        const Color(0xFFE5BF82),
        const Color(0xFFA67542),
        const Color(0xFFFFF3DA),
      ),
    'cat' => (
        const Color(0xFFFFBE5C),
        const Color(0xFFF4A135),
        const Color(0xFFFFD0C2),
        const Color(0xFFFFF5E5),
      ),
    _ => (
        const Color(0xFFFFFAFD),
        const Color(0xFFF3E5F5),
        const Color(0xFFF8BBD0),
        const Color(0xFFFFFFFF),
      ),
  };

  if (withBib) {
    canvas.drawOval(
      Rect.fromCenter(
        center: c + Offset(0, r * 1.06),
        width: r * 1.65,
        height: r * 0.92,
      ),
      Paint()..color = faceDark,
    );
    final bib = Path()
      ..moveTo(c.dx - r * 0.58, c.dy + r * 0.78)
      ..quadraticBezierTo(c.dx, c.dy + r * 0.92, c.dx + r * 0.58, c.dy + r * 0.78)
      ..quadraticBezierTo(c.dx + r * 0.28, c.dy + r * 1.46, c.dx, c.dy + r * 1.48)
      ..quadraticBezierTo(c.dx - r * 0.28, c.dy + r * 1.46, c.dx - r * 0.58, c.dy + r * 0.78)
      ..close();
    canvas.drawPath(bib, Paint()..color = Colors.white);
    canvas.drawPath(
      bib,
      Paint()
        ..color = const Color(0xFFFF8AB4)
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.038,
    );
  }

  // 귀
  final earWiggle = sin(phase * 2 * pi * 1.5) * 0.05 + mouthOpen * 0.08;
  switch (id) {
    case 'rabbit':
      for (final s in [-1.0, 1.0]) {
        canvas.save();
        canvas.translate(c.dx + s * r * 0.36, c.dy - r * 0.76);
        canvas.rotate(s * (0.18 + earWiggle));
        canvas.drawOval(
          Rect.fromCenter(center: Offset(0, -r * 0.40), width: r * 0.38, height: r * 0.96),
          Paint()..color = face,
        );
        canvas.drawOval(
          Rect.fromCenter(center: Offset(0, -r * 0.38), width: r * 0.20, height: r * 0.72),
          Paint()..color = earInner,
        );
        canvas.restore();
      }
    case 'bear':
      for (final s in [-1.0, 1.0]) {
        final ep = c + Offset(s * r * 0.68, -r * 0.68);
        canvas.drawCircle(ep, r * 0.30, Paint()..color = face);
        canvas.drawCircle(ep, r * 0.17, Paint()..color = earInner);
      }
    case 'cat' || 'unicorn':
      for (final s in [-1.0, 1.0]) {
        canvas.save();
        canvas.translate(c.dx + s * r * 0.54, c.dy - r * 0.70);
        canvas.rotate(s * (0.24 + earWiggle * 0.5));
        final outer = Path()
          ..moveTo(-r * 0.26, r * 0.14)
          ..lineTo(0, -r * 0.36)
          ..lineTo(r * 0.26, r * 0.14)
          ..close();
        canvas.drawPath(outer, Paint()..color = face);
        final inner = Path()
          ..moveTo(-r * 0.14, r * 0.07)
          ..lineTo(0, -r * 0.22)
          ..lineTo(r * 0.14, r * 0.07)
          ..close();
        canvas.drawPath(inner, Paint()..color = earInner);
        canvas.restore();
      }
    default:
      break;
  }

  // 오물오물 볼
  if (chewWave > 0) {
    for (final s in [-1.0, 1.0]) {
      canvas.drawCircle(
        c + Offset(s * r * 0.65, r * 0.30),
        r * 0.24 * chewWave,
        Paint()..color = face,
      );
    }
  }

  // 얼굴 원
  canvas.drawCircle(
    c,
    r,
    Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.3, -0.35),
        radius: 1.0,
        colors: [Color.lerp(face, Colors.white, 0.35)!, face, faceDark],
        stops: const [0.0, 0.65, 1.0],
      ).createShader(Rect.fromCircle(center: c, radius: r)),
  );
  if (id == 'penguin') {
    for (final s in [-1.0, 1.0]) {
      canvas.drawCircle(c + Offset(s * r * 0.3, r * 0.08), r * 0.54, Paint()..color = muzzle);
    }
  } else if (id == 'bear' || id == 'dog' || id == 'cat') {
    canvas.drawOval(
      Rect.fromCenter(center: c + Offset(0, r * 0.36), width: r * 0.84, height: r * 0.56),
      Paint()..color = muzzle,
    );
  }
  if (id == 'unicorn') {
    final horn = Path()
      ..moveTo(c.dx - r * 0.12, c.dy - r * 0.86)
      ..lineTo(c.dx, c.dy - r * 1.48)
      ..lineTo(c.dx + r * 0.12, c.dy - r * 0.86)
      ..close();
    canvas.drawPath(horn, Paint()..color = const Color(0xFFFFCA28));
  }
  if (id == 'dog') {
    for (final s in [-1.0, 1.0]) {
      canvas.save();
      canvas.translate(c.dx + s * r * 0.82, c.dy - r * 0.32);
      canvas.rotate(s * (0.28 + earWiggle));
      canvas.drawOval(
        Rect.fromCenter(center: Offset(0, r * 0.34), width: r * 0.40, height: r * 0.84),
        Paint()..color = earInner,
      );
      canvas.restore();
    }
  }

  // 눈
  for (final s in [-1.0, 1.0]) {
    final eye = c + Offset(s * r * 0.35, -r * 0.06);
    if (finished || chewing) {
      final arc = Path()
        ..moveTo(eye.dx - r * 0.11, eye.dy + r * 0.03)
        ..quadraticBezierTo(eye.dx, eye.dy - r * 0.12, eye.dx + r * 0.11, eye.dy + r * 0.03);
      canvas.drawPath(
        arc,
        Paint()
          ..color = ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = max(1.5, r * 0.06)
          ..strokeCap = StrokeCap.round,
      );
    } else {
      final dir = lookAt - eye;
      final len = dir.distance;
      final look = len > 0 ? dir / len * (r * 0.04) : Offset.zero;
      final ec = eye + look;
      canvas.drawCircle(ec, r * 0.11, Paint()..color = ink);
      canvas.drawCircle(
        ec + Offset(-r * 0.035, -r * 0.04),
        r * 0.038,
        Paint()..color = Colors.white,
      );
    }
  }

  // 볼터치
  final blush = Paint()
    ..color = const Color(0xFFFF6F91).withValues(alpha: 0.28 + 0.30 * fullness);
  for (final s in [-1.0, 1.0]) {
    canvas.drawOval(
      Rect.fromCenter(center: c + Offset(s * r * 0.58, r * 0.22), width: r * 0.28, height: r * 0.16),
      blush,
    );
  }

  // 코/부리
  if (id == 'penguin') {
    final beak = Path()
      ..moveTo(c.dx - r * 0.12, c.dy + r * 0.20)
      ..lineTo(c.dx, c.dy + r * 0.10)
      ..lineTo(c.dx + r * 0.12, c.dy + r * 0.20)
      ..lineTo(c.dx, c.dy + r * 0.27)
      ..close();
    canvas.drawPath(beak, Paint()..color = const Color(0xFFFFA726));
  } else {
    canvas.drawOval(
      Rect.fromCenter(center: c + Offset(0, r * 0.20), width: r * 0.17, height: r * 0.11),
      Paint()
        ..color = (id == 'bear' || id == 'dog') ? ink : const Color(0xFFFF8A9B),
    );
  }

  // 입
  final m = c + Offset(0, r * 0.44);
  final lineInk = Paint()
    ..color = ink
    ..style = PaintingStyle.stroke
    ..strokeWidth = max(1.4, r * 0.045)
    ..strokeCap = StrokeCap.round;
  if (finished) {
    final smile = Path()
      ..moveTo(m.dx - r * 0.22, m.dy - r * 0.04)
      ..quadraticBezierTo(m.dx, m.dy + r * 0.30, m.dx + r * 0.22, m.dy - r * 0.04)
      ..close();
    canvas.drawPath(smile, Paint()..color = const Color(0xFF9C2740));
  } else if (chewing) {
    final wob = sin(chew * pi * 6) * r * 0.03;
    final p = Path()
      ..moveTo(m.dx - r * 0.12, m.dy + wob)
      ..quadraticBezierTo(m.dx, m.dy - r * 0.05 + wob, m.dx + r * 0.12, m.dy + wob);
    canvas.drawPath(p, lineInk);
  } else if (mouthOpen > 0.06) {
    final rect = Rect.fromCenter(
      center: m + Offset(0, r * 0.06 * mouthOpen),
      width: r * (0.20 + 0.16 * mouthOpen),
      height: r * (0.08 + 0.32 * mouthOpen),
    );
    canvas.drawOval(rect, Paint()..color = const Color(0xFF9C2740));
    canvas.drawCircle(
      Offset(rect.center.dx, rect.bottom - rect.height * 0.22),
      rect.width * 0.28,
      Paint()..color = const Color(0xFFFF8FA3),
    );
  } else {
    canvas.drawArc(
      Rect.fromCenter(center: m + Offset(0, -r * 0.04), width: r * 0.24, height: r * 0.14),
      0,
      pi,
      false,
      lineInk,
    );
  }

  // 입가에 묻은 솜사탕 솜털
  const spots = [Offset(-0.22, 0.52), Offset(0.24, 0.50), Offset(0.0, 0.62)];
  for (var i = 0; i < smudges.length && i < spots.length; i++) {
    final p = c + spots[i] * r;
    canvas.drawCircle(p, r * 0.075, Paint()..color = smudges[i]);
    canvas.drawCircle(
      p + Offset(-r * 0.02, -r * 0.02),
      r * 0.025,
      Paint()..color = Colors.white.withValues(alpha: 0.8),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// French Pastel Boutique Background & Sparkle Overlay Painters
// ─────────────────────────────────────────────────────────────────────────────

class _SweetShopBackgroundPainter extends CustomPainter {
  final double elapsed;

  _SweetShopBackgroundPainter({required this.elapsed});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    const stripeCount = 12;
    final sw = w / stripeCount;
    for (int i = 0; i < stripeCount; i++) {
      if (i.isEven) {
        canvas.drawRect(
          Rect.fromLTWH(i * sw, 0, sw, h),
          Paint()..color = const Color(0xFFFF8AB4).withValues(alpha: 0.055),
        );
      }
    }

    // 상단 프렌치 스캘럽 어닝 & 진주 방울
    for (int i = 0; i < stripeCount; i++) {
      final isPink = i.isEven;
      final awningPath = Path()
        ..moveTo(i * sw, 0)
        ..lineTo((i + 1) * sw, 0)
        ..lineTo((i + 1) * sw, 22)
        ..quadraticBezierTo((i + 0.5) * sw, 36, i * sw, 22)
        ..close();

      canvas.drawPath(
        awningPath.shift(const Offset(0, 2.5)),
        Paint()..color = const Color(0x14880E4F),
      );
      canvas.drawPath(
        awningPath,
        Paint()
          ..color = isPink
              ? const Color(0xFFFF9BBF).withValues(alpha: 0.52)
              : Colors.white.withValues(alpha: 0.88),
      );
      canvas.drawCircle(
        Offset((i + 0.5) * sw, 30),
        2.8,
        Paint()..color = const Color(0xFFE0B253),
      );
    }

    // 좌·우 부드러운 파스텔 구름
    _drawSoftCloud(
      canvas,
      Offset(w * 0.14, h * 0.17 + sin(elapsed * 1.4) * 5),
      72,
      36,
      const Color(0xFFFFF2F7),
    );
    _drawSoftCloud(
      canvas,
      Offset(w * 0.86, h * 0.22 + cos(elapsed * 1.4) * 5),
      66,
      34,
      const Color(0xFFE8F7FF),
    );

    // 하단 파스텔 동화 언덕 2겹
    final hill1 = Path()
      ..moveTo(0, h)
      ..lineTo(0, h - 82)
      ..quadraticBezierTo(w * 0.35, h - 118, w * 0.74, h - 72)
      ..quadraticBezierTo(w * 0.90, h - 52, w, h - 66)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(
      hill1,
      Paint()..color = const Color(0xFFF8BBD0).withValues(alpha: 0.36),
    );

    final hill2 = Path()
      ..moveTo(0, h)
      ..lineTo(0, h - 44)
      ..quadraticBezierTo(w * 0.28, h - 68, w * 0.62, h - 38)
      ..quadraticBezierTo(w * 0.84, h - 22, w, h - 36)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(
      hill2,
      Paint()..color = const Color(0xFFFFF3C4).withValues(alpha: 0.52),
    );
  }

  void _drawSoftCloud(
    Canvas canvas,
    Offset center,
    double w,
    double h,
    Color tint,
  ) {
    final p = Paint()..color = tint.withValues(alpha: 0.9);
    final r = h / 2;
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.drawCircle(Offset(-w * 0.22, 0), r * 0.85, p);
    canvas.drawCircle(Offset(0, -r * 0.25), r * 1.05, p);
    canvas.drawCircle(Offset(w * 0.24, 0), r * 0.80, p);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SweetShopBackgroundPainter oldDelegate) =>
      oldDelegate.elapsed != elapsed;
}

class _SweetSparkleOverlayPainter extends CustomPainter {
  final List<_SweetSparkle> sparkles;

  _SweetSparkleOverlayPainter({required this.sparkles});

  @override
  void paint(Canvas canvas, Size size) {
    for (final s in sparkles) {
      if (s.life <= 0) continue;
      final alpha = s.life.clamp(0.0, 1.0);
      final paint = Paint()..color = s.color.withValues(alpha: alpha);

      canvas.save();
      canvas.translate(s.x, s.y);
      canvas.rotate(s.rotation);

      if (s.kind == 1) {
        final r = s.size * 0.8;
        final hp = Path()
          ..moveTo(0, r * 0.7)
          ..cubicTo(-r * 1.1, r * 0.1, -r * 0.9, -r * 0.8, 0, -r * 0.3)
          ..cubicTo(r * 0.9, -r * 0.8, r * 1.1, r * 0.1, 0, r * 0.7)
          ..close();
        canvas.drawPath(hp, paint);
      } else {
        canvas.drawCircle(Offset.zero, s.size * 0.55, paint);
        canvas.drawCircle(
          Offset(-s.size * 0.16, -s.size * 0.16),
          s.size * 0.2,
          Paint()..color = Colors.white.withValues(alpha: alpha),
        );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _SweetSparkleOverlayPainter oldDelegate) => true;
}
