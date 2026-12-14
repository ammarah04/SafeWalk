import 'package:flutter/material.dart';

import '../theme.dart';
import '../widgets/sticker.dart';
import 'login_screen.dart';

class LandingScreen extends StatelessWidget {
  const LandingScreen({super.key});

  // One card with a round icon and a short line
  Widget featureCard(
    BuildContext context,
    IconData icon,
    String text,
    Color color,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12, right: 4),
      child: SizedBox(
        width: double.infinity,
        child: StickerCard(
          color: color,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: context.card,
                  shape: BoxShape.circle,
                  border: Border.all(color: context.ink, width: 2),
                ),
                child: Icon(icon, color: AppColors.primary, size: 22),
              ),
              const SizedBox(width: 14),
              Text(
                text,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dark = context.isDark;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              // Top row: light / dark button and a small tag
              Row(
                children: [
                  CircleIconButton(
                    icon: dark ? Icons.light_mode : Icons.dark_mode,
                    onTap: toggleTheme,
                    color: AppColors.yellow,
                    size: 40,
                  ),
                  const Spacer(),
                  const SmallTag(
                    text: 'Personal Safety Companion',
                    color: AppColors.primary,
                  ),
                ],
              ),

              // Middle: logo, name, tagline and three feature cards
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    child: Column(
                      children: [
                        const ShieldLogo(size: 100),
                        const SizedBox(height: 24),
                        const Text.rich(
                          TextSpan(
                            text: 'Safe',
                            style: TextStyle(
                              fontSize: 42,
                              fontWeight: FontWeight.w800,
                            ),
                            children: [
                              TextSpan(
                                text: 'Walk',
                                style: TextStyle(color: AppColors.primary),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Walk without worry',
                          style: TextStyle(fontSize: 18, color: context.muted),
                        ),
                        const SizedBox(height: 28),
                        featureCard(
                          context,
                          Icons.favorite_rounded,
                          'Safety check-ins',
                          context.mint,
                        ),
                        featureCard(
                          context,
                          Icons.warning_amber_rounded,
                          'Instant SOS',
                          context.pink,
                        ),
                        featureCard(
                          context,
                          Icons.people_alt_rounded,
                          'Trusted contacts',
                          context.card,
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // Bottom: Get Started button
              StickerButton(
                label: 'Get Started',
                icon: Icons.navigation,
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const LoginScreen(),
                    ),
                  );
                },
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }
}
