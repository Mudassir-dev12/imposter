import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme.dart';
import '../state/game_providers.dart';
import '../widgets/countdown_timer.dart';

class ResultScreen extends ConsumerStatefulWidget {
  const ResultScreen({super.key});

  @override
  ConsumerState<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends ConsumerState<ResultScreen> {
  final TextEditingController _guessController = TextEditingController();

  void _handleSubmitGuess() {
    final word = _guessController.text.trim();
    if (word.isEmpty) return;
    ref.read(gameClientProvider).submitImpostorGuess(word);
    _guessController.clear();
  }

  @override
  void dispose() {
    _guessController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final roomState = ref.watch(roomStateProvider).value;
    final isHost = ref.watch(isHostProvider);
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

    final phase = roomState.phase;

    // Phase: IMPOSTOR_GUESS
    if (phase == 'IMPOSTOR_GUESS') {
      final isCaughtImpostor = roomState.caughtImpostorId == roomState.myId;

      return Scaffold(
        backgroundColor: AppTheme.creamBackground,
        appBar: AppBar(
          title: const Text(
            'Imposter Last Chance',
            style: TextStyle(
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
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: CountdownTimerWidget(
                    deadlineEpochMs: roomState.deadlineEpochMs,
                    label: 'Guess Time',
                  ),
                ),
                const SizedBox(height: 30),
                if (isCaughtImpostor) ...[
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: AppTheme.impostorBackground,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: AppTheme.impostorColor,
                        width: 2,
                      ),
                    ),
                    child: Column(
                      children: [
                        const Icon(
                          Icons.psychology_alt_rounded,
                          size: 56,
                          color: AppTheme.impostorColor,
                        ),
                        const SizedBox(height: 14),
                        const Text(
                          'YOU WERE CAUGHT!',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            color: AppTheme.impostorColor,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'You have ONE chance to steal the victory. Guess the secret word:',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14,
                            color: AppTheme.charcoalNavy,
                            fontWeight: FontWeight.w500,
                            height: 1.3,
                          ),
                        ),
                        const SizedBox(height: 20),
                        TextField(
                          controller: _guessController,
                          textCapitalization: TextCapitalization.words,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            color: AppTheme.charcoalNavy,
                          ),
                          decoration: const InputDecoration(
                            hintText: 'Enter secret word',
                          ),
                          onSubmitted: (_) => _handleSubmitGuess(),
                        ),
                        const SizedBox(height: 18),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.impostorColor,
                            foregroundColor: Colors.white,
                          ),
                          onPressed: _handleSubmitGuess,
                          child: const Text('Steal Victory!', style: TextStyle(fontWeight: FontWeight.w900)),
                        ),
                      ],
                    ),
                  ),
                ] else ...[
                  Container(
                    padding: const EdgeInsets.all(32),
                    decoration: BoxDecoration(
                      color: AppTheme.cardWhite,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: AppTheme.goldenBorder, width: 1.5),
                    ),
                    child: const Column(
                      children: [
                        CircularProgressIndicator(
                          valueColor: AlwaysStoppedAnimation<Color>(AppTheme.charcoalNavy),
                        ),
                        SizedBox(height: 24),
                        Text(
                          'Imposter Was Caught!',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            color: AppTheme.charcoalNavy,
                          ),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'The imposter is now attempting to guess the secret word...',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14,
                            color: AppTheme.mutedGrey,
                            fontWeight: FontWeight.w500,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    }

    // Phase: ROUND_END
    final result = roomState.roundResult;
    final outcome = result?.outcome ?? '';
    final isCrewWin = outcome == 'CREW_WIN';
    final isSteal = outcome == 'IMPOSTOR_STEAL_WIN';

    final outcomeColor = isCrewWin
        ? AppTheme.crewColor
        : (isSteal ? AppTheme.charcoalNavy : AppTheme.impostorColor);
    final outcomeBg = isCrewWin
        ? AppTheme.crewBackground
        : (isSteal ? AppTheme.lightYellow : AppTheme.impostorBackground);
    final outcomeTitle = isCrewWin
        ? 'CREW VICTORY! 👨‍🚀'
        : (isSteal ? 'IMPOSTER STOLE THE WIN! 🕵️' : 'IMPOSTER VICTORY! 🕵️');

    return Scaffold(
      backgroundColor: AppTheme.creamBackground,
      appBar: AppBar(
        title: const Text(
          'Round Results',
          style: TextStyle(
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
              // Outcome Banner
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: outcomeBg,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: outcomeColor, width: 2),
                ),
                child: Column(
                  children: [
                    Text(
                      outcomeTitle,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: outcomeColor,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (result != null) ...[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text(
                            'Secret Word: ',
                            style: TextStyle(
                              color: AppTheme.mutedGrey,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            result.secretWord,
                            style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 18,
                              color: AppTheme.charcoalNavy,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text(
                            'Category: ',
                            style: TextStyle(
                              color: AppTheme.mutedGrey,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            result.category,
                            style: const TextStyle(
                              fontSize: 14,
                              color: AppTheme.charcoalNavy,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Leaderboard Title
              const Text(
                'SCOREBOARD',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.2,
                  color: AppTheme.charcoalNavy,
                ),
              ),
              const SizedBox(height: 8),

              // Leaderboard list
              Expanded(
                child: ListView.separated(
                  itemCount: roomState.players.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, idx) {
                    final p = roomState.players[idx];
                    final isImpostor =
                        result?.impostorIds.contains(p.id) ?? false;
                    final delta = result?.scoreDelta[p.id] ?? 0;
                    final totalScore = result?.scores[p.id] ?? p.score;

                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.cardWhite,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isImpostor
                              ? AppTheme.impostorColor
                              : AppTheme.softBorder,
                          width: isImpostor ? 1.5 : 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 16,
                            backgroundColor: isImpostor
                                ? AppTheme.impostorBackground
                                : AppTheme.goldenYellow,
                            child: Icon(
                              isImpostor
                                  ? Icons.visibility_off_rounded
                                  : Icons.shield_rounded,
                              size: 16,
                              color: isImpostor
                                  ? AppTheme.impostorColor
                                  : AppTheme.charcoalNavy,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      p.name,
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w800,
                                        color: AppTheme.charcoalNavy,
                                      ),
                                    ),
                                    if (isImpostor) ...[
                                      const SizedBox(width: 6),
                                      const Text(
                                        '[IMPOSTER]',
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: AppTheme.impostorColor,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                                if (result?.votes[p.id] != null) ...[
                                  Text(
                                    'Voted for: ${roomState.players.firstWhere((pl) => pl.id == result?.votes[p.id], orElse: () => p).name}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppTheme.mutedGrey,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                '$totalScore pts',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w900,
                                  color: AppTheme.charcoalNavy,
                                ),
                              ),
                              if (delta > 0)
                                Text(
                                  '+$delta',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppTheme.crewColor,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),

              // Bottom Actions: Host Play Again & Leave
              if (isHost) ...[
                ElevatedButton(
                  onPressed: () => client.playAgain(),
                  child: const Text('Play Again'),
                ),
                const SizedBox(height: 8),
              ],
              OutlinedButton(
                onPressed: () => client.leaveRoom(),
                child: const Text('Leave Room'),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }
}
