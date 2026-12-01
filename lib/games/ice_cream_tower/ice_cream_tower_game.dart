import 'dart:async';
import 'dart:math';
import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:rive/rive.dart' hide LinearGradient, RadialGradient;
import '../../core/audio/audio_manager.dart';
import '../../core/theme/kids_theme.dart';
import '../../core/widgets/boutique_game_chrome.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Ice Cream Tower Game — 차곡차곡 아이스크림 타워! (6~7세 척척 도전 놀이)
// 아기자기한 파스텔 젤라또 가게에서 동물 손님의 주문서를 보고
// 바삭한 와플 콘을 움직여 스쿱·시럽·토핑을 차곡차곡 쌓아 서빙하는 3D 밸런스 타이쿤
// ─────────────────────────────────────────────────────────────────────────────

class _IceCreamFlavor {
  final String id;
  final String name;
  final String emoji;
  final Color color;
  final Color lightColor;
  final Color darkColor;
  final Color chipColor;

  const _IceCreamFlavor({
    required this.id,
    required this.name,
    required this.emoji,
    required this.color,
    required this.lightColor,
    required this.darkColor,
    required this.chipColor,
  });
}

class _GelatoCustomer {
  final String id;
  final String name;
  final String emoji;
  final Color badgeColor;

  const _GelatoCustomer({
    required this.id,
    required this.name,
    required this.emoji,
    required this.badgeColor,
  });
}

class _FallingItem {
  final _IceCreamFlavor flavor;
  final bool isTopping;
  final bool isObstacle; // 🧊 차가운 얼음
  final bool isRainbowBonus;
  double normX; // 0.14 ~ 0.86
  double normY; // 0.0 ~ 1.0
  double speed;
  double wobblePhase;

  _FallingItem({
    required this.flavor,
    required this.normX,
    required this.normY,
    required this.speed,
    this.isTopping = false,
    this.isObstacle = false,
    this.isRainbowBonus = false,
    this.wobblePhase = 0.0,
  });
}

class _StackedScoop {
  final _IceCreamFlavor flavor;
  final bool isTopping;
  final bool isPerfect;
  final bool hasSyrup;
  final double offsetX; // 콘 중심 대비 약간 어긋나게 쌓인 오프셋
  double squish; // 착지 순간 말랑하게 눌리는 애니메이션 값

  _StackedScoop({
    required this.flavor,
    required this.offsetX,
    this.isTopping = false,
    this.isPerfect = false,
    this.hasSyrup = false,
    this.squish = 0.28,
  });
}

class _SplashParticle {
  double x; // 0.0 ~ 1.0
  double y; // 0.0 ~ 1.0
  double vx;
  double vy;
  double life; // 1.0 -> 0.0
  final Color color;
  final double radius;

  _SplashParticle({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.color,
    required this.radius,
  }) : life = 1.0;
}

class _FloatingPopup {
  double x;
  double y;
  double life; // 1.0 -> 0.0
  final String text;
  final Color color;

  _FloatingPopup({
    required this.x,
    required this.y,
    required this.text,
    required this.color,
  }) : life = 1.0;
}

class IceCreamTowerGame extends StatefulWidget {
  const IceCreamTowerGame({super.key});

  @override
  State<IceCreamTowerGame> createState() => _IceCreamTowerGameState();
}

class _IceCreamTowerGameState extends State<IceCreamTowerGame>
    with TickerProviderStateMixin {
  static const List<_IceCreamFlavor> _flavors = [
    _IceCreamFlavor(
      id: 'strawberry',
      name: '딸기',
      emoji: '🍓',
      color: Color(0xFFFF6090),
      lightColor: Color(0xFFFCE4EC),
      darkColor: Color(0xFFC2185B),
      chipColor: Color(0xFFAD1457),
    ),
    _IceCreamFlavor(
      id: 'choco',
      name: '초코',
      emoji: '🍫',
      color: Color(0xFF795548),
      lightColor: Color(0xFFD7CCC8),
      darkColor: Color(0xFF3E2723),
      chipColor: Color(0xFF27140E),
    ),
    _IceCreamFlavor(
      id: 'mint',
      name: '민트초코',
      emoji: '🌿',
      color: Color(0xFF26A69A),
      lightColor: Color(0xFFE0F2F1),
      darkColor: Color(0xFF00695C),
      chipColor: Color(0xFF3E2723),
    ),
    _IceCreamFlavor(
      id: 'vanilla',
      name: '바닐라',
      emoji: '🍦',
      color: Color(0xFFFFEE58),
      lightColor: Color(0xFFFFFDE7),
      darkColor: Color(0xFFFBC02D),
      chipColor: Color(0xFFFF8F00),
    ),
    _IceCreamFlavor(
      id: 'mango',
      name: '망고',
      emoji: '🥭',
      color: Color(0xFFFFB300),
      lightColor: Color(0xFFFFF8E1),
      darkColor: Color(0xFFE65100),
      chipColor: Color(0xFFBF360C),
    ),
    _IceCreamFlavor(
      id: 'grape',
      name: '포도',
      emoji: '🍇',
      color: Color(0xFFAB47BC),
      lightColor: Color(0xFFF3E5F5),
      darkColor: Color(0xFF6A1B9A),
      chipColor: Color(0xFF4A148C),
    ),
  ];

  static const _IceCreamFlavor _toppingFlavor = _IceCreamFlavor(
    id: 'topping',
    name: '체리토핑',
    emoji: '🍒',
    color: Color(0xFFFF5252),
    lightColor: Color(0xFFFFCDD2),
    darkColor: Color(0xFFB71C1C),
    chipColor: Color(0xFF880E4F),
  );

  static const _IceCreamFlavor _rainbowFlavor = _IceCreamFlavor(
    id: 'rainbow',
    name: '레인보우',
    emoji: '🌈',
    color: Color(0xFFFF4081),
    lightColor: Color(0xFFFFF59D),
    darkColor: Color(0xFF7C4DFF),
    chipColor: Color(0xFF00E5FF),
  );

  static const _IceCreamFlavor _iceObstacleFlavor = _IceCreamFlavor(
    id: 'ice',
    name: '얼음',
    emoji: '🧊',
    color: Color(0xFF81D4FA),
    lightColor: Color(0xFFE1F5FE),
    darkColor: Color(0xFF0288D1),
    chipColor: Color(0xFF01579B),
  );

  static const List<_GelatoCustomer> _customers = [
    _GelatoCustomer(
      id: 'rabbit',
      name: '토끼 손님',
      emoji: '🐰',
      badgeColor: Color(0xFFFF80AB),
    ),
    _GelatoCustomer(
      id: 'bear',
      name: '곰돌이 손님',
      emoji: '🐻',
      badgeColor: Color(0xFFFFB74D),
    ),
    _GelatoCustomer(
      id: 'penguin',
      name: '펭귄 손님',
      emoji: '🐧',
      badgeColor: Color(0xFF4FC3F7),
    ),
    _GelatoCustomer(
      id: 'dog',
      name: '강아지 손님',
      emoji: '🐶',
      badgeColor: Color(0xFFFFD54F),
    ),
    _GelatoCustomer(
      id: 'cat',
      name: '고양이 손님',
      emoji: '🐱',
      badgeColor: Color(0xFFBA68C8),
    ),
    _GelatoCustomer(
      id: 'unicorn',
      name: '유니콘 손님',
      emoji: '🦄',
      badgeColor: Color(0xFF7E57C2),
    ),
  ];

  late ConfettiController _confettiCtrl;
  late Ticker _gameTicker;

  final Random _rng = Random();
  final List<_FallingItem> _fallingItems = [];
  final List<_StackedScoop> _stackedScoops = [];
  final List<_IceCreamFlavor> _orderRecipe = [];
  final List<_SplashParticle> _particles = [];
  final List<_FloatingPopup> _popups = [];

  int _level = 1;
  int _totalStars = 0;
  int _comboCount = 0;
  bool _showingStageClear = false;

  double _coneX = 0.50; // 0.16 ~ 0.84
  double _moveDir = 0.0;
  double _towerSwayAngle = 0.0;
  double _towerSwayVel = 0.0;
  double _spawnTimer = 0.0;
  double _elapsed = 0.0;
  double _lastDragSoundTime = 0.0;

  // 상단 3D 아이스크림 디스펜서 머신 상태
  double _dispenserX = 0.50;
  double _dispenserTargetX = 0.50;
  double _dispenserSquish = 0.0;
  _IceCreamFlavor _dispenserPreviewFlavor = _flavors[0];

  // 시럽 & 스프링클 부스터 연출
  double _syrupBoostFlash = 0.0;

  // 좌하단 깔끔한 획득 토스트 (플레이 화면을 가리지 않음)
  String? _toastText;
  Timer? _toastTimer;

  String _shibaSpeech = '🎯 표시된 주문 스쿱을 콘으로 차곡차곡 받아봐 멍! 🍦';
  Timer? _shibaTimer;

  _GelatoCustomer get _currentCustomer =>
      _customers[(_level - 1) % _customers.length];

  int get _targetScoopCount => min(3 + (_level ~/ 2), 6);

  _IceCreamFlavor? get _nextRequiredFlavor {
    final idx = _stackedScoops.length;
    if (idx < _orderRecipe.length) {
      return _orderRecipe[idx];
    }
    return _toppingFlavor;
  }

  @override
  void initState() {
    super.initState();
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

    _confettiCtrl = ConfettiController(duration: const Duration(seconds: 2));

    _setupStage(playIntro: true);

    _gameTicker = createTicker((_) {
      const dt = 0.016;
      _elapsed += dt;
      _updateGame(dt);
    })..start();
  }

  @override
  void dispose() {
    _toastTimer?.cancel();
    _shibaTimer?.cancel();
    _gameTicker.dispose();
    _confettiCtrl.dispose();
    super.dispose();
  }

  void _setupStage({bool playIntro = false}) {
    _fallingItems.clear();
    _stackedScoops.clear();
    _orderRecipe.clear();
    _particles.clear();
    _popups.clear();
    _showingStageClear = false;
    _comboCount = 0;
    _coneX = 0.50;
    _towerSwayAngle = 0.0;
    _towerSwayVel = 0.0;
    _spawnTimer = 0.35;
    _dispenserX = 0.50;
    _dispenserTargetX = 0.50;
    _dispenserSquish = 0.0;

    final count = _targetScoopCount;
    for (int i = 0; i < count; i++) {
      _orderRecipe.add(_flavors[_rng.nextInt(_flavors.length)]);
    }

    final first = _orderRecipe.first;
    _dispenserPreviewFlavor = first;
    _shibaSpeech =
        '${_currentCustomer.emoji} ${_currentCustomer.name} 주문! 1층은 ${first.emoji}${first.name} 맛이야 멍!';

    setState(() {});

    if (playIntro) {
      Future.delayed(const Duration(milliseconds: 350), () {
        if (mounted) {
          AudioManager.instance.playVoice('audio/voice_ice_intro.wav');
        }
      });
    } else {
      Future.delayed(const Duration(milliseconds: 220), () {
        if (mounted) {
          AudioManager.instance.playVoice('audio/voice_ice_order.wav');
        }
      });
    }
  }

  void _spawnNextFallingItem() {
    final needed = _nextRequiredFlavor;
    final needToppingNow = _stackedScoops.length >= _orderRecipe.length;

    final roll = _rng.nextDouble();
    final x = (0.18 + _rng.nextDouble() * 0.64).clamp(0.18, 0.82);
    final baseSpeed = (0.31 + _level * 0.022).clamp(0.31, 0.50);

    _dispenserTargetX = x;
    _dispenserX = x;
    _dispenserSquish = 0.35;
    AudioManager.instance.playIceCreamDispenserPop();

    if (needToppingNow) {
      _dispenserPreviewFlavor = _toppingFlavor;
      _fallingItems.add(
        _FallingItem(
          flavor: _toppingFlavor,
          normX: x,
          normY: 0.13,
          speed: baseSpeed,
          isTopping: true,
          wobblePhase: _rng.nextDouble() * pi,
        ),
      );
      return;
    }

    if (roll < 0.64 && needed != null) {
      _dispenserPreviewFlavor = needed;
      _fallingItems.add(
        _FallingItem(
          flavor: needed,
          normX: x,
          normY: 0.13,
          speed: baseSpeed,
          wobblePhase: _rng.nextDouble() * pi,
        ),
      );
    } else if (roll < 0.78) {
      _dispenserPreviewFlavor = _rainbowFlavor;
      _fallingItems.add(
        _FallingItem(
          flavor: _rainbowFlavor,
          normX: x,
          normY: 0.13,
          speed: baseSpeed * 1.04,
          isRainbowBonus: true,
          wobblePhase: _rng.nextDouble() * pi,
        ),
      );
    } else if (roll < 0.89 || _level == 1) {
      final randomFl = _flavors[_rng.nextInt(_flavors.length)];
      _dispenserPreviewFlavor = randomFl;
      _fallingItems.add(
        _FallingItem(
          flavor: randomFl,
          normX: x,
          normY: 0.13,
          speed: baseSpeed,
          wobblePhase: _rng.nextDouble() * pi,
        ),
      );
    } else {
      _dispenserPreviewFlavor = _iceObstacleFlavor;
      _fallingItems.add(
        _FallingItem(
          flavor: _iceObstacleFlavor,
          normX: x,
          normY: 0.13,
          speed: baseSpeed * 1.06,
          isObstacle: true,
          wobblePhase: _rng.nextDouble() * pi,
        ),
      );
    }
  }

  void _spawnSplashParticles({
    required double normX,
    required double normY,
    required Color color,
    int count = 14,
  }) {
    for (int i = 0; i < count; i++) {
      final angle = (i / count) * 2 * pi + _rng.nextDouble() * 0.4;
      final spd = 0.15 + _rng.nextDouble() * 0.35;
      _particles.add(
        _SplashParticle(
          x: normX,
          y: normY,
          vx: cos(angle) * spd,
          vy: sin(angle) * spd - 0.18,
          color: i.isEven ? color : const Color(0xFFFFD54F),
          radius: 3.0 + _rng.nextDouble() * 3.5,
        ),
      );
    }
  }

  void _updateGame(double dt) {
    if (_showingStageClear) return;

    // 1. 콘 좌우 이동 및 타워 관성 흔들림 물리
    if (_moveDir != 0) {
      final prevX = _coneX;
      _coneX = (_coneX + _moveDir * 0.56 * dt).clamp(0.16, 0.84);
      final dx = _coneX - prevX;
      _towerSwayVel -= dx * 16.0;
    }

    _towerSwayVel += (-18.0 * _towerSwayAngle) * dt;
    _towerSwayVel *= 0.88;
    _towerSwayAngle = (_towerSwayAngle + _towerSwayVel * dt).clamp(-0.24, 0.24);

    // 2. 디스펜서 노즐 반동 및 시럽 부스트 플래시 복원
    if (_dispenserSquish > 0.002) {
      _dispenserSquish *= 0.82;
    }
    if (_syrupBoostFlash > 0.005) {
      _syrupBoostFlash *= 0.88;
    }
    _dispenserX += (_dispenserTargetX - _dispenserX) * 0.18;

    // 3. 쌓인 스쿱 말랑 눌림 복원
    for (final s in _stackedScoops) {
      if (s.squish > 0.002) {
        s.squish *= 0.84;
      }
    }

    // 4. 크림 스플래시 파티클 & 플로팅 팝업 업데이트
    for (final p in _particles) {
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      p.vy += 0.75 * dt; // 중력
      p.life -= dt * 1.65;
    }
    _particles.removeWhere((p) => p.life <= 0);

    for (final pop in _popups) {
      pop.y -= 0.11 * dt;
      pop.life -= dt * 1.25;
    }
    _popups.removeWhere((pop) => pop.life <= 0);

    // 5. 스폰 타이머
    _spawnTimer -= dt;
    if (_spawnTimer <= 0) {
      _spawnTimer = (1.15 - _level * 0.04).clamp(0.75, 1.15);
      _spawnNextFallingItem();
    }

    // 6. 현재 타워 꼭대기 착지 Y좌표 계산
    final stackTopNormY = (0.74 - _stackedScoops.length * 0.074).clamp(
      0.26,
      0.74,
    );

    final toRemove = <_FallingItem>[];
    for (final item in _fallingItems) {
      item.normY += item.speed * dt;

      // 타워 꼭대기와 충돌 검사
      final dy = (item.normY - stackTopNormY).abs();
      final topX =
          _coneX + sin(_towerSwayAngle) * (_stackedScoops.length * 0.015);
      final dx = (item.normX - topX).abs();

      if (dy < 0.056 && dx < 0.108) {
        toRemove.add(item);
        _onItemCaught(item, item.normX - topX, topX, stackTopNormY);
      } else if (item.normY > 0.94) {
        toRemove.add(item);
      }
    }
    _fallingItems.removeWhere((e) => toRemove.contains(e));

    if (mounted) setState(() {});
  }

  void _onItemCaught(
    _FallingItem item,
    double relOffsetX,
    double catchNormX,
    double catchNormY,
  ) {
    if (item.isObstacle) {
      HapticFeedback.lightImpact();
      AudioManager.instance.playIceCreamObstacleHit();
      _comboCount = 0;
      _towerSwayVel += (_rng.nextBool() ? 1 : -1) * 1.6;
      _spawnSplashParticles(
        normX: catchNormX,
        normY: catchNormY,
        color: const Color(0xFF81D4FA),
        count: 12,
      );
      _popups.add(
        _FloatingPopup(
          x: catchNormX,
          y: catchNormY - 0.04,
          text: '🧊 앗 차가워!',
          color: const Color(0xFF0277BD),
        ),
      );
      _setShibaSpeech('🥶 앗! 차가운 얼음이야! 얼음은 살짝 피해봐 멍!', celebrate: false);
      _showCleanToast('🧊 앗, 차가운 얼음!');
      return;
    }

    HapticFeedback.mediumImpact();
    final needed = _nextRequiredFlavor;
    final isExactOrder =
        item.isRainbowBonus || item.isTopping || (needed?.id == item.flavor.id);
    final isPerfectCenter = relOffsetX.abs() < 0.032;

    if (isExactOrder) {
      _comboCount++;
    } else {
      _comboCount = 1;
    }

    final starGain = (isExactOrder ? 2 : 1) + (isPerfectCenter ? 1 : 0);

    setState(() {
      _stackedScoops.add(
        _StackedScoop(
          flavor: item.flavor,
          offsetX: (relOffsetX * 0.42).clamp(-0.035, 0.035),
          isTopping: item.isTopping,
          isPerfect: isPerfectCenter,
          hasSyrup: item.isRainbowBonus || isPerfectCenter,
          squish: 0.30,
        ),
      );
      _towerSwayVel += relOffsetX * 7.8;
      _totalStars += starGain;
    });

    _spawnSplashParticles(
      normX: catchNormX,
      normY: catchNormY,
      color: item.flavor.color,
      count: isPerfectCenter ? 20 : 12,
    );

    _popups.add(
      _FloatingPopup(
        x: catchNormX,
        y: catchNormY - 0.05,
        text: item.isRainbowBonus
            ? '🌈 레인보우! ⭐+$starGain'
            : isPerfectCenter
            ? '👑 PERFECT! ⭐+$starGain'
            : '${item.flavor.emoji} 쫀득! ⭐+$starGain',
        color: isPerfectCenter
            ? const Color(0xFFD81B60)
            : const Color(0xFF00695C),
      ),
    );

    AudioManager.instance.playIceCreamScoopCatch(
      flavorId: item.flavor.id,
      stackCount: _stackedScoops.length,
      isTopping: item.isTopping,
      isExactOrder: isExactOrder,
      isPerfectCenter: isPerfectCenter,
      isRainbowBonus: item.isRainbowBonus,
      customerAnimalId: _currentCustomer.id,
    );

    _showCleanToast(
      '${item.flavor.emoji} ${item.flavor.name} ${item.isTopping ? "완성!" : "${_stackedScoops.length}단!"} ${isPerfectCenter ? "👑퍼펙트" : ""} ⭐+$starGain',
    );

    // 체리 토핑까지 올렸거나 목표 단수+1 도달 시 스테이지 클리어!
    if (item.isTopping || _stackedScoops.length > _orderRecipe.length) {
      _confettiCtrl.play();
      HapticFeedback.heavyImpact();
      AudioManager.instance.playIceCreamBellFinish();
      _setShibaSpeech(
        '🔔 띵동! ${_currentCustomer.emoji} ${_currentCustomer.name}의 ${_orderRecipe.length}단 아이스크림 완성! 최고야 멍!',
        celebrate: true,
      );
      Future.delayed(const Duration(milliseconds: 950), () {
        if (mounted) {
          setState(() => _showingStageClear = true);
        }
      });
    } else {
      final next = _nextRequiredFlavor;
      if (next != null) {
        _setShibaSpeech(
          isPerfectCenter
              ? '👑 와우 정중앙 퍼펙트! 다음은 ${next.emoji} ${next.name} 차례야 멍!'
              : '철썩! 맛있겠다! 다음은 ${next.emoji} ${next.name} 받아봐 멍! 🎯',
          celebrate: true,
        );
      }
    }
  }

  /// 🍫 시럽 & 스프링클 톡톡 버튼: 현재 쌓인 타워에 초코/딸기 시럽을 뿌려주고 흔들림을 안정화!
  void _onSyrupSprinkleBoost() {
    HapticFeedback.mediumImpact();
    AudioManager.instance.playIceCreamSyrupDrizzle(speak: true);

    setState(() {
      _syrupBoostFlash = 1.0;
      _towerSwayAngle *= 0.25;
      _towerSwayVel = 0.0;
      _totalStars += 1;

      for (int i = 0; i < _stackedScoops.length; i++) {
        final old = _stackedScoops[i];
        _stackedScoops[i] = _StackedScoop(
          flavor: old.flavor,
          offsetX: old.offsetX * 0.5, // 중심 정렬 보정!
          isTopping: old.isTopping,
          isPerfect: true,
          hasSyrup: true,
          squish: 0.22,
        );
      }
    });

    final topY = (0.74 - _stackedScoops.length * 0.074).clamp(0.28, 0.72);
    _spawnSplashParticles(
      normX: _coneX,
      normY: topY,
      color: const Color(0xFFFF4081),
      count: 22,
    );
    _popups.add(
      _FloatingPopup(
        x: _coneX,
        y: topY - 0.05,
        text: '🍯 달콤 시럽 톡톡! ⭐+1',
        color: const Color(0xFFD81B60),
      ),
    );
    _showCleanToast('🍯 달콤한 시럽 & 스프링클 톡톡! 타워 균형 안정! ⭐+1');
  }

  void _showCleanToast(String text) {
    _toastTimer?.cancel();
    setState(() => _toastText = text);
    _toastTimer = Timer(const Duration(milliseconds: 1400), () {
      if (mounted) setState(() => _toastText = null);
    });
  }

  void _setShibaSpeech(String text, {required bool celebrate}) {
    _shibaTimer?.cancel();
    setState(() {
      _shibaSpeech = text;
    });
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
              colors: [Color(0xFFD4F5F5), Color(0xFFFFEEF4), Color(0xFFFFF6D6)],
            ),
          ),
          child: Stack(
            children: [
              // 1. 아기자기한 파스텔 젤라또 가게 & 거리 풍경 배경
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: _IceCreamParlorBackgroundPainter(
                      elapsed: _elapsed,
                    ),
                  ),
                ),
              ),

              // 2. 메인 레이아웃
              SafeArea(
                child: Column(
                  children: [
                    _buildHeader(context),
                    const SizedBox(height: 4),
                    _buildMascotAndOrderStrip(),
                    const SizedBox(height: 6),

                    // 메인 아이스크림 캐치 스테이지
                    Expanded(child: Center(child: _buildCatchArena())),

                    const SizedBox(height: 8),

                    // 하단 좌우 컨트롤 & 시럽 토핑 & 주문 안내 바
                    _buildControlBar(),
                    const SizedBox(height: 8),
                  ],
                ),
              ),

              Align(
                alignment: Alignment.topCenter,
                child: ConfettiWidget(
                  confettiController: _confettiCtrl,
                  blastDirectionality: BlastDirectionality.explosive,
                  shouldLoop: false,
                  numberOfParticles: 40,
                ),
              ),

              if (_showingStageClear) _buildStageClearOverlay(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return BoutiqueTopBar(
      title: '아이스크림 타워',
      emoji: '🍨',
      accentColor: const Color(0xFFD81B60),
      titleColor: const Color(0xFF7B2148),
      onBack: () => Navigator.of(context).pop(),
      trailing: [
        BoutiqueStatPill(
          emoji: '⭐',
          label: '$_totalStars',
          bgColor: const Color(0xFFFFFBF0),
          textColor: const Color(0xFFB76E00),
          borderColor: const Color(0xFFFFD54F),
        ),
        BoutiqueStatPill(
          label: '$_level단계',
          bgColor: const Color(0xFFFFF0F6),
          textColor: const Color(0xFFD81B60),
          borderColor: const Color(0xFFF48FB1),
        ),
      ],
    );
  }

  Widget _buildMascotAndOrderStrip() {
    final customer = _currentCustomer;
    return BoutiqueSubStrip(
      accentColor: const Color(0xFFF48FB1),
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      child: Row(
        children: [
          GestureDetector(
            onTap: () {
              AudioManager.instance.playIceCreamBellFinish();
            },
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: customer.badgeColor.withValues(alpha: 0.22),
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Text(customer.emoji, style: const TextStyle(fontSize: 20)),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _shibaSpeech,
              style: GoogleFonts.jua(
                fontSize: 12,
                color: BoutiquePalette.cocoa,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 6),
          // 컴팩트 주문서 티켓 (터치하면 주문 음성!)
          GestureDetector(
            onTap: () {
              final next = _nextRequiredFlavor;
              if (next != null) {
                if (next.id == 'topping') {
                  AudioManager.instance.playVoice(
                    'audio/voice_ice_topping.wav',
                  );
                } else {
                  AudioManager.instance.playVoice(
                    'audio/voice_ice_${next.id}.wav',
                  );
                }
              }
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF8E6),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: const Color(0xFFFFCC80),
                  width: 1.2,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ...List.generate(_orderRecipe.length, (idx) {
                    final fl = _orderRecipe[idx];
                    final isDone = idx < _stackedScoops.length;
                    final isCurrent = idx == _stackedScoops.length;
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 1),
                      child: Container(
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          color: isCurrent
                              ? const Color(0xFFFFD54F)
                              : Colors.transparent,
                          shape: BoxShape.circle,
                        ),
                        child: Opacity(
                          opacity: isDone ? 0.30 : 1.0,
                          child: Text(
                            fl.emoji,
                            style: TextStyle(fontSize: isCurrent ? 15 : 12.5),
                          ),
                        ),
                      ),
                    );
                  }),
                  const Text('🍒', style: TextStyle(fontSize: 12.5)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCatchArena() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxW = min(constraints.maxWidth - 22, 425.0);
        final maxH = min(constraints.maxHeight, 445.0);

        return GestureDetector(
          onHorizontalDragUpdate: (details) {
            setState(() {
              final deltaNorm = details.delta.dx / maxW;
              _coneX = (_coneX + deltaNorm).clamp(0.16, 0.84);
              _towerSwayVel = (_towerSwayVel - deltaNorm * 12.0).clamp(
                -1.6,
                1.6,
              );
            });
            if (_elapsed - _lastDragSoundTime > 0.22 &&
                details.delta.dx.abs() > 2.5) {
              _lastDragSoundTime = _elapsed;
              AudioManager.instance.playIceCreamConeMove();
            }
          },
          child: Container(
            width: maxW,
            height: maxH,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFFFFFBFD),
                  Color(0xFFF0FBF9),
                  Color(0xFFFFF5E4),
                ],
              ),
              borderRadius: BorderRadius.circular(34),
              border: Border.all(color: const Color(0xFFFF80AB), width: 5.5),
              boxShadow: const [
                BoxShadow(
                  color: Color(0xFFD81B60),
                  offset: Offset(0, 6),
                  blurRadius: 0,
                ),
                BoxShadow(
                  color: Color(0x28880E4F),
                  offset: Offset(0, 14),
                  blurRadius: 22,
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(28),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  CustomPaint(
                    painter: _IceCreamTowerScenePainter(
                      coneX: _coneX,
                      towerSwayAngle: _towerSwayAngle,
                      fallingItems: _fallingItems,
                      stackedScoops: _stackedScoops,
                      particles: _particles,
                      popups: _popups,
                      nextRequiredFlavor: _nextRequiredFlavor,
                      dispenserX: _dispenserX,
                      dispenserSquish: _dispenserSquish,
                      dispenserPreviewFlavor: _dispenserPreviewFlavor,
                      customer: _currentCustomer,
                      syrupBoostFlash: _syrupBoostFlash,
                      comboCount: _comboCount,
                      elapsed: _elapsed,
                    ),
                  ),

                  // 우상단 달콤 시럽 & 스프링클 부스터 버튼
                  Positioned(
                    top: 38,
                    right: 10,
                    child: GestureDetector(
                      onTap: _onSyrupSprinkleBoost,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFFFF80AB), Color(0xFFF50057)],
                          ),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: Colors.white, width: 2),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x33D81B60),
                              offset: Offset(0, 3),
                              blurRadius: 6,
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text('🍯', style: TextStyle(fontSize: 14)),
                            const SizedBox(width: 4),
                            Text(
                              '시럽 톡톡!',
                              style: GoogleFonts.jua(
                                fontSize: 11.5,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  // 좌하단 컴팩트 토스트 (타워와 떨어지는 스쿱을 가리지 않음!)
                  if (_toastText != null)
                    Positioned(
                      bottom: 10,
                      left: 10,
                      child: IgnorePointer(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(
                              0xFFFFF59D,
                            ).withValues(alpha: 0.96),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: const Color(0xFFFF8F00),
                              width: 2,
                            ),
                          ),
                          child: Text(
                            _toastText!,
                            style: GoogleFonts.jua(
                              fontSize: 12.5,
                              color: const Color(0xFF4E342E),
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

  Widget _buildControlBar() {
    final next = _nextRequiredFlavor;

    return BoutiqueBottomDock(
      accentColor: const Color(0xFFF48FB1),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: Row(
        children: [
          GestureDetector(
            onTapDown: (_) {
              HapticFeedback.selectionClick();
              AudioManager.instance.playIceCreamConeMove();
              setState(() {
                _moveDir = -1.0;
                _coneX = (_coneX - 0.07).clamp(0.16, 0.84);
                _towerSwayVel = 0.5;
              });
            },
            onTapUp: (_) => setState(() => _moveDir = 0.0),
            onTapCancel: () => setState(() => _moveDir = 0.0),
            child: _buildMoveButton(Icons.chevron_left_rounded),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: GestureDetector(
              onTap: _onSyrupSprinkleBoost,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  vertical: 9,
                  horizontal: 10,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF5F8),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: const Color(0xFFF48FB1).withValues(alpha: 0.45),
                    width: 1.3,
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      next?.emoji ?? '🍒',
                      style: const TextStyle(fontSize: 18),
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        '${next?.name ?? "체리토핑"} (${_stackedScoops.length}/${_orderRecipe.length + 1}단)',
                        style: GoogleFonts.jua(
                          fontSize: 13.5,
                          color: const Color(0xFF880E4F),
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTapDown: (_) {
              HapticFeedback.selectionClick();
              AudioManager.instance.playIceCreamConeMove();
              setState(() {
                _moveDir = 1.0;
                _coneX = (_coneX + 0.07).clamp(0.16, 0.84);
                _towerSwayVel = -0.5;
              });
            },
            onTapUp: (_) => setState(() => _moveDir = 0.0),
            onTapCancel: () => setState(() => _moveDir = 0.0),
            child: _buildMoveButton(Icons.chevron_right_rounded),
          ),
        ],
      ),
    );
  }

  Widget _buildMoveButton(IconData icon) {
    return Container(
      width: 46,
      height: 46,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFF8BB5), Color(0xFFE91E63)],
        ),
        boxShadow: [
          BoxShadow(
            color: Color(0x2AE91E63),
            offset: Offset(0, 3),
            blurRadius: 8,
          ),
        ],
      ),
      child: Icon(icon, color: Colors.white, size: 28),
    );
  }

  Widget _buildStageClearOverlay() {
    return Positioned.fill(
      child: _CustomerFeedingScene(
        key: ValueKey('feed_$_level'),
        customer: _currentCustomer,
        scoops: List.of(_stackedScoops),
        level: _level,
        totalStars: _totalStars,
        onStarsEarned: (n) => setState(() => _totalStars += n),
        onNext: () {
          setState(() => _level++);
          _setupStage();
        },
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// 3D Gelato Parlor Interior, Dispenser Nozzle, Customer Booth & Swaying Tower
// ─────────────────────────────────────────────────────────────────────────────

class _IceCreamTowerScenePainter extends CustomPainter {
  final double coneX;
  final double towerSwayAngle;
  final List<_FallingItem> fallingItems;
  final List<_StackedScoop> stackedScoops;
  final List<_SplashParticle> particles;
  final List<_FloatingPopup> popups;
  final _IceCreamFlavor? nextRequiredFlavor;
  final double dispenserX;
  final double dispenserSquish;
  final _IceCreamFlavor dispenserPreviewFlavor;
  final _GelatoCustomer customer;
  final double syrupBoostFlash;
  final int comboCount;
  final double elapsed;

  _IceCreamTowerScenePainter({
    required this.coneX,
    required this.towerSwayAngle,
    required this.fallingItems,
    required this.stackedScoops,
    required this.particles,
    required this.popups,
    required this.nextRequiredFlavor,
    required this.dispenserX,
    required this.dispenserSquish,
    required this.dispenserPreviewFlavor,
    required this.customer,
    required this.syrupBoostFlash,
    required this.comboCount,
    required this.elapsed,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // 1. 아기자기한 젤라또 가게 실내 배경 (아치형 창문, 파스텔 가랜드, 진열장, 손님 창구)
    _drawGelatoShopInterior(canvas, w, h);

    // 2. 천장 레일 & 3D 황동/민트 아이스크림 디스펜서 머신 노즐
    _drawCeilingDispenser(canvas, w, h);

    // 3. 위에서 떨어지는 스쿱 & 토핑 & 얼음 렌더링
    for (final item in fallingItems) {
      final ix = w * item.normX + sin(elapsed * 4.0 + item.wobblePhase) * 4.0;
      final iy = h * item.normY;
      final isRecommended =
          !item.isObstacle &&
          (item.isRainbowBonus ||
              item.isTopping ||
              item.flavor.id == nextRequiredFlavor?.id);

      // 받아야 할 스쿱이 떨어질 위치를 점선 + 그림자로 살짝 안내
      if (isRecommended) {
        final stackTopY = h * 0.77 - 16 - stackedScoops.length * 29.0 - 22;
        if (stackTopY > iy + 30) {
          final guidePaint = Paint()
            ..color = const Color(0xFFFFB300).withValues(alpha: 0.35)
            ..strokeWidth = 2.5
            ..strokeCap = StrokeCap.round;
          for (double gy = iy + 30; gy < stackTopY; gy += 12) {
            canvas.drawLine(
              Offset(ix, gy),
              Offset(ix, min(gy + 5, stackTopY)),
              guidePaint,
            );
          }
          canvas.drawOval(
            Rect.fromCenter(
              center: Offset(ix, stackTopY),
              width: 34,
              height: 9,
            ),
            Paint()..color = const Color(0x33FF8F00),
          );
        }
      }

      canvas.save();
      canvas.translate(ix, iy);

      if (isRecommended) {
        canvas.drawCircle(
          Offset.zero,
          31,
          Paint()
            ..color = const Color(0xFFFFCA28).withValues(alpha: 0.45)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
        );
      }

      _draw3DScoopBall(
        canvas,
        radius: 23,
        flavor: item.flavor,
        isTopping: item.isTopping,
        isObstacle: item.isObstacle,
        hasSyrup: item.isRainbowBonus,
        hasFace: !item.isObstacle,
      );

      if (isRecommended) {
        final badgeTp = TextPainter(
          text: TextSpan(
            text: item.isRainbowBonus ? '🌈보너스!' : '🎯순서!',
            style: GoogleFonts.jua(
              fontSize: 10.5,
              color: const Color(0xFFD81B60),
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        badgeTp.paint(canvas, Offset(-badgeTp.width / 2, -36));
      }

      canvas.restore();
    }

    // 4. 바삭한 3D 격자 와플 콘 & 차곡차곡 쌓인 아이스크림 타워
    final cx = w * coneX;
    final coneTopY = h * 0.77;

    // 4-A. 콘 아래 핑크/골드 페이퍼 홀더 슬리브 & 와플 콘 본체
    final conePath = Path()
      ..moveTo(cx - 29, coneTopY)
      ..lineTo(cx + 29, coneTopY)
      ..lineTo(cx, h * 0.96)
      ..close();
    canvas.drawPath(
      conePath,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFFE8BE74), Color(0xFFC99549), Color(0xFFA6783D)],
        ).createShader(Rect.fromLTRB(cx - 29, coneTopY, cx + 29, h * 0.96)),
    );

    // 와플 격자 무늬
    canvas.save();
    canvas.clipPath(conePath);
    final waffleGridPaint = Paint()
      ..color = const Color(0xFF6D4C41).withValues(alpha: 0.36)
      ..strokeWidth = 1.5;
    for (int i = -4; i <= 4; i++) {
      canvas.drawLine(
        Offset(cx + i * 10 - 15, coneTopY),
        Offset(cx + i * 10 + 15, h * 0.96),
        waffleGridPaint,
      );
      canvas.drawLine(
        Offset(cx + i * 10 + 15, coneTopY),
        Offset(cx + i * 10 - 15, h * 0.96),
        waffleGridPaint,
      );
    }

    // 귀여운 스트라이프 종이 콘 홀더
    final sleevePath = Path()
      ..moveTo(cx - 19, coneTopY + (h * 0.19) * 0.34)
      ..lineTo(cx + 19, coneTopY + (h * 0.19) * 0.34)
      ..lineTo(cx + 7, coneTopY + (h * 0.19) * 0.76)
      ..lineTo(cx - 7, coneTopY + (h * 0.19) * 0.76)
      ..close();
    canvas.drawPath(sleevePath, Paint()..color = const Color(0xFFFF80AB));
    canvas.restore();

    // 와플 콘 상단 림 + 화이트 초코 스프링클 테두리
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx, coneTopY), width: 62, height: 11),
        const Radius.circular(5.5),
      ),
      Paint()..color = const Color(0xFFD7A86E),
    );

    // 4-B. 차곡차곡 쌓인 아이스크림 스쿱 타워 (높이 올라갈수록 흔들림 적용)
    for (int i = 0; i < stackedScoops.length; i++) {
      final sc = stackedScoops[i];
      final levelFactor = (i + 1).toDouble();
      final swayX = sin(towerSwayAngle) * (levelFactor * 8.5);
      final sx = cx + sc.offsetX * w + swayX;
      final sy = coneTopY - 16 - (i * 29.0);

      canvas.save();
      canvas.translate(sx, sy);
      canvas.rotate(towerSwayAngle * 0.35);
      canvas.scale(1.0 + sc.squish, 1.0 - sc.squish * 0.65);

      _draw3DScoopBall(
        canvas,
        radius: sc.isTopping ? 18 : 25,
        flavor: sc.flavor,
        isTopping: sc.isTopping,
        isObstacle: false,
        hasSyrup: sc.hasSyrup,
        hasFace: i == stackedScoops.length - 1,
      );

      // 양옆에 바삭한 웨하스 롤 스틱 데코 (맨 위 스쿱에 장식)
      if (i == stackedScoops.length - 1 && !sc.isTopping) {
        final waferPaint = Paint()..color = const Color(0xFFD7A86E);
        canvas.save();
        canvas.translate(18, -14);
        canvas.rotate(0.45);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(-3, -12, 6, 18),
            const Radius.circular(3),
          ),
          waferPaint,
        );
        canvas.restore();
      }

      canvas.restore();
    }

    // 5. 크림 스플래시 & 스프링클 파티클 렌더링
    for (final p in particles) {
      final alpha = p.life.clamp(0.0, 1.0);
      canvas.drawCircle(
        Offset(p.x * w, p.y * h),
        p.radius * alpha,
        Paint()..color = p.color.withValues(alpha: alpha),
      );
    }

    // 6. 플로팅 텍스트 팝업 ("👑 PERFECT!", "🍓 쫀득!")
    for (final pop in popups) {
      final alpha = pop.life.clamp(0.0, 1.0);
      final tp = TextPainter(
        text: TextSpan(
          text: pop.text,
          style: GoogleFonts.jua(
            fontSize: 13.5,
            color: pop.color.withValues(alpha: alpha),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(pop.x * w - tp.width / 2, pop.y * h));
    }
  }

  void _drawGelatoShopInterior(Canvas canvas, double w, double h) {
    // 1. 파스텔 스트라이프 벽지 (은은한 핑크/크림 세로 스트라이프)
    const wallStripes = 11;
    final sw = w / wallStripes;
    for (int i = 0; i < wallStripes; i++) {
      if (i.isEven) {
        canvas.drawRect(
          Rect.fromLTWH(i * sw, 0, sw, h * 0.78),
          Paint()..color = const Color(0x14FF80AB),
        );
      }
    }

    // 2. 아치형 파리의 젤라또 가게 창문 & 바깥 풍경 (구름, 열기구)
    final winRect = Rect.fromCenter(
      center: Offset(w * 0.25, h * 0.34),
      width: 92,
      height: 115,
    );
    final winRRect = RRect.fromRectAndCorners(
      winRect,
      topLeft: const Radius.circular(46),
      topRight: const Radius.circular(46),
      bottomLeft: const Radius.circular(12),
      bottomRight: const Radius.circular(12),
    );
    canvas.drawRRect(
      winRRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFB3E5FC), Color(0xFFE1F5FE)],
        ).createShader(winRect),
    );
    // 창문 안 둥실둥실 구름
    final cloudX = winRect.left + 26 + sin(elapsed * 0.7) * 8;
    canvas.drawCircle(
      Offset(cloudX, winRect.top + 38),
      12,
      Paint()..color = Colors.white.withValues(alpha: 0.85),
    );
    canvas.drawCircle(
      Offset(cloudX + 11, winRect.top + 40),
      10,
      Paint()..color = Colors.white.withValues(alpha: 0.85),
    );
    // 창틀 프레임
    canvas.drawRRect(
      winRRect,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );

    // 3. 우측 동물 손님 주문 부스 ("GELATO ORDER" 창구)
    final boothCenter = Offset(w * 0.78, h * 0.36);
    final boothRect = Rect.fromCenter(
      center: boothCenter,
      width: 92,
      height: 102,
    );
    final boothRRect = RRect.fromRectAndRadius(
      boothRect,
      const Radius.circular(20),
    );
    canvas.drawRRect(
      boothRRect,
      Paint()..color = const Color(0xFFFFF8E1).withValues(alpha: 0.92),
    );
    canvas.drawRRect(
      boothRRect,
      Paint()
        ..color = const Color(0xFFFFB74D)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );

    // 손님 캐릭터가 들썩이며 기대하는 모션
    final bounceY = sin(elapsed * 4.2) * 3.0;
    final custTp = TextPainter(
      text: TextSpan(
        text: customer.emoji,
        style: const TextStyle(fontSize: 34),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    custTp.paint(
      canvas,
      Offset(boothCenter.dx - custTp.width / 2, boothCenter.dy - 24 + bounceY),
    );

    final labelTp = TextPainter(
      text: TextSpan(
        text: '${customer.name} 💗',
        style: GoogleFonts.jua(fontSize: 10.5, color: const Color(0xFF880E4F)),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    labelTp.paint(
      canvas,
      Offset(boothCenter.dx - labelTp.width / 2, boothRect.bottom - 20),
    );

    // 4. 하단 체커보드 타일 바닥 & 대리석 젤라또 쇼케이스 카운터
    final counterTop = h * 0.78;
    canvas.drawRect(
      Rect.fromLTWH(0, counterTop, w, h - counterTop),
      Paint()..color = const Color(0xFFFFF0F5),
    );

    // 파스텔 민트/화이트 체커보드 타일
    const cols = 10;
    final tileW = w / cols;
    final tileH = (h - counterTop) / 2;
    for (int r = 0; r < 2; r++) {
      for (int c = 0; c < cols; c++) {
        if ((r + c).isEven) {
          canvas.drawRect(
            Rect.fromLTWH(c * tileW, counterTop + r * tileH, tileW, tileH),
            Paint()..color = const Color(0x284DB6AC),
          );
        }
      }
    }
    // 카운터 상단 골드/민트 몰딩 라인
    canvas.drawLine(
      Offset(0, counterTop),
      Offset(w, counterTop),
      Paint()
        ..color = const Color(0xFF80CBC4)
        ..strokeWidth = 3,
    );

    // 5. 상단 민트/핑크 스캘럽 어닝(차양) & 반짝이는 전구 가랜드
    const stripeCount = 9;
    final aw = w / stripeCount;
    for (int i = 0; i < stripeCount; i++) {
      final c = i.isEven
          ? const Color(0xFF4DB6AC).withValues(alpha: 0.85)
          : const Color(0xFFFF80AB).withValues(alpha: 0.85);
      final path = Path()
        ..moveTo(i * aw, 0)
        ..lineTo((i + 1) * aw, 0)
        ..lineTo((i + 1) * aw, 22)
        ..quadraticBezierTo((i + 0.5) * aw, 35, i * aw, 22)
        ..close();
      canvas.drawPath(path, Paint()..color = c);

      // 어닝 아래 반짝이는 웜화이트/골드 꼬마전구
      final glowOn = ((i + (elapsed * 3).floor()) % 2 == 0);
      canvas.drawCircle(
        Offset((i + 0.5) * aw, 29),
        glowOn ? 4.2 : 3.2,
        Paint()
          ..color = glowOn
              ? const Color(0xFFFFF59D)
              : const Color(0xFFFFCC80).withValues(alpha: 0.7),
      );
    }
  }

  void _drawCeilingDispenser(Canvas canvas, double w, double h) {
    final dx = w * dispenserX;
    const railY = 34.0;

    // 수평 황동 레일
    canvas.drawLine(
      const Offset(24, railY),
      Offset(w - 24, railY),
      Paint()
        ..color = const Color(0xFFD4AF37).withValues(alpha: 0.65)
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round,
    );

    // 3D 아이스크림 디스펜서 노즐 본체 (스쿱이 발사될 때 통통 눌리는 애니메이션)
    canvas.save();
    canvas.translate(dx, railY);
    canvas.scale(1.0 + dispenserSquish * 0.4, 1.0 - dispenserSquish * 0.35);

    // 상단 돔 호퍼 (다음 맛 컬러 미리보기)
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-20, -4, 40, 22),
        const Radius.circular(10),
      ),
      Paint()..color = dispenserPreviewFlavor.color,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-20, -4, 40, 22),
        const Radius.circular(10),
      ),
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );

    // 하단 크롬/골드 추출구 퍼널
    final nozzlePath = Path()
      ..moveTo(-13, 18)
      ..lineTo(13, 18)
      ..lineTo(8, 29)
      ..lineTo(-8, 29)
      ..close();
    canvas.drawPath(nozzlePath, Paint()..color = const Color(0xFFFFD54F));

    canvas.restore();
  }

  void _draw3DScoopBall(
    Canvas canvas, {
    required double radius,
    required _IceCreamFlavor flavor,
    required bool isTopping,
    required bool isObstacle,
    required bool hasSyrup,
    required bool hasFace,
  }) {
    if (isTopping || isObstacle) {
      canvas.drawCircle(
        Offset.zero,
        radius,
        Paint()
          ..color = flavor.lightColor
          ..style = PaintingStyle.fill,
      );
      final tp = TextPainter(
        text: TextSpan(
          text: flavor.emoji,
          style: TextStyle(fontSize: radius * 1.35),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
      return;
    }

    // 스쿱 반구 + 하단 크림 물결 프릴 (Scalloped Cream Edge)
    final bodyPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.32, -0.38),
        radius: 0.98,
        colors: [
          Colors.white,
          flavor.lightColor,
          flavor.color,
          flavor.darkColor,
        ],
        stops: const [0.0, 0.25, 0.75, 1.0],
      ).createShader(Rect.fromCircle(center: Offset.zero, radius: radius));

    canvas.drawCircle(Offset.zero, radius, bodyPaint);
    for (int i = -2; i <= 2; i++) {
      canvas.drawCircle(
        Offset(i * (radius * 0.38), radius * 0.62),
        radius * 0.33,
        bodyPaint,
      );
    }

    // 좌상단 윤기나는 젤라또 글로시 하이라이트
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(-radius * 0.35, -radius * 0.38),
        width: radius * 0.42,
        height: radius * 0.24,
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.65),
    );

    // 시럽 드리즐 (퍼펙트 착지 또는 시럽 부스트 시 스쿱 위에 흐르는 달콤한 초코/딸기 시럽)
    if (hasSyrup) {
      final syrupPath = Path()
        ..moveTo(-radius * 0.65, -radius * 0.35)
        ..quadraticBezierTo(
          -radius * 0.32,
          radius * 0.05,
          -radius * 0.15,
          -radius * 0.45,
        )
        ..quadraticBezierTo(
          radius * 0.10,
          radius * 0.15,
          radius * 0.35,
          -radius * 0.40,
        )
        ..quadraticBezierTo(
          radius * 0.55,
          -radius * 0.05,
          radius * 0.65,
          -radius * 0.30,
        );
      canvas.drawPath(
        syrupPath,
        Paint()
          ..color = flavor.id == 'choco'
              ? const Color(0xFFFF4081)
              : const Color(0xFF4E342E)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.2
          ..strokeCap = StrokeCap.round,
      );
    }

    // 알록달록 스프링클 알갱이
    final sprinkleColors = [
      flavor.chipColor,
      const Color(0xFFFF4081),
      const Color(0xFF00E5FF),
      const Color(0xFFFFEA00),
    ];
    final pts = [
      Offset(-radius * 0.48, -radius * 0.25),
      Offset(radius * 0.45, -radius * 0.32),
      Offset(-radius * 0.54, radius * 0.15),
      Offset(radius * 0.52, radius * 0.16),
    ];
    for (int k = 0; k < pts.length; k++) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: pts[k], width: 5.5, height: 2.8),
          const Radius.circular(1.5),
        ),
        Paint()..color = sprinkleColors[k % sprinkleColors.length],
      );
    }

    if (hasFace) {
      final eyePaint = Paint()..color = const Color(0xFF3E2723);
      canvas.drawCircle(Offset(-radius * 0.30, -2), 3.4, eyePaint);
      canvas.drawCircle(Offset(radius * 0.30, -2), 3.4, eyePaint);
      // 반짝이는 눈동자 하이라이트 & 발그레한 볼터치
      canvas.drawCircle(
        Offset(-radius * 0.30 - 1, -3),
        1.1,
        Paint()..color = Colors.white,
      );
      canvas.drawCircle(
        Offset(radius * 0.30 - 1, -3),
        1.1,
        Paint()..color = Colors.white,
      );
      canvas.drawCircle(
        Offset(-radius * 0.45, 3),
        3.2,
        Paint()..color = const Color(0xFFFF80AB).withValues(alpha: 0.55),
      );
      canvas.drawCircle(
        Offset(radius * 0.45, 3),
        3.2,
        Paint()..color = const Color(0xFFFF80AB).withValues(alpha: 0.55),
      );

      final smile = Path()
        ..moveTo(-5, 4)
        ..quadraticBezierTo(0, 9.5, 5, 4);
      canvas.drawPath(
        smile,
        Paint()
          ..color = const Color(0xFF3E2723)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _IceCreamTowerScenePainter oldDelegate) => true;
}

class _IceCreamParlorBackgroundPainter extends CustomPainter {
  final double elapsed;

  _IceCreamParlorBackgroundPainter({required this.elapsed});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // 1. 하늘에 둥실둥실 떠다니는 아이스크림 모양 열기구 & 파스텔 구름
    final cloud1X = (w * 0.18 + sin(elapsed * 0.45) * 18);
    final cloud2X = (w * 0.82 - cos(elapsed * 0.38) * 18);
    _drawFluffyCloud(canvas, Offset(cloud1X, h * 0.14), 26);
    _drawFluffyCloud(canvas, Offset(cloud2X, h * 0.22), 22);

    // 2. 좌우 파스텔 가랜드 플래그(삼각 깃발) & 스프링클 패턴
    const dotColors = [
      Color(0x284DB6AC),
      Color(0x28FF80AB),
      Color(0x28FFD54F),
      Color(0x28BA68C8),
    ];
    for (double y = 60; y < h - 50; y += 46) {
      for (double x = 22; x < w; x += 46) {
        canvas.drawCircle(
          Offset(x, y),
          2.6,
          Paint()..color = dotColors[((x + y) ~/ 46) % dotColors.length],
        );
      }
    }

    // 3. 하단 파스텔 민트 & 스트로베리 크림 언덕
    final backHill = Path()
      ..moveTo(0, h)
      ..lineTo(0, h - 95)
      ..quadraticBezierTo(w * 0.32, h - 135, w * 0.68, h - 90)
      ..quadraticBezierTo(w * 0.86, h - 70, w, h - 105)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(
      backHill,
      Paint()..color = const Color(0xFFF8BBD0).withValues(alpha: 0.42),
    );

    final frontHill = Path()
      ..moveTo(0, h)
      ..lineTo(0, h - 68)
      ..quadraticBezierTo(w * 0.5, h - 108, w, h - 62)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(
      frontHill,
      Paint()..color = const Color(0xFFB2DFDB).withValues(alpha: 0.52),
    );
  }

  void _drawFluffyCloud(Canvas canvas, Offset center, double r) {
    final p = Paint()..color = Colors.white.withValues(alpha: 0.65);
    canvas.drawCircle(center, r, p);
    canvas.drawCircle(center + Offset(-r * 0.7, r * 0.15), r * 0.75, p);
    canvas.drawCircle(center + Offset(r * 0.7, r * 0.15), r * 0.75, p);
  }

  @override
  bool shouldRepaint(covariant _IceCreamParlorBackgroundPainter oldDelegate) =>
      oldDelegate.elapsed != elapsed;
}

// ─────────────────────────────────────────────────────────────────────────────
// 🍨 동물 손님에게 냠냠 먹여주기 (Customer Feeding Scene)
// 아이가 직접 쌓은 아이스크림 타워를 손님 입으로 쓱~ 끌어다 주면
// 손님이 "아~" 입을 벌리고, 한 입씩 냠냠 먹으며 표정·볼·하트로 반응해요.
// ─────────────────────────────────────────────────────────────────────────────

class _FeedParticle {
  Offset pos;
  Offset vel;
  double life;
  final double size;
  final Color color;
  final int kind; // 0: 크림/와플 부스러기, 1: 하트, 2: 반짝이

  _FeedParticle({
    required this.pos,
    required this.vel,
    required this.size,
    required this.color,
    required this.kind,
  }) : life = 1.0;
}

class _FeedPopup {
  Offset pos;
  double life;
  final String text;
  final Color color;

  _FeedPopup({required this.pos, required this.text, required this.color})
    : life = 1.0;
}

class _FeedGeometry {
  final Offset faceCenter;
  final double faceR;
  final Offset mouth;
  final Offset coneTop;
  final double scoopR;
  final double step;
  final double coneH;

  const _FeedGeometry({
    required this.faceCenter,
    required this.faceR,
    required this.mouth,
    required this.coneTop,
    required this.scoopR,
    required this.step,
    required this.coneH,
  });

  factory _FeedGeometry.of(Size size, int scoopCount) {
    final w = max(size.width, 1.0);
    final h = max(size.height, 1.0);
    final faceR = min(w * 0.22, h * 0.15);
    final faceCenter = Offset(w / 2, faceR * 1.5);
    final mouth = faceCenter + Offset(0, faceR * 0.44);
    final avail = max(h * 0.97 - (faceCenter.dy + faceR * 1.45), h * 0.3);
    final n = max(1, scoopCount);
    final scoopR = min(
      w * 0.10,
      avail / (4.2 + 1.2 * (n - 1)),
    ).clamp(10.0, 60.0);
    final coneH = scoopR * 2.6;
    return _FeedGeometry(
      faceCenter: faceCenter,
      faceR: faceR,
      mouth: mouth,
      coneTop: Offset(w / 2, h * 0.97 - coneH),
      scoopR: scoopR,
      step: scoopR * 1.2,
      coneH: coneH,
    );
  }

  /// 지금 손님이 베어 물 아이스크림 맨 윗부분 좌표 (콘 대기 위치 기준)
  Offset biteSpot(int remainingCount) {
    if (remainingCount <= 0) return coneTop + Offset(0, coneH * 0.2);
    final i = remainingCount - 1;
    return Offset(
      coneTop.dx,
      coneTop.dy - scoopR * 0.6 - i * step - scoopR * 0.45,
    );
  }
}

class _CustomerFeedingScene extends StatefulWidget {
  final _GelatoCustomer customer;
  final List<_StackedScoop> scoops;
  final int level;
  final int totalStars;
  final ValueChanged<int> onStarsEarned;
  final VoidCallback onNext;

  const _CustomerFeedingScene({
    super.key,
    required this.customer,
    required this.scoops,
    required this.level,
    required this.totalStars,
    required this.onStarsEarned,
    required this.onNext,
  });

  @override
  State<_CustomerFeedingScene> createState() => _CustomerFeedingSceneState();
}

class _CustomerFeedingSceneState extends State<_CustomerFeedingScene>
    with TickerProviderStateMixin {
  static const List<String> _biteWords = [
    '냠!',
    '냠냠!',
    '음~ 맛있어!',
    '달콤해!',
    '쩝쩝~',
    '시원해!',
  ];

  late final List<_StackedScoop> _remaining = List.of(widget.scoops);
  late final int _totalBites = widget.scoops.length + 1; // 스쿱들 + 마지막 와플 콘
  late final List<String> _menuEmojis = [
    for (final s in widget.scoops.reversed) s.flavor.emoji,
    '🧇',
  ];

  final Random _rng = Random();
  final List<Color> _smudges = [];
  final List<_FeedParticle> _particles = [];
  final List<_FeedPopup> _popups = [];
  final Stopwatch _clock = Stopwatch()..start();

  late final AnimationController _ambient;
  late final AnimationController _chew;
  late final AnimationController _return;
  late final AnimationController _fly;
  late final ConfettiController _confetti;
  Timer? _introTimer;

  int _bites = 0;
  int _earnedStars = 0;
  bool _coneEaten = false;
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

  _FeedGeometry get _geo => _FeedGeometry.of(_stageSize, widget.scoops.length);

  @override
  void initState() {
    super.initState();
    _ambient =
        AnimationController(vsync: this, duration: const Duration(seconds: 4))
          ..addListener(_tick)
          ..repeat();
    _chew = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 750),
    );
    _return =
        AnimationController(
            vsync: this,
            duration: const Duration(milliseconds: 520),
          )
          ..addListener(_onReturnTick)
          ..addStatusListener((status) {
            if (status == AnimationStatus.completed && mounted) {
              setState(() {
                _offset = Offset.zero;
                if (!_finished) _biteLock = false;
              });
            }
          });
    _fly =
        AnimationController(
            vsync: this,
            duration: const Duration(milliseconds: 460),
          )
          ..addListener(_onFlyTick)
          ..addStatusListener((status) {
            if (status == AnimationStatus.completed) _doBite();
          });
    _confetti = ConfettiController(duration: const Duration(seconds: 2));

    // 완성 벨 음성이 끝난 뒤 먹여주기 안내 음성
    _introTimer = Timer(const Duration(milliseconds: 1500), () {
      if (mounted && !_finished && _bites == 0 && !_dragging) {
        AudioManager.instance.playIceCreamFeedIntro();
      }
    });
  }

  @override
  void dispose() {
    _introTimer?.cancel();
    _ambient.dispose();
    _chew.dispose();
    _return.dispose();
    _fly.dispose();
    _confetti.dispose();
    super.dispose();
  }

  void _tick() {
    final now = _clock.elapsedMilliseconds;
    final dt = ((now - _lastTickMs) / 1000.0).clamp(0.0, 0.05);
    _lastTickMs = now;

    for (final p in _particles) {
      p.pos += p.vel * dt;
      if (p.kind == 0) {
        p.vel += Offset(0, 900 * dt);
        p.life -= dt * 1.4;
      } else if (p.kind == 1) {
        p.vel = p.vel * 0.985;
        p.life -= dt * 0.75;
      } else {
        p.life -= dt * 1.6;
      }
    }
    _particles.removeWhere((p) => p.life <= 0);

    for (final pop in _popups) {
      pop.pos -= Offset(0, 46 * dt);
      pop.life -= dt * 0.85;
    }
    _popups.removeWhere((pop) => pop.life <= 0);

    // 다 먹고 나면 손님 머리 위로 하트가 몽글몽글
    if (_finished && _stageSize != Size.zero) {
      _heartTimer += dt;
      if (_heartTimer > 0.5) {
        _heartTimer = 0;
        final g = _geo;
        _particles.add(
          _FeedParticle(
            pos:
                g.faceCenter +
                Offset((_rng.nextDouble() - 0.5) * g.faceR * 2.2, -g.faceR),
            vel: Offset(
              (_rng.nextDouble() - 0.5) * 40,
              -70 - _rng.nextDouble() * 40,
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

  void _onReturnTick() {
    final t = Curves.elasticOut.transform(_return.value);
    setState(() => _offset = Offset.lerp(_returnFrom, Offset.zero, t)!);
  }

  void _onFlyTick() {
    final t = Curves.easeInOutCubic.transform(_fly.value);
    setState(() => _offset = Offset.lerp(_flyFrom, _flyTo, t)!);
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
    final g = _geo;
    final dist = (g.biteSpot(_remaining.length) + _offset - g.mouth).distance;
    if (!_aahPlayed && dist < g.faceR * 2.0) {
      _aahPlayed = true;
      AudioManager.instance.playIceCreamFeedAah();
    }
    if (dist < g.faceR * 0.42) {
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
    final g = _geo;
    if (_finished) {
      if ((p - g.faceCenter).distance < g.faceR * 1.4) _customerGiggle();
      return;
    }
    _autoFeed();
  }

  /// 아이스크림을 톡 누르면 자동으로 손님 입까지 슝~ 날아가요
  void _autoFeed() {
    if (_finished || _biteLock || _fly.isAnimating || _dragging) return;
    final g = _geo;
    _return.stop();
    _flyFrom = _offset;
    _flyTo = g.mouth - g.biteSpot(_remaining.length);
    AudioManager.instance.playIceCreamFeedAah();
    _fly.forward(from: 0);
  }

  void _doBite() {
    if (_finished || _biteLock || _stageSize == Size.zero) return;
    final g = _geo;
    _biteLock = true;

    final isCone = _remaining.isEmpty;
    final Color crumbColor;
    final String word;
    if (isCone) {
      _coneEaten = true;
      crumbColor = const Color(0xFFD7A86E);
      word = '바삭바삭!';
    } else {
      final s = _remaining.removeLast();
      crumbColor = s.flavor.color;
      word = s.isTopping ? '체리 쏙! 🍒' : _biteWords[_bites % _biteWords.length];
      _smudges.add(s.flavor.color);
      if (_smudges.length > 4) _smudges.removeAt(0);
    }

    final biteIndex = _bites;
    _bites++;
    _earnedStars++;
    final isFinal = _bites >= _totalBites;
    widget.onStarsEarned(1);

    _spawnBiteBurst(g.mouth, crumbColor, isCone: isCone);
    _popups.add(
      _FeedPopup(
        pos: g.mouth + Offset(g.faceR * 0.95, -g.faceR * 0.3),
        text: word,
        color: isCone ? const Color(0xFF8D5B3A) : const Color(0xFFD81B60),
      ),
    );
    _chew.forward(from: 0);
    HapticFeedback.mediumImpact();
    AudioManager.instance.playIceCreamFeedBite(
      animalId: widget.customer.id,
      biteIndex: biteIndex,
      isCone: isCone,
      isFinal: isFinal,
    );

    if (isFinal) {
      _offset = Offset.zero;
      Future.delayed(const Duration(milliseconds: 650), () {
        if (!mounted) return;
        setState(() => _finished = true);
        _confetti.play();
        HapticFeedback.heavyImpact();
      });
    } else {
      // 입에 살짝 머문 뒤 탱글탱글 제자리로
      Future.delayed(const Duration(milliseconds: 170), () {
        if (mounted) _springBack();
      });
    }
    setState(() {});
  }

  void _customerGiggle() {
    if (_chew.isAnimating) return;
    final g = _geo;
    _chew.forward(from: 0);
    HapticFeedback.lightImpact();
    AudioManager.instance.playIceCreamCustomerHappy(widget.customer.id);
    for (var i = 0; i < 5; i++) {
      _particles.add(
        _FeedParticle(
          pos:
              g.faceCenter +
              Offset((_rng.nextDouble() - 0.5) * g.faceR, -g.faceR * 0.6),
          vel: Offset(
            (_rng.nextDouble() - 0.5) * 120,
            -90 - _rng.nextDouble() * 70,
          ),
          size: 18 + _rng.nextDouble() * 10,
          color: Colors.pink,
          kind: 1,
        ),
      );
    }
  }

  void _spawnBiteBurst(Offset at, Color color, {required bool isCone}) {
    const waffle = [Color(0xFFD7A86E), Color(0xFFC99549), Color(0xFFE8BE74)];
    for (var i = 0; i < 16; i++) {
      final angle = -pi * 0.15 + _rng.nextDouble() * pi * 1.3;
      final speed = 110 + _rng.nextDouble() * 220;
      _particles.add(
        _FeedParticle(
          pos: at,
          vel: Offset(cos(angle) * speed, sin(angle) * speed * 0.6 - 120),
          size: 2.5 + _rng.nextDouble() * 3.5,
          color: isCone
              ? waffle[i % waffle.length]
              : (i % 3 == 0 ? Colors.white : color),
          kind: 0,
        ),
      );
    }
    for (var i = 0; i < 3; i++) {
      _particles.add(
        _FeedParticle(
          pos: at + Offset((i - 1) * 18.0, -10),
          vel: Offset((i - 1) * 30.0, -110 - _rng.nextDouble() * 40),
          size: 18 + _rng.nextDouble() * 8,
          color: Colors.pink,
          kind: 1,
        ),
      );
    }
    for (var i = 0; i < 6; i++) {
      final angle = i / 6 * 2 * pi;
      _particles.add(
        _FeedParticle(
          pos: at,
          vel: Offset(cos(angle), sin(angle)) * 140,
          size: 5,
          color: const Color(0xFFFFD54F),
          kind: 2,
        ),
      );
    }
    if (_particles.length > 160) {
      _particles.removeRange(0, _particles.length - 160);
    }
  }

  @override
  Widget build(BuildContext context) {
    final customer = widget.customer;
    return Material(
      color: Colors.transparent,
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xF7FFEAF3), Color(0xF7FFF6DE), Color(0xF7E3F7F4)],
          ),
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _FeedBackdropPainter(phase: _ambient.value),
                ),
              ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
                child: Column(
                  children: [
                    _buildTopBanner(customer),
                    const SizedBox(height: 6),
                    _buildInstruction(customer),
                    const SizedBox(height: 4),
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          _stageSize = constraints.biggest;
                          final g = _FeedGeometry.of(
                            _stageSize,
                            widget.scoops.length,
                          );
                          final spot = g.biteSpot(_remaining.length);
                          final chewing = _chew.isAnimating;
                          var mouthOpen = 0.0;
                          if (!_finished &&
                              !chewing &&
                              (_dragging ||
                                  _fly.isAnimating ||
                                  _offset.distance > 6)) {
                            final dist = (spot + _offset - g.mouth).distance;
                            mouthOpen =
                                (1 - (dist - g.faceR * 0.4) / (g.faceR * 2.4))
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
                              painter: _FeedingStagePainter(
                                g: g,
                                customerId: customer.id,
                                remaining: List.of(_remaining),
                                coneEaten: _coneEaten,
                                finished: _finished,
                                offset: _offset,
                                biteSpot: spot,
                                mouthOpen: mouthOpen,
                                chew: chewing ? _chew.value : 0.0,
                                phase: _ambient.value,
                                fullness: _bites / _totalBites,
                                smudges: List.of(_smudges),
                                particles: List.of(_particles),
                                popups: List.of(_popups),
                                bitten: _bites > 0,
                                showGuide:
                                    !_finished &&
                                    !_dragging &&
                                    !_fly.isAnimating &&
                                    !_biteLock &&
                                    _offset.distance < 3,
                                firstBite: _bites == 0,
                              ),
                              child: const SizedBox.expand(),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 6),
                    _buildFullnessBar(),
                    const SizedBox(height: 8),
                    if (_finished)
                      _buildRewardCard()
                    else
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '👆 아이스크림을 톡 눌러도 한 입 먹여줄 수 있어요!',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.jua(
                                fontSize: 12,
                                color: const Color(0xFF8D6E63),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          GestureDetector(
                            onTap: () {
                              AudioManager.instance.playClick();
                              widget.onNext();
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 11,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.92),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: const Color(0xFF80CBC4),
                                  width: 1.8,
                                ),
                              ),
                              child: Text(
                                '다음 주문 ▶',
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
                  numberOfParticles: 40,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBanner(_GelatoCustomer customer) {
    return Row(
      children: [
        GestureDetector(
          onTap: () {
            AudioManager.instance.playClick();
            Navigator.of(context).pop();
          },
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.96),
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFF4DB6AC), width: 2.2),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x18000000),
                  offset: Offset(0, 4),
                  blurRadius: 10,
                ),
              ],
            ),
            child: const Center(
              child: Icon(
                Icons.arrow_back_ios_new_rounded,
                color: Color(0xFF00897B),
                size: 18,
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.96),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: const Color(0xFFFF80AB), width: 2.5),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x1FD81B60),
                  offset: Offset(0, 4),
                  blurRadius: 10,
                ),
              ],
            ),
            child: Row(
              children: [
                const Text('🎉', style: TextStyle(fontSize: 20)),
                const SizedBox(width: 6),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${widget.level}단계 아이스크림 완성!',
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.jua(
                          fontSize: 16.5,
                          color: KidsTheme.textDark,
                        ),
                      ),
                      Text(
                        '${customer.emoji} ${customer.name}에게 맛있게 먹여줘요',
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.jua(
                          fontSize: 11.5,
                          color: const Color(0xFFAD1457),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF8E1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: const Color(0xFFFFB74D),
                      width: 1.5,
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
    );
  }

  Widget _buildInstruction(_GelatoCustomer customer) {
    final text = _finished
        ? '💗 ${customer.name}: "고마워! 배불러! 최고의 아이스크림이야!"'
        : _bites == 0
        ? '🍦 아이스크림을 손님 입으로 쓱~ 끌어다 줘요!'
        : '냠냠! 남은 한 입: ${_totalBites - _bites}번 😋';
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 250),
      child: Container(
        key: ValueKey(text),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: _finished
              ? const Color(0xFFFFF8E1)
              : Colors.white.withValues(alpha: 0.95),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFFF80AB), width: 2),
        ),
        child: Text(
          text,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.jua(fontSize: 14, color: const Color(0xFF880E4F)),
        ),
      ),
    );
  }

  Widget _buildFullnessBar() {
    final ratio = (_bites / _totalBites).clamp(0.0, 1.0);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFFFB74D), width: 2),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Text(
                '배부름 💗',
                style: GoogleFonts.jua(
                  fontSize: 13,
                  color: const Color(0xFF880E4F),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: List.generate(_menuEmojis.length, (i) {
                      final eaten = i < _bites;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        margin: const EdgeInsets.symmetric(horizontal: 2),
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          color: eaten
                              ? const Color(0xFFC8E6C9)
                              : Colors.transparent,
                          shape: BoxShape.circle,
                        ),
                        child: Opacity(
                          opacity: eaten ? 0.45 : 1.0,
                          child: Text(
                            _menuEmojis[i],
                            style: TextStyle(fontSize: eaten ? 15 : 18),
                          ),
                        ),
                      );
                    }),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              width: double.infinity,
              height: 10,
              child: Stack(
                children: [
                  Container(color: const Color(0xFFFFE0EC)),
                  AnimatedFractionallySizedBox(
                    duration: const Duration(milliseconds: 350),
                    curve: Curves.easeOutCubic,
                    alignment: Alignment.centerLeft,
                    widthFactor: ratio,
                    child: Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Color(0xFFFF80AB), Color(0xFFFF4081)],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRewardCard() {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFFFD54F), width: 3),
        boxShadow: const [
          BoxShadow(
            color: Color(0x22FF8F00),
            offset: Offset(0, 5),
            blurRadius: 12,
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const SizedBox(
                width: 96,
                height: 34,
                child: RiveAnimation.asset(
                  'assets/rive/rating.riv',
                  animations: ['5_stars'],
                  fit: BoxFit.contain,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '손님 만족도 최고! ⭐ +$_earnedStars',
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.jua(
                    fontSize: 16,
                    color: KidsTheme.textDark,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          GestureDetector(
            onTap: () {
              AudioManager.instance.playClick();
              widget.onNext();
            },
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 13),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF26A69A), Color(0xFF00796B)],
                ),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: Colors.white, width: 2),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x3300796B),
                    offset: Offset(0, 4),
                    blurRadius: 8,
                  ),
                ],
              ),
              child: Center(
                child: Text(
                  '다음 손님 주문 받기! 🔔',
                  style: GoogleFonts.jua(fontSize: 18, color: Colors.white),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FeedingStagePainter extends CustomPainter {
  final _FeedGeometry g;
  final String customerId;
  final List<_StackedScoop> remaining;
  final bool coneEaten;
  final bool finished;
  final Offset offset;
  final Offset biteSpot;
  final double mouthOpen;
  final double chew;
  final double phase;
  final double fullness;
  final List<Color> smudges;
  final List<_FeedParticle> particles;
  final List<_FeedPopup> popups;
  final bool bitten;
  final bool showGuide;
  final bool firstBite;

  _FeedingStagePainter({
    required this.g,
    required this.customerId,
    required this.remaining,
    required this.coneEaten,
    required this.finished,
    required this.offset,
    required this.biteSpot,
    required this.mouthOpen,
    required this.chew,
    required this.phase,
    required this.fullness,
    required this.smudges,
    required this.particles,
    required this.popups,
    required this.bitten,
    required this.showGuide,
    required this.firstBite,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // 1. 손님 뒤 포근한 스포트라이트
    final glowCenter = g.faceCenter + Offset(0, g.faceR * 0.4);
    final glowR = g.faceR * 2.0;
    canvas.drawCircle(
      glowCenter,
      glowR,
      Paint()
        ..shader = RadialGradient(
          colors: [
            Colors.white.withValues(alpha: finished ? 0.9 : 0.7),
            Colors.white.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromCircle(center: glowCenter, radius: glowR)),
    );

    // 2. 동물 손님 (표정·입·볼이 살아 움직여요)
    _drawFeedCustomer(
      canvas,
      id: customerId,
      center: g.faceCenter,
      r: g.faceR,
      mouthOpen: mouthOpen,
      chew: chew,
      phase: phase,
      finished: finished,
      smudges: smudges,
      fullness: fullness,
      lookAt: biteSpot + offset,
    );

    // 3. 아이스크림 → 입으로 가는 길 안내 (반짝 점선 + 손가락)
    if (showGuide && !coneEaten) {
      final from = biteSpot + Offset(0, -g.scoopR * 0.8);
      final to = g.mouth + Offset(0, g.faceR * 0.35);
      for (var i = 0; i < 7; i++) {
        final t = ((i / 7) + phase * 2) % 1.0;
        final p = Offset.lerp(from, to, t)!;
        final a = sin(t * pi);
        canvas.drawCircle(
          p,
          3.5 + 2.5 * a,
          Paint()
            ..color = const Color(0xFFFF4081).withValues(alpha: 0.2 + 0.5 * a),
        );
      }
      if (firstBite) {
        final t = Curves.easeInOut.transform((phase * 2) % 1.0);
        final start = biteSpot + Offset(g.scoopR * 1.4, g.scoopR * 0.2);
        final fp = Offset.lerp(start, start + (to - from) * 0.45, t)!;
        final tp = TextPainter(
          text: TextSpan(
            text: '👆',
            style: TextStyle(fontSize: (g.scoopR * 1.2).clamp(22.0, 40.0)),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, fp - Offset(tp.width / 2, 0));
      }
    }

    // 4. 아이가 직접 쌓은 아이스크림 타워
    if (!coneEaten) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(g.coneTop.dx, g.coneTop.dy + g.coneH + 3),
          width: g.scoopR * 2.2,
          height: g.scoopR * 0.4,
        ),
        Paint()..color = const Color(0x22000000),
      );
      final tilt = (offset.dx / max(1.0, g.faceR * 6)).clamp(-0.35, 0.35);
      _drawFeedIceCream(
        canvas,
        base: g.coneTop + offset,
        g: g,
        remaining: remaining,
        bitten: bitten,
        tilt: tilt,
      );
    }

    // 5. "아~" 말풍선
    if (mouthOpen > 0.5 && !finished) {
      final bc = g.mouth + Offset(g.faceR * 1.2, -g.faceR * 0.9);
      final rr = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: bc,
          width: g.faceR * 0.95,
          height: g.faceR * 0.52,
        ),
        Radius.circular(g.faceR * 0.26),
      );
      canvas.drawRRect(rr, Paint()..color = Colors.white);
      canvas.drawRRect(
        rr,
        Paint()
          ..color = const Color(0xFFFF80AB)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5,
      );
      final tp = TextPainter(
        text: TextSpan(
          text: '아~',
          style: GoogleFonts.jua(
            fontSize: (g.faceR * 0.3).clamp(14.0, 28.0),
            color: const Color(0xFFD81B60),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, bc - Offset(tp.width / 2, tp.height / 2));
    }

    // 6. 부스러기 · 하트 · 반짝이
    for (final p in particles) {
      final a = p.life.clamp(0.0, 1.0);
      switch (p.kind) {
        case 0:
          canvas.drawCircle(
            p.pos,
            p.size * (0.5 + 0.5 * a),
            Paint()..color = p.color.withValues(alpha: a),
          );
        case 1:
          final tp = TextPainter(
            text: TextSpan(
              text: '💗',
              style: TextStyle(fontSize: p.size * (0.6 + 0.4 * a)),
            ),
            textDirection: TextDirection.ltr,
          )..layout();
          tp.paint(canvas, p.pos - Offset(tp.width / 2, tp.height / 2));
        default:
          final sp = Paint()
            ..color = p.color.withValues(alpha: a)
            ..strokeWidth = 2.2
            ..strokeCap = StrokeCap.round;
          final arm = p.size * a;
          canvas.drawLine(p.pos - Offset(arm, 0), p.pos + Offset(arm, 0), sp);
          canvas.drawLine(p.pos - Offset(0, arm), p.pos + Offset(0, arm), sp);
      }
    }

    // 7. "냠냠!" 플로팅 텍스트
    for (final pop in popups) {
      final a = pop.life.clamp(0.0, 1.0);
      final tp = TextPainter(
        text: TextSpan(
          text: pop.text,
          style: GoogleFonts.jua(
            fontSize: (g.faceR * 0.3).clamp(15.0, 28.0),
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
  bool shouldRepaint(covariant _FeedingStagePainter oldDelegate) => true;
}

class _FeedBackdropPainter extends CustomPainter {
  final double phase;
  _FeedBackdropPainter({required this.phase});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // 둥실둥실 떠오르는 파스텔 비눗방울
    const bubbleColors = [
      Color(0x33FF80AB),
      Color(0x3380CBC4),
      Color(0x33FFD54F),
      Color(0x33B39DDB),
    ];
    for (var i = 0; i < 12; i++) {
      final x =
          w * ((i * 0.137 + 0.05) % 1.0) + sin((phase + i * 0.2) * 2 * pi) * 10;
      final y = h * (1.05 - ((phase + i / 12) % 1.0) * 1.1);
      canvas.drawCircle(
        Offset(x, y),
        6.0 + (i % 4) * 4,
        Paint()..color = bubbleColors[i % bubbleColors.length],
      );
    }

    // 하단 체크무늬 테이블보
    final clothTop = h * 0.9;
    canvas.drawRect(
      Rect.fromLTWH(0, clothTop, w, h - clothTop),
      Paint()..color = const Color(0x66FFFFFF),
    );
    const cell = 22.0;
    for (var x = 0.0; x < w; x += cell) {
      for (var y = clothTop; y < h; y += cell) {
        if (((x / cell).floor() + ((y - clothTop) / cell).floor()).isEven) {
          canvas.drawRect(
            Rect.fromLTWH(x, y, cell, cell),
            Paint()..color = const Color(0x33FF80AB),
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _FeedBackdropPainter oldDelegate) =>
      oldDelegate.phase != phase;
}

void _drawFeedCustomer(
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
}) {
  const ink = Color(0xFF3E2723);
  final chewing = !finished && chew > 0 && chew < 1;
  final chewWave = chewing ? sin(chew * pi * 6).abs() : 0.0;
  final bob =
      sin(phase * 2 * pi * 2) * r * 0.025 -
      (finished ? sin(phase * 2 * pi * 3).abs() * r * 0.08 : 0.0);
  final c = center + Offset(0, bob);

  final (
    Color face,
    Color faceDark,
    Color earInner,
    Color muzzle,
  ) = switch (id) {
    'rabbit' => (
      const Color(0xFFFFFFFF),
      const Color(0xFFF1E4EA),
      const Color(0xFFFFB6C9),
      const Color(0xFFFFF6F8),
    ),
    'bear' => (
      const Color(0xFFC68B59),
      const Color(0xFFA9703F),
      const Color(0xFFE8B98A),
      const Color(0xFFEBC9A2),
    ),
    'penguin' => (
      const Color(0xFF455A64),
      const Color(0xFF37474F),
      const Color(0xFF455A64),
      const Color(0xFFFFFFFF),
    ),
    'dog' => (
      const Color(0xFFF5D7A1),
      const Color(0xFFE3BC7E),
      const Color(0xFFA0703F),
      const Color(0xFFFFF1D6),
    ),
    'cat' => (
      const Color(0xFFFFB74D),
      const Color(0xFFF59D2A),
      const Color(0xFFFFCCBC),
      const Color(0xFFFFF3E0),
    ),
    _ => (
      const Color(0xFFFFFAFD),
      const Color(0xFFF3E5F5),
      const Color(0xFFF8BBD0),
      const Color(0xFFFFFFFF),
    ),
  };

  // 1. 몸통 & 귀여운 턱받이(냅킨)
  canvas.drawOval(
    Rect.fromCenter(
      center: c + Offset(0, r * 1.08),
      width: r * 1.7,
      height: r * 0.95,
    ),
    Paint()..color = faceDark,
  );
  if (id == 'penguin') {
    canvas.drawOval(
      Rect.fromCenter(
        center: c + Offset(0, r * 1.15),
        width: r * 1.0,
        height: r * 0.75,
      ),
      Paint()..color = Colors.white,
    );
  }
  final bib = Path()
    ..moveTo(c.dx - r * 0.62, c.dy + r * 0.78)
    ..quadraticBezierTo(c.dx, c.dy + r * 0.92, c.dx + r * 0.62, c.dy + r * 0.78)
    ..quadraticBezierTo(c.dx + r * 0.3, c.dy + r * 1.5, c.dx, c.dy + r * 1.52)
    ..quadraticBezierTo(
      c.dx - r * 0.3,
      c.dy + r * 1.5,
      c.dx - r * 0.62,
      c.dy + r * 0.78,
    )
    ..close();
  canvas.drawPath(bib, Paint()..color = Colors.white);
  canvas.drawPath(
    bib,
    Paint()
      ..color = const Color(0xFFFF80AB)
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.04,
  );
  for (final d in const [
    Offset(-0.25, 1.02),
    Offset(0.22, 1.05),
    Offset(0.0, 1.3),
    Offset(-0.08, 1.14),
    Offset(0.12, 1.22),
  ]) {
    canvas.drawCircle(
      c + d * r,
      r * 0.045,
      Paint()..color = const Color(0xFFFF80AB).withValues(alpha: 0.7),
    );
  }

  // 머리 (다 먹은 뒤 쓰다듬으면 꺄르르 흔들흔들)
  canvas.save();
  final headTilt = finished && chew > 0 ? sin(chew * pi * 4) * 0.1 : 0.0;
  canvas.translate(c.dx, c.dy);
  canvas.rotate(headTilt);
  canvas.translate(-c.dx, -c.dy);

  // 2. 귀 (머리 뒤)
  final earWiggle = sin(phase * 2 * pi * 1.5) * 0.06 + mouthOpen * 0.1;
  switch (id) {
    case 'rabbit':
      for (final s in [-1.0, 1.0]) {
        canvas.save();
        canvas.translate(c.dx + s * r * 0.36, c.dy - r * 0.78);
        canvas.rotate(s * (0.18 + earWiggle));
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(0, -r * 0.42),
            width: r * 0.38,
            height: r * 1.0,
          ),
          Paint()..color = face,
        );
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(0, -r * 0.4),
            width: r * 0.2,
            height: r * 0.75,
          ),
          Paint()..color = earInner,
        );
        canvas.restore();
      }
    case 'bear':
      for (final s in [-1.0, 1.0]) {
        final ep = c + Offset(s * r * 0.68, -r * 0.68);
        canvas.drawCircle(ep, r * 0.3, Paint()..color = face);
        canvas.drawCircle(ep, r * 0.17, Paint()..color = earInner);
      }
    case 'cat' || 'unicorn':
      if (id == 'unicorn') {
        const mane = [Color(0xFFF8BBD0), Color(0xFFD1C4E9), Color(0xFFB2EBF2)];
        for (var i = 0; i < 3; i++) {
          canvas.drawCircle(
            c +
                Offset(
                  -r * 0.62 + i * r * 0.32,
                  -r * 0.8 - (i == 1 ? r * 0.08 : 0),
                ),
            r * 0.25,
            Paint()..color = mane[i],
          );
        }
      }
      for (final s in [-1.0, 1.0]) {
        canvas.save();
        canvas.translate(c.dx + s * r * 0.55, c.dy - r * 0.7);
        canvas.rotate(s * (0.25 + earWiggle * 0.5));
        final outer = Path()
          ..moveTo(-r * 0.26, r * 0.15)
          ..lineTo(0, -r * 0.38)
          ..lineTo(r * 0.26, r * 0.15)
          ..close();
        canvas.drawPath(outer, Paint()..color = face);
        final inner = Path()
          ..moveTo(-r * 0.14, r * 0.08)
          ..lineTo(0, -r * 0.24)
          ..lineTo(r * 0.14, r * 0.08)
          ..close();
        canvas.drawPath(inner, Paint()..color = earInner);
        canvas.restore();
      }
    default:
      break;
  }

  // 3. 오물오물 볼 빵빵
  if (chewWave > 0) {
    for (final s in [-1.0, 1.0]) {
      canvas.drawCircle(
        c + Offset(s * r * 0.66, r * 0.3),
        r * 0.26 * chewWave,
        Paint()..color = face,
      );
    }
  }

  // 4. 얼굴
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
      canvas.drawCircle(
        c + Offset(s * r * 0.3, r * 0.08),
        r * 0.55,
        Paint()..color = muzzle,
      );
    }
  } else if (id == 'bear' || id == 'dog' || id == 'cat') {
    canvas.drawOval(
      Rect.fromCenter(
        center: c + Offset(0, r * 0.36),
        width: r * 0.86,
        height: r * 0.58,
      ),
      Paint()..color = muzzle,
    );
  }

  // 유니콘 뿔 & 앞머리
  if (id == 'unicorn') {
    final horn = Path()
      ..moveTo(c.dx - r * 0.13, c.dy - r * 0.86)
      ..lineTo(c.dx, c.dy - r * 1.55)
      ..lineTo(c.dx + r * 0.13, c.dy - r * 0.86)
      ..close();
    canvas.drawPath(
      horn,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFFFFE082), Color(0xFFFFB300)],
        ).createShader(horn.getBounds()),
    );
    for (var k = 1; k <= 3; k++) {
      final y = c.dy - r * 0.86 - k * r * 0.16;
      final hw = r * 0.13 * (1 - k * 0.23);
      canvas.drawLine(
        Offset(c.dx - hw, y + r * 0.03),
        Offset(c.dx + hw, y - r * 0.03),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.75)
          ..strokeWidth = r * 0.025,
      );
    }
    canvas.drawCircle(
      c + Offset(-r * 0.32, -r * 0.8),
      r * 0.2,
      Paint()..color = const Color(0xFFF8BBD0),
    );
    canvas.drawCircle(
      c + Offset(r * 0.04, -r * 0.88),
      r * 0.17,
      Paint()..color = const Color(0xFFD1C4E9),
    );
  }

  // 강아지 늘어진 귀
  if (id == 'dog') {
    for (final s in [-1.0, 1.0]) {
      canvas.save();
      canvas.translate(c.dx + s * r * 0.82, c.dy - r * 0.35);
      canvas.rotate(s * (0.3 + earWiggle));
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(0, r * 0.35),
          width: r * 0.42,
          height: r * 0.9,
        ),
        Paint()..color = earInner,
      );
      canvas.restore();
    }
  }

  // 5. 눈 (아이스크림을 졸졸 따라봐요 / 먹을 땐 행복한 ^^ 눈)
  final excited = 1 + mouthOpen * 0.18;
  for (final s in [-1.0, 1.0]) {
    final eye = c + Offset(s * r * 0.36, -r * 0.06);
    if (finished || chewing) {
      final arc = Path()
        ..moveTo(eye.dx - r * 0.11, eye.dy + r * 0.03)
        ..quadraticBezierTo(
          eye.dx,
          eye.dy - r * 0.12,
          eye.dx + r * 0.11,
          eye.dy + r * 0.03,
        );
      canvas.drawPath(
        arc,
        Paint()
          ..color = id == 'penguin' ? ink : ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * 0.055
          ..strokeCap = StrokeCap.round,
      );
    } else {
      final dir = lookAt - eye;
      final len = dir.distance;
      final look = len > 0 ? dir / len * (r * 0.045) : Offset.zero;
      final blinkT = (phase * 2) % 1.0;
      final open = blinkT > 0.95 ? 0.12 : 1.0;
      final ec = eye + look;
      canvas.drawOval(
        Rect.fromCenter(
          center: ec,
          width: r * 0.2 * excited,
          height: r * 0.27 * excited * open,
        ),
        Paint()..color = ink,
      );
      if (open > 0.5) {
        canvas.drawCircle(
          ec + Offset(-r * 0.035, -r * 0.055),
          r * 0.045,
          Paint()..color = Colors.white,
        );
        canvas.drawCircle(
          ec + Offset(r * 0.03, r * 0.04),
          r * 0.02,
          Paint()..color = Colors.white,
        );
      }
    }
  }

  // 6. 발그레 볼터치 (배부를수록 더 빨갛게)
  final blush = Paint()
    ..color = const Color(0xFFFF6F91).withValues(alpha: 0.28 + 0.32 * fullness);
  for (final s in [-1.0, 1.0]) {
    canvas.drawOval(
      Rect.fromCenter(
        center: c + Offset(s * r * 0.6, r * 0.24),
        width: r * 0.3 * (1 + chewWave * 0.3),
        height: r * 0.18 * (1 + chewWave * 0.3),
      ),
      blush,
    );
  }

  // 7. 코 / 부리
  switch (id) {
    case 'bear' || 'dog':
      canvas.drawOval(
        Rect.fromCenter(
          center: c + Offset(0, r * 0.2),
          width: r * 0.22,
          height: r * 0.15,
        ),
        Paint()..color = ink,
      );
      canvas.drawCircle(
        c + Offset(-r * 0.04, r * 0.17),
        r * 0.025,
        Paint()..color = Colors.white70,
      );
    case 'penguin':
      final beak = Path()
        ..moveTo(c.dx - r * 0.12, c.dy + r * 0.2)
        ..lineTo(c.dx, c.dy + r * 0.1)
        ..lineTo(c.dx + r * 0.12, c.dy + r * 0.2)
        ..lineTo(c.dx, c.dy + r * 0.28)
        ..close();
      canvas.drawPath(beak, Paint()..color = const Color(0xFFFFA726));
    case 'cat' || 'rabbit':
      canvas.drawOval(
        Rect.fromCenter(
          center: c + Offset(0, r * 0.2),
          width: r * 0.14,
          height: r * 0.1,
        ),
        Paint()..color = const Color(0xFFFF8A9B),
      );
    default:
      for (final s in [-1.0, 1.0]) {
        canvas.drawCircle(
          c + Offset(s * r * 0.08, r * 0.24),
          r * 0.03,
          Paint()..color = const Color(0xFFF48FB1),
        );
      }
  }

  if (id == 'cat') {
    final whisker = Paint()
      ..color = ink.withValues(alpha: 0.55)
      ..strokeWidth = r * 0.02
      ..strokeCap = StrokeCap.round;
    for (final s in [-1.0, 1.0]) {
      for (var k = -1; k <= 1; k++) {
        canvas.drawLine(
          c + Offset(s * r * 0.32, r * 0.3 + k * r * 0.07),
          c + Offset(s * r * 0.8, r * 0.24 + k * r * 0.13),
          whisker,
        );
      }
    }
  }

  // 8. 입 (아~ 벌리기 / 오물오물 / 활짝 웃음)
  final m = c + Offset(0, r * 0.44);
  final mouthPaint = Paint()..color = const Color(0xFF8E2435);
  final tongue = Paint()..color = const Color(0xFFFF8FA3);
  final lineInk = Paint()
    ..color = ink
    ..style = PaintingStyle.stroke
    ..strokeWidth = r * 0.045
    ..strokeCap = StrokeCap.round;
  if (finished) {
    final smile = Path()
      ..moveTo(m.dx - r * 0.24, m.dy - r * 0.04)
      ..quadraticBezierTo(
        m.dx,
        m.dy + r * 0.34,
        m.dx + r * 0.24,
        m.dy - r * 0.04,
      )
      ..close();
    canvas.drawPath(smile, mouthPaint);
    canvas.save();
    canvas.clipPath(smile);
    canvas.drawCircle(m + Offset(0, r * 0.22), r * 0.15, tongue);
    canvas.restore();
  } else if (chewing) {
    final wob = sin(chew * pi * 6) * r * 0.03;
    final p = Path()
      ..moveTo(m.dx - r * 0.13, m.dy + wob)
      ..quadraticBezierTo(
        m.dx - r * 0.065,
        m.dy - r * 0.05 + wob,
        m.dx,
        m.dy + wob,
      )
      ..quadraticBezierTo(
        m.dx + r * 0.065,
        m.dy + r * 0.05 + wob,
        m.dx + r * 0.13,
        m.dy + wob,
      );
    canvas.drawPath(p, lineInk);
  } else if (mouthOpen > 0.05) {
    final rect = Rect.fromCenter(
      center: m + Offset(0, r * 0.06 * mouthOpen),
      width: r * (0.2 + 0.16 * mouthOpen),
      height: r * (0.07 + 0.34 * mouthOpen),
    );
    final mp = Path()..addOval(rect);
    canvas.drawPath(mp, mouthPaint);
    canvas.save();
    canvas.clipPath(mp);
    canvas.drawCircle(
      Offset(rect.center.dx, rect.bottom - rect.height * 0.12),
      rect.width * 0.38,
      tongue,
    );
    canvas.restore();
    if (id == 'rabbit') {
      final teeth = Paint()..color = Colors.white;
      canvas.drawRect(
        Rect.fromLTWH(
          rect.center.dx - r * 0.07,
          rect.top - r * 0.005,
          r * 0.065,
          r * 0.08,
        ),
        teeth,
      );
      canvas.drawRect(
        Rect.fromLTWH(
          rect.center.dx + r * 0.005,
          rect.top - r * 0.005,
          r * 0.065,
          r * 0.08,
        ),
        teeth,
      );
    }
  } else if (id == 'penguin' || id == 'unicorn') {
    canvas.drawArc(
      Rect.fromCenter(
        center: m + Offset(0, -r * 0.04),
        width: r * 0.26,
        height: r * 0.16,
      ),
      0,
      pi,
      false,
      lineInk,
    );
  } else {
    for (final s in [-1.0, 1.0]) {
      canvas.drawArc(
        Rect.fromCenter(
          center: m + Offset(s * r * 0.07, -r * 0.02),
          width: r * 0.14,
          height: r * 0.12,
        ),
        0,
        pi,
        false,
        lineInk,
      );
    }
  }

  // 9. 입가에 묻은 아이스크림 (먹은 맛 색깔 그대로!)
  const spots = [
    Offset(-0.2, 0.54),
    Offset(0.24, 0.52),
    Offset(-0.04, 0.64),
    Offset(0.12, 0.36),
  ];
  for (var i = 0; i < smudges.length && i < spots.length; i++) {
    final p = c + spots[i] * r;
    canvas.drawCircle(p, r * 0.065, Paint()..color = smudges[i]);
    canvas.drawCircle(
      p + Offset(-r * 0.02, -r * 0.02),
      r * 0.02,
      Paint()..color = Colors.white.withValues(alpha: 0.8),
    );
  }

  canvas.restore();
}

void _drawFeedIceCream(
  Canvas canvas, {
  required Offset base,
  required _FeedGeometry g,
  required List<_StackedScoop> remaining,
  required bool bitten,
  required double tilt,
}) {
  final sr = g.scoopR;
  canvas.save();
  canvas.translate(base.dx, base.dy);
  canvas.rotate(tilt);

  // 바삭한 와플 콘
  final cone = Path()
    ..moveTo(-sr * 0.95, 0)
    ..lineTo(sr * 0.95, 0)
    ..lineTo(0, g.coneH)
    ..close();
  canvas.drawPath(
    cone,
    Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFFE8BE74), Color(0xFFC99549), Color(0xFFA6783D)],
      ).createShader(Rect.fromLTWH(-sr, 0, sr * 2, g.coneH)),
  );
  canvas.save();
  canvas.clipPath(cone);
  final grid = Paint()
    ..color = const Color(0x5C6D4C41)
    ..strokeWidth = max(1.0, sr * 0.06);
  for (var i = -5; i <= 5; i++) {
    final x = i * sr * 0.38;
    canvas.drawLine(
      Offset(x - sr * 0.6, 0),
      Offset(x + sr * 0.6, g.coneH),
      grid,
    );
    canvas.drawLine(
      Offset(x + sr * 0.6, 0),
      Offset(x - sr * 0.6, g.coneH),
      grid,
    );
  }
  canvas.drawRect(
    Rect.fromLTWH(-sr, g.coneH * 0.45, sr * 2, g.coneH * 0.28),
    Paint()..color = const Color(0xFFFF80AB),
  );
  canvas.restore();
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: sr * 2.1, height: sr * 0.34),
      Radius.circular(sr * 0.17),
    ),
    Paint()..color = const Color(0xFFD7A86E),
  );

  // 차곡차곡 스쿱 (맨 위는 한 입 베어 문 자국)
  for (var i = 0; i < remaining.length; i++) {
    final s = remaining[i];
    _drawFeedScoop(
      canvas,
      Offset(0, -sr * 0.6 - i * g.step),
      s.isTopping ? sr * 0.62 : sr,
      s,
      bitten: bitten && i == remaining.length - 1,
    );
  }
  canvas.restore();
}

void _drawFeedScoop(
  Canvas canvas,
  Offset c,
  double r,
  _StackedScoop s, {
  bool bitten = false,
}) {
  if (s.isTopping) {
    // 🍒 체리
    final stem = Path()
      ..moveTo(c.dx, c.dy - r * 0.6)
      ..quadraticBezierTo(
        c.dx + r * 0.3,
        c.dy - r * 1.3,
        c.dx + r * 0.7,
        c.dy - r * 1.45,
      );
    canvas.drawPath(
      stem,
      Paint()
        ..color = const Color(0xFF6D4C41)
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.14
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: c + Offset(r * 0.85, -r * 1.35),
        width: r * 0.6,
        height: r * 0.3,
      ),
      Paint()..color = const Color(0xFF66BB6A),
    );
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.35, -0.4),
          colors: [Color(0xFFFF8A80), Color(0xFFE53935), Color(0xFFB71C1C)],
          stops: [0.0, 0.6, 1.0],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: c + Offset(-r * 0.35, -r * 0.35),
        width: r * 0.35,
        height: r * 0.22,
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.7),
    );
    return;
  }

  if (bitten) {
    canvas.saveLayer(Rect.fromCircle(center: c, radius: r * 1.8), Paint());
  }
  final body = Paint()
    ..shader = RadialGradient(
      center: const Alignment(-0.32, -0.38),
      radius: 0.98,
      colors: [
        Colors.white,
        s.flavor.lightColor,
        s.flavor.color,
        s.flavor.darkColor,
      ],
      stops: const [0.0, 0.25, 0.75, 1.0],
    ).createShader(Rect.fromCircle(center: c, radius: r));
  canvas.drawCircle(c, r, body);
  for (var i = -2; i <= 2; i++) {
    canvas.drawCircle(c + Offset(i * r * 0.38, r * 0.62), r * 0.33, body);
  }
  canvas.drawOval(
    Rect.fromCenter(
      center: c + Offset(-r * 0.35, -r * 0.38),
      width: r * 0.42,
      height: r * 0.24,
    ),
    Paint()..color = Colors.white.withValues(alpha: 0.65),
  );
  const sprinkleColors = [
    Color(0xFFFF4081),
    Color(0xFF00E5FF),
    Color(0xFFFFEA00),
  ];
  final pts = [
    Offset(-r * 0.48, -r * 0.2),
    Offset(r * 0.42, -r * 0.3),
    Offset(-r * 0.52, r * 0.15),
    Offset(r * 0.5, r * 0.16),
  ];
  for (var k = 0; k < pts.length; k++) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: c + pts[k], width: r * 0.24, height: r * 0.11),
        Radius.circular(r * 0.06),
      ),
      Paint()..color = k == 0 ? s.flavor.chipColor : sprinkleColors[k % 3],
    );
  }
  if (s.hasSyrup) {
    final syrup = Path()
      ..moveTo(c.dx - r * 0.65, c.dy - r * 0.35)
      ..quadraticBezierTo(
        c.dx - r * 0.32,
        c.dy + r * 0.05,
        c.dx - r * 0.15,
        c.dy - r * 0.45,
      )
      ..quadraticBezierTo(
        c.dx + r * 0.1,
        c.dy + r * 0.15,
        c.dx + r * 0.35,
        c.dy - r * 0.4,
      )
      ..quadraticBezierTo(
        c.dx + r * 0.55,
        c.dy - r * 0.05,
        c.dx + r * 0.65,
        c.dy - r * 0.3,
      );
    canvas.drawPath(
      syrup,
      Paint()
        ..color = s.flavor.id == 'choco'
            ? const Color(0xFFFF4081)
            : const Color(0xFF4E342E)
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.13
        ..strokeCap = StrokeCap.round,
    );
  }
  if (bitten) {
    final clear = Paint()..blendMode = BlendMode.clear;
    canvas.drawCircle(c + Offset(r * 0.62, -r * 0.62), r * 0.38, clear);
    canvas.drawCircle(c + Offset(r * 0.18, -r * 0.92), r * 0.3, clear);
    canvas.drawCircle(c + Offset(r * 0.95, -r * 0.18), r * 0.28, clear);
    canvas.restore();
  }
}
