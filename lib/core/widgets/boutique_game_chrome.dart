import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../audio/audio_manager.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Boutique Game Chrome — 최근 추가(NEW) 6종 게임 공통 프리미엄 파스텔 UI 키트
// 굵은 원색 테두리·이중 박스·하드 그림자를 제거하고 여백과 파스텔 톤으로 정돈
// ─────────────────────────────────────────────────────────────────────────────

class BoutiquePalette {
  static const Color cocoa = Color(0xFF4E342E);
  static const Color cocoaSoft = Color(0xFF7B5E57);
  static const Color milky = Color(0xF5FFFFFF);
  static const Color cream = Color(0xFFFFFBF4);
  static const Color softShadow = Color(0x164E342E);
}

/// 1줄로 단정하게 정돈된 프리미엄 상단 바
class BoutiqueTopBar extends StatelessWidget {
  final String title;
  final String? emoji;
  final Color accentColor;
  final Color titleColor;
  final VoidCallback onBack;
  final List<Widget> trailing;

  const BoutiqueTopBar({
    super.key,
    required this.title,
    this.emoji,
    required this.accentColor,
    this.titleColor = BoutiquePalette.cocoa,
    required this.onBack,
    this.trailing = const [],
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 2),
      child: Row(
        children: [
          BoutiqueCircleIcon(
            icon: Icons.arrow_back_ios_new_rounded,
            iconColor: accentColor,
            tooltip: '돌아가기',
            onTap: () {
              AudioManager.instance.playClick();
              onBack();
            },
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (emoji != null) ...[
                  Text(emoji!, style: const TextStyle(fontSize: 19)),
                  const SizedBox(width: 5),
                ],
                Flexible(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.jua(
                      fontSize: 19,
                      color: titleColor,
                      shadows: const [
                        Shadow(
                          color: Colors.white,
                          offset: Offset(0, 1.5),
                          blurRadius: 4,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (trailing.isNotEmpty) ...[
            const SizedBox(width: 6),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (int i = 0; i < trailing.length; i++) ...[
                  if (i > 0) const SizedBox(width: 6),
                  trailing[i],
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// 동글동글하고 담백한 밀키 화이트 원형 아이콘 버튼
class BoutiqueCircleIcon extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color? fillColor;
  final String? tooltip;
  final double size;
  final VoidCallback onTap;

  const BoutiqueCircleIcon({
    super.key,
    required this.icon,
    required this.iconColor,
    this.fillColor,
    this.tooltip,
    this.size = 40,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final btn = GestureDetector(
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: fillColor ?? BoutiquePalette.milky,
          shape: BoxShape.circle,
          border: Border.all(
            color: iconColor.withValues(alpha: 0.24),
            width: 1.4,
          ),
          boxShadow: const [
            BoxShadow(
              color: BoutiquePalette.softShadow,
              offset: Offset(0, 4),
              blurRadius: 10,
            ),
          ],
        ),
        child: Center(
          child: Icon(icon, color: iconColor, size: size * 0.46),
        ),
      ),
    );
    if (tooltip != null) {
      return Tooltip(message: tooltip!, child: btn);
    }
    return btn;
  }
}

/// 아기자기하고 정갈한 파스텔 상태 필 배지 (⭐ 점수, 1단계, 도감 등)
class BoutiqueStatPill extends StatelessWidget {
  final String? emoji;
  final String label;
  final Color bgColor;
  final Color textColor;
  final Color? borderColor;
  final IconData? trailingIcon;
  final VoidCallback? onTap;

  const BoutiqueStatPill({
    super.key,
    this.emoji,
    required this.label,
    this.bgColor = BoutiquePalette.milky,
    this.textColor = BoutiquePalette.cocoa,
    this.borderColor,
    this.trailingIcon,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final content = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: borderColor ?? textColor.withValues(alpha: 0.20),
          width: 1.3,
        ),
        boxShadow: const [
          BoxShadow(
            color: BoutiquePalette.softShadow,
            offset: Offset(0, 3),
            blurRadius: 8,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (emoji != null) ...[
            Text(emoji!, style: const TextStyle(fontSize: 13)),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: GoogleFonts.jua(fontSize: 13, color: textColor),
          ),
          if (trailingIcon != null) ...[
            const SizedBox(width: 2),
            Icon(trailingIcon, size: 15, color: textColor),
          ],
        ],
      ),
    );
    if (onTap == null) return content;
    return GestureDetector(onTap: onTap, child: content);
  }
}

/// 상단 바 아래에 가볍게 얹히는 슬림 안내/미션 리본
class BoutiqueSubStrip extends StatelessWidget {
  final Widget child;
  final Color accentColor;
  final EdgeInsetsGeometry padding;

  const BoutiqueSubStrip({
    super.key,
    required this.child,
    required this.accentColor,
    this.padding = const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 14),
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: accentColor.withValues(alpha: 0.28),
          width: 1.4,
        ),
        boxShadow: const [
          BoxShadow(
            color: BoutiquePalette.softShadow,
            offset: Offset(0, 4),
            blurRadius: 12,
          ),
        ],
      ),
      child: child,
    );
  }
}

/// 하단 버튼·컨트롤·도감을 단정하게 감싸는 밀키 플로팅 독
class BoutiqueBottomDock extends StatelessWidget {
  final Widget child;
  final Color accentColor;
  final EdgeInsetsGeometry padding;

  const BoutiqueBottomDock({
    super.key,
    required this.child,
    required this.accentColor,
    this.padding = const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 14),
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.93),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: accentColor.withValues(alpha: 0.28),
          width: 1.5,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1C4E342E),
            offset: Offset(0, 6),
            blurRadius: 18,
          ),
        ],
      ),
      child: child,
    );
  }
}

/// 폭신하고 고급스러운 메인/서브 파스텔 버튼
class BoutiqueActionButton extends StatelessWidget {
  final String? emoji;
  final IconData? icon;
  final String label;
  final Color startColor;
  final Color endColor;
  final Color textColor;
  final bool enabled;
  final bool expand;
  final EdgeInsetsGeometry padding;
  final double fontSize;
  final VoidCallback? onTap;

  const BoutiqueActionButton({
    super.key,
    this.emoji,
    this.icon,
    required this.label,
    required this.startColor,
    required this.endColor,
    this.textColor = Colors.white,
    this.enabled = true,
    this.expand = false,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
    this.fontSize = 15,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c1 = enabled ? startColor : const Color(0xFFD6D3D1);
    final c2 = enabled ? endColor : const Color(0xFFB8B4B0);
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: expand ? double.infinity : null,
        padding: padding,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [c1, c2],
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: (enabled ? endColor : Colors.black)
                  .withValues(alpha: enabled ? 0.28 : 0.08),
              offset: const Offset(0, 4),
              blurRadius: 10,
            ),
          ],
        ),
        child: Row(
          mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (emoji != null) ...[
              Text(emoji!, style: TextStyle(fontSize: fontSize + 1)),
              const SizedBox(width: 5),
            ] else if (icon != null) ...[
              Icon(icon, size: fontSize + 3, color: textColor),
              const SizedBox(width: 5),
            ],
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.jua(fontSize: fontSize, color: textColor),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 보조 기능/선택용 담백한 마카롱 칩 (원색 남발 대신 깔끔한 화이트-파스텔 토글)
class BoutiqueSoftChip extends StatelessWidget {
  final String? emoji;
  final IconData? icon;
  final String label;
  final bool selected;
  final Color activeColor;
  final Color? inactiveBg;
  final VoidCallback onTap;

  const BoutiqueSoftChip({
    super.key,
    this.emoji,
    this.icon,
    required this.label,
    required this.selected,
    required this.activeColor,
    this.inactiveBg,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: selected
              ? activeColor
              : (inactiveBg ?? const Color(0xFFFDF9F4)),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected
                ? activeColor
                : activeColor.withValues(alpha: 0.25),
            width: 1.3,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: activeColor.withValues(alpha: 0.26),
                    offset: const Offset(0, 3),
                    blurRadius: 7,
                  ),
                ]
              : const [],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (emoji != null) ...[
              Text(emoji!, style: const TextStyle(fontSize: 13.5)),
              const SizedBox(width: 4),
            ] else if (icon != null) ...[
              Icon(
                icon,
                size: 14,
                color: selected ? Colors.white : activeColor,
              ),
              const SizedBox(width: 4),
            ],
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.jua(
                  fontSize: 12,
                  color: selected ? Colors.white : BoutiquePalette.cocoa,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
