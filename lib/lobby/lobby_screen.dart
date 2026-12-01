import '../games/fossil_dig/fossil_dig_game.dart';
import '../games/snow_globe/snow_globe_game.dart';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../core/theme/kids_theme.dart';

import '../core/audio/audio_manager.dart';
import '../games/balloon_pop/balloon_pop_game.dart';
import '../games/shape_coloring/shape_coloring_game.dart';
import '../games/hidden_object/hidden_object_game.dart';
import '../games/spot_difference/spot_difference_game.dart';
import '../games/memory_match/memory_match_game.dart';
import '../games/fruit_slicer/fruit_slicer_game.dart';
import '../games/feed_animals/feed_animals_game.dart';
import '../games/whack_a_mole/whack_a_mole_game.dart';
import '../games/dino_jump/dino_jump_game.dart';
import '../games/brick_breaker/brick_breaker_game.dart';
import '../games/xylophone/xylophone_game.dart';
import '../games/bubble_pop/bubble_pop_game.dart';
import '../games/decalcomania/decalcomania_game.dart';
import '../games/tower_builder/tower_builder_game.dart';
import '../games/mini_racing/mini_racing_game.dart';
import '../games/fishing_game/fishing_game_game.dart';
import '../games/connect_dots/connect_dots_game.dart';
import '../games/tracing/tracing_game.dart';
import '../games/jigsaw_puzzle/jigsaw_puzzle_game.dart';
import '../games/maze_escape/maze_escape_game.dart';
import '../games/block_builder/block_builder_game.dart';
import '../games/pacman/pacman_game.dart';
import '../games/snake/snake_game.dart';
import '../games/slide_puzzle/slide_puzzle_game.dart';
import '../games/color_mixing/color_mixing_game.dart';
import '../games/cooking/cooking_game.dart';
import '../games/car_wash/car_wash_game.dart';
import '../games/tooth_brushing/tooth_brushing_game.dart';
import '../games/pet_hospital/pet_hospital_game.dart';
import '../games/firefighter/firefighter_game.dart';
import '../games/car_builder/car_builder_game.dart';
import '../games/shape_sorting/shape_sorting_game.dart';
import '../games/egg_surprise/egg_surprise_game.dart';
import '../games/claw_machine/claw_machine_game.dart';
import '../games/cotton_candy/cotton_candy_game.dart';
import '../games/ice_cream_tower/ice_cream_tower_game.dart';
import '../core/widgets/skin_select_modal.dart';
import '../core/widgets/pacman_icon.dart';

// ─── Background cloud painter ────────────────────────────────────────────────
class _CloudPainter extends CustomPainter {
  final double animValue;
  _CloudPainter(this.animValue);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.white.withValues(alpha: 0.55);
    // Draw a few soft cloud blobs at fixed relative positions
    _drawCloud(canvas, paint, size, 0.10, 0.08, 60, animValue * 6);
    _drawCloud(canvas, paint, size, 0.75, 0.05, 50, -animValue * 5);
    _drawCloud(canvas, paint, size, 0.40, 0.18, 40, animValue * 4);
    _drawCloud(canvas, paint, size, 0.85, 0.22, 35, -animValue * 3);
    _drawCloud(canvas, paint, size, 0.20, 0.30, 28, animValue * 3.5);
  }

  void _drawCloud(Canvas canvas, Paint paint, Size size,
      double xRel, double yRel, double r, double drift) {
    final cx = size.width * xRel + drift;
    final cy = size.height * yRel;
    canvas.drawCircle(Offset(cx, cy), r, paint);
    canvas.drawCircle(Offset(cx + r * 0.7, cy + r * 0.1), r * 0.75, paint);
    canvas.drawCircle(Offset(cx - r * 0.65, cy + r * 0.15), r * 0.65, paint);
    canvas.drawCircle(Offset(cx + r * 0.4, cy - r * 0.3), r * 0.55, paint);
  }

  @override
  bool shouldRepaint(_CloudPainter old) => old.animValue != animValue;
}

// ─── Star painter ────────────────────────────────────────────────────────────
class _StarPainter extends CustomPainter {
  final double animValue;
  final List<_StarDot> stars;
  _StarPainter(this.animValue, this.stars);

  @override
  void paint(Canvas canvas, Size size) {
    for (final s in stars) {
      final opacity = 0.3 + 0.5 * ((sin((animValue * 2 * pi) + s.phase) + 1) / 2);
      final paint = Paint()..color = Colors.white.withValues(alpha: opacity);
      canvas.drawCircle(
        Offset(size.width * s.x, size.height * s.y),
        s.radius,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_StarPainter old) => old.animValue != animValue;
}

class _StarDot {
  final double x, y, radius, phase;
  _StarDot(this.x, this.y, this.radius, this.phase);
}

// ─── Main Lobby Screen ───────────────────────────────────────────────────────
class LobbyScreen extends StatefulWidget {
  const LobbyScreen({super.key});

  @override
  State<LobbyScreen> createState() => _LobbyScreenState();
}

class _LobbyScreenState extends State<LobbyScreen>
    with TickerProviderStateMixin {
  int _selectedAgeTab = 3;
  late AnimationController _cloudController;
  late AnimationController _bounceController;
  late AnimationController _starController;
  bool get _soundOn => AudioManager.instance.soundEnabled;

  late final List<_StarDot> _stars;

  @override
  void initState() {
    super.initState();

    // Slow drifting clouds
    _cloudController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    )..repeat(reverse: true);

    // Character bounce
    _bounceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);

    // Star twinkle
    _starController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();

    // Generate random stars once
    final rng = Random(42);
    _stars = List.generate(18, (_) => _StarDot(
      rng.nextDouble(),
      rng.nextDouble() * 0.35, // top 35% only
      rng.nextDouble() * 2.5 + 1.0,
      rng.nextDouble() * 2 * pi,
    ));
  }

  @override
  void dispose() {
    _cloudController.dispose();
    _bounceController.dispose();
    _starController.dispose();
    super.dispose();
  }

  void _toggleSound() {
    setState(() {
      AudioManager.instance.toggleSound();
      if (AudioManager.instance.soundEnabled) {
        AudioManager.instance.playClick();
      }
    });
  }

  void _showPrivacyPolicy() {
    AudioManager.instance.playClick();
    showDialog(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.5),
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 40),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(28),
              boxShadow: [
                BoxShadow(
                  color: KidsTheme.blue.withValues(alpha: 0.25),
                  blurRadius: 40,
                  offset: const Offset(0, 12),
                  spreadRadius: 0,
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // ── Gradient Header ────────────────────────────────────
                  Container(
                    padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF4FC3F7), Color(0xFF118AB2)],
                      ),
                    ),
                    child: Column(
                      children: [
                        Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.5),
                              width: 2,
                            ),
                          ),
                          child: const Icon(
                            Icons.shield_rounded,
                            color: Colors.white,
                            size: 36,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          '개인정보 처리방침',
                          style: GoogleFonts.jua(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '아이들을 위한 안전한 앱을 약속해요',
                          style: GoogleFonts.outfit(
                            fontSize: 13,
                            color: Colors.white.withValues(alpha: 0.85),
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // ── Content ────────────────────────────────────────────
                  Flexible(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _PrivacyPolicyItem(
                            icon: Icons.lock_rounded,
                            iconColor: KidsTheme.green,
                            bgColor: const Color(0xFFE8FBF4),
                            title: '데이터 비전송',
                            body: '사용자 데이터를 외부 서버로 일절 전송하지 않습니다. 모든 그림 및 스티커 데이터는 오직 현재 기기(로컬)에만 안전하게 저장됩니다.',
                          ),
                          const SizedBox(height: 10),
                          _PrivacyPolicyItem(
                            icon: Icons.block_rounded,
                            iconColor: KidsTheme.orange,
                            bgColor: const Color(0xFFFFF3E0),
                            title: '완전 무료 & 광고 없음',
                            body: '외부 광고 네트워크 및 인앱 결제를 일절 포함하지 않습니다. 모든 미니 게임과 콘텐츠는 100% 완전 무료로 안심하고 즐길 수 있습니다.',
                          ),
                          const SizedBox(height: 10),
                          _PrivacyPolicyItem(
                            icon: Icons.family_restroom_rounded,
                            iconColor: KidsTheme.purple,
                            bgColor: const Color(0xFFF5EEFF),
                            title: '가족 정책 준수',
                            body: '구글 플레이 가족 정책(Designed for Families) 가이드라인을 철저히 준수합니다.',
                          ),
                          const SizedBox(height: 20),
                          // 안심 메시지
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 14,
                            ),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFFFFF5F8), Color(0xFFEEF6FF)],
                              ),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: KidsTheme.blue.withValues(alpha: 0.2),
                                width: 1.5,
                              ),
                            ),
                            child: Row(
                              children: [
                                const Text('✨', style: TextStyle(fontSize: 20)),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    '안심하고 아이와 함께 즐거운 놀이를 경험하세요!',
                                    style: GoogleFonts.outfit(
                                      fontSize: 13,
                                      color: KidsTheme.textDark,
                                      fontWeight: FontWeight.w600,
                                      height: 1.5,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),
                        ],
                      ),
                    ),
                  ),
                  // ── Close Button ───────────────────────────────────────
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                    child: GestureDetector(
                      onTap: () {
                        AudioManager.instance.playClick();
                        Navigator.of(context).pop();
                      },
                      child: Container(
                        height: 52,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF4FC3F7), Color(0xFF118AB2)],
                          ),
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: KidsTheme.blue.withValues(alpha: 0.35),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          '확인했어요 ✓',
                          style: GoogleFonts.jua(
                            fontSize: 17,
                            color: Colors.white,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

// ── Privacy Policy Item Widget is defined at bottom of file ────────────────

  void _showHighScoresDialog(BuildContext context) {
    showDialog(
      context: context,

      builder: (context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: KidsTheme.toyDecoration(
              color: Colors.white,
              borderRadius: 30,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '🏆 최고 기록 🏆',
                  style: GoogleFonts.jua(
                    fontSize: 32,
                    color: KidsTheme.orange,
                  ),
                ),
                const SizedBox(height: 24),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: KidsTheme.toyDecoration(
                    color: const Color(0xFFFFF3E0),
                    borderRadius: 20,
                  ),
                  child: Column(
                    children: [
                      _buildScoreRow('1위', '9,999점', KidsTheme.yellow),
                      const SizedBox(height: 12),
                      _buildScoreRow('2위', '7,500점', KidsTheme.textLight),
                      const SizedBox(height: 12),
                      _buildScoreRow('3위', '5,200점', KidsTheme.orange),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                GestureDetector(
                  onTap: () {
                    AudioManager.instance.playClick();
                    Navigator.pop(context);
                  },
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: KidsTheme.toyDecoration(
                      color: KidsTheme.green,
                      borderRadius: 18,
                    ),
                    child: Center(
                      child: Text(
                        '닫기 닫기! 👍',
                        style: GoogleFonts.jua(
                          fontSize: 18,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildScoreRow(String rank, String score, Color color) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Icon(Icons.emoji_events, color: color, size: 28),
            const SizedBox(width: 8),
            Text(
              rank,
              style: GoogleFonts.jua(fontSize: 22, color: KidsTheme.textDark),
            ),
          ],
        ),
        Text(
          score,
          style: GoogleFonts.jua(
            fontSize: 22,
            color: KidsTheme.textLight,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // ── Animated sky background (RepaintBoundary for 60fps) ────────────
          RepaintBoundary(
            child: AnimatedBuilder(
              animation: Listenable.merge([_cloudController, _starController]),
              builder: (_, _) {
                return CustomPaint(
                  painter: _StarPainter(_starController.value, _stars),
                  child: CustomPaint(
                    painter: _CloudPainter(_cloudController.value),
                    child: Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Color(0xFF9FD8FF), // dreamy sky blue
                            Color(0xFFB8EDFF),
                            Color(0xFFFFE8F5), // soft cotton candy pink
                            Color(0xFFFFF5CC), // warm lemon cream
                          ],
                          stops: [0.0, 0.3, 0.7, 1.0],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          // ── Main content ─────────────────────────────────────────────────
          SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildHeader(),
                const SizedBox(height: 4),
                Expanded(child: _buildGamesGrid()),
                const SizedBox(height: 12),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Header ───────────────────────────────────────────────────────────────
  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.85),
          borderRadius: BorderRadius.circular(32),
          border: Border.all(color: Colors.white, width: 3),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF8338EC).withValues(alpha: 0.12),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
            BoxShadow(
              color: Colors.white.withValues(alpha: 0.9),
              blurRadius: 4,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: Row(
          children: [
            // Left: Settings / Parents Zone & Version info
            _buildIconButton(
              icon: Icons.shield_rounded,
              color: const Color(0xFF8B5CF6),
              onTap: () {
                _showPrivacyPolicy();
              },
            ),
            const SizedBox(width: 8),

            // Center: Cute 3D Toybox Title
            Expanded(
              child: ScaleTransition(
                  scale: Tween<double>(begin: 0.98, end: 1.02).animate(
                    CurvedAnimation(
                      parent: _bounceController,
                      curve: Curves.easeInOut,
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text(
                              '🧸',
                              style: TextStyle(fontSize: 22),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '키즈 토이 박스',
                              style: GoogleFonts.jua(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                foreground: Paint()
                                  ..style = PaintingStyle.fill
                                  ..color = const Color(0xFFFF5964),
                                shadows: const [
                                  Shadow(
                                    color: Color(0xFFFF9F1C),
                                    offset: Offset(1.5, 1.5),
                                    blurRadius: 0,
                                  ),
                                  Shadow(
                                    color: Colors.black12,
                                    offset: Offset(0, 4),
                                    blurRadius: 8,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Text(
                              '🎁',
                              style: TextStyle(fontSize: 20),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 2),
                      // Subtitle Capsule Tag
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFFA855F7), Color(0xFFEC4899)],
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                          ),
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFFA855F7).withValues(alpha: 0.3),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Text(
                          '✨ 미니 게임 천국 (v1.0.17) ✨',
                          style: GoogleFonts.jua(
                            fontSize: 11,
                            color: Colors.white,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ),

            const SizedBox(width: 8),

            // Right: Sound button (Moved to top-right to prevent accidental mute toggles)
            _buildIconButton(
              icon: _soundOn ? Icons.volume_up_rounded : Icons.volume_off_rounded,
              color: _soundOn
                  ? const Color(0xFF4ADE80)
                  : const Color(0xFFFC8181),
              onTap: _toggleSound,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildIconButton({
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          border: Border.all(color: color.withValues(alpha: 0.5), width: 2),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.3),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Icon(icon, color: color, size: 22),
      ),
    );
  }

  // ── Games Grid ────────────────────────────────────────────────────────────
  Widget _buildGamesGrid() {
    final allGames = _gameData();
    final games = allGames.where((g) => g.minAge == _selectedAgeTab).toList();

    return Column(
      children: [
        _buildAgeTabs(),
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 140, // Allows 2 items on very small phones, 3 on normal, 4+ on tablets
              childAspectRatio: 0.88,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
            ),
            itemCount: games.length,
            itemBuilder: (context, i) => _buildGameTile(games[i]),
          ),
        ),
      ],
    );
  }

  Widget _buildAgeTabs() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.85),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.white, width: 2),
          boxShadow: [
            BoxShadow(
              color: KidsTheme.blue.withValues(alpha: 0.15),
              blurRadius: 8,
              offset: const Offset(0, 4),
            )
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: _buildTabButton(
                title: '🌱 톡톡 쉬운 놀이',
                age: 3,
                activeColor: KidsTheme.green,
              ),
            ),
            Expanded(
              child: _buildTabButton(
                title: '⚡ 척척 도전 놀이',
                age: 6,
                activeColor: KidsTheme.orange,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabButton({required String title, required int age, required Color activeColor}) {
    final bool isActive = _selectedAgeTab == age;
    return GestureDetector(
      onTap: () {
        if (!isActive) {
          AudioManager.instance.playClick();
          setState(() {
            _selectedAgeTab = age;
          });
        }
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeInOut,
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
        decoration: BoxDecoration(
          color: isActive ? activeColor : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          boxShadow: isActive
              ? [
                  BoxShadow(
                    color: activeColor.withValues(alpha: 0.40),
                    blurRadius: 6,
                    offset: const Offset(0, 3),
                  )
                ]
              : null,
        ),
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              title,
              style: GoogleFonts.jua(
                fontSize: 16,
                color: isActive ? Colors.white : KidsTheme.textLight,
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ── Game Tile ─────────────────────────────────────────────────────────────
  Widget _buildGameTile(_GameData game) {
    return _TappableTile(
      onTap: game.onTap,
      child: Container(
        decoration: KidsTheme.gradientDecoration(
          colors: game.gradientColors,
          borderRadius: 22,
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            Positioned(
              top: -16,
              right: -16,
              child: Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.20),
                ),
              ),
            ),
            Positioned(
              bottom: -10,
              left: -10,
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.15),
                ),
              ),
            ),
            Positioned.fill(
              child: Padding(
                padding: const EdgeInsets.all(6.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    game.customIcon ?? (game.emoji == '🟡' ? const PacmanIcon(size: 40) : Text(game.emoji, style: const TextStyle(fontSize: 38, fontFamilyFallback: ['Noto Color Emoji', 'Apple Color Emoji', 'Segoe UI Emoji']))),
                    const SizedBox(height: 4),
                    Text(
                      game.title,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.jua(
                        fontSize: 14,
                        color: Colors.white,
                        height: 1.2,
                        shadows: const [
                          Shadow(
                            color: Colors.black26,
                            offset: Offset(0, 1.5),
                            blurRadius: 2,
                          )
                        ],
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ),
            if (game.isNew)
              Positioned(
                top: 8,
                left: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.redAccent,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'NEW',
                    style: GoogleFonts.jua(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ── Game Data ─────────────────────────────────────────────────────────────
  // 모든 미니 게임이 100% 완전 무료로 제공됩니다.
  List<_GameData> _gameData() {
    return [
      _GameData(
        title: '마법 스노우볼',
        emoji: '🔮',
        customIcon: const Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            Text('🔮', style: TextStyle(fontSize: 40)),
            Positioned(
              right: -8,
              top: -4,
              child: Text('❄️', style: TextStyle(fontSize: 20)),
            ),
            Positioned(
              left: -8,
              bottom: -2,
              child: Text('✨', style: TextStyle(fontSize: 18)),
            ),
          ],
        ),
        gradientColors: const [Color(0xFF64B5F6), Color(0xFF5C6BC0)],
        isNew: true,
        onTap: () { AudioManager.instance.playClick(); Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SnowGlobeGame())); },
      ),
      _GameData(
        title: '공룡 화석 발굴',
        emoji: '🦴',
        gradientColors: const [Color(0xFF75AC80), Color(0xFF477F64)],
        isNew: true,
        onTap: () { AudioManager.instance.playClick(); Navigator.of(context).push(MaterialPageRoute(builder: (_) => const FossilDigGame())); },
      ),
      // ── [줄 1] 최상단 첫인상
      _GameData(
        title: '무지개 솜사탕',
        emoji: '🍭',
        customIcon: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            const Text('☁️', style: TextStyle(fontSize: 38)),
            Positioned(
              top: -6, right: -6,
              child: const Text('🍭', style: TextStyle(fontSize: 19)),
            ),
            Positioned(
              bottom: -4, left: -4,
              child: const Text('🌈', style: TextStyle(fontSize: 17)),
            ),
          ],
        ),
        gradientColors: KidsTheme.gameGradients['pink'] ?? const [Color(0xFFFF80AB), Color(0xFFEC407A)],
        isNew: true,
        onTap: () { AudioManager.instance.playClick(); Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CottonCandyGame())); },
      ),
      _GameData(
        title: '아이스크림 타워',
        minAge: 6,
        emoji: '🍦',
        customIcon: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            const Text('🍦', style: TextStyle(fontSize: 38)),
            Positioned(
              top: -6, right: -6,
              child: const Text('🍒', style: TextStyle(fontSize: 18)),
            ),
            Positioned(
              bottom: -4, left: -4,
              child: const Text('🍓', style: TextStyle(fontSize: 17)),
            ),
          ],
        ),
        gradientColors: KidsTheme.gameGradients['teal'] ?? const [Color(0xFF26A69A), Color(0xFF00796B)],
        isNew: true,
        onTap: () { AudioManager.instance.playClick(); Navigator.of(context).push(MaterialPageRoute(builder: (_) => const IceCreamTowerGame())); },
      ),
      _GameData(
        title: '톡톡 알 깨기',
        emoji: '🥚',
        customIcon: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            const Text('🥚', style: TextStyle(fontSize: 38)),
            Positioned(
              top: -6, right: -6,
              child: const Text('🦖', style: TextStyle(fontSize: 18)),
            ),
            Positioned(
              bottom: -4, left: -4,
              child: const Text('🐣', style: TextStyle(fontSize: 18)),
            ),
          ],
        ),
        gradientColors: KidsTheme.gameGradients['amber'] ?? const [Color(0xFFFFB74D), Color(0xFFFF8F00)],
        isNew: true,
        onTap: () { AudioManager.instance.playClick(); Navigator.of(context).push(MaterialPageRoute(builder: (_) => const EggSurpriseGame())); },
      ),
      _GameData(
        title: '모양 쏙쏙',
        emoji: '🧲',
        customIcon: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            const Text('🧲', style: TextStyle(fontSize: 38)),
            Positioned(
              top: -6, right: -6,
              child: const Text('🔵', style: TextStyle(fontSize: 18)),
            ),
            Positioned(
              bottom: -4, left: -4,
              child: const Text('🔺', style: TextStyle(fontSize: 16)),
            ),
          ],
        ),
        gradientColors: KidsTheme.gameGradients['indigo'] ?? const [Color(0xFF7986CB), Color(0xFF3F51B5)],
        isNew: true,
        onTap: () { AudioManager.instance.playClick(); Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ShapeSortingGame())); },
      ),
      _GameData(
        title: '인형 뽑기',
        minAge: 6,
        emoji: '🕹️',
        customIcon: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            const Text('🕹️', style: TextStyle(fontSize: 38)),
            Positioned(
              top: -6, right: -6,
              child: const Text('🧸', style: TextStyle(fontSize: 19)),
            ),
            Positioned(
              bottom: -4, left: -4,
              child: const Text('🎁', style: TextStyle(fontSize: 17)),
            ),
          ],
        ),
        gradientColors: KidsTheme.gameGradients['purple'] ?? const [Color(0xFFAB47BC), Color(0xFF7B1FA2)],
        isNew: true,
        onTap: () { AudioManager.instance.playClick(); Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ClawMachineGame())); },
      ),
      _GameData(
        title: '출동! 소방대',
        emoji: '🚒',
        customIcon: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            const Text('🚒', style: TextStyle(fontSize: 40)),
            Positioned(
              top: -6, right: -6,
              child: const Text('🚨', style: TextStyle(fontSize: 18)),
            ),
            Positioned(
              bottom: -4, left: -4,
              child: const Text('💦', style: TextStyle(fontSize: 18)),
            ),
          ],
        ),
        gradientColors: KidsTheme.gameGradients['red'] ?? const [Color(0xFFFF5964), Color(0xFFE84393)],
        onTap: () { AudioManager.instance.playClick(); Navigator.of(context).push(MaterialPageRoute(builder: (_) => const FirefighterGame())); },
      ),
      _GameData(
        title: '자동차 조립소',
        minAge: 6,
        emoji: '🔧',
        customIcon: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            const Text('🚙', style: TextStyle(fontSize: 40)),
            Positioned(
              top: -6, right: -6,
              child: const Text('🔧', style: TextStyle(fontSize: 20)),
            ),
            Positioned(
              bottom: -4, left: -4,
              child: const Text('⚙️', style: TextStyle(fontSize: 16)),
            ),
          ],
        ),
        gradientColors: KidsTheme.gameGradients['orange'] ?? const [Color(0xFFFF9F1C), Color(0xFFFF6B35)],
        isNew: false,
        onTap: () {
          AudioManager.instance.playClick();
          Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CarBuilderGame()));
        },
      ),
      _GameData(
        title: '요리조리 자동차',
        minAge: 6,
        emoji: '🏎️',
        gradientColors: KidsTheme.gameGradients['red']!,
        onTap: () { 
          AudioManager.instance.playClick();
          Navigator.of(context).push(MaterialPageRoute(builder: (_) => const MiniRacingGame()));
        },
      ),

      // ── [줄 2] 역할놀이 & 요리사
      _GameData(
        title: '꼬마 동물 병원',
        minAge: 6,
        emoji: '🏥',
        customIcon: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            const Text('🏥', style: TextStyle(fontSize: 38)),
            Positioned(
              top: -6, right: -6,
              child: const Text('🩺', style: TextStyle(fontSize: 18)),
            ),
            Positioned(
              bottom: -4, left: -4,
              child: const Text('✨', style: TextStyle(fontSize: 16)),
            ),
          ],
        ),
        gradientColors: KidsTheme.gameGradients['teal'] ?? const [Color(0xFF26A69A), Color(0xFF00897B)],
        onTap: () { AudioManager.instance.playClick(); Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PetHospitalGame())); },
      ),
      _GameData(
        title: '풍선 팡팡',
        emoji: '🎈',
        gradientColors: KidsTheme.gameGradients['pink']!,
        onTap: () { AudioManager.instance.playClick(); Navigator.of(context).push(MaterialPageRoute(builder: (_) => const BalloonPopGame())); },
      ),
      _GameData(
        title: '요리사 놀이',
        minAge: 6,
        emoji: '🍳',
        gradientColors: KidsTheme.gameGradients['amber']!,
        onTap: () { AudioManager.instance.playClick(); Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CookingGame())); },
      ),

      // ── [줄 3] 신나는 세차장 & 액션 공룡 & 비눗방울
      _GameData(
        title: '삐까번쩍 세차장',
        emoji: '🚗',
        customIcon: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            const Text('🚗', style: TextStyle(fontSize: 42)),
            Positioned(
              top: -6, right: -6,
              child: const Text('🫧', style: TextStyle(fontSize: 24)),
            ),
            Positioned(
              bottom: -4, left: -4,
              child: const Text('🧼', style: TextStyle(fontSize: 18)),
            ),
          ],
        ),
        gradientColors: KidsTheme.gameGradients['teal']!,
        onTap: () { AudioManager.instance.playClick(); Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CarWashGame())); },
      ),
      _GameData(
        title: '공룡 점프',
        minAge: 6,
        emoji: '🦖',
        gradientColors: KidsTheme.gameGradients['teal']!,
        onTap: () { 
          SkinSelectModal.show(
            context,
            gameTitle: '공룡 점프',
            defaultSkin: '🦖',
            gameSkins: const ['🦕', '🐎', '🐕', '🐇', '🦘', '🐆', '🐉', '🐢'],
            onStart: (skin) {
              Navigator.of(context).push(MaterialPageRoute(builder: (_) => DinoJumpGame(playerEmoji: skin)));
            },
          );
        },
      ),
      _GameData(
        title: '비눗방울 톡톡',
        emoji: '🫧',
        gradientColors: KidsTheme.gameGradients['blue']!,
        onTap: () { AudioManager.instance.playClick(); Navigator.of(context).push(MaterialPageRoute(builder: (_) => const BubblePopGame())); },
      ),

      // ── [줄 4] 아케이드 액션 & 낚시 놀이
      _GameData(
        title: '과일 쓱싹',
        minAge: 6,
        emoji: '🍉',
        gradientColors: KidsTheme.gameGradients['red']!,
        onTap: () { AudioManager.instance.playClick(); Navigator.of(context).push(MaterialPageRoute(builder: (_) => const FruitSlicerGame())); },
      ),
      _GameData(
        title: '두더지 잡기',
        emoji: '🐹',
        gradientColors: KidsTheme.gameGradients['brown']!,
        onTap: () { AudioManager.instance.playClick(); Navigator.of(context).push(MaterialPageRoute(builder: (_) => const WhackAMoleGame())); },
      ),
      _GameData(
        title: '낚시 놀이',
        emoji: '🎣',
        gradientColors: KidsTheme.gameGradients['teal']!,
        onTap: () { 
          SkinSelectModal.show(
            context,
            gameTitle: '낚시 놀이',
            defaultSkin: '🎣',
            gameSkins: const ['🧲', '🔱', '🦈', '🦑'],
            onStart: (skin) {
              Navigator.of(context).push(MaterialPageRoute(builder: (_) => FishingGame(hookEmoji: skin)));
            },
          );
        },
      ),

      // ── [줄 5] 퍼즐 & 미술 & 실로폰
      _GameData(
        title: '직소 퍼즐',
        minAge: 6,
        emoji: '🧩',
        gradientColors: KidsTheme.gameGradients['pink']!,
        onTap: () { AudioManager.instance.playClick(); Navigator.of(context).push(MaterialPageRoute(builder: (_) => const JigsawPuzzleGame())); },
      ),
      _GameData(
        title: '색깔 섞기',
        emoji: '🎨',
        gradientColors: KidsTheme.gameGradients['purple']!,
        onTap: () { AudioManager.instance.playClick(); Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ColorMixingGame())); },
      ),
      _GameData(
        title: '실로폰 연주',
        emoji: '🎹',
        gradientColors: KidsTheme.gameGradients['pink']!,
        onTap: () { AudioManager.instance.playClick(); Navigator.of(context).push(MaterialPageRoute(builder: (_) => const XylophoneGame())); },
      ),

      // ── [줄 6] 관찰력 게임 & 먹보 미로
      _GameData(
        title: '숨은 그림',
        minAge: 6,
        emoji: '🔍',
        gradientColors: KidsTheme.gameGradients['blue']!,
        onTap: () { AudioManager.instance.playClick(); Navigator.of(context).push(MaterialPageRoute(builder: (_) => const HiddenObjectGame())); },
      ),
      _GameData(
        title: '짝맞추기',
        minAge: 6,
        emoji: '🃏',
        gradientColors: KidsTheme.gameGradients['orange']!,
        onTap: () { AudioManager.instance.playClick(); Navigator.of(context).push(MaterialPageRoute(builder: (_) => const MemoryMatchGame())); },
      ),
      _GameData(
        title: '먹보 미로',
        minAge: 6,
        emoji: '🟡',
        gradientColors: KidsTheme.gameGradients['amber']!,
        onTap: () {
          SkinSelectModal.show(
            context,
            gameTitle: '먹보 미로',
            defaultSkin: '🟡',
            gameSkins: const ['🐥', '🐱', '🐶', '🐸'],
            onStart: (skin) {
              Navigator.of(context).push(MaterialPageRoute(builder: (_) => PacmanGame(playerSkin: skin)));
            },
          );
        },
      ),

      // ── [줄 7] 탈출 & 레트로 & 틀린 그림
      _GameData(
        title: '미로 찾기',
        minAge: 6,
        emoji: '🧭',
        gradientColors: KidsTheme.gameGradients['green']!,
        onTap: () { AudioManager.instance.playClick(); Navigator.of(context).push(MaterialPageRoute(builder: (_) => const MazeEscapeGame())); },
      ),
      _GameData(
        title: '신나는 벽돌깨기',
        minAge: 6,
        emoji: '🧱',
        gradientColors: KidsTheme.gameGradients['orange']!,
        onTap: () { AudioManager.instance.playClick(); Navigator.of(context).push(MaterialPageRoute(builder: (_) => const BrickBreakerGame())); },
      ),
      _GameData(
        title: '틀린 그림',
        minAge: 6,
        emoji: '🕵️',
        gradientColors: KidsTheme.gameGradients['purple']!,
        onTap: () { AudioManager.instance.playClick(); Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SpotDifferenceGame())); },
      ),

      // ── [줄 8] 창의 블럭 & 슬라이드 & 지렁이
      _GameData(
        title: '블럭 조립',
        minAge: 6,
        emoji: '🧩',
        gradientColors: KidsTheme.gameGradients['indigo']!,
        onTap: () { AudioManager.instance.playClick(); Navigator.of(context).push(MaterialPageRoute(builder: (_) => const BlockBuilderGame())); },
      ),
      _GameData(
        title: '슬라이드 퍼즐',
        minAge: 6,
        emoji: '🔢',
        gradientColors: KidsTheme.gameGradients['teal']!,
        onTap: () { AudioManager.instance.playClick(); Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SlidePuzzleGame())); },
      ),
      _GameData(
        title: '지렁이 탐험',
        minAge: 6,
        emoji: '🐛',
        gradientColors: KidsTheme.gameGradients['lime']!,
        onTap: () {
          SkinSelectModal.show(
            context,
            gameTitle: '지렁이 탐험',
            defaultSkin: '🐛',
            gameSkins: const ['🐍', '🐲', '🦄', '🐊'],
            onStart: (skin) {
              Navigator.of(context).push(MaterialPageRoute(builder: (_) => SnakeGame(playerSkin: skin)));
            },
          );
        },
      ),

      // ── [줄 9] 학습 & 그리기 & 따라 쓰기
      _GameData(
        title: '모양 색칠',
        emoji: '🖌️',
        gradientColors: KidsTheme.gameGradients['yellow']!,
        onTap: () { AudioManager.instance.playClick(); Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ShapeColoringGame())); },
      ),
      _GameData(
        title: '점 잇기',
        emoji: '✏️',
        gradientColors: KidsTheme.gameGradients['lime']!,
        onTap: () { AudioManager.instance.playClick(); Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ConnectDotsGame())); },
      ),
      _GameData(
        title: '따라 쓰기',
        emoji: '🖍️',
        gradientColors: KidsTheme.gameGradients['yellow']!,
        onTap: () { AudioManager.instance.playClick(); Navigator.of(context).push(MaterialPageRoute(builder: (_) => const TracingGame())); },
      ),

      // ── [줄 10] 감성 놀이 & 생활 습관 치카치카
      _GameData(
        title: '데칼코마니',
        emoji: '🦋',
        gradientColors: KidsTheme.gameGradients['pink']!,
        onTap: () { AudioManager.instance.playClick(); Navigator.of(context).push(MaterialPageRoute(builder: (_) => const DecalcomaniaGame())); },
      ),
      _GameData(
        title: '동물 맘마',
        emoji: '🐰',
        gradientColors: KidsTheme.gameGradients['green']!,
        onTap: () { AudioManager.instance.playClick(); Navigator.of(context).push(MaterialPageRoute(builder: (_) => const FeedAnimalsGame())); },
      ),
      _GameData(
        title: '치카치카',
        emoji: '🪥',
        customIcon: Stack(
          clipBehavior: Clip.none,
          children: [
            const Text('🪥', style: TextStyle(fontSize: 34)),
            Positioned(
              top: -6, right: -6,
              child: const Text('✨', style: TextStyle(fontSize: 16)),
            ),
            Positioned(
              bottom: -4, left: -4,
              child: const Text('🫧', style: TextStyle(fontSize: 18)),
            ),
          ],
        ),
        gradientColors: KidsTheme.gameGradients['teal'] ?? const [Color(0xFF26A69A), Color(0xFF00897B)],
        onTap: () { AudioManager.instance.playClick(); Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ToothBrushingGame())); },
      ),

      // ── [줄 11] 마지막 하단
      _GameData(
        title: '탑 쌓기',
        minAge: 6,
        emoji: '🏗️',
        gradientColors: KidsTheme.gameGradients['purple']!,
        onTap: () { AudioManager.instance.playClick(); Navigator.of(context).push(MaterialPageRoute(builder: (_) => const TowerBuilderGame())); },
      ),
    ];
  }
}

// ─── Tappable Tile with press animation ──────────────────────────────────────
class _TappableTile extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;

  const _TappableTile({required this.child, required this.onTap});

  @override
  State<_TappableTile> createState() => _TappableTileState();
}

class _TappableTileState extends State<_TappableTile>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
    );
    _scale = Tween(begin: 1.0, end: 0.92).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeOut),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => _ctrl.forward(),
      onTapUp: (_) {
        _ctrl.reverse();
        widget.onTap();
      },
      onTapCancel: () => _ctrl.reverse(),
      child: ScaleTransition(scale: _scale, child: widget.child),
    );
  }
}

// ─── Game Data Model ──────────────────────────────────────────────────────────
class _GameData {
  final String title;
  final String emoji;
  final Widget? customIcon;
  final List<Color> gradientColors;
  final VoidCallback onTap;
  final VoidCallback? onTrophyTap;
  final bool isNew;
  final int minAge;

  _GameData({
    required this.title,
    required this.emoji,
    this.customIcon,
    required this.gradientColors,
    required this.onTap,
    this.isNew = false,
    this.minAge = 3,
  }) : onTrophyTap = null;
}

// ── Privacy Policy Item Widget ──────────────────────────────────────────────
class _PrivacyPolicyItem extends StatelessWidget {
  const _PrivacyPolicyItem({
    required this.icon,
    required this.iconColor,
    required this.bgColor,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final Color iconColor;
  final Color bgColor;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: iconColor, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.outfit(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: KidsTheme.textDark,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  body,
                  style: GoogleFonts.outfit(
                    fontSize: 12.5,
                    color: KidsTheme.textLight,
                    height: 1.6,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
