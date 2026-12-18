import 'package:flutter/material.dart';

import '../responsive/responsive.dart';
import '../theme/app_palette.dart';
import '../theme/app_spacing.dart';

/// Friendly message shown when a list is empty or failed to load.
class EmptyStateView extends StatelessWidget {
  const EmptyStateView({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(AppSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56.r, color: context.palette.textMuted),
            SizedBox(height: AppSpacing.lg),
            Text(title, style: context.text.title, textAlign: TextAlign.center),
            if (message != null) ...[
              SizedBox(height: AppSpacing.sm),
              Text(message!, style: context.text.bodySecondary, textAlign: TextAlign.center),
            ],
            if (actionLabel != null && onAction != null) ...[
              SizedBox(height: AppSpacing.xl),
              FilledButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}
