import 'package:flutter/material.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/phone_number_utils.dart';
import '../../../core/widgets/app_avatar.dart';
import '../../../data/models/blocked_number.dart';

/// One blocked contact/number with an Unblock button.
class BlockedNumberTile extends StatelessWidget {
  const BlockedNumberTile({super.key, required this.item, required this.onUnblock});

  final BlockedNumber item;
  final VoidCallback onUnblock;

  @override
  Widget build(BuildContext context) {
    final number = PhoneNumberUtils.format(item.number);
    return Card(
      child: Padding(
        padding: EdgeInsets.all(AppSpacing.md),
        child: Row(
          children: [
            AppAvatar(name: item.name, size: AppSpacing.avatarSm),
            SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.name ?? number,
                    style: context.text.listTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (item.name != null) Text(number, style: context.text.listSubtitle),
                ],
              ),
            ),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: context.palette.accent,
                side: BorderSide(color: context.palette.accent),
              ),
              onPressed: onUnblock,
              icon: Icon(Icons.lock_open_rounded, size: AppSpacing.iconSm),
              label: const Text(AppStrings.unblock),
            ),
          ],
        ),
      ),
    );
  }
}
