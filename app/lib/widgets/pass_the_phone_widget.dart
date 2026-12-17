import 'package:flutter/material.dart';
import '../core/theme.dart';

/// Interstitial safety barrier shown before any private content is displayed.
/// Requires the active player to explicitly confirm their identity.
class PassThePhoneWidget extends StatelessWidget {
  final String playerName;
  final String? subtitle;
  final VoidCallback onConfirmed;

  const PassThePhoneWidget({
    super.key,
    required this.playerName,
    required this.onConfirmed,
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppTheme.goldenYellow.withOpacity(0.2),
                border: Border.all(color: AppTheme.goldenYellow, width: 2),
              ),
              child: const Icon(
                Icons.smartphone_rounded,
                size: 64,
                color: AppTheme.charcoalNavy,
              ),
            ),
            const SizedBox(height: 28),
            const Text(
              'Pass the phone to',
              style: TextStyle(
                fontSize: 18,
                color: AppTheme.mutedGrey,
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
              decoration: BoxDecoration(
                color: AppTheme.cardWhite,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppTheme.goldenBorder, width: 1.5),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.04),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Text(
                playerName,
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  color: AppTheme.charcoalNavy,
                  letterSpacing: -0.5,
                ),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              subtitle ?? 'Keep the screen hidden from other players.',
              style: const TextStyle(
                fontSize: 14,
                color: AppTheme.mutedGrey,
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 40),
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton.icon(
                key: const ValueKey('confirm_identity_button'),
                onPressed: onConfirmed,
                icon: const Icon(Icons.lock_open_rounded, size: 22, color: AppTheme.charcoalNavy),
                label: Text(
                  'I am $playerName',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: AppTheme.charcoalNavy,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.goldenYellow,
                  foregroundColor: AppTheme.charcoalNavy,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
