import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants.dart';
import '../core/theme.dart';
import '../models/protocol_models.dart';
import '../models/qr_payload.dart';
import '../services/network_ip_helper.dart';
import '../state/game_providers.dart';
import 'qr_scanner_screen.dart';

class JoinScreen extends ConsumerStatefulWidget {
  final String playerName;
  final String serverAddress;

  const JoinScreen({
    super.key,
    required this.playerName,
    required this.serverAddress,
  });

  @override
  ConsumerState<JoinScreen> createState() => _JoinScreenState();
}

class _JoinScreenState extends ConsumerState<JoinScreen> {
  final TextEditingController _codeController = TextEditingController();
  late final TextEditingController _serverAddressController;
  late final TextEditingController _nameController;
  StreamSubscription<ErrorMessageModel>? _errorSub;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _serverAddressController = TextEditingController(text: widget.serverAddress);
    _nameController = TextEditingController(text: widget.playerName);

    final client = ref.read(gameClientProvider);
    _errorSub = client.errorStream.listen((err) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = switch (err.code) {
            'ROOM_NOT_FOUND' => 'Room not found. Check the 4-letter code.',
            'NAME_TAKEN' => 'That name is already taken in this room.',
            'ROOM_FULL' => 'This room is full (max 10 players).',
            'WRONG_PHASE' => 'Game is already in progress.',
            _ => err.message,
          };
        });
      }
    });
  }

  Future<void> _openQrScanner() async {
    final payload = await Navigator.of(context).push<QrPayload>(
      MaterialPageRoute(builder: (_) => const QrScannerScreen()),
    );

    if (payload != null && mounted) {
      setState(() {
        _serverAddressController.text = payload.address;
        _codeController.text = payload.code;
        _errorMessage = null;
      });

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(AppConstants.prefServerAddress, payload.address);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppTheme.goldenYellow,
            content: Text(
              'Scanned Room ${payload.code} at ${payload.address}',
              style: const TextStyle(color: AppTheme.charcoalNavy, fontWeight: FontWeight.bold),
            ),
            duration: const Duration(seconds: 2),
          ),
        );

        if (_nameController.text.trim().isNotEmpty) {
          _handleJoin();
        }
      }
    }
  }

  Future<void> _handleJoin() async {
    final address = _serverAddressController.text.trim();
    final code = _codeController.text.trim().toUpperCase();
    final name = _nameController.text.trim();

    if (address.isEmpty) {
      setState(() => _errorMessage = 'Please enter the server address (IP:port).');
      return;
    }
    if (code.length != 4) {
      setState(() => _errorMessage = 'Please enter a 4-letter room code.');
      return;
    }
    if (name.isEmpty) {
      setState(() => _errorMessage = 'Please enter your name.');
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(AppConstants.prefServerAddress, address);

      final client = ref.read(gameClientProvider);

      // 1. Connect to WebSocket server
      try {
        await client.connect(address);
      } catch (connErr) {
        if (!mounted) return;

        String diagnosticMsg = 'Could not reach server at $address.';
        try {
          String hostIp = address;
          if (address.contains(':')) {
            hostIp = address.split(':')[0].trim();
          }

          final myIp = await NetworkIpHelper.resolveHostIp();
          if (myIp != null && NetworkIpHelper.isPrivateIPv4(myIp)) {
            if (!NetworkIpHelper.areSameSubnet(myIp, hostIp)) {
              diagnosticMsg =
                  'Subnet Mismatch Detected!\n'
                  '• Your phone: $myIp\n'
                  '• Host phone: $hostIp\n\n'
                  'Both phones are on different subnets. Make sure both are connected to the exact same Wi-Fi frequency (2.4GHz vs 5GHz) or router extender, OR turn on Mobile Hotspot on the host phone.';
            } else {
              diagnosticMsg =
                  'Wi-Fi Router Blocking Connection (AP Isolation):\n'
                  'Both phones are on subnet ${myIp.split('.').take(3).join('.')}.x, but your Wi-Fi router has AP Isolation enabled and is blocking local connections.\n\n'
                  '💡 Quick Fix: Turn on Mobile Hotspot on the host phone and connect to it. Hotspot bypasses router restrictions and works 100%!';
            }
          } else {
            diagnosticMsg =
                'Could not reach server at $address.\n\n'
                'Ensure host phone is in the game room and both devices share Wi-Fi or Mobile Hotspot.';
          }
        } catch (_) {}

        setState(() {
          _isLoading = false;
          _errorMessage = diagnosticMsg;
        });
        return;
      }

      // 2. Join the room
      try {
        await client.joinRoom(code, name);
        if (mounted) {
          Navigator.of(context).popUntil((route) => route.isFirst);
        }
      } catch (joinErr) {
        if (mounted) {
          setState(() {
            _isLoading = false;
            _errorMessage = 'Connected to server, but could not join room: $joinErr';
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'Unexpected error: $e';
        });
      }
    }
  }

  @override
  void dispose() {
    _codeController.dispose();
    _serverAddressController.dispose();
    _nameController.dispose();
    _errorSub?.cancel();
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
          'Join Room',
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
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Scan QR Code Button
              ElevatedButton.icon(
                onPressed: _isLoading ? null : _openQrScanner,
                icon: const Icon(Icons.qr_code_scanner_rounded, size: 24, color: AppTheme.charcoalNavy),
                label: const Text(
                  'Scan QR Code',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: AppTheme.charcoalNavy,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.goldenYellow,
                  foregroundColor: AppTheme.charcoalNavy,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
              ),
              const SizedBox(height: 24),

              // OR divider
              const Row(
                children: [
                  Expanded(child: Divider(color: AppTheme.softBorder, thickness: 1)),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      'OR ENTER MANUALLY',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.2,
                        color: AppTheme.mutedGrey,
                      ),
                    ),
                  ),
                  Expanded(child: Divider(color: AppTheme.softBorder, thickness: 1)),
                ],
              ),
              const SizedBox(height: 24),

              // Manual Input Card
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppTheme.cardWhite,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.goldenBorder, width: 1.5),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'HOST ADDRESS (IP:PORT)',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.2,
                        color: AppTheme.charcoalNavy,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _serverAddressController,
                      style: const TextStyle(color: AppTheme.charcoalNavy, fontWeight: FontWeight.w600),
                      decoration: const InputDecoration(
                        hintText: 'e.g. 192.168.43.1:8765',
                        prefixIcon: Icon(
                          Icons.dns_rounded,
                          color: AppTheme.charcoalNavy,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    const Text(
                      'ROOM CODE',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.2,
                        color: AppTheme.charcoalNavy,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _codeController,
                      maxLength: 4,
                      textCapitalization: TextCapitalization.characters,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 8,
                        color: AppTheme.charcoalNavy,
                      ),
                      decoration: const InputDecoration(
                        hintText: 'ABCD',
                        counterText: '',
                      ),
                    ),
                    const SizedBox(height: 20),

                    const Text(
                      'YOUR NAME',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.2,
                        color: AppTheme.charcoalNavy,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _nameController,
                      maxLength: 16,
                      style: const TextStyle(color: AppTheme.charcoalNavy, fontWeight: FontWeight.w600),
                      decoration: const InputDecoration(
                        hintText: 'Enter name',
                        counterText: '',
                        prefixIcon: Icon(
                          Icons.person_outline,
                          color: AppTheme.charcoalNavy,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              if (_errorMessage != null) ...[
                const SizedBox(height: 16),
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

              OutlinedButton(
                onPressed: _isLoading ? null : _handleJoin,
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: _isLoading
                    ? const SizedBox(
                        height: 24,
                        width: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          valueColor: AlwaysStoppedAnimation<Color>(AppTheme.charcoalNavy),
                        ),
                      )
                    : const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.login_rounded, size: 20, color: AppTheme.charcoalNavy),
                          SizedBox(width: 8),
                          Text(
                            'Join Game with Manual Code',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: AppTheme.charcoalNavy),
                          ),
                        ],
                      ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}
