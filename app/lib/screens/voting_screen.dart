import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme.dart';
import '../state/game_providers.dart';
import '../widgets/countdown_timer.dart';

class VotingScreen extends ConsumerStatefulWidget {
  const VotingScreen({super.key});

  @override
  ConsumerState<VotingScreen> createState() => _VotingScreenState();
}

class _VotingScreenState extends ConsumerState<VotingScreen> {
  String? _selectedTargetId;
  bool _abstained = false;

  void _handleVote(String? targetId) {
    setState(() {
      _selectedTargetId = targetId;
      _abstained = targetId == null;
    });
    ref.read(gameClientProvider).castVote(targetId);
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

    final myId = roomState.myId;
    final otherPlayers = roomState.players.where((p) => p.id != myId).toList();
    final prog = roomState.voteProgress;

    return Scaffold(
      backgroundColor: AppTheme.creamBackground,
      appBar: AppBar(
        title: const Text(
          'Cast Your Vote',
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
              // Vote progress & Timer banner
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.cardWhite,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.goldenBorder, width: 1.5),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.how_to_vote_rounded,
                      color: AppTheme.charcoalNavy,
                      size: 24,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'VOTING IN PROGRESS',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.2,
                              color: AppTheme.mutedGrey,
                            ),
                          ),
                          Text(
                            '${prog.votedCount} of ${prog.total} Votes Cast',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                              color: AppTheme.charcoalNavy,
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

              const Text(
                'SELECT SUSPECT TO EJECT',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.2,
                  color: AppTheme.charcoalNavy,
                ),
              ),
              const SizedBox(height: 8),

              // Player suspects list
              Expanded(
                child: ListView.separated(
                  itemCount: otherPlayers.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, idx) {
                    final p = otherPlayers[idx];
                    final isSelected = _selectedTargetId == p.id;

                    return InkWell(
                      onTap: () => _handleVote(p.id),
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 16,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppTheme.goldenYellow.withOpacity(0.3)
                              : AppTheme.cardWhite,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isSelected
                                ? AppTheme.goldenYellow
                                : AppTheme.softBorder,
                            width: isSelected ? 2 : 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 18,
                              backgroundColor: isSelected
                                  ? AppTheme.goldenYellow
                                  : AppTheme.lightYellow,
                              child: const Icon(
                                Icons.person_rounded,
                                color: AppTheme.charcoalNavy,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Text(
                                p.name,
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.charcoalNavy,
                                ),
                              ),
                            ),
                            if (isSelected)
                              const Icon(
                                Icons.check_circle_rounded,
                                color: AppTheme.charcoalNavy,
                                size: 24,
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),

              const SizedBox(height: 12),

              // Abstain Option
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  side: BorderSide(
                    color: _abstained ? AppTheme.charcoalNavy : AppTheme.softBorder,
                    width: _abstained ? 2 : 1.5,
                  ),
                  backgroundColor: _abstained
                      ? AppTheme.goldenYellow
                      : AppTheme.cardWhite,
                ),
                onPressed: () => _handleVote(null),
                icon: const Icon(
                  Icons.do_not_disturb_on_total_silence_rounded,
                  color: AppTheme.charcoalNavy,
                  size: 20,
                ),
                label: const Text(
                  'Abstain from Voting',
                  style: TextStyle(
                    color: AppTheme.charcoalNavy,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }
}
