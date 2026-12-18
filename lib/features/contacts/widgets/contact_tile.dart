import 'package:flutter/material.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/phone_number_utils.dart';
import '../../../core/widgets/app_avatar.dart';
import '../../../data/models/contact.dart';

/// One contact row: tap to call; the info button (or a long press) opens the contact's details.
class ContactTile extends StatelessWidget {
  const ContactTile({super.key, required this.contact, required this.onCall, this.onOpenDetails});

  final Contact contact;
  final VoidCallback onCall;
  final VoidCallback? onOpenDetails;

  @override
  Widget build(BuildContext context) {
    final extra = contact.phones.length > 1 ? '  +${contact.phones.length - 1}' : '';
    return ListTile(
      contentPadding: EdgeInsets.only(left: AppSpacing.lg, right: AppSpacing.sm),
      leading: AppAvatar(name: contact.name, size: AppSpacing.avatarSm),
      title: Row(
        children: [
          Flexible(child: Text(contact.name, maxLines: 1, overflow: TextOverflow.ellipsis)),
          if (contact.starred) ...[
            SizedBox(width: AppSpacing.xs),
            Icon(Icons.star_rounded, size: AppSpacing.iconSm, color: AppColors.warning),
          ],
        ],
      ),
      subtitle: Text('${PhoneNumberUtils.format(contact.primaryNumber)}$extra'),
      onTap: onCall,
      onLongPress: onOpenDetails,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (onOpenDetails != null)
            IconButton(
              tooltip: AppStrings.contactDetails,
              onPressed: onOpenDetails,
              icon: Icon(Icons.info_outline_rounded, color: context.palette.textMuted, size: AppSpacing.iconMd),
            ),
          IconButton(
            tooltip: AppStrings.actionCall,
            onPressed: onCall,
            icon: Icon(Icons.call_rounded, color: AppColors.accept, size: AppSpacing.iconMd),
          ),
        ],
      ),
    );
  }
}
