import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme.dart';
import '../state/game_providers.dart';
import '../widgets/countdown_timer.dart';

class RoleRevealScreen extends ConsumerStatefulWidget {
  const RoleRevealScreen({super.key});

  @override
  ConsumerState<RoleRevealScreen> createState() => _RoleRevealScreenState();
}

class _RoleRevealScreenState extends ConsumerState<RoleRevealScreen> {
  bool _isHolding = false;

  @override
  Widget build(BuildContext context) {
    final roomState = ref.watch(roomStateProvider).value;
    final client = ref.read(gameClientProvider);

    if (roomState == null) {
      return const Scaffold(
        backgroundColor: AppTheme.creamBackground,
        body: Center(
          child: CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(AppTheme.charcoalNavy),
          ),
        ),
      );
    }

    final isImpostor = roomState.isImpostor;
    final hasConfirmed = roomState.hasConfirmedRole;
    final themeColor = isImpostor ? AppTheme.impostorColor : AppTheme.crewColor;
    final myPlayerName = roomState.players.firstWhere(
      (p) => p.id == roomState.myId,
      orElse: () => roomState.players.first,
    ).name;

    final categoryDisplay = roomState.category ?? roomState.settings.category;

    return Scaffold(
      backgroundColor: AppTheme.creamBackground,
      appBar: AppBar(
        title: const Text(
          'Role Reveal',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w900,
            color: AppTheme.charcoalNavy,
            letterSpacing: -0.3,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        automaticallyImplyLeading: false,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppTheme.goldenYellow,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  categoryDisplay,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.charcoalNavy,
                  ),
                ),
              ),
            ),
          ),
        ],
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(color: AppTheme.charcoalNavy, thickness: 1, height: 1),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Timer countdown pill
              Center(
                child: CountdownTimerWidget(
                  deadlineEpochMs: roomState.deadlineEpochMs,
                  label: 'Reveal Ends in',
                ),
              ),
              const SizedBox(height: 12),

              // Player Name Heading
              Text(
                myPlayerName,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w900,
                  color: AppTheme.charcoalNavy,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Hold the card below to reveal your secret identity.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: AppTheme.mutedGrey,
                ),
              ),
              const SizedBox(height: 20),

              // Hold-to-reveal Card
              Expanded(
                child: GestureDetector(
                  onTapDown: (_) => setState(() => _isHolding = true),
                  onTapUp: (_) => setState(() => _isHolding = false),
                  onTapCancel: () => setState(() => _isHolding = false),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeInOut,
                    padding: const EdgeInsets.all(28),
                    decoration: BoxDecoration(
                      color: _isHolding
                          ? (isImpostor
                              ? AppTheme.impostorBackground
                              : AppTheme.crewBackground)
                          : AppTheme.cardWhite,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: _isHolding ? themeColor : AppTheme.goldenBorder,
                        width: _isHolding ? 2 : 1.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.04),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Center(
                      child: _isHolding
                          ? Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  isImpostor
                                      ? Icons.visibility_off_rounded
                                      : Icons.shield_rounded,
                                  size: 64,
                                  color: themeColor,
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  isImpostor
                                      ? 'YOU ARE THE IMPOSTOR'
                                      : 'YOU ARE CREW',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 1,
                                    color: themeColor,
                                  ),
                                ),
                                const SizedBox(height: 20),
                                if (roomState.category != null) ...[
                                  const Text(
                                    'CATEGORY',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 1.2,
                                      color: AppTheme.mutedGrey,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    roomState.category!,
                                    style: const TextStyle(
                                      fontSize: 18,
                                      color: AppTheme.charcoalNavy,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 20),
                                ],
                                if (!isImpostor &&
                                    roomState.myWord != null) ...[
                                  const Text(
                                    'SECRET WORD',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 1.2,
                                      color: AppTheme.mutedGrey,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 24,
                                      vertical: 12,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppTheme.goldenYellow,
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: const Color(0xFFF0C55A),
                                        width: 1.5,
                                      ),
                                    ),
                                    child: Text(
                                      roomState.myWord!,
                                      style: const TextStyle(
                                        fontSize: 28,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 1,
                                        color: AppTheme.charcoalNavy,
                                      ),
                                    ),
                                  ),
                                ] else if (isImpostor) ...[
                                  const Text(
                                    'Blend in and guess the secret word!\nDo not get caught.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: AppTheme.mutedGrey,
                                      fontWeight: FontWeight.w600,
                                      height: 1.4,
                                    ),
                                  ),
                                ],
                              ],
                            )
                          : Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(22),
                                  decoration: const BoxDecoration(
                                    color: AppTheme.lightYellow,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.touch_app_outlined,
                                    size: 44,
                                    color: AppTheme.charcoalNavy,
                                  ),
                                ),
                                const SizedBox(height: 20),
                                const Text(
                                  'PRESS & HOLD TO REVEAL',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 0.8,
                                    color: AppTheme.charcoalNavy,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                const Text(
                                  'Make sure nobody is looking at your screen',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: AppTheme.mutedGrey,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Confirmation Button
              ElevatedButton(
                onPressed: hasConfirmed ? null : () => client.confirmRoleSeen(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: hasConfirmed
                      ? AppTheme.softBorder
                      : AppTheme.goldenYellow,
                  foregroundColor: AppTheme.charcoalNavy,
                ),
                child: hasConfirmed
                    ? const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.check_circle_rounded,
                            color: AppTheme.crewColor,
                            size: 20,
                          ),
                          SizedBox(width: 8),
                          Text(
                            'Waiting for other players...',
                            style: TextStyle(
                              color: AppTheme.charcoalNavy,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      )
                    : const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.arrow_forward_rounded, color: AppTheme.charcoalNavy, size: 22),
                          SizedBox(width: 8),
                          Text(
                            "Hide & Confirm Role",
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w900,
                              color: AppTheme.charcoalNavy,
                            ),
                          ),
                        ],
                      ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }
}
