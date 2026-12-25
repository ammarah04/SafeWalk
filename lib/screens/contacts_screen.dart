import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme.dart';
import '../widgets/sos_mini_button.dart';
import '../widgets/sticker.dart';

const int maxContacts = 5;

class ContactsScreen extends StatelessWidget {
  const ContactsScreen({super.key});

  // This points to the logged-in user's list of contacts in the database
  CollectionReference<Map<String, dynamic>> get contactsRef {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    return FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('contacts');
  }

  // "Sara Khan" becomes "SK"
  String initials(String name) {
    final parts = name.trim().split(' ').where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts[0][0].toUpperCase();
    return (parts[0][0] + parts[1][0]).toUpperCase();
  }

  // Every name always gets the same colour
  Color colorFor(String name) {
    const colors = [
      AppColors.primary,
      Color(0xFF5B8DEF),
      Color(0xFFF5A524),
      Color(0xFFEC4899),
      Color(0xFF8B5CF6),
    ];
    final total = name.codeUnits.fold(0, (a, b) => a + b);
    return colors[total % colors.length];
  }

  // The colour of the small tag (Family, Friend...)
  Color tagColor(String tag) {
    switch (tag) {
      case 'Family':
        return AppColors.primary;
      case 'Friend':
        return const Color(0xFF5B8DEF);
      case 'Sister':
        return AppColors.coral;
      default:
        return const Color(0xFF8E8AA8);
    }
  }

  // The box to add a new contact
  void addContact(BuildContext context) {
    final nameController = TextEditingController();
    final phoneController = TextEditingController();
    String tag = 'Family';

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Add contact'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: nameController,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(labelText: 'Name'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: phoneController,
                  keyboardType: TextInputType.phone,
                  // Only digits (and a + for country code) can be typed
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9+]')),
                    LengthLimitingTextInputFormatter(16),
                  ],
                  decoration: const InputDecoration(labelText: 'Phone number'),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Who are they?',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: ['Family', 'Friend', 'Sister', 'Other'].map((t) {
                    return ChoiceChip(
                      label: Text(t),
                      selected: tag == t,
                      showCheckmark: false,
                      selectedColor: AppColors.primary,
                      labelStyle: TextStyle(
                        color: tag == t ? Colors.white : null,
                        fontWeight: FontWeight.w600,
                      ),
                      onSelected: (_) => setDialogState(() => tag = t),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final name = nameController.text.trim();
                final phone = phoneController.text.trim();
                if (name.isEmpty || phone.isEmpty) return;

                // Must be 7-15 digits, with an optional leading +
                if (!RegExp(r'^\+?[0-9]{7,15}$').hasMatch(phone)) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Enter a valid phone number (digits only)'),
                    ),
                  );
                  return;
                }

                contactsRef.add({
                  'name': name,
                  'phone': phone,
                  'tag': tag,
                  'active': true,
                });
                Navigator.pop(context);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  // Asks before removing a contact
  void deleteContact(BuildContext context, QueryDocumentSnapshot contact) {
    final data = contact.data() as Map<String, dynamic>;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove contact?'),
        content: Text('${data['name']} will no longer get your SOS alerts.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.sos),
            onPressed: () {
              contact.reference.delete();
              Navigator.pop(context);
            },
            child: const Text('Remove'),
          ),
        ],
      ),
    );
  }

  // One contact card
  Widget contactCard(BuildContext context, QueryDocumentSnapshot contact) {
    final data = contact.data() as Map<String, dynamic>;
    final String name = data['name'] ?? '';
    final String phone = data['phone'] ?? '';
    final String tag = data['tag'] ?? '';
    final bool active = data['active'] ?? true;

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: StickerCard(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            // Coloured square with the initials
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: colorFor(name),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: context.ink, width: 2),
              ),
              alignment: Alignment.center,
              child: Text(
                initials(name),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(width: 12),

            // Name, tag and phone
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          name,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      if (tag.isNotEmpty) ...[
                        const SizedBox(width: 6),
                        SmallTag(text: tag, color: tagColor(tag)),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(
                        Icons.phone_outlined,
                        size: 13,
                        color: context.muted,
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          phone,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 12, color: context.muted),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),

            // Active / Paused badge. Tap it to switch
            GestureDetector(
              onTap: () => contact.reference.update({'active': !active}),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: active ? AppColors.safe : context.line,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: context.ink, width: 1.5),
                ),
                child: Text(
                  active ? 'Active' : 'Paused',
                  style: TextStyle(
                    color: active ? Colors.white : context.ink,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),

            // Bin icon
            IconButton(
              visualDensity: VisualDensity.compact,
              icon: Icon(Icons.delete_outline, color: context.muted),
              onPressed: () => deleteContact(context, contact),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: StreamBuilder<QuerySnapshot>(
          stream: contactsRef.snapshots(),
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            // Sort the contacts by name
            final contacts = List.of(snapshot.data!.docs);
            contacts.sort((a, b) {
              final nameA = a['name'].toString().toLowerCase();
              final nameB = b['name'].toString().toLowerCase();
              return nameA.compareTo(nameB);
            });

            final full = contacts.length >= maxContacts;

            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 24, 24),
              children: [
                // Title and the small SOS button
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Trusted Contacts',
                            style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Notified automatically during walks & SOS',
                            style: TextStyle(
                              fontSize: 13,
                              color: context.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    const SosMiniButton(),
                  ],
                ),
                const SizedBox(height: 18),

                // Info card
                StickerCard(
                  color: context.mint,
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.verified_user_outlined,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Up to $maxContacts contacts receive an instant SMS '
                          'with your location link, even if they do not have '
                          'the app.',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: context.muted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                // Add Contact button on the right
                Align(
                  alignment: Alignment.centerRight,
                  child: SizedBox(
                    width: 190,
                    child: StickerButton(
                      label: full ? 'Limit reached' : 'Add Contact',
                      icon: Icons.add,
                      onPressed: full ? null : () => addContact(context),
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // The list
                if (contacts.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 24),
                    child: Center(
                      child: Text(
                        'No contacts yet. Add someone you trust.',
                        style: TextStyle(color: context.muted),
                      ),
                    ),
                  ),
                ...contacts.map((c) => contactCard(context, c)),
              ],
            );
          },
        ),
      ),
    );
  }
}