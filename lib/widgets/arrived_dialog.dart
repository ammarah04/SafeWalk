import 'package:flutter/material.dart';

import '../theme.dart';
import 'sticker.dart';

// The "You have arrived!" box.
// It returns: 'notify', 'end' or 'keep'
class ArrivedDialog extends StatelessWidget {
  final String place;
  final int contactCount;

  const ArrivedDialog({
    super.key,
    required this.place,
    required this.contactCount,
  });

  @override
  Widget build(BuildContext context) {
    final people = contactCount == 1 ? 'contact' : 'contacts';

    return Dialog(
      backgroundColor: context.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(28),
        side: BorderSide(color: context.ink, width: 2),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                color: context.mint,
                shape: BoxShape.circle,
                border: Border.all(color: context.ink, width: 2),
              ),
              child: const Icon(
                Icons.flag_rounded,
                color: AppColors.primary,
                size: 42,
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'You have arrived!',
              style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Text(
              contactCount > 0
                  ? 'You reached $place. Tell your $contactCount trusted '
                        '$people that you are safe?'
                  : 'You reached $place.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13.5, color: context.muted),
            ),
            const SizedBox(height: 22),
            if (contactCount > 0) ...[
              StickerButton(
                label: 'Notify my contacts',
                icon: Icons.sms,
                onPressed: () => Navigator.pop(context, 'notify'),
              ),
              const SizedBox(height: 14),
            ],
            StickerButton(
              label: 'End walk',
              icon: Icons.check,
              color: AppColors.yellow,
              textColor: Colors.black,
              onPressed: () => Navigator.pop(context, 'end'),
            ),
            const SizedBox(height: 6),
            TextButton(
              onPressed: () => Navigator.pop(context, 'keep'),
              child: Text(
                'Keep walking',
                style: TextStyle(color: context.muted),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
