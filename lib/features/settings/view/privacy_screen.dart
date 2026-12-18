import 'package:flutter/material.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/section_header.dart';
import '../widgets/settings_card.dart';

/// What the app uses on the phone and why, in short (the full policy is docs/privacy_policy.html).
class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.privacyTitle)),
      body: ListView(
        padding: EdgeInsets.only(bottom: AppSpacing.xl),
        children: [
          for (final section in AppStrings.privacySections) ...[
            SectionHeader(title: section.title),
            SettingsCard(
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.lg, AppSpacing.xs),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [for (final point in section.points) _Point(point)],
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// One bullet point.
class _Point extends StatelessWidget {
  const _Point(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('•  ', style: context.text.body.copyWith(color: context.palette.accent)),
          Expanded(child: Text(text, style: context.text.body)),
        ],
      ),
    );
  }
}
