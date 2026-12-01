part of '../shape_sorting_game.dart';

/// 고급 원목 장난감 판 모서리 금장/황동 리벳 핀
class _WoodPeg extends StatelessWidget {
  const _WoodPeg();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 18,
      height: 18,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const RadialGradient(
          center: Alignment(-0.3, -0.35),
          radius: 0.85,
          colors: [
            Color(0xFFFFF59D),
            Color(0xFFFFCA28),
            Color(0xFFF57F17),
          ],
        ),
        border: Border.all(color: const Color(0xFFFFF8E1), width: 1.8),
        boxShadow: const [
          BoxShadow(
            color: Color(0x40795548),
            offset: Offset(0, 2),
            blurRadius: 3,
          ),
        ],
      ),
      child: Center(
        child: Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withValues(alpha: 0.65),
          ),
        ),
      ),
    );
  }
}
