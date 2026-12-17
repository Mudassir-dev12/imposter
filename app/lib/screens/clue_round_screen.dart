import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme.dart';
import '../state/game_providers.dart';
import '../widgets/countdown_timer.dart';

class ClueRoundScreen extends ConsumerStatefulWidget {
  const ClueRoundScreen({super.key});

  @override
  ConsumerState<ClueRoundScreen> createState() => _ClueRoundScreenState();
}

class _ClueRoundScreenState extends ConsumerState<ClueRoundScreen> {
  final TextEditingController _clueController = TextEditingController();

  void _handleSubmitClue() {
    final clue = _clueController.text.trim();
    if (clue.isEmpty) return;

    if (clue.contains(' ')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Clue must be a single word with no spaces!'),
        ),
      );
      return;
    }

    ref.read(gameClientProvider).submitClue(clue);
    _clueController.clear();
  }

  @override
  void dispose() {
    _clueController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final roomState = ref.watch(roomStateProvider).value;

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

    final isMyTurn = roomState.isMyTurn;
    final activePlayerName = roomState.players
        .firstWhere(
          (p) => p.id == roomState.currentTurnPlayerId,
          orElse: () => roomState.players.first,
        )
        .name;

    return Scaffold(
      backgroundColor: AppTheme.creamBackground,
      appBar: AppBar(
        title: Text(
          'Clue Round ${roomState.roundIndex} of ${roomState.settings.clueRounds}',
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w900,
            color: AppTheme.charcoalNavy,
            letterSpacing: -0.3,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        automaticallyImplyLeading: false,
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(color: AppTheme.charcoalNavy, thickness: 1, height: 1),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Turn indicator & countdown
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: isMyTurn
                      ? AppTheme.lightYellow
                      : AppTheme.cardWhite,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isMyTurn ? AppTheme.goldenYellow : AppTheme.softBorder,
                    width: isMyTurn ? 2 : 1.5,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      isMyTurn
                          ? Icons.stars_rounded
                          : Icons.hourglass_top_rounded,
                      color: AppTheme.charcoalNavy,
                      size: 28,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isMyTurn
                                ? "IT'S YOUR TURN!"
                                : "$activePlayerName's Turn",
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                              color: AppTheme.charcoalNavy,
                            ),
                          ),
                          Text(
                            isMyTurn
                                ? 'Say your clue out loud and type it'
                                : 'Listening for their clue...',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppTheme.mutedGrey,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    CountdownTimerWidget(
                      deadlineEpochMs: roomState.deadlineEpochMs,
                      label: '',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Clues list title
              const Text(
                'CLUES SUBMITTED',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.2,
                  color: AppTheme.charcoalNavy,
                ),
              ),
              const SizedBox(height: 8),

              // Clues feed
              Expanded(
                child: roomState.clues.isEmpty
                    ? const Center(
                        child: Text(
                          'No clues yet. First player is thinking...',
                          style: TextStyle(
                            color: AppTheme.mutedGrey,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      )
                    : ListView.separated(
                        itemCount: roomState.clues.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (context, idx) {
                          final c = roomState.clues[idx];
                          final author = roomState.players
                              .firstWhere(
                                (p) => p.id == c.playerId,
                                orElse: () => roomState.players.first,
                              )
                              .name;

                          return Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.cardWhite,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: AppTheme.softBorder),
                            ),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  radius: 12,
                                  backgroundColor: AppTheme.goldenYellow,
                                  child: Text(
                                    '${c.roundIndex}',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w900,
                                      color: AppTheme.charcoalNavy,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    author,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: AppTheme.charcoalNavy,
                                    ),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppTheme.lightYellow,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(color: AppTheme.goldenBorder),
                                  ),
                                  child: Text(
                                    c.word,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w900,
                                      color: AppTheme.charcoalNavy,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
              const SizedBox(height: 12),

              // Clue submission box
              if (isMyTurn) ...[
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppTheme.cardWhite,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppTheme.darkBorder, width: 1.5),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _clueController,
                          maxLength: 20,
                          autofocus: true,
                          textCapitalization: TextCapitalization.words,
                          style: const TextStyle(
                            color: AppTheme.charcoalNavy,
                            fontWeight: FontWeight.w700,
                            fontSize: 16,
                          ),
                          decoration: const InputDecoration(
                            hintText: 'Enter 1-word clue (no spaces)',
                            counterText: '',
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                          ),
                          onSubmitted: (_) => _handleSubmitClue(),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton.filled(
                        style: IconButton.styleFrom(
                          backgroundColor: AppTheme.goldenYellow,
                        ),
                        icon: const Icon(
                          Icons.send_rounded,
                          color: AppTheme.charcoalNavy,
                        ),
                        onPressed: _handleSubmitClue,
                      ),
                    ],
                  ),
                ),
              ] else ...[
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.cardWhite,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppTheme.softBorder),
                  ),
                  child: Text(
                    'Waiting for $activePlayerName to give their clue...',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppTheme.mutedGrey,
                      fontStyle: FontStyle.italic,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }
}
