import 'package:flutter/material.dart';

import '../constants/app_strings.dart';
import '../theme/app_palette.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import 'app_avatar.dart';

/// Where a call came from: the phone network or WhatsApp.
enum CallSource { phone, whatsApp }

/// The colour, icon and name that mark a call as a phone call or a WhatsApp call, the same everywhere.
extension CallSourceLook on CallSource {
  Color color(BuildContext context) => this == CallSource.whatsApp ? AppColors.whatsAppDark : context.palette.accent;
  Color softColor(BuildContext context) =>
      this == CallSource.whatsApp ? context.palette.whatsAppSoft : context.palette.primarySoft;
  IconData get icon => this == CallSource.whatsApp ? Icons.chat_rounded : Icons.call_rounded;
  String get label => this == CallSource.whatsApp ? AppStrings.sourceWhatsAppCall : AppStrings.sourcePhoneCall;
}

/// A caller's avatar with a small phone or WhatsApp badge in the bottom corner.
class SourceAvatar extends StatelessWidget {
  const SourceAvatar({super.key, required this.name, required this.size, required this.source});

  final String? name;
  final double size;
  final CallSource source;

  @override
  Widget build(BuildContext context) {
    final badge = size * 0.42;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          AppAvatar(name: name, size: size),
          Positioned(
            right: -AppSpacing.xxs,
            bottom: -AppSpacing.xxs,
            child: Container(
              width: badge,
              height: badge,
              decoration: BoxDecoration(
                color: source.color(context),
                shape: BoxShape.circle,
                border: Border.all(color: context.palette.surface, width: AppSpacing.xxs),
              ),
              child: Icon(source.icon, size: badge * 0.55, color: AppColors.textOnDark),
            ),
          ),
        ],
      ),
    );
  }
}

/// A small rounded label, "Phone call" or "WhatsApp call", in that source's colour.
class SourceTag extends StatelessWidget {
  const SourceTag({super.key, required this.source});

  final CallSource source;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xxs),
      decoration: BoxDecoration(
        color: source.softColor(context),
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(source.icon, size: AppSpacing.iconXs, color: source.color(context)),
          SizedBox(width: AppSpacing.xs),
          Text(source.label, style: context.text.tiny.copyWith(color: source.color(context))),
        ],
      ),
    );
  }
}
