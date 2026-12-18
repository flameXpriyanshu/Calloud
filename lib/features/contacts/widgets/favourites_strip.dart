import 'package:flutter/material.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/responsive/responsive.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_avatar.dart';
import '../../../data/models/contact.dart';

/// A sideways row of starred contacts at the top of Contacts: tap to call, long press for details.
class FavouritesStrip extends StatelessWidget {
  const FavouritesStrip({super.key, required this.contacts, required this.onCall, required this.onOpenDetails});

  final List<Contact> contacts;
  final ValueChanged<Contact> onCall;
  final ValueChanged<Contact> onOpenDetails;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.xs, AppSpacing.lg, AppSpacing.sm),
          child: Text(AppStrings.favourites.toUpperCase(), style: context.text.sectionLabel),
        ),
        SizedBox(
          height: 92.r,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(horizontal: AppSpacing.sm),
            itemCount: contacts.length,
            itemBuilder: (context, index) => _Favourite(
              contact: contacts[index],
              onTap: () => onCall(contacts[index]),
              onLongPress: () => onOpenDetails(contacts[index]),
            ),
          ),
        ),
      ],
    );
  }
}

/// One favourite: their avatar and first name.
class _Favourite extends StatelessWidget {
  const _Favourite({required this.contact, required this.onTap, required this.onLongPress});

  final Contact contact;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final firstName = contact.name.trim().split(RegExp(r'\s+')).first;
    return InkWell(
      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      onTap: onTap,
      onLongPress: onLongPress,
      child: SizedBox(
        width: 76.r,
        child: Column(
          children: [
            SizedBox(height: AppSpacing.xs),
            AppAvatar(name: contact.name, size: 56.r),
            SizedBox(height: AppSpacing.xs),
            Text(firstName, maxLines: 1, overflow: TextOverflow.ellipsis, style: context.text.caption),
          ],
        ),
      ),
    );
  }
}
