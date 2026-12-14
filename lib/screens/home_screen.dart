import 'package:flutter/material.dart';

import '../theme.dart';
import 'contacts_screen.dart';
import 'history_screen.dart';
import 'home_tab.dart';
import 'profile_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int index = 0;

  // One icon in the bottom bar. The selected one gets a yellow circle
  Widget navItem(int i, IconData icon, String label) {
    final selected = index == i;

    return Tooltip(
      message: label,
      child: GestureDetector(
        onTap: () => setState(() => index = i),
        child: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: selected ? AppColors.yellow : Colors.transparent,
            shape: BoxShape.circle,
            border: selected ? Border.all(color: Colors.black, width: 2) : null,
          ),
          child: Icon(icon, color: Colors.black, size: 26),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeTab(goToTab: (i) => setState(() => index = i)),
      const ContactsScreen(),
      const HistoryScreen(),
      const ProfileScreen(),
    ];

    return Scaffold(
      body: IndexedStack(index: index, children: pages),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
          child: Container(
            height: 66,
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(33),
              border: Border.all(color: context.ink, width: 2.5),
              boxShadow: [
                BoxShadow(color: context.shadow, offset: const Offset(0, 4)),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                navItem(0, Icons.home_rounded, 'Home'),
                navItem(1, Icons.people_alt_rounded, 'Contacts'),
                navItem(2, Icons.history_rounded, 'History'),
                navItem(3, Icons.person_rounded, 'Profile'),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
