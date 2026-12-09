import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class StockAvatar extends StatelessWidget {
  final String symbol;
  final double size;

  const StockAvatar({
    super.key,
    required this.symbol,
    this.size = 38,
  });

  static const _palettes = [
    (bg: Color(0xFFEFF6FF), fg: Color(0xFF1D4ED8)),
    (bg: Color(0xFFF0FDF4), fg: Color(0xFF15803D)),
    (bg: Color(0xFFF5F3FF), fg: Color(0xFF6D28D9)),
    (bg: Color(0xFFFFF7ED), fg: Color(0xFFC2410C)),
    (bg: Color(0xFFF0FDFA), fg: Color(0xFF0F766E)),
    (bg: Color(0xFFFDF2F8), fg: Color(0xFFBE185D)),
  ];

  @override
  Widget build(BuildContext context) {
    final hash = symbol.codeUnits.fold<int>(0, (acc, code) => acc + code);
    final palette = _palettes[hash % _palettes.length];
    final letter = symbol.isNotEmpty ? symbol[0] : '?';

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: palette.bg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: palette.fg.withValues(alpha: 0.14)),
      ),
      child: Center(
        child: Text(
          letter,
          style: GoogleFonts.inter(
            color: palette.fg,
            fontWeight: FontWeight.w700,
            fontSize: size * 0.4,
          ),
        ),
      ),
    );
  }
}
