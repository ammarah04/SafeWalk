import 'package:flutter/material.dart';

import '../screens/sos_screen.dart';
import '../theme.dart';

// The small red SOS button shown at the top right of screens
class SosMiniButton extends StatelessWidget {
  const SosMiniButton({super.key});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const SosScreen()),
        );
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.sos,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: context.ink, width: 2),
          boxShadow: [
            BoxShadow(color: context.shadow, offset: const Offset(2, 3)),
          ],
        ),
        child: const Text(
          'SOS',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            fontSize: 15,
          ),
        ),
      ),
    );
  }
}
