import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../theme.dart';
import '../widgets/sos_mini_button.dart';
import '../widgets/sticker.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return const SizedBox();

    final name = (user.displayName == null || user.displayName!.isEmpty)
        ? 'Friend'
        : user.displayName!;
    final email = user.email ?? '';
    final userRef = FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid);

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 24, 24),
          children: [
            // Title and the small SOS button
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Expanded(
                  child: Text(
                    'Profile & Settings',
                    style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
                  ),
                ),
                const SizedBox(width: 12),
                const SosMiniButton(),
              ],
            ),
            const SizedBox(height: 20),

            // Profile card
            StickerCard(
              color: context.mint,
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: context.ink, width: 2),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      name[0].toUpperCase(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          email,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 13, color: context.muted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Check-in interval card
            StreamBuilder<DocumentSnapshot>(
              stream: userRef.snapshots(),
              builder: (context, snapshot) {
                final data = snapshot.data?.data() as Map<String, dynamic>?;
                final selected = data?['checkInMinutes'] ?? 10;

                return StickerCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SmallTag(
                        text: 'Check-ins',
                        color: AppColors.primary,
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Check-in interval',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'How often the app asks "Are you safe?" during a walk',
                        style: TextStyle(fontSize: 12.5, color: context.muted),
                      ),
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [1, 5, 10, 15, 30].map((m) {
                          final isSelected = selected == m;
                          return ChoiceChip(
                            label: Text(m == 1 ? '1 min (test)' : '$m min'),
                            selected: isSelected,
                            showCheckmark: false,
                            selectedColor: AppColors.yellow,
                            side: BorderSide(color: context.ink, width: 1.5),
                            labelStyle: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: isSelected ? Colors.black : null,
                            ),
                            onSelected: (_) => userRef.set({
                              'checkInMinutes': m,
                            }, SetOptions(merge: true)),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 18),

            // Dark mode switch
            StickerCard(
              color: context.pink,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                children: [
                  Icon(
                    context.isDark ? Icons.dark_mode : Icons.light_mode,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Dark mode',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          'Easier on the eyes at night',
                          style: TextStyle(fontSize: 12, color: context.muted),
                        ),
                      ],
                    ),
                  ),
                  Switch(
                    value: context.isDark,
                    onChanged: (_) => toggleTheme(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Log out
            StickerButton(
              label: 'Log Out',
              icon: Icons.logout,
              color: context.card,
              textColor: context.ink,
              onPressed: () => AuthService().logout(),
            ),
          ],
        ),
      ),
    );
  }
}
