import 'dart:async';
import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../models/protocol_models.dart';
import '../services/pass_and_play_controller.dart';
import '../widgets/pass_the_phone_widget.dart';

class PassAndPlayGameScreen extends StatefulWidget {
  final PassAndPlayController controller;

  const PassAndPlayGameScreen({
    super.key,
    required this.controller,
  });

  @override
  State<PassAndPlayGameScreen> createState() => _PassAndPlayGameScreenState();
}

class _PassAndPlayGameScreenState extends State<PassAndPlayGameScreen>
    with WidgetsBindingObserver {
  String? _selectedVoteTargetId;
  final TextEditingController _guessController = TextEditingController();
  Timer? _countdownTimer;
  int _remainingSeconds = 0;
  bool _isCardHeld = false;
  bool _isRestarting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.controller.addListener(_onControllerUpdated);
    _startTimerIfNeeded();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      widget.controller.lockPrivateContent();
    }
  }

  @override
  void didChangeMetrics() {
    super.didChangeMetrics();
    widget.controller.lockPrivateContent();
  }

  void _onControllerUpdated() {
    if (!mounted) return;
    _startTimerIfNeeded();
    setState(() {});
  }

  void _startTimerIfNeeded() {
    final deadlineMs = widget.controller.primaryState?.deadlineEpochMs;
    if (deadlineMs != null) {
      _countdownTimer?.cancel();
      _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
        final nowMs = DateTime.now().millisecondsSinceEpoch;
        final diff = ((deadlineMs - nowMs) / 1000).ceil();
        if (mounted) {
          setState(() {
            _remainingSeconds = diff > 0 ? diff : 0;
          });
        }
        if (diff <= 0) {
          timer.cancel();
        }
      });
    } else {
      _countdownTimer?.cancel();
      _remainingSeconds = 0;
    }
  }

  Future<void> _showExitConfirmationDialog() async {
    final shouldExit = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.cardWhite,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppTheme.goldenBorder, width: 1.5),
        ),
        title: const Text(
          'Leave Game?',
          style: TextStyle(
            color: AppTheme.charcoalNavy,
            fontWeight: FontWeight.w900,
          ),
        ),
        content: const Text(
          'Are you sure you want to end this Pass & Play session? Current game progress will be lost.',
          style: TextStyle(color: AppTheme.mutedGrey),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel', style: TextStyle(color: AppTheme.charcoalNavy, fontWeight: FontWeight.w700)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.impostorColor,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Leave Game', style: TextStyle(fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );

    if (shouldExit == true && mounted) {
      await widget.controller.disposeSession();
      if (mounted) {
        Navigator.of(context).pop();
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.controller.removeListener(_onControllerUpdated);
    _countdownTimer?.cancel();
    _guessController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.controller.primaryState;
    if (state == null) {
      return const Scaffold(
        backgroundColor: AppTheme.creamBackground,
        body: Center(
          child: CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(AppTheme.charcoalNavy),
          ),
        ),
      );
    }

    final categoryDisplay = state.category ?? state.settings.category;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _showExitConfirmationDialog();
        }
      },
      child: Scaffold(
        backgroundColor: AppTheme.creamBackground,
        appBar: AppBar(
          title: Text(
            _appBarTitleForPhase(state.phase),
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w900,
              color: AppTheme.charcoalNavy,
              letterSpacing: -0.3,
            ),
          ),
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.close_rounded, color: AppTheme.charcoalNavy),
            onPressed: _showExitConfirmationDialog,
          ),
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
          child: _buildPhaseContent(state),
        ),
      ),
    );
  }

  String _appBarTitleForPhase(String phase) {
    switch (phase) {
      case 'ROLE_REVEAL':
        return 'Role Reveal';
      case 'CLUE_ROUND':
        return 'Clue Round ${widget.controller.primaryState?.roundIndex ?? 1}';
      case 'DISCUSSION':
        return 'Discussion';
      case 'VOTING':
        return 'Voting';
      case 'IMPOSTOR_GUESS':
        return 'Imposter Steal';
      case 'RESULT':
      case 'ROUND_END':
      case 'GAME_OVER':
        return 'Round Results';
      default:
        return 'Pass & Play';
    }
  }

  Widget _buildPhaseContent(RoomStateModel state) {
    switch (state.phase) {
      case 'ROLE_REVEAL':
        return _buildRoleRevealPhase();
      case 'CLUE_ROUND':
        return _buildClueRoundPhase(state);
      case 'DISCUSSION':
        return _buildDiscussionPhase(state);
      case 'VOTING':
        return _buildVotingPhase(state);
      case 'IMPOSTOR_GUESS':
        return _buildImpostorGuessPhase(state);
      case 'RESULT':
      case 'ROUND_END':
      case 'GAME_OVER':
        return _buildResultPhase(state);
      case 'LOBBY':
        return const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(AppTheme.charcoalNavy),
              ),
              SizedBox(height: 16),
              Text(
                'Starting new round...',
                style: TextStyle(
                  color: AppTheme.charcoalNavy,
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                ),
              ),
            ],
          ),
        );
      default:
        return const Center(child: Text('Preparing game...'));
    }
  }

  // =========================================================================
  // 1. Role Reveal (Matches Screenshot 3)
  // =========================================================================
  Widget _buildRoleRevealPhase() {
    if (!widget.controller.isPrivateContentRevealed) {
      return PassThePhoneWidget(
        playerName: widget.controller.activePrivatePlayerName,
        subtitle: 'Reveal your secret role in private.',
        onConfirmed: widget.controller.revealPrivateContent,
      );
    }

    final activeState = widget.controller.activePrivateState;
    final isImpostor = activeState?.myRole == 'IMPOSTOR';
    final word = activeState?.myWord ?? '???';
    final category = activeState?.category ?? 'Unknown';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            widget.controller.activePrivatePlayerName,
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
            style: TextStyle(
              color: AppTheme.mutedGrey,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),

          // Hold-to-Reveal Card (Screenshot 3)
          Expanded(
            child: GestureDetector(
              onTapDown: (_) => setState(() => _isCardHeld = true),
              onTapUp: (_) => setState(() => _isCardHeld = false),
              onTapCancel: () => setState(() => _isCardHeld = false),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: double.infinity,
                decoration: BoxDecoration(
                  color: _isCardHeld
                      ? (isImpostor ? AppTheme.impostorBackground : AppTheme.crewBackground)
                      : AppTheme.cardWhite,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: _isCardHeld
                        ? (isImpostor ? AppTheme.impostorColor : AppTheme.crewColor)
                        : AppTheme.goldenBorder,
                    width: _isCardHeld ? 2 : 1.5,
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
                  child: _isCardHeld
                      ? Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              isImpostor ? Icons.visibility_off_rounded : Icons.shield_rounded,
                              size: 72,
                              color: isImpostor ? AppTheme.impostorColor : AppTheme.crewColor,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              isImpostor ? 'YOU ARE THE IMPOSTOR' : 'YOU ARE CREW',
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                                color: isImpostor ? AppTheme.impostorColor : AppTheme.crewColor,
                                letterSpacing: 1,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'Category: $category',
                              style: const TextStyle(
                                fontSize: 16,
                                color: AppTheme.charcoalNavy,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 12),
                            if (!isImpostor)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                                decoration: BoxDecoration(
                                  color: AppTheme.goldenYellow,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: const Color(0xFFF0C55A), width: 1.5),
                                ),
                                child: Text(
                                  word,
                                  style: const TextStyle(
                                    fontSize: 28,
                                    fontWeight: FontWeight.w900,
                                    color: AppTheme.charcoalNavy,
                                    letterSpacing: 1,
                                  ),
                                ),
                              )
                            else
                              const Text(
                                'You do not know the secret word!\nBlend in and don\'t get caught.',
                                style: TextStyle(
                                  color: AppTheme.mutedGrey,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  height: 1.4,
                                ),
                                textAlign: TextAlign.center,
                              ),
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
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                                color: AppTheme.charcoalNavy,
                                letterSpacing: 0.8,
                              ),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'Make sure nobody is looking at your screen',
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

          // Hide & Pass Phone Button (Screenshot 3)
          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton(
              onPressed: () {
                setState(() => _isCardHeld = false);
                widget.controller.confirmRoleSeen();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.goldenYellow,
                foregroundColor: AppTheme.charcoalNavy,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.arrow_forward_rounded, color: AppTheme.charcoalNavy, size: 22),
                  SizedBox(width: 8),
                  Text(
                    'Hide & Pass Phone',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: AppTheme.charcoalNavy,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  // =========================================================================
  // 2. Clue Round (Spoken Clues)
  // =========================================================================
  Widget _buildClueRoundPhase(RoomStateModel state) {
    final currentTurnId = state.currentTurnPlayerId;
    final currentSpeakerName = currentTurnId != null
        ? widget.controller.playerNameForId(currentTurnId)
        : 'Active Player';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: AppTheme.cardWhite,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppTheme.goldenBorder, width: 1.5),
            ),
            child: Column(
              children: [
                const Icon(Icons.record_voice_over_rounded, size: 52, color: AppTheme.charcoalNavy),
                const SizedBox(height: 12),
                Text(
                  currentSpeakerName,
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                    color: AppTheme.charcoalNavy,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 6),
                const Text(
                  'Say your one-word clue out loud!',
                  style: TextStyle(
                    fontSize: 16,
                    color: AppTheme.charcoalNavy,
                    fontWeight: FontWeight.w800,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 6),
                const Text(
                  'Be subtle so the Imposter doesn\'t guess the secret word.',
                  style: TextStyle(fontSize: 13, color: AppTheme.mutedGrey),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Turn Order:',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: AppTheme.charcoalNavy),
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: ListView.separated(
              itemCount: widget.controller.playerNames.length,
              separatorBuilder: (context, index) => const SizedBox(height: 8),
              itemBuilder: (ctx, index) {
                final name = widget.controller.playerNames[index];
                final client = widget.controller.clients[index];
                final isCurrent = client.state?.myId == currentTurnId;

                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: isCurrent ? AppTheme.lightYellow : AppTheme.cardWhite,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isCurrent ? AppTheme.goldenYellow : AppTheme.softBorder,
                      width: isCurrent ? 1.8 : 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 12,
                        backgroundColor: isCurrent ? AppTheme.goldenYellow : AppTheme.softBorder,
                        child: Text(
                          '${index + 1}',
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
                          name,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: isCurrent ? FontWeight.w900 : FontWeight.w600,
                            color: AppTheme.charcoalNavy,
                          ),
                        ),
                      ),
                      if (isCurrent)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppTheme.goldenYellow,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text(
                            'Speaking Now',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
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
          const SizedBox(height: 16),

          SizedBox(
            width: double.infinity,
            height: 54,
            child: ElevatedButton(
              onPressed: widget.controller.endTurn,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.goldenYellow,
                foregroundColor: AppTheme.charcoalNavy,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.check_circle_outline_rounded, size: 22, color: AppTheme.charcoalNavy),
                  const SizedBox(width: 8),
                  Text(
                    '$currentSpeakerName: I Said It!',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                      color: AppTheme.charcoalNavy,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================================
  // 3. Discussion Phase
  // =========================================================================
  Widget _buildDiscussionPhase(RoomStateModel state) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppTheme.goldenYellow.withOpacity(0.25),
              border: Border.all(color: AppTheme.goldenYellow, width: 2),
            ),
            child: Column(
              children: [
                Text(
                  '$_remainingSeconds',
                  style: const TextStyle(
                    fontSize: 48,
                    fontWeight: FontWeight.w900,
                    color: AppTheme.charcoalNavy,
                  ),
                ),
                const Text(
                  'seconds',
                  style: TextStyle(color: AppTheme.mutedGrey, fontSize: 13, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          const Text(
            'Discuss the Clues!',
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: AppTheme.charcoalNavy),
          ),
          const SizedBox(height: 10),
          const Text(
            'Who seemed hesitant? Who knew too much?\nTalk out loud before casting your secret votes.',
            style: TextStyle(color: AppTheme.mutedGrey, fontSize: 14, height: 1.4),
            textAlign: TextAlign.center,
          ),
          const Spacer(),
          SizedBox(
            width: double.infinity,
            height: 54,
            child: ElevatedButton.icon(
              onPressed: widget.controller.skipDiscussion,
              icon: const Icon(Icons.how_to_vote_rounded, color: AppTheme.charcoalNavy),
              label: const Text(
                'Skip to Voting',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: AppTheme.charcoalNavy),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.goldenYellow,
                foregroundColor: AppTheme.charcoalNavy,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  // =========================================================================
  // 4. Voting Phase (Private)
  // =========================================================================
  Widget _buildVotingPhase(RoomStateModel state) {
    if (!widget.controller.isPrivateContentRevealed) {
      return PassThePhoneWidget(
        playerName: widget.controller.activePrivatePlayerName,
        subtitle: 'Cast your vote secretly for who you suspect.',
        onConfirmed: widget.controller.revealPrivateContent,
      );
    }

    final voterName = widget.controller.activePrivatePlayerName;
    final activeClient = widget.controller.activePrivateClient;
    final voterId = activeClient?.state?.myId;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$voterName\'s Vote',
            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: AppTheme.charcoalNavy),
          ),
          const SizedBox(height: 4),
          const Text(
            'Select who you believe is the Imposter:',
            style: TextStyle(color: AppTheme.mutedGrey, fontSize: 14),
          ),
          const SizedBox(height: 16),

          Expanded(
            child: ListView.separated(
              itemCount: state.players.length,
              separatorBuilder: (context, index) => const SizedBox(height: 8),
              itemBuilder: (ctx, index) {
                final target = state.players[index];
                final isMe = target.id == voterId;
                final isSelected = _selectedVoteTargetId == target.id;

                return InkWell(
                  onTap: () {
                    setState(() => _selectedVoteTargetId = target.id);
                  },
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(
                      color: isSelected ? AppTheme.goldenYellow.withOpacity(0.3) : AppTheme.cardWhite,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isSelected ? AppTheme.goldenYellow : AppTheme.softBorder,
                        width: isSelected ? 2 : 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          isSelected ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                          color: isSelected ? AppTheme.charcoalNavy : AppTheme.mutedGrey,
                        ),
                        const SizedBox(width: 14),
                        Text(
                          target.name,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: isSelected ? FontWeight.w900 : FontWeight.w600,
                            color: AppTheme.charcoalNavy,
                          ),
                        ),
                        if (isMe)
                          const Padding(
                            padding: EdgeInsets.only(left: 8),
                            child: Text(
                              '(You)',
                              style: TextStyle(color: AppTheme.mutedGrey, fontSize: 13, fontWeight: FontWeight.w600),
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 16),

          SizedBox(
            width: double.infinity,
            height: 54,
            child: ElevatedButton.icon(
              onPressed: _selectedVoteTargetId != null
                  ? () {
                      final target = _selectedVoteTargetId;
                      setState(() => _selectedVoteTargetId = null);
                      widget.controller.castVote(target);
                    }
                  : null,
              icon: const Icon(Icons.arrow_forward_rounded, color: AppTheme.charcoalNavy),
              label: const Text(
                'Cast Vote & Pass Phone',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: AppTheme.charcoalNavy),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.goldenYellow,
                foregroundColor: AppTheme.charcoalNavy,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================================
  // 5. Imposter Guess Phase (Private)
  // =========================================================================
  Widget _buildImpostorGuessPhase(RoomStateModel state) {
    final caughtId = state.caughtImpostorId;
    final impostorName = caughtId != null ? widget.controller.playerNameForId(caughtId) : 'Imposter';

    if (!widget.controller.isPrivateContentRevealed) {
      return PassThePhoneWidget(
        playerName: impostorName,
        subtitle: 'You were caught! You have one final chance to steal the win.',
        onConfirmed: widget.controller.revealPrivateContent,
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const Icon(Icons.psychology_rounded, size: 64, color: AppTheme.goldenYellow),
          const SizedBox(height: 16),
          Text(
            '$impostorName, Steal the Win!',
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: AppTheme.charcoalNavy),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          const Text(
            'Guess the secret word based on the clues you heard. A correct guess wins the game!',
            style: TextStyle(color: AppTheme.mutedGrey, fontSize: 14),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 28),
          TextField(
            controller: _guessController,
            autofocus: true,
            style: const TextStyle(color: AppTheme.charcoalNavy, fontSize: 18, fontWeight: FontWeight.w700),
            decoration: InputDecoration(
              hintText: 'Enter your guess...',
              filled: true,
              fillColor: AppTheme.cardWhite,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: AppTheme.darkBorder, width: 1.5),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: AppTheme.darkBorder, width: 2),
              ),
            ),
          ),
          const Spacer(),
          SizedBox(
            width: double.infinity,
            height: 54,
            child: ElevatedButton(
              onPressed: () {
                final guess = _guessController.text.trim();
                if (guess.isNotEmpty) {
                  widget.controller.submitImpostorGuess(guess);
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.goldenYellow,
                foregroundColor: AppTheme.charcoalNavy,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              child: const Text('Submit Guess', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================================
  // 6. Result Phase
  // =========================================================================
  String _formatOutcomeMessage(RoundResultModel? result) {
    if (result == null) return '';
    if (result.isTrollRound) {
      return '😈 TROLL MODE ACTIVATED!\nEveryone was an Imposter — complete chaos, confusion, and fun!';
    }
    final outcome = result.outcome;
    if (outcome == 'CREW_WIN') {
      return 'The Imposter was caught and failed to guess the secret word!';
    } else if (outcome == 'IMPOSTOR_STEAL_WIN') {
      return 'The Imposter guessed the secret word and stole the victory!';
    } else if (outcome == 'IMPOSTOR_WIN_TIE') {
      return 'The vote was tied! The Imposter escaped undetected.';
    } else if (outcome == 'IMPOSTOR_WIN_INNOCENT_VOTED') {
      return 'An innocent crewmate was voted out!';
    }
    return outcome;
  }

  Widget _buildResultPhase(RoomStateModel state) {
    final result = state.roundResult;
    final isTroll = result?.isTrollRound ?? false;
    final outcome = result?.outcome;
    final isCrewWin = outcome == 'CREW_WIN';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: isTroll
                  ? const Color(0xFFFDF0ED)
                  : (isCrewWin ? AppTheme.crewBackground : AppTheme.impostorBackground),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: isTroll
                    ? const Color(0xFFE54D2E)
                    : (isCrewWin ? AppTheme.crewColor : AppTheme.impostorColor),
                width: 2,
              ),
            ),
            child: Column(
              children: [
                if (isTroll)
                  const Text('😈', style: TextStyle(fontSize: 46))
                else
                  Icon(
                    isCrewWin ? Icons.emoji_events_rounded : Icons.sentiment_very_dissatisfied_rounded,
                    size: 48,
                    color: isCrewWin ? AppTheme.goldenYellow : AppTheme.impostorColor,
                  ),
                const SizedBox(height: 8),
                Text(
                  isTroll
                      ? '😈 TROLL ROUND!'
                      : (isCrewWin ? 'CREWMATES WIN!' : 'IMPOSTER WINS!'),
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    color: isTroll
                        ? const Color(0xFFE54D2E)
                        : (isCrewWin ? AppTheme.crewColor : AppTheme.impostorColor),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _formatOutcomeMessage(result),
                  style: const TextStyle(color: AppTheme.charcoalNavy, fontSize: 14, fontWeight: FontWeight.w500),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: AppTheme.cardWhite,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppTheme.goldenBorder, width: 1.5),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                Column(
                  children: [
                    const Text('Secret Word', style: TextStyle(color: AppTheme.mutedGrey, fontSize: 12, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 4),
                    Text(
                      state.myWord ?? result?.secretWord ?? 'N/A',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppTheme.charcoalNavy),
                    ),
                  ],
                ),
                Container(width: 1, height: 32, color: AppTheme.softBorder),
                Column(
                  children: [
                    const Text('Imposter(s)', style: TextStyle(color: AppTheme.mutedGrey, fontSize: 12, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 4),
                    Text(
                      (state.impostorIds ?? [])
                          .map((id) => widget.controller.playerNameForId(id))
                          .join(', '),
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: AppTheme.impostorColor),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Scores:',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: AppTheme.charcoalNavy),
            ),
          ),
          const SizedBox(height: 8),

          Expanded(
            child: ListView.separated(
              itemCount: state.players.length,
              separatorBuilder: (context, index) => const SizedBox(height: 6),
              itemBuilder: (ctx, index) {
                final p = state.players[index];
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: AppTheme.cardWhite,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.softBorder),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(p.name, style: const TextStyle(color: AppTheme.charcoalNavy, fontWeight: FontWeight.w700)),
                      Text('${p.score} pts', style: const TextStyle(color: AppTheme.charcoalNavy, fontWeight: FontWeight.w900)),
                    ],
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 12),

          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () async {
                    await widget.controller.disposeSession();
                    if (mounted) Navigator.of(context).pop();
                  },
                  child: const Text('Back to Home'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: _isRestarting
                      ? null
                      : () async {
                          setState(() => _isRestarting = true);
                          try {
                            await widget.controller.playAgain();
                          } finally {
                            if (mounted) {
                              setState(() => _isRestarting = false);
                            }
                          }
                        },
                  child: _isRestarting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(AppTheme.charcoalNavy),
                          ),
                        )
                      : const Text('Play Again'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
