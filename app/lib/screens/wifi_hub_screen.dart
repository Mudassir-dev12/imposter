import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants.dart';
import '../core/theme.dart';
import '../models/protocol_models.dart';
import '../services/host_service.dart';
import '../services/network_ip_helper.dart';
import '../state/game_providers.dart';
import 'join_screen.dart';

class WifiHubScreen extends ConsumerStatefulWidget {
  final String playerName;

  const WifiHubScreen({super.key, required this.playerName});

  @override
  ConsumerState<WifiHubScreen> createState() => _WifiHubScreenState();
}

class _WifiHubScreenState extends ConsumerState<WifiHubScreen> {
  final TextEditingController _customServerAddressController =
      TextEditingController();
  StreamSubscription<RoomJoinedModel>? _roomJoinedSub;
  bool _isLoading = false;
  String _loadingMessage = '';
  String? _detectedHostIp;
  bool _checkingNetwork = true;
  String? _errorMessage;
  bool _showCustomServerField = false;
  List<String> _availableIps = [];

  @override
  void initState() {
    super.initState();
    _loadSavedServerAddress();
    _detectLocalNetwork();

    // Listen for room creation success to trigger foreground hosting service
    final client = ref.read(gameClientProvider);
    _roomJoinedSub = client.roomJoinedStream.listen((joined) {
      if (joined.isHost) {
        final hostService = ref.read(hostServiceProvider);
        final ip = _detectedHostIp ?? '127.0.0.1';
        ref.read(hostIpProvider.notifier).setIp(ip);
        hostService.startHosting(
          roomCode: joined.code,
          hostIp: ip,
          port: HostService.defaultPort,
        );
      }
    });
  }

  Future<void> _loadSavedServerAddress() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(AppConstants.prefServerAddress);
    if (mounted) {
      _customServerAddressController.text =
          saved ?? AppConstants.defaultServerAddress;
    }
  }

  Future<void> _detectLocalNetwork() async {
    setState(() => _checkingNetwork = true);
    final hostService = ref.read(hostServiceProvider);
    final ip = await hostService.resolveHostIp();
    final allIps = await NetworkIpHelper.resolveAllHostIps();
    if (mounted) {
      setState(() {
        _detectedHostIp = ip;
        _availableIps = allIps;
        _checkingNetwork = false;
        if (ip != null) {
          ref.read(hostIpProvider.notifier).setIp(ip);
        }
      });
    }
  }

  void _showIpSelectionDialog() {
    final customCtrl = TextEditingController(text: _detectedHostIp ?? '');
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
            Icon(Icons.settings_ethernet_rounded, color: AppTheme.charcoalNavy),
            SizedBox(width: 8),
            Text(
              'Select Host IP',
              style: TextStyle(fontWeight: FontWeight.w900, color: AppTheme.charcoalNavy, fontSize: 18),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Choose or enter the IP for other phones to connect to:',
              style: TextStyle(fontSize: 13, color: AppTheme.mutedGrey),
            ),
            const SizedBox(height: 12),
            if (_availableIps.isNotEmpty) ...[
              for (final ip in _availableIps)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  leading: Icon(
                    ip == _detectedHostIp ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                    color: ip == _detectedHostIp ? AppTheme.goldenYellow : AppTheme.mutedGrey,
                  ),
                  title: Text(ip, style: const TextStyle(fontWeight: FontWeight.w700, color: AppTheme.charcoalNavy)),
                  onTap: () {
                    setState(() {
                      _detectedHostIp = ip;
                      ref.read(hostIpProvider.notifier).setIp(ip);
                    });
                    Navigator.of(ctx).pop();
                  },
                ),
              const Divider(),
            ],
            TextField(
              controller: customCtrl,
              decoration: const InputDecoration(
                labelText: 'Manual IP Address',
                hintText: 'e.g. 192.168.0.105',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel', style: TextStyle(color: AppTheme.mutedGrey)),
          ),
          ElevatedButton(
            onPressed: () {
              final newIp = customCtrl.text.trim();
              if (newIp.isNotEmpty && NetworkIpHelper.isPrivateIPv4(newIp)) {
                setState(() {
                  _detectedHostIp = newIp;
                  ref.read(hostIpProvider.notifier).setIp(newIp);
                });
              }
              Navigator.of(ctx).pop();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.goldenYellow,
              foregroundColor: AppTheme.charcoalNavy,
            ),
            child: const Text('Save', style: TextStyle(fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
  }

  Future<void> _handleCreateRoom() async {
    String? hostIp = _detectedHostIp;
    if (hostIp == null) {
      hostIp = await ref.read(hostServiceProvider).resolveHostIp();
      _detectedHostIp = hostIp;
    }

    if (hostIp == null && mounted) {
      final proceed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: AppTheme.cardWhite,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: AppTheme.goldenBorder, width: 1.5),
          ),
          title: const Row(
            children: [
              Icon(Icons.wifi_off_rounded, color: AppTheme.charcoalNavy),
              SizedBox(width: 10),
              Text(
                'No Wi-Fi or Hotspot',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppTheme.charcoalNavy),
              ),
            ],
          ),
          content: const Text(
            'Your phone is not connected to Wi-Fi and mobile hotspot is turned off.\n\n'
            'Other players will NOT be able to join your room without a shared local network.\n\n'
            'To host a game with friends, connect to Wi-Fi or turn on Mobile Hotspot in your phone settings.',
            style: TextStyle(fontSize: 14, color: AppTheme.mutedGrey, height: 1.4),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel', style: TextStyle(color: AppTheme.mutedGrey, fontWeight: FontWeight.w700)),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.goldenYellow,
                foregroundColor: AppTheme.charcoalNavy,
                minimumSize: const Size(120, 42),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text(
                'Host Anyway',
                style: TextStyle(fontWeight: FontWeight.w900),
              ),
            ),
          ],
        ),
      );

      if (proceed != true) return;
    }

    setState(() {
      _isLoading = true;
      _loadingMessage = 'Starting embedded server...';
      _errorMessage = null;
    });

    try {
      final hostService = ref.read(hostServiceProvider);
      await hostService.ensureServerRunning(port: HostService.defaultPort);

      if (!mounted) return;
      setState(() => _loadingMessage = 'Connecting to server...');

      final client = ref.read(gameClientProvider);
      final serverAddress = '127.0.0.1:${HostService.defaultPort}';

      await client.connect(serverAddress);

      if (!mounted) return;
      setState(() => _loadingMessage = 'Creating room...');

      await client.createRoom(
        widget.playerName,
        settings: const GameSettingsModel(
          clueRounds: 2,
          impostorCount: 1,
          category: 'random',
        ),
      );
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'Failed to host room: $e';
        });
      }
    }
  }

  @override
  void dispose() {
    _roomJoinedSub?.cancel();
    _customServerAddressController.dispose();
    super.dispose();
  }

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
          'Play on Wi-Fi',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w900,
            color: AppTheme.charcoalNavy,
            letterSpacing: -0.3,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(color: AppTheme.charcoalNavy, thickness: 1, height: 1),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Network status card (tappable to select / edit IP)
              InkWell(
                onTap: _showIpSelectionDialog,
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.cardWhite,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppTheme.goldenBorder, width: 1.5),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 20,
                        backgroundColor: AppTheme.goldenYellow,
                        child: Icon(
                          _detectedHostIp != null
                              ? Icons.wifi_rounded
                              : Icons.wifi_off_rounded,
                          color: AppTheme.charcoalNavy,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  _checkingNetwork
                                      ? 'Checking network...'
                                      : (_detectedHostIp != null
                                          ? 'Host IP: $_detectedHostIp'
                                          : 'No Wi-Fi / Hotspot IP'),
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w900,
                                    color: AppTheme.charcoalNavy,
                                  ),
                                ),
                                if (_availableIps.length > 1) ...[
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: AppTheme.goldenYellow,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      '${_availableIps.length} IPs',
                                      style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: AppTheme.charcoalNavy),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 3),
                            Text(
                              _detectedHostIp != null
                                  ? 'Tap to change IP • Ready to host'
                                  : 'Turn on hotspot or connect to Wi-Fi to play with friends',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppTheme.mutedGrey,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.refresh_rounded, size: 20, color: AppTheme.charcoalNavy),
                        tooltip: 'Refresh network IP',
                        onPressed: _detectLocalNetwork,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Host a Game Card
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppTheme.cardWhite,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppTheme.goldenBorder, width: 1.5),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.stars_rounded, color: AppTheme.charcoalNavy, size: 22),
                        SizedBox(width: 8),
                        Text(
                          'HOST A GAME',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.2,
                            color: AppTheme.charcoalNavy,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Run the game on this phone. Friends join via QR code or room code.',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppTheme.mutedGrey,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton(
                      onPressed: _isLoading ? null : _handleCreateRoom,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.goldenYellow,
                        foregroundColor: AppTheme.charcoalNavy,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      child: _isLoading
                          ? Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    valueColor: AlwaysStoppedAnimation<Color>(AppTheme.charcoalNavy),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  _loadingMessage.isNotEmpty
                                      ? _loadingMessage
                                      : 'Creating...',
                                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                                ),
                              ],
                            )
                          : const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.add_circle_outline_rounded, size: 22, color: AppTheme.charcoalNavy),
                                SizedBox(width: 10),
                                Text(
                                  'Create Room',
                                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
                                ),
                              ],
                            ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Join Room Section (Guest)
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppTheme.cardWhite,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppTheme.softBorder, width: 1.5),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.group_rounded, color: AppTheme.charcoalNavy, size: 22),
                        SizedBox(width: 8),
                        Text(
                          'JOIN A GAME',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.2,
                            color: AppTheme.charcoalNavy,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Scan the QR code on the host\'s phone, or enter their IP and room code.',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppTheme.mutedGrey,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 20),
                    OutlinedButton(
                      onPressed: _isLoading
                          ? null
                          : () {
                              final defaultAddr = _detectedHostIp != null
                                  ? '$_detectedHostIp:${HostService.defaultPort}'
                                  : _customServerAddressController.text.trim();
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => JoinScreen(
                                    playerName: widget.playerName,
                                    serverAddress: defaultAddr,
                                  ),
                                ),
                              );
                            },
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.qr_code_scanner_rounded,
                            size: 22,
                            color: AppTheme.charcoalNavy,
                          ),
                          SizedBox(width: 10),
                          Text(
                            'Scan QR / Join Room',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              if (_errorMessage != null) ...[
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppTheme.impostorBackground,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppTheme.impostorColor,
                      width: 1.5,
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.error_outline_rounded,
                        color: AppTheme.impostorColor,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _errorMessage!,
                          style: const TextStyle(
                            color: AppTheme.impostorColor,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 24),

              Center(
                child: TextButton.icon(
                  onPressed: () {
                    setState(() {
                      _showCustomServerField = !_showCustomServerField;
                    });
                  },
                  icon: Icon(
                    _showCustomServerField
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.settings_ethernet_rounded,
                    size: 18,
                    color: AppTheme.mutedGrey,
                  ),
                  label: Text(
                    _showCustomServerField
                        ? 'Hide Remote Server Config'
                        : 'Remote Server (Laptop/Emulator)',
                    style: const TextStyle(
                      color: AppTheme.mutedGrey,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),

              if (_showCustomServerField) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.cardWhite,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppTheme.softBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'CUSTOM SERVER ADDRESS',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          color: AppTheme.charcoalNavy,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _customServerAddressController,
                        style: const TextStyle(
                          color: AppTheme.charcoalNavy,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                        decoration: const InputDecoration(
                          hintText: 'e.g. 10.0.2.2:8765 or 192.168.1.50:8765',
                          prefixIcon: Icon(Icons.link_rounded, color: AppTheme.charcoalNavy),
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
}
