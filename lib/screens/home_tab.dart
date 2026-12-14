import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../theme.dart';
import '../widgets/sticker.dart';
import 'lost_phone_screen.dart';
import 'sos_screen.dart';
import 'walk_screen.dart';

// Where the user typed that they are going (the walk screen uses it)
String walkDestination = '';

class HomeTab extends StatefulWidget {
  final void Function(int) goToTab;

  const HomeTab({super.key, required this.goToTab});

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  final destinationController = TextEditingController();

  @override
  void dispose() {
    destinationController.dispose();
    super.dispose();
  }

  void open(Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (context) => screen));
  }

  void startWalk() {
    walkDestination = destinationController.text.trim();
    open(const WalkScreen());
  }

  // Good Morning / Afternoon / Evening
  String get greeting {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning';
    if (hour < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  // A list in the user's account, like their contacts
  CollectionReference<Map<String, dynamic>> collection(String name) {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    return FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection(name);
  }

  // A number with a small label under it
  Widget statColumn(String value, String label) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
        ),
        Text(label, style: TextStyle(fontSize: 12, color: context.muted)),
      ],
    );
  }

  // How many items are saved, like "3 Contacts"
  Widget countStat(String name, String label) {
    return StreamBuilder<QuerySnapshot>(
      stream: collection(name).snapshots(),
      builder: (context, snapshot) {
        final n = snapshot.data?.docs.length;
        return statColumn(n == null ? '...' : '$n', label);
      },
    );
  }

  // The total distance of all walks
  Widget distanceStat() {
    return StreamBuilder<QuerySnapshot>(
      stream: collection('walks').snapshots(),
      builder: (context, snapshot) {
        double meters = 0;
        for (final d in snapshot.data?.docs ?? []) {
          final data = d.data() as Map<String, dynamic>;
          meters += ((data['distance'] ?? 0) as num).toDouble();
        }
        return statColumn((meters / 1000).toStringAsFixed(1), 'Distance (km)');
      },
    );
  }

  // Two stats next to each other with a line between them
  Widget statsRow(Widget left, Widget right) {
    return Row(
      children: [
        Expanded(child: left),
        Container(width: 2, height: 36, color: context.ink),
        Expanded(child: right),
      ],
    );
  }

  // The round badge with a big icon, on the right of a card
  Widget iconBadge(IconData icon, Color color) {
    return Container(
      width: 64,
      height: 64,
      decoration: BoxDecoration(
        color: context.card,
        shape: BoxShape.circle,
        border: Border.all(color: context.ink, width: 2),
      ),
      child: Icon(icon, color: color, size: 34),
    );
  }

  // The two small "rings" that join the two big cards
  Widget rings() {
    Widget ring() => Container(
      width: 12,
      height: 30,
      decoration: BoxDecoration(
        color: context.card,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: context.ink, width: 2),
      ),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 40),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [ring(), ring()],
      ),
    );
  }

  // One tile of the Quick Tools grid
  Widget toolTile({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return StickerCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: context.ink, width: 2),
            ),
            child: Icon(icon, color: Colors.black87, size: 30),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                subtitle,
                style: TextStyle(fontSize: 12, color: context.muted),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dark = context.isDark;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 24, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top row: title and the light / dark button
            Row(
              children: [
                Text(
                  'Home',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: context.muted,
                  ),
                ),
                const Spacer(),
                CircleIconButton(
                  icon: dark ? Icons.light_mode : Icons.dark_mode,
                  onTap: toggleTheme,
                  color: AppColors.yellow,
                  size: 40,
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Greeting with the name in teal
            Center(
              child: StreamBuilder<User?>(
                stream: FirebaseAuth.instance.userChanges(),
                builder: (context, snapshot) {
                  final n = snapshot.data?.displayName;
                  final name = (n == null || n.isEmpty) ? 'there' : n;
                  return Text.rich(
                    textAlign: TextAlign.center,
                    TextSpan(
                      text: '$greeting\n',
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        height: 1.4,
                      ),
                      children: [
                        TextSpan(
                          text: name,
                          style: const TextStyle(color: AppColors.primary),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 24),

            // Card 1: start a walk
            StickerCard(
              color: context.mint,
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SmallTag(
                    text: 'Walk companion',
                    color: AppColors.primary,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Start a Walk',
                              style: TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Safety check-ins while you walk. '
                              'SOS is always one tap away.',
                              style: TextStyle(
                                fontSize: 13,
                                color: context.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      iconBadge(
                        Icons.directions_walk_rounded,
                        AppColors.primary,
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: destinationController,
                    decoration: const InputDecoration(
                      hintText: 'Where to? (optional)',
                      prefixIcon: Icon(Icons.location_on_outlined),
                    ),
                  ),
                  const SizedBox(height: 14),
                  StickerButton(
                    label: 'Start Walk',
                    icon: Icons.navigation,
                    onPressed: startWalk,
                  ),
                  Divider(height: 28, thickness: 2, color: context.ink),
                  statsRow(countStat('walks', 'Walks'), distanceStat()),
                ],
              ),
            ),

            rings(),

            // Card 2: SOS
            StickerCard(
              color: context.pink,
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SmallTag(text: 'Emergency', color: AppColors.coral),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Emergency SOS',
                              style: TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Tap for a 5-second countdown, then your '
                              'contacts get your location link.',
                              style: TextStyle(
                                fontSize: 13,
                                color: context.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      iconBadge(Icons.warning_amber_rounded, AppColors.sos),
                    ],
                  ),
                  const SizedBox(height: 14),
                  StickerButton(
                    label: 'SOS',
                    icon: Icons.notifications_active,
                    color: AppColors.sos,
                    onPressed: () => open(const SosScreen()),
                  ),
                  Divider(height: 28, thickness: 2, color: context.ink),
                  statsRow(
                    countStat('contacts', 'Contacts'),
                    countStat('alerts', 'Alerts sent'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),

            const Text(
              'Quick Tools',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 14),

            // 2 x 2 grid of tools. Every tile has the same fixed height
            GridView(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.only(right: 4, bottom: 6),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 14,
                crossAxisSpacing: 14,
                mainAxisExtent: 150,
              ),
              children: [
                toolTile(
                  icon: Icons.people_alt_rounded,
                  color: AppColors.yellow,
                  title: 'Contacts',
                  subtitle: 'Who gets alerts',
                  onTap: () => widget.goToTab(1),
                ),
                toolTile(
                  icon: Icons.history_rounded,
                  color: const Color(0xFFBDE8E1),
                  title: 'History',
                  subtitle: 'Your past walks',
                  onTap: () => widget.goToTab(2),
                ),
                toolTile(
                  icon: Icons.phone_android,
                  color: const Color(0xFFF9C4C4),
                  title: 'Lost phone',
                  subtitle: 'Last saved location',
                  onTap: () => open(const LostPhoneScreen()),
                ),
                toolTile(
                  icon: Icons.favorite_rounded,
                  color: const Color(0xFFCFE3FF),
                  title: 'Check-ins',
                  subtitle: 'Set how often',
                  onTap: () => widget.goToTab(3),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
