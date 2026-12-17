import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../core/theme.dart';
import '../models/game_categories.dart';
import '../models/protocol_models.dart';
import '../models/qr_payload.dart';
import '../services/host_service.dart';
import '../state/game_providers.dart';
import '../widgets/pill_segmented_control.dart';

class LobbyScreen extends ConsumerStatefulWidget {
  const LobbyScreen({super.key});

  @override
  ConsumerState<LobbyScreen> createState() => _LobbyScreenState();
}

class _LobbyScreenState extends ConsumerState<LobbyScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (ref.read(hostIpProvider) == null) {
        final ip = await ref.read(hostServiceProvider).resolveHostIp();
        if (mounted && ip != null) {
          ref.read(hostIpProvider.notifier).setIp(ip);
        }
      }
    });
  }

  void _openSettingsDialog(
    BuildContext context,
    GameSettingsModel currentSettings,
  ) {
    int rounds = currentSettings.clueRounds;
    int impostors = currentSettings.impostorCount;
    String category = currentSettings.category;
    int discussionSec = currentSettings.discussionTimerSeconds;
    bool seesCategory = currentSettings.impostorSeesCategory;

    final categories = [
      'random',
      ...GameCategories.allCategoryIds,
    ];
    if (!categories.contains(category)) {
      category = 'random';
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.cardWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) {
          return Padding(
            padding: EdgeInsets.only(
              left: 24,
              right: 24,
              top: 24,
              bottom: MediaQuery.of(context).viewInsets.bottom + 24,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Row(
                  children: [
                    Icon(Icons.tune_rounded, color: AppTheme.charcoalNavy),
                    SizedBox(width: 8),
                    Text(
                      'Game Settings',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: AppTheme.charcoalNavy,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // Clue rounds (1 to 3)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Clue Rounds',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppTheme.charcoalNavy),
                    ),
                    PillSegmentedControl<int>(
                      selected: rounds,
                      segments: const [
                        PillSegment(value: 1, label: '1'),
                        PillSegment(value: 2, label: '2'),
                        PillSegment(value: 3, label: '3'),
                      ],
                      onSelected: (val) => setModalState(() => rounds = val),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Impostors (1 or 2)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Impostors',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppTheme.charcoalNavy),
                    ),
                    PillSegmentedControl<int>(
                      selected: impostors,
                      segments: const [
                        PillSegment(value: 1, label: '1'),
                        PillSegment(value: 2, label: '2'),
                      ],
                      onSelected: (val) => setModalState(() => impostors = val),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Category
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Category',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppTheme.charcoalNavy),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppTheme.lightYellow,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppTheme.goldenBorder),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: category,
                          isDense: true,
                          dropdownColor: AppTheme.lightYellow,
                          style: const TextStyle(color: AppTheme.charcoalNavy, fontWeight: FontWeight.w700),
                          items: categories.map((c) {
                            final emoji = GameCategories.getEmoji(c);
                            final label = c == 'random' ? 'Random Category' : c;
                            return DropdownMenuItem(
                              value: c,
                              child: Text('$emoji  $label'),
                            );
                          }).toList(),
                          onChanged: (val) {
                            if (val != null) setModalState(() => category = val);
                          },
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Discussion Timer
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Discussion Timer',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppTheme.charcoalNavy),
                    ),
                    DropdownButton<int>(
                      value: discussionSec,
                      dropdownColor: AppTheme.cardWhite,
                      style: const TextStyle(color: AppTheme.charcoalNavy, fontWeight: FontWeight.w700),
                      items: const [
                        DropdownMenuItem(value: 0, child: Text('No Timer')),
                        DropdownMenuItem(value: 30, child: Text('30s')),
                        DropdownMenuItem(value: 60, child: Text('60s')),
                        DropdownMenuItem(value: 90, child: Text('90s')),
                        DropdownMenuItem(value: 120, child: Text('120s')),
                      ],
                      onChanged: (val) {
                        if (val != null) setModalState(() => discussionSec = val);
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Impostor Sees Category
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Impostor Sees Category',
                    style: TextStyle(color: AppTheme.charcoalNavy, fontWeight: FontWeight.w700),
                  ),
                  subtitle: const Text(
                    'Gives the Impostor a clue about the topic',
                    style: TextStyle(color: AppTheme.mutedGrey, fontSize: 13),
                  ),
                  value: seesCategory,
                  activeTrackColor: AppTheme.goldenYellow,
                  activeColor: AppTheme.charcoalNavy,
                  onChanged: (val) => setModalState(() => seesCategory = val),
                ),
                const SizedBox(height: 24),

                ElevatedButton(
                  onPressed: () {
                    final newSettings = GameSettingsModel(
                      clueRounds: rounds,
                      impostorCount: impostors,
                      category: category,
                      discussionTimerSeconds: discussionSec,
                      impostorSeesCategory: seesCategory,
                    );
                    ref.read(gameClientProvider).updateSettings(newSettings);
                    Navigator.of(context).pop();
                  },
                  child: const Text('Save Settings'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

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

    final isHost = ref.watch(isHostProvider);
    final players = roomState.players;
    final canStart = isHost && players.length >= 3;

    final manualIp = ref.watch(hostIpProvider);
    String resolvedHostIp = manualIp ?? '';
    int resolvedPort = HostService.defaultPort;

    if (resolvedHostIp.isEmpty) {
      final sAddr = client.serverAddress;
      if (sAddr != null && sAddr.isNotEmpty) {
        final colonIdx = sAddr.lastIndexOf(':');
        if (colonIdx > 0) {
          final ipPart = sAddr.substring(0, colonIdx).trim();
          final portPart = sAddr.substring(colonIdx + 1).trim();
          if (ipPart != '127.0.0.1' && ipPart.isNotEmpty) {
            resolvedHostIp = ipPart;
          }
          final parsedPort = int.tryParse(portPart);
          if (parsedPort != null) {
            resolvedPort = parsedPort;
          }
        } else if (sAddr != '127.0.0.1') {
          resolvedHostIp = sAddr;
        }
      }
    }
    if (resolvedHostIp.isEmpty) {
      resolvedHostIp = '127.0.0.1';
    }

    final wsAddress = 'ws://$resolvedHostIp:$resolvedPort';
    final manualAddress = '$resolvedHostIp:$resolvedPort';
    final qrPayload = QrPayload(
      host: resolvedHostIp,
      port: resolvedPort,
      code: roomState.roomCode,
    ).encodeJson();

    final screenWidth = MediaQuery.of(context).size.width;
    final qrSize = (screenWidth * 0.65).clamp(180.0, 300.0);

    return Scaffold(
      backgroundColor: AppTheme.creamBackground,
      appBar: AppBar(
        title: const Text(
          'Game Lobby',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w900,
            color: AppTheme.charcoalNavy,
            letterSpacing: -0.3,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            tooltip: 'Leave Room',
            icon: const Icon(
              Icons.exit_to_app_rounded,
              color: AppTheme.impostorColor,
            ),
            onPressed: () => client.leaveRoom(),
          ),
        ],
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(color: AppTheme.charcoalNavy, thickness: 1, height: 1),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Room Code Card
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                decoration: BoxDecoration(
                  color: AppTheme.cardWhite,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: AppTheme.goldenBorder,
                    width: 1.5,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'ROOM CODE',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 2,
                                color: AppTheme.mutedGrey,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              roomState.roomCode,
                              style: const TextStyle(
                                fontSize: 36,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 6,
                                color: AppTheme.charcoalNavy,
                              ),
                            ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.goldenYellow,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.people_alt_rounded,
                                size: 14,
                                color: AppTheme.charcoalNavy,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                '${players.length} / 10',
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AppTheme.charcoalNavy,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    InkWell(
                      onTap: () {
                        Clipboard.setData(ClipboardData(
                          text: '$manualAddress ${roomState.roomCode}',
                        ));
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Copied address & code!'),
                            duration: Duration(seconds: 1),
                          ),
                        );
                      },
                      borderRadius: BorderRadius.circular(6),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.copy_rounded,
                              size: 13,
                              color: AppTheme.charcoalNavy,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                '$wsAddress • ${roomState.roomCode}',
                                style: const TextStyle(
                                  fontFamily: 'monospace',
                                  fontSize: 12,
                                  color: AppTheme.charcoalNavy,
                                  fontWeight: FontWeight.w600,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // QR Code Card
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: AppTheme.goldenBorder, width: 1.5),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.04),
                            blurRadius: 10,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      padding: const EdgeInsets.all(12),
                      child: QrImageView(
                        data: qrPayload,
                        version: QrVersions.auto,
                        errorCorrectionLevel: QrErrorCorrectLevel.H,
                        size: qrSize,
                        backgroundColor: Colors.white,
                        padding: const EdgeInsets.all(8),
                        eyeStyle: const QrEyeStyle(
                          eyeShape: QrEyeShape.square,
                          color: AppTheme.charcoalNavy,
                        ),
                        dataModuleStyle: const QrDataModuleStyle(
                          dataModuleShape: QrDataModuleShape.square,
                          color: AppTheme.charcoalNavy,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.qr_code_scanner_rounded,
                          size: 14,
                          color: AppTheme.mutedGrey,
                        ),
                        SizedBox(width: 6),
                        Text(
                          'Scan with Imposter app to join room',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppTheme.mutedGrey,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              if (isHost && resolvedHostIp == '127.0.0.1') ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppTheme.lightYellow,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppTheme.goldenBorder),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.wifi_off_rounded, size: 14, color: AppTheme.charcoalNavy),
                      SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          'Offline / Hotspot off. Turn on Hotspot for friends to join.',
                          style: TextStyle(fontSize: 11, color: AppTheme.charcoalNavy, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
              ] else if (isHost) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppTheme.lightYellow.withOpacity(0.5),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppTheme.goldenBorder.withOpacity(0.5)),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.tips_and_updates_outlined, size: 14, color: AppTheme.charcoalNavy),
                      SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          'Tip: If friends on Wi-Fi cannot connect (AP Isolation), turn on Hotspot on this phone.',
                          style: TextStyle(fontSize: 11, color: AppTheme.charcoalNavy, fontWeight: FontWeight.w500),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),

              // Settings summary chip
              InkWell(
                onTap: isHost
                    ? () => _openSettingsDialog(context, roomState.settings)
                    : null,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: AppTheme.cardWhite,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.softBorder),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.tune_rounded, size: 18, color: AppTheme.charcoalNavy),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${roomState.settings.clueRounds} Rounds • ${roomState.settings.impostorCount} Impostor • ${GameCategories.getEmoji(roomState.settings.category)} ${GameCategories.getDisplayName(roomState.settings.category)}',
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppTheme.charcoalNavy,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      if (isHost)
                        const Text(
                          'EDIT',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppTheme.charcoalNavy,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),

              // Player List
              const Text(
                'PLAYERS',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.2,
                  color: AppTheme.charcoalNavy,
                ),
              ),
              const SizedBox(height: 8),
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: players.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, idx) {
                  final p = players[idx];
                  final isMe = p.id == roomState.myId;

                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: isMe ? AppTheme.lightYellow : AppTheme.cardWhite,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isMe ? AppTheme.goldenYellow : AppTheme.softBorder,
                        width: isMe ? 1.5 : 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 16,
                          backgroundColor: p.connected
                              ? AppTheme.goldenYellow
                              : AppTheme.softBorder,
                          child: Icon(
                            p.isHost ? Icons.star_rounded : Icons.person_rounded,
                            size: 18,
                            color: AppTheme.charcoalNavy,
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
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                      color: p.connected
                                          ? AppTheme.charcoalNavy
                                          : AppTheme.mutedGrey,
                                    ),
                                  ),
                                  if (isMe) ...[
                                    const SizedBox(width: 6),
                                    const Text(
                                      '(You)',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: AppTheme.mutedGrey,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              if (!p.connected)
                                const Text(
                                  'Disconnected',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: AppTheme.impostorColor,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        if (p.isHost)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppTheme.goldenYellow,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Text(
                              'HOST',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w900,
                                color: AppTheme.charcoalNavy,
                              ),
                            ),
                          ),
                        if (isHost && !p.isHost)
                          IconButton(
                            icon: const Icon(
                              Icons.remove_circle_outline,
                              color: AppTheme.impostorColor,
                              size: 20,
                            ),
                            tooltip: 'Kick player',
                            onPressed: () => client.kickPlayer(p.id),
                          ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 18),

              // Bottom action bar
              if (isHost) ...[
                if (!canStart)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 8),
                    child: Text(
                      'Need at least 3 players to start game',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppTheme.impostorColor,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ElevatedButton(
                  onPressed: canStart ? () => client.startGame() : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: canStart ? AppTheme.goldenYellow : AppTheme.softBorder,
                    foregroundColor: AppTheme.charcoalNavy,
                  ),
                  child: const Text('Start Game'),
                ),
              ] else ...[
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.cardWhite,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppTheme.softBorder),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(AppTheme.charcoalNavy),
                        ),
                      ),
                      SizedBox(width: 12),
                      Text(
                        'Waiting for host to start...',
                        style: TextStyle(
                          color: AppTheme.charcoalNavy,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}
