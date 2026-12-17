import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/theme.dart';
import '../models/game_categories.dart';
import '../models/protocol_models.dart';
import '../services/pass_and_play_controller.dart';
import 'pass_and_play_game_screen.dart';

class PassAndPlaySetupScreen extends StatefulWidget {
  const PassAndPlaySetupScreen({super.key});

  @override
  State<PassAndPlaySetupScreen> createState() => _PassAndPlaySetupScreenState();
}

class _PassAndPlaySetupScreenState extends State<PassAndPlaySetupScreen> {
  static const String _prefNamesKey = 'pass_and_play_saved_names';

  List<String> _playerNames = ['Player 1', 'Player 2', 'Player 3'];
  Set<String> _selectedCategories = {'Household Objects', 'Famous People', 'Food & Drink'};
  int _impostorCount = 1;
  int _discussionTimer = 0; // 0 = Disabled
  bool _impostorSeesCategory = true;
  bool _trollMode = false;
  bool _isStarting = false;

  static final Map<String, String> _categoryEmojis = GameCategories.categoryEmojis;
  static final List<String> _allCategories = GameCategories.allCategoryIds;

  @override
  void initState() {
    super.initState();
    _loadSavedNames();
  }

  Future<void> _loadSavedNames() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getStringList(_prefNamesKey);
    if (saved != null && saved.length >= 3 && mounted) {
      setState(() {
        _playerNames = saved.take(20).toList();
      });
    }
  }

  Future<void> _saveNames() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_prefNamesKey, _playerNames);
  }

  String _mapDisplayToCategory(String display) {
    switch (display) {
      case 'Everyday Objects':
        return 'Household Objects';
      case 'Foods & Drinks':
        return 'Food & Drink';
      default:
        return display;
    }
  }

  Future<void> _startGame() async {
    setState(() => _isStarting = true);

    try {
      await _saveNames();

      // Pick category from selected set
      String chosenCategory = 'random';
      if (_selectedCategories.isNotEmpty) {
        final list = _selectedCategories.map(_mapDisplayToCategory).toList()..shuffle();
        chosenCategory = list.first;
      }

      final settings = GameSettingsModel(
        category: chosenCategory,
        impostorCount: _impostorCount,
        clueRounds: 2,
        discussionTimerSeconds: _discussionTimer,
        impostorSeesCategory: _impostorSeesCategory,
        trollMode: _trollMode,
        turnTimerSeconds: 0,
        spokenClues: true,
      );

      final controller = PassAndPlayController(
        playerNames: _playerNames,
        settings: settings,
      );

      await controller.startSession();

      if (!mounted) return;

      if (controller.errorMessage != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to start: ${controller.errorMessage}'),
            backgroundColor: AppTheme.impostorColor,
          ),
        );
        setState(() => _isStarting = false);
        return;
      }

      await Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => PassAndPlayGameScreen(controller: controller),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: AppTheme.impostorColor,
          ),
        );
        setState(() => _isStarting = false);
      }
    }
  }

  // =========================================================================
  // Modal Bottom Sheets
  // =========================================================================

  void _showEditPlayersSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return _EditPlayersBottomSheet(
          initialPlayers: List.from(_playerNames),
          onConfirm: (updatedPlayers) {
            setState(() {
              _playerNames = updatedPlayers;
              if (_playerNames.length < 7 && _impostorCount > 1) {
                _impostorCount = 1;
              }
            });
            _saveNames();
          },
        );
      },
    );
  }

  void _showSelectCategoriesSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return _SelectCategoriesBottomSheet(
          categories: _allCategories,
          categoryEmojis: _categoryEmojis,
          initialSelected: Set.from(_selectedCategories),
          onConfirm: (updatedSelected) {
            setState(() {
              _selectedCategories = updatedSelected;
            });
          },
        );
      },
    );
  }

  void _showSelectImpostersSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final canHaveTwo = _playerNames.length >= 7;
        return Container(
          decoration: const BoxDecoration(
            color: AppTheme.cardWhite,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: AppTheme.softBorder,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const Text(
                'SELECT IMPOSTERS',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: AppTheme.charcoalNavy,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 16),
              ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(
                    color: _impostorCount == 1 ? AppTheme.goldenYellow : AppTheme.goldenBorder,
                    width: _impostorCount == 1 ? 2 : 1.2,
                  ),
                ),
                tileColor: _impostorCount == 1 ? AppTheme.lightYellow : AppTheme.cardWhite,
                leading: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: _impostorCount == 1 ? AppTheme.goldenYellow : AppTheme.lightYellow,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: const Text(
                    '1',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: AppTheme.charcoalNavy),
                  ),
                ),
                title: const Text(
                  '1 Imposter',
                  style: TextStyle(fontWeight: FontWeight.w700, color: AppTheme.charcoalNavy),
                ),
                trailing: _impostorCount == 1
                    ? const Icon(Icons.check_circle_rounded, color: AppTheme.charcoalNavy)
                    : null,
                onTap: () {
                  setState(() => _impostorCount = 1);
                  Navigator.pop(ctx);
                },
              ),
              const SizedBox(height: 10),
              ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(
                    color: _impostorCount == 2 ? AppTheme.goldenYellow : AppTheme.goldenBorder,
                    width: _impostorCount == 2 ? 2 : 1.2,
                  ),
                ),
                tileColor: _impostorCount == 2 ? AppTheme.lightYellow : AppTheme.cardWhite,
                leading: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: _impostorCount == 2 ? AppTheme.goldenYellow : AppTheme.lightYellow,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: const Text(
                    '2',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: AppTheme.charcoalNavy),
                  ),
                ),
                title: const Text(
                  '2 Imposters',
                  style: TextStyle(fontWeight: FontWeight.w700, color: AppTheme.charcoalNavy),
                ),
                subtitle: canHaveTwo
                    ? null
                    : const Text('Requires 7+ players', style: TextStyle(fontSize: 12, color: AppTheme.mutedGrey)),
                trailing: _impostorCount == 2
                    ? const Icon(Icons.check_circle_rounded, color: AppTheme.charcoalNavy)
                    : null,
                enabled: canHaveTwo,
                onTap: canHaveTwo
                    ? () {
                        setState(() => _impostorCount = 2);
                        Navigator.pop(ctx);
                      }
                    : null,
              ),
              const SizedBox(height: 20),
            ],
          ),
        );
      },
    );
  }

  void _showSelectTimerSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final options = [0, 30, 60, 90, 120];
        return Container(
          decoration: const BoxDecoration(
            color: AppTheme.cardWhite,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: AppTheme.softBorder,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const Text(
                'DISCUSSION TIMER',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: AppTheme.charcoalNavy,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 16),
              ...options.map((t) {
                final isSelected = _discussionTimer == t;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(
                        color: isSelected ? AppTheme.goldenYellow : AppTheme.goldenBorder,
                        width: isSelected ? 2 : 1.2,
                      ),
                    ),
                    tileColor: isSelected ? AppTheme.lightYellow : AppTheme.cardWhite,
                    title: Text(
                      t == 0 ? 'Disabled' : '$t seconds',
                      style: const TextStyle(fontWeight: FontWeight.w700, color: AppTheme.charcoalNavy),
                    ),
                    trailing: isSelected
                        ? const Icon(Icons.check_circle_rounded, color: AppTheme.charcoalNavy)
                        : null,
                    onTap: () {
                      setState(() => _discussionTimer = t);
                      Navigator.pop(ctx);
                    },
                  ),
                );
              }),
              const SizedBox(height: 12),
            ],
          ),
        );
      },
    );
  }

  // =========================================================================
  // Main UI
  // =========================================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.creamBackground,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppTheme.charcoalNavy),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'Pass & Play Setup',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w900,
            color: AppTheme.charcoalNavy,
            letterSpacing: -0.3,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
      ),
      body: _isStarting
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(AppTheme.charcoalNavy),
                  ),
                  SizedBox(height: 20),
                  Text(
                    'Setting up offline game...',
                    style: TextStyle(
                      color: AppTheme.charcoalNavy,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            )
          : SafeArea(
              child: Column(
                children: [
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      children: [
                        // 1. PLAYERS CARD
                        _MenuCard(
                          onTap: _showEditPlayersSheet,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: const [
                                  Text(
                                    '✋ PLAYERS',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w900,
                                      color: AppTheme.charcoalNavy,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                  Spacer(),
                                  Icon(Icons.chevron_right_rounded, color: AppTheme.charcoalNavy, size: 22),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: _playerNames.map((name) {
                                  return Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                                    decoration: BoxDecoration(
                                      color: AppTheme.lightYellow,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(color: AppTheme.goldenBorder, width: 1.0),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(Icons.edit_outlined, size: 14, color: AppTheme.charcoalNavy),
                                        const SizedBox(width: 5),
                                        Text(
                                          name,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 13.5,
                                            color: AppTheme.charcoalNavy,
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                }).toList(),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),

                        // 2. CATEGORIES CARD
                        _MenuCard(
                          onTap: _showSelectCategoriesSheet,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: const [
                                  Text(
                                    '🐔 CATEGORIES',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w900,
                                      color: AppTheme.charcoalNavy,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                  Spacer(),
                                  Icon(Icons.chevron_right_rounded, color: AppTheme.charcoalNavy, size: 22),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: _selectedCategories.map((cat) {
                                  final emoji = _categoryEmojis[cat] ?? '📦';
                                  return Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                                    decoration: BoxDecoration(
                                      color: AppTheme.lightYellow,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(color: AppTheme.goldenBorder, width: 1.0),
                                    ),
                                    child: Text(
                                      '$emoji $cat',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 13.5,
                                        color: AppTheme.charcoalNavy,
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),

                        // 3. IMPOSTERS CARD
                        _MenuCard(
                          onTap: _showSelectImpostersSheet,
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      '🥷 IMPOSTERS',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w900,
                                        color: AppTheme.charcoalNavy,
                                        letterSpacing: 0.5,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      '$_impostorCount Imposter${_impostorCount > 1 ? 's' : ''}',
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        color: AppTheme.charcoalNavy,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(Icons.chevron_right_rounded, color: AppTheme.charcoalNavy, size: 22),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),

                        // 4. TIME LIMIT CARD
                        _MenuCard(
                          onTap: _showSelectTimerSheet,
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      '⏰ TIME LIMIT',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w900,
                                        color: AppTheme.charcoalNavy,
                                        letterSpacing: 0.5,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      _discussionTimer == 0 ? 'Disabled' : '${_discussionTimer}s',
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        color: AppTheme.charcoalNavy,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              _CustomSwitch(
                                value: _discussionTimer > 0,
                                onChanged: (val) {
                                  setState(() => _discussionTimer = val ? 60 : 0);
                                },
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),

                        // 5. IMPOSTER HINT CARD
                        _MenuCard(
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: const [
                                    Text(
                                      '💡 IMPOSTER HINT',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w900,
                                        color: AppTheme.charcoalNavy,
                                        letterSpacing: 0.5,
                                      ),
                                    ),
                                    SizedBox(height: 6),
                                    Text(
                                      'Give imposters a hint about the word to help them blend in better.',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w500,
                                        color: AppTheme.mutedGrey,
                                        height: 1.35,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 14),
                              _CustomSwitch(
                                value: _impostorSeesCategory,
                                onChanged: (val) {
                                  setState(() => _impostorSeesCategory = val);
                                },
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),

                        // 6. TROLL MODE CARD
                        _MenuCard(
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: const [
                                    Text(
                                      '😈 TROLL MODE',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w900,
                                        color: AppTheme.charcoalNavy,
                                        letterSpacing: 0.5,
                                      ),
                                    ),
                                    SizedBox(height: 6),
                                    Text(
                                      'At some rounds, everyone becomes imposter — it\'s chaos, confusion, and fun.',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w500,
                                        color: AppTheme.mutedGrey,
                                        height: 1.35,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 14),
                              _CustomSwitch(
                                value: _trollMode,
                                onChanged: (val) {
                                  setState(() => _trollMode = val);
                                },
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                      ],
                    ),
                  ),

                  // Bottom Sticky START GAME Button (Our App Theme)
                  Container(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                    decoration: BoxDecoration(
                      color: AppTheme.creamBackground,
                      border: const Border(
                        top: BorderSide(color: AppTheme.goldenBorder, width: 1.2),
                      ),
                    ),
                    child: SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: ElevatedButton(
                        onPressed: _startGame,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.goldenYellow,
                          foregroundColor: AppTheme.charcoalNavy,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.play_arrow_rounded, size: 28, color: AppTheme.charcoalNavy),
                            SizedBox(width: 8),
                            Text(
                              'START GAME',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w900,
                                color: AppTheme.charcoalNavy,
                                letterSpacing: 0.4,
                              ),
                            ),
                          ],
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

// =========================================================================
// Card Widget Wrapper (Our App Theme)
// =========================================================================

class _MenuCard extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;

  const _MenuCard({required this.child, this.onTap});

  @override
  Widget build(BuildContext context) {
    final content = Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppTheme.cardWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.goldenBorder, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: child,
    );

    if (onTap != null) {
      return InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: content,
      );
    }
    return content;
  }
}

// =========================================================================
// Custom Switch matching Our App Theme
// =========================================================================

class _CustomSwitch extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;

  const _CustomSwitch({
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => onChanged(!value),
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 50,
        height: 28,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: value ? AppTheme.goldenYellow : AppTheme.softBorder,
          borderRadius: BorderRadius.circular(14),
        ),
        child: AnimatedAlign(
          duration: const Duration(milliseconds: 180),
          alignment: value ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: value ? AppTheme.charcoalNavy : AppTheme.cardWhite,
              boxShadow: const [
                BoxShadow(
                  color: Colors.black12,
                  blurRadius: 2,
                  offset: Offset(0, 1),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// =========================================================================
// Edit Players Bottom Sheet
// =========================================================================

class _EditPlayersBottomSheet extends StatefulWidget {
  final List<String> initialPlayers;
  final ValueChanged<List<String>> onConfirm;

  const _EditPlayersBottomSheet({
    required this.initialPlayers,
    required this.onConfirm,
  });

  @override
  State<_EditPlayersBottomSheet> createState() => _EditPlayersBottomSheetState();
}

class _EditPlayersBottomSheetState extends State<_EditPlayersBottomSheet> {
  late List<String> _players;
  final TextEditingController _addController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _players = List.from(widget.initialPlayers);
  }

  @override
  void dispose() {
    _addController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _addPlayer() {
    final text = _addController.text.trim();
    if (text.isEmpty) return;
    if (_players.length >= 20) return;
    setState(() {
      _players.add(text);
      _addController.clear();
    });
    // Scroll to bottom
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _editPlayer(int index) {
    final controller = TextEditingController(text: _players[index]);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.cardWhite,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppTheme.goldenBorder, width: 1.5),
        ),
        title: const Text(
          'Edit Player Name',
          style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: AppTheme.charcoalNavy),
        ),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 16,
          style: const TextStyle(fontWeight: FontWeight.w700, color: AppTheme.charcoalNavy),
          decoration: InputDecoration(
            counterText: '',
            filled: true,
            fillColor: AppTheme.lightYellow,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppTheme.goldenBorder, width: 1.0),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppTheme.goldenBorder, width: 1.0),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppTheme.darkBorder, width: 1.5),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel', style: TextStyle(color: AppTheme.mutedGrey, fontWeight: FontWeight.w700)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.goldenYellow,
              foregroundColor: AppTheme.charcoalNavy,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () {
              final newName = controller.text.trim();
              if (newName.isNotEmpty) {
                setState(() => _players[index] = newName);
              }
              Navigator.pop(ctx);
            },
            child: const Text('Save', style: TextStyle(fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
  }

  void _removePlayer(int index) {
    if (_players.length <= 3) return;
    setState(() => _players.removeAt(index));
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: const BoxDecoration(
        color: AppTheme.cardWhite,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            children: [
              // Pull Handle
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 14),
                decoration: BoxDecoration(
                  color: AppTheme.softBorder,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),

              // Title Header
              const Text(
                'EDIT PLAYERS',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w900,
                  color: AppTheme.charcoalNavy,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                '3-20 players',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.mutedGrey,
                ),
              ),
              const SizedBox(height: 2),
              const Text(
                'Tap a name to edit',
                style: TextStyle(
                  fontSize: 12,
                  color: AppTheme.mutedGrey,
                ),
              ),
              const SizedBox(height: 16),

              // Players List
              Expanded(
                child: ListView.builder(
                  controller: _scrollController,
                  itemCount: _players.length,
                  itemBuilder: (ctx, index) {
                    final name = _players[index];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        decoration: BoxDecoration(
                          color: AppTheme.cardWhite,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppTheme.goldenBorder, width: 1.2),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.edit_outlined, size: 18, color: AppTheme.charcoalNavy),
                            const SizedBox(width: 12),
                            Expanded(
                              child: GestureDetector(
                                onTap: () => _editPlayer(index),
                                behavior: HitTestBehavior.opaque,
                                child: Text(
                                  name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 15,
                                    color: AppTheme.charcoalNavy,
                                  ),
                                ),
                              ),
                            ),
                            if (_players.length > 3)
                              GestureDetector(
                                onTap: () => _removePlayer(index),
                                child: const Icon(
                                  Icons.close_rounded,
                                  color: AppTheme.impostorColor,
                                  size: 20,
                                ),
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),

              const SizedBox(height: 10),

              // Add Player Input Field
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.cardWhite,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppTheme.goldenYellow, width: 2),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _addController,
                        maxLength: 16,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(
                          hintText: 'Add player name',
                          hintStyle: TextStyle(color: AppTheme.mutedGrey),
                          counterText: '',
                          border: InputBorder.none,
                          isDense: true,
                          contentPadding: EdgeInsets.symmetric(vertical: 10),
                        ),
                        style: const TextStyle(
                          color: AppTheme.charcoalNavy,
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                        onSubmitted: (_) => _addPlayer(),
                      ),
                    ),
                    GestureDetector(
                      onTap: _addPlayer,
                      child: Container(
                        width: 34,
                        height: 34,
                        decoration: const BoxDecoration(
                          color: AppTheme.goldenYellow,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.add_rounded,
                          color: AppTheme.charcoalNavy,
                          size: 22,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Confirm Button
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: () {
                    widget.onConfirm(_players);
                    Navigator.pop(context);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.goldenYellow,
                    foregroundColor: AppTheme.charcoalNavy,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: const Text(
                    'CONFIRM',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// =========================================================================
// Select Categories Bottom Sheet
// =========================================================================

class _SelectCategoriesBottomSheet extends StatefulWidget {
  final List<String> categories;
  final Map<String, String> categoryEmojis;
  final Set<String> initialSelected;
  final ValueChanged<Set<String>> onConfirm;

  const _SelectCategoriesBottomSheet({
    required this.categories,
    required this.categoryEmojis,
    required this.initialSelected,
    required this.onConfirm,
  });

  @override
  State<_SelectCategoriesBottomSheet> createState() => _SelectCategoriesBottomSheetState();
}

class _SelectCategoriesBottomSheetState extends State<_SelectCategoriesBottomSheet> {
  late Set<String> _selected;

  @override
  void initState() {
    super.initState();
    _selected = Set.from(widget.initialSelected);
  }

  void _toggleCategory(String cat) {
    setState(() {
      if (_selected.contains(cat)) {
        if (_selected.length > 1) {
          _selected.remove(cat);
        }
      } else {
        _selected.add(cat);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: const BoxDecoration(
        color: AppTheme.cardWhite,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            children: [
              // Pull Handle
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 14),
                decoration: BoxDecoration(
                  color: AppTheme.softBorder,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),

              // Title Header
              const Text(
                'SELECT CATEGORIES',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w900,
                  color: AppTheme.charcoalNavy,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Choose one or more categories for the game.',
                style: TextStyle(
                  fontSize: 13,
                  color: AppTheme.mutedGrey,
                ),
              ),
              const SizedBox(height: 16),

              // Categories List
              Expanded(
                child: ListView.builder(
                  itemCount: widget.categories.length,
                  itemBuilder: (ctx, index) {
                    final cat = widget.categories[index];
                    final emoji = widget.categoryEmojis[cat] ?? '📦';
                    final isSelected = _selected.contains(cat);

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: InkWell(
                        onTap: () => _toggleCategory(cat),
                        borderRadius: BorderRadius.circular(14),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
                          decoration: BoxDecoration(
                            color: isSelected ? AppTheme.lightYellow : AppTheme.cardWhite,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: isSelected ? AppTheme.goldenYellow : AppTheme.goldenBorder,
                              width: isSelected ? 2.0 : 1.2,
                            ),
                          ),
                          child: Row(
                            children: [
                              Text(emoji, style: const TextStyle(fontSize: 20)),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Text(
                                  cat,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 15,
                                    color: AppTheme.charcoalNavy,
                                  ),
                                ),
                              ),
                              if (isSelected)
                                const Icon(
                                  Icons.check_circle_rounded,
                                  color: AppTheme.charcoalNavy,
                                  size: 22,
                                ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),

              const SizedBox(height: 12),

              // Confirm Button
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: () {
                    widget.onConfirm(_selected);
                    Navigator.pop(context);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.goldenYellow,
                    foregroundColor: AppTheme.charcoalNavy,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: const Text(
                    'CONFIRM',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
