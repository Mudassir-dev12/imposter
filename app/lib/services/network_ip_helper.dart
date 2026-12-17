import 'dart:io';
import 'package:network_info_plus/network_info_plus.dart';

/// Pure data class for network interface testing and abstraction.
class NetworkInterfaceInfo {
  final String name;
  final List<String> addresses;

  const NetworkInterfaceInfo({
    required this.name,
    required this.addresses,
  });
}

class NetworkIpHelper {
  /// Checks whether [ip] is a standard RFC 1918 private IPv4 address:
  /// - 10.0.0.0 – 10.255.255.255 (10/8)
  /// - 172.16.0.0 – 172.31.255.255 (172.16/12)
  /// - 192.168.0.0 – 192.168.255.255 (192.168/16)
  static bool isPrivateIPv4(String ip) {
    final parts = ip.trim().split('.');
    if (parts.length != 4) return false;

    final nums = parts.map((p) => int.tryParse(p)).toList();
    if (nums.any((n) => n == null || n < 0 || n > 255)) return false;

    final o1 = nums[0]!;
    final o2 = nums[1]!;

    // 10.0.0.0 – 10.255.255.255
    if (o1 == 10) return true;

    // 172.16.0.0 – 172.31.255.255
    if (o1 == 172 && o2 >= 16 && o2 <= 31) return true;

    // 192.168.0.0 – 192.168.255.255
    if (o1 == 192 && o2 == 168) return true;

    return false;
  }

  /// Checks whether two IPv4 addresses are on the same /24 subnet (e.g. 192.168.0.x vs 192.168.1.x).
  static bool areSameSubnet(String ip1, String ip2) {
    final p1 = ip1.trim().split('.');
    final p2 = ip2.trim().split('.');
    if (p1.length != 4 || p2.length != 4) return false;
    return p1[0] == p2[0] && p1[1] == p2[1] && p1[2] == p2[2];
  }

  /// Pure selection function that picks the best private IPv4 from interface list.
  /// Strictly prioritizes:
  /// 1. True Wi-Fi interfaces (e.g. wlan0, wifi0), strictly excluding p2p/virtual interfaces.
  /// 2. Mobile Hotspot AP interfaces (e.g. ap0, softap0, wlan1).
  /// 3. Other valid LAN interfaces (e.g. eth0, en0).
  /// Returns `null` if no private IPv4 address is found.
  static String? selectHostIp(List<NetworkInterfaceInfo> interfaces) {
    final ips = getAllHostIps(interfaces);
    return ips.isNotEmpty ? ips.first : null;
  }

  /// Returns all detected private IPv4 addresses from the interface list, ordered by priority:
  /// 1. Wi-Fi client interfaces (wlan0, wifi0)
  /// 2. Hotspot AP interfaces (ap0, softap0)
  /// 3. Other private LAN interfaces (eth0, en0)
  static List<String> getAllHostIps(List<NetworkInterfaceInfo> interfaces) {
    final ignoreRegex = RegExp(
      r'(dummy|rmnet|ccmni|tun|tap|p2p|docker|vbox|virbr|bridge)',
      caseSensitive: false,
    );
    final wifiRegex = RegExp(r'^(wlan\d*|wifi\d*|tiwlan\d*)$', caseSensitive: false);
    final hotspotRegex = RegExp(r'(ap\d*|softap\d*|swlan\d*)', caseSensitive: false);

    final wifiIps = <String>[];
    final hotspotIps = <String>[];
    final fallbackIps = <String>[];

    for (final iface in interfaces) {
      final name = iface.name.toLowerCase().trim();
      if (ignoreRegex.hasMatch(name)) {
        continue;
      }

      final isWifi = wifiRegex.hasMatch(name) && !name.contains('p2p') && !name.contains('ap');
      final isHotspot = hotspotRegex.hasMatch(name) || (name.startsWith('wlan') && name != 'wlan0');

      for (final rawAddr in iface.addresses) {
        final addr = rawAddr.trim();
        if (addr.isEmpty || addr.startsWith('127.') || addr.startsWith('169.254.')) {
          continue;
        }

        if (isPrivateIPv4(addr)) {
          if (isWifi) {
            if (!wifiIps.contains(addr)) wifiIps.add(addr);
          } else if (isHotspot) {
            if (!hotspotIps.contains(addr)) hotspotIps.add(addr);
          } else {
            if (!fallbackIps.contains(addr)) fallbackIps.add(addr);
          }
        }
      }
    }

    final result = <String>[];
    for (final ip in [...wifiIps, ...hotspotIps, ...fallbackIps]) {
      if (!result.contains(ip)) {
        result.add(ip);
      }
    }
    return result;
  }

  /// Resolves the device's host IP for local multiplayer:
  /// 1. Tries [networkInfo.getWifiIP()].
  /// 2. If null, empty, or 0.0.0.0 (e.g. when device is acting as hotspot AP),
  ///    falls back to enumerating [NetworkInterface.list] and selecting private IPv4.
  static Future<String?> resolveHostIp({NetworkInfo? networkInfo}) async {
    final info = networkInfo ?? NetworkInfo();

    // 1. Try getWifiIP from network_info_plus
    try {
      final wifiIp = await info.getWifiIP();
      if (wifiIp != null && isPrivateIPv4(wifiIp)) {
        return wifiIp.trim();
      }
    } catch (_) {}

    // 2. Fallback: Enumerate network interfaces (works on hotspot host device)
    try {
      final interfaces = await NetworkInterface.list(
        includeLoopback: false,
        type: InternetAddressType.IPv4,
      );

      final infos = interfaces.map((i) {
        return NetworkInterfaceInfo(
          name: i.name,
          addresses: i.addresses.map((a) => a.address).toList(),
        );
      }).toList();

      return selectHostIp(infos);
    } catch (_) {
      return null;
    }
  }

  /// Resolves all available private IPv4s on this device.
  static Future<List<String>> resolveAllHostIps({NetworkInfo? networkInfo}) async {
    final result = <String>[];
    final info = networkInfo ?? NetworkInfo();

    try {
      final wifiIp = await info.getWifiIP();
      if (wifiIp != null && isPrivateIPv4(wifiIp)) {
        result.add(wifiIp.trim());
      }
    } catch (_) {}

    try {
      final interfaces = await NetworkInterface.list(
        includeLoopback: false,
        type: InternetAddressType.IPv4,
      );
      final infos = interfaces.map((i) {
        return NetworkInterfaceInfo(
          name: i.name,
          addresses: i.addresses.map((a) => a.address).toList(),
        );
      }).toList();

      for (final ip in getAllHostIps(infos)) {
        if (!result.contains(ip)) {
          result.add(ip);
        }
      }
    } catch (_) {}

    return result;
  }
}
