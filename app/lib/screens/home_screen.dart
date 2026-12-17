import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants.dart';
import '../core/theme.dart';
import '../services/game_client.dart';
import '../state/game_providers.dart';
import '../widgets/suspects_dossier_card.dart';
import 'embedded_server_debug_screen.dart';
import 'pass_and_play_setup_screen.dart';
import 'wifi_hub_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final TextEditingController _nameController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadSavedName();
  }

  Future<void> _loadSavedName() async {
    final prefs = await SharedPreferences.getInstance();
    final savedName = prefs.getString(AppConstants.prefPlayerName);
    if (savedName != null && mounted) {
      _nameController.text = savedName;
    }
  }

  Future<void> _saveName() async {
    final name = _nameController.text.trim();
    if (name.isNotEmpty) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(AppConstants.prefPlayerName, name);
    }
  }

  void _showHowToPlayDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.cardWhite,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppTheme.goldenBorder, width: 1.5),
        ),
        title: const Row(
          children: [
            Icon(Icons.help_outline_rounded, color: AppTheme.charcoalNavy),
            SizedBox(width: 10),
            Text(
              'How to Play',
              style: TextStyle(
                fontWeight: FontWeight.w900,
                color: AppTheme.charcoalNavy,
                fontSize: 20,
              ),
            ),
          ],
        ),
        content: const SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _RuleSection(
                number: '1',
                title: 'Secret Word vs. Imposter',
                desc: 'Every player secretly receives the same secret word, except the Imposter, who receives only the category as a hint.',
              ),
              _RuleSection(
                number: '2',
                title: 'Clue Rounds',
                desc: 'Players take turns giving a one-word clue related to the secret word. Be subtle so the imposter doesn\'t guess the word!',
              ),
              _RuleSection(
                number: '3',
                title: 'Discussion & Voting',
                desc: 'Discuss clues together and cast secret votes on who you think the Imposter is. Plurality wins.',
              ),
              _RuleSection(
                number: '4',
                title: 'Steal the Win',
                desc: 'If the Imposter is caught, they get one chance to guess the secret word. A correct guess steals the win!',
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            style: TextButton.styleFrom(
              foregroundColor: AppTheme.charcoalNavy,
            ),
            child: const Text(
              'Got it!',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 16,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final statusAsync = ref.watch(connectionStatusProvider);
    final status = statusAsync.value ?? ConnectionStatus.disconnected;
    final isConnected = status == ConnectionStatus.connected;

    return Scaffold(
      backgroundColor: AppTheme.creamBackground,
      resizeToAvoidBottomInset: false,
      body: SafeArea(
        child: GestureDetector(
          onTap: () => FocusScope.of(context).unfocus(),
          behavior: HitTestBehavior.opaque,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final availableHeight = constraints.maxHeight;
              final isTall = availableHeight >= 700;
              final double titleSize = isTall ? 56.0 : 42.0;
              final double imgHeight = (availableHeight * 0.20).clamp(95.0, 160.0);
              final double gap = isTall ? 9.0 : 5.0;

              return Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: 22,
                  vertical: isTall ? 10 : 5,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Title Headline
                    GestureDetector(
                      onLongPress: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const EmbeddedServerDebugScreen(),
                          ),
                        );
                      },
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Guess the\nimposter',
                            style: TextStyle(
                              fontSize: titleSize,
                              height: 0.98,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -1.8,
                              color: AppTheme.charcoalNavy,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'One word. One imposter. Trust no one.',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: AppTheme.charcoalNavy,
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: gap),

                    // Suspect Dossier Illustration Card (responsive height)
                    SuspectsDossierCard(height: imgHeight),
                    SizedBox(height: gap),

                    // Name Input Header
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: const [
                        Text(
                          'Your name',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.charcoalNavy,
                          ),
                        ),
                        Text(
                          '1–16 characters',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w400,
                            color: AppTheme.mutedGrey,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),

                    // Name Input Field (clean, non-clipped rounded edges)
                    TextField(
                      controller: _nameController,
                      maxLength: 16,
                      textCapitalization: TextCapitalization.words,
                      style: const TextStyle(
                        color: AppTheme.charcoalNavy,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Enter your name',
                        counterText: '',
                        filled: true,
                        fillColor: AppTheme.cardWhite,
                        isDense: true,
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: isTall ? 12 : 9,
                        ),
                        prefixIcon: const Icon(
                          Icons.person_outline_rounded,
                          color: AppTheme.charcoalNavy,
                          size: 20,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(color: AppTheme.darkBorder, width: 1.5),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(color: AppTheme.darkBorder, width: 1.5),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(color: AppTheme.darkBorder, width: 2.0),
                        ),
                      ),
                    ),
                    SizedBox(height: gap),

                    // Play on Wi-Fi Action Card (reduced size)
                    _ActionCard(
                      backgroundColor: AppTheme.cardWhite,
                      borderColor: AppTheme.softBorder,
                      icon: Icons.wifi_rounded,
                      title: 'Play on Wi-Fi',
                      subtitle: 'A phone for every player',
                      onTap: () async {
                        final name = _nameController.text.trim();
                        if (name.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Please enter your name first.'),
                            ),
                          );
                          return;
                        }
                        await _saveName();
                        if (!context.mounted) return;
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => WifiHubScreen(playerName: name),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 8),

                    // Pass & Play Action Card (reduced size)
                    _ActionCard(
                      backgroundColor: AppTheme.goldenYellow,
                      borderColor: const Color(0xFFF0C55A),
                      icon: Icons.smartphone_rounded,
                      title: 'Pass & Play',
                      subtitle: '1 Phone · Everyone together',
                      onTap: () async {
                        await _saveName();
                        if (!context.mounted) return;
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const PassAndPlaySetupScreen(),
                          ),
                        );
                      },
                    ),
                    SizedBox(height: gap),

                    // Status Indicator
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            margin: const EdgeInsets.only(top: 5),
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: isConnected ? AppTheme.crewColor : AppTheme.charcoalNavy,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isConnected ? 'Connected to server' : 'Disconnected from server',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: Color(0xFF3C4450),
                                ),
                              ),
                              const SizedBox(height: 1),
                              const Text(
                                'Pass & Play is ready',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: Color(0xFF3C4450),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: gap),

                    // Bottom "How to Play" Pill Button (reduced size)
                    Center(
                      child: InkWell(
                        onTap: _showHowToPlayDialog,
                        borderRadius: BorderRadius.circular(24),
                        child: Container(
                          width: double.infinity,
                          padding: EdgeInsets.symmetric(vertical: isTall ? 10 : 8),
                          decoration: BoxDecoration(
                            color: AppTheme.cardWhite,
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(color: AppTheme.softBorder, width: 1.5),
                          ),
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.help_outline_rounded,
                                size: 18,
                                color: AppTheme.charcoalNavy,
                              ),
                              SizedBox(width: 8),
                              Text(
                                'How to Play',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.charcoalNavy,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _ActionCard extends StatelessWidget {
  final Color backgroundColor;
  final Color borderColor;
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ActionCard({
    required this.backgroundColor,
    required this.borderColor,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: borderColor, width: 1.5),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.03),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              SizedBox(
                width: 38,
                child: Center(
                  child: Icon(
                    icon,
                    size: 24,
                    color: AppTheme.charcoalNavy,
                  ),
                ),
              ),
              Container(
                width: 1,
                height: 30,
                color: AppTheme.charcoalNavy.withOpacity(0.15),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.2,
                        color: AppTheme.charcoalNavy,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: AppTheme.charcoalNavy.withOpacity(0.7),
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.arrow_forward_rounded,
                size: 20,
                color: AppTheme.charcoalNavy,
              ),
              const SizedBox(width: 4),
            ],
          ),
        ),
      ),
    );
  }
}

class _RuleSection extends StatelessWidget {
  final String number;
  final String title;
  final String desc;

  const _RuleSection({
    required this.number,
    required this.title,
    required this.desc,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 12,
            backgroundColor: AppTheme.goldenYellow,
            child: Text(
              number,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w900,
                color: AppTheme.charcoalNavy,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                    color: AppTheme.charcoalNavy,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  desc,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppTheme.mutedGrey,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
