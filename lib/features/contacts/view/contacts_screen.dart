import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/load_status.dart';
import '../../../core/widgets/app_snack_bar.dart';
import '../../../core/widgets/empty_state_view.dart';
import '../../../core/widgets/app_loader.dart';
import '../../../data/models/contact.dart';
import '../../../data/repositories/call_repository.dart';
import '../../call/bloc/call_cubit.dart';
import '../../call_details/view/call_details_screen.dart';
import '../bloc/contacts_cubit.dart';
import '../helpers/contact_sections.dart';
import '../widgets/contact_tile.dart';
import '../widgets/favourites_strip.dart';
import '../widgets/number_picker_sheet.dart';

/// Contacts tab: favourites on top, then everyone under A–Z headings; search, tap to call, or open details.
class ContactsScreen extends StatelessWidget {
  const ContactsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final total = context.select<ContactsCubit, int>((c) => c.state.all.length);
    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.tabContacts)),
      body: Column(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.sm),
            child: TextField(
              onChanged: context.read<ContactsCubit>().search,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: total > 0 ? AppStrings.searchContactsCount(total) : AppStrings.searchContacts,
                prefixIcon: const Icon(Icons.search_rounded),
              ),
            ),
          ),
          Expanded(
            child: BlocBuilder<ContactsCubit, ContactsState>(
              builder: (context, state) {
                if (state.status == LoadStatus.loading || state.status == LoadStatus.initial) {
                  return const AppLoader();
                }
                if (state.status == LoadStatus.permissionDenied) {
                  return const EmptyStateView(icon: Icons.lock_outline_rounded, title: AppStrings.permissionMissing);
                }
                final contacts = state.visible;
                if (contacts.isEmpty) {
                  return const EmptyStateView(
                    icon: Icons.person_search_rounded,
                    title: AppStrings.noContacts,
                    message: AppStrings.noContactsHint,
                  );
                }
                final favourites = state.favourites;
                final searching = state.query.trim().isNotEmpty;
                final rows = searching
                    ? contacts.map(ContactListRow.contact).toList()
                    : ContactSections.build(contacts);
                final extra = favourites.isEmpty ? 0 : 1;
                return ListView.builder(
                  padding: EdgeInsets.only(bottom: AppSpacing.xl),
                  itemCount: rows.length + extra,
                  itemBuilder: (context, index) {
                    if (extra == 1 && index == 0) {
                      return FavouritesStrip(
                        contacts: favourites,
                        onCall: (contact) => _call(context, contact),
                        onOpenDetails: (contact) => _openDetails(context, contact),
                      );
                    }
                    final row = rows[index - extra];
                    if (row.isHeading) return _LetterHeading(letter: row.heading!);
                    final contact = row.contact!;
                    return ContactTile(
                      contact: contact,
                      onCall: () => _call(context, contact),
                      onOpenDetails: contact.phones.isEmpty ? null : () => _openDetails(context, contact),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // Calls straight away, or asks which number when the contact has several.
  Future<void> _call(BuildContext context, Contact contact) async {
    final number = contact.phones.length == 1 ? contact.primaryNumber : await showNumberPickerSheet(context, contact);
    if (number == null || !context.mounted) return;
    final result = await context.read<CallCubit>().placeCall(number);
    if (!context.mounted || result == PlaceCallResult.success) return;
    AppSnackBar.show(context, AppStrings.somethingWentWrong, isError: true);
  }

  // Every number, quick actions and the call history with this contact.
  void _openDetails(BuildContext context, Contact contact) {
    if (contact.phones.isEmpty) return;
    CallDetailsScreen.open(context, number: contact.primaryNumber, name: contact.name, phones: contact.phones);
  }
}

/// The letter above each group of contacts ("A", "B" ... "#").
class _LetterHeading extends StatelessWidget {
  const _LetterHeading({required this.letter});

  final String letter;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.lg, AppSpacing.xxs),
      child: Text(letter, style: context.text.sectionLabel.copyWith(color: context.palette.accent)),
    );
  }
}
