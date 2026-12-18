import 'package:flutter/material.dart';

import '../theme/app_palette.dart';
import '../theme/app_colors.dart';
import '../theme/app_fonts.dart';

/// Round picture with the person's initials (or a person icon for unknown numbers).
class AppAvatar extends StatelessWidget {
  const AppAvatar({super.key, required this.name, required this.size, this.dark = false});

  /// Name used for the initials; null shows a person icon.
  final String? name;
  final double size;

  /// Use the light-on-dark look for call screens.
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final initials = _initials(name);
    final color = dark ? AppColors.callButton : _colorFor(name, context.palette.textMuted);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      child: initials == null
          ? Icon(Icons.person_rounded, color: Colors.white, size: size * 0.55)
          : Text(
              initials,
              style: context.text.title.copyWith(
                color: Colors.white,
                fontSize: size * 0.38,
                fontWeight: AppFonts.semiBold,
              ),
            ),
    );
  }

  // Up to two letters from the name, e.g. "Rahul Sharma" → "RS".
  static String? _initials(String? name) {
    final words = (name ?? '').trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    if (words.isEmpty || !RegExp(r'[A-Za-z]').hasMatch(words.first[0])) return null;
    final first = words.first[0];
    final second = words.length > 1 && RegExp(r'[A-Za-z]').hasMatch(words.last[0]) ? words.last[0] : '';
    return (first + second).toUpperCase();
  }

  // Same name always gets the same colour.
  static Color _colorFor(String? name, Color noNameColor) {
    if (name == null || name.isEmpty) return noNameColor;
    final index = name.codeUnits.fold<int>(0, (sum, c) => sum + c) % AppColors.avatarPalette.length;
    return AppColors.avatarPalette[index];
  }
}
