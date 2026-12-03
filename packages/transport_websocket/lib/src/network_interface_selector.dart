import 'dart:io';

/// One non-loopback IPv4 address and the interface it belongs to.
class LocalIpv4 {
  const LocalIpv4(this.interfaceName, this.address);

  final String interfaceName;
  final String address;

  @override
  String toString() => '$interfaceName=$address';
}

/// Why a host may (not) be reachable from other phones on the LAN.
enum LanAddressStatus {
  /// At least one address can be advertised in the invite.
  usable,

  /// No non-loopback IPv4 address at all (Wi-Fi off, no hotspot).
  noIpv4,

  /// Only 169.254.x.x addresses (joined a network without DHCP).
  linkLocalOnly,

  /// Only VPN / tunnel / cellular interfaces carry an address.
  onlyVpnOrCellular,

  /// Only public or carrier-NAT (100.64/10, Tailscale) addresses.
  noPrivateRange,
}

/// Pure ranking of local IPv4 addresses for the LAN invite.
///
/// Rules (in order):
/// 1. Drop loopback, link-local, VPN/tunnel/cellular interface names and any
///    address outside RFC 1918 (this also drops 100.64/10 CGNAT, which is where
///    Tailscale lives).
/// 2. Interfaces that look like Wi-Fi or hotspot (`en*`, `wlan*`, `swlan*`,
///    `ap*`, `bridge*`) come first.
/// 3. Within that, 192.168/16, then 10/8, then 172.16/12.
/// 4. Duplicates are removed and the result is capped at [maxCandidates].
class NetworkInterfaceSelector {
  NetworkInterfaceSelector._();

  static const int maxCandidates = 3;

  static final RegExp _wifiName = RegExp(r'^(en|wlan|swlan|ap|bridge)\d*$');

  static const List<String> _deniedNamePrefixes = [
    'lo',
    'tun',
    'utun',
    'ipsec',
    'ppp',
    'rmnet',
    'pdp_ip',
    'ccmni',
    'clat',
    'wg',
    'tailscale',
    'awdl',
    'llw',
  ];

  /// Enumerates the device's IPv4 addresses (loopback and link-local excluded
  /// by the platform call; the selector filters again so the rules stay in one
  /// place).
  static Future<List<LocalIpv4>> listLocalIpv4() async {
    final interfaces = await NetworkInterface.list(
      includeLoopback: false,
      includeLinkLocal: false,
      type: InternetAddressType.IPv4,
    );
    return [
      for (final nic in interfaces)
        for (final addr in nic.addresses) LocalIpv4(nic.name, addr.address),
    ];
  }

  /// Ranked LAN addresses for the invite, best first, at most [maxCandidates].
  static Future<List<String>> listCandidateAddresses() async =>
      rank(await listLocalIpv4());

  /// Pure: ranks [candidates] as described in the class docs.
  static List<String> rank(List<LocalIpv4> candidates) {
    final scored = <({String address, int nameTier, int rangeTier, int index})>[];
    for (var i = 0; i < candidates.length; i++) {
      final c = candidates[i];
      final rangeTier = _lanRangeTier(c.address);
      if (rangeTier == null || _isDeniedInterface(c.interfaceName)) continue;
      scored.add((
        address: c.address,
        nameTier: _wifiName.hasMatch(c.interfaceName) ? 0 : 1,
        rangeTier: rangeTier,
        index: i,
      ));
    }
    scored.sort((a, b) {
      final byName = a.nameTier.compareTo(b.nameTier);
      if (byName != 0) return byName;
      final byRange = a.rangeTier.compareTo(b.rangeTier);
      if (byRange != 0) return byRange;
      return a.index.compareTo(b.index);
    });

    final result = <String>[];
    for (final s in scored) {
      if (!result.contains(s.address)) result.add(s.address);
      if (result.length == maxCandidates) break;
    }
    return result;
  }

  /// Pure: explains an empty [rank] result for the "connect to Wi-Fi or
  /// hotspot" hint. Returns [LanAddressStatus.usable] when [rank] would be
  /// non-empty.
  static LanAddressStatus diagnose(List<LocalIpv4> candidates) {
    if (rank(candidates).isNotEmpty) return LanAddressStatus.usable;

    final nonLoopback = candidates.where((c) => !_isLoopback(c.address));
    if (nonLoopback.isEmpty) return LanAddressStatus.noIpv4;

    if (nonLoopback.every((c) => _isLinkLocal(c.address))) {
      return LanAddressStatus.linkLocalOnly;
    }
    if (nonLoopback.every((c) => _isDeniedInterface(c.interfaceName))) {
      return LanAddressStatus.onlyVpnOrCellular;
    }
    return LanAddressStatus.noPrivateRange;
  }

  /// 0 = 192.168/16, 1 = 10/8, 2 = 172.16/12, null = not a LAN range.
  static int? _lanRangeTier(String address) {
    final o = _octets(address);
    if (o == null) return null;
    final (a, b, _, _) = o;
    if (a == 192 && b == 168) return 0;
    if (a == 10) return 1;
    if (a == 172 && b >= 16 && b <= 31) return 2;
    return null;
  }

  static bool _isLoopback(String address) => _octets(address)?.$1 == 127;

  static bool _isLinkLocal(String address) {
    final o = _octets(address);
    return o != null && o.$1 == 169 && o.$2 == 254;
  }

  static bool _isDeniedInterface(String name) => _deniedNamePrefixes.any(name.startsWith);

  /// Parses dotted IPv4 into four octets, or null if malformed.
  static (int, int, int, int)? _octets(String address) {
    final parts = address.split('.');
    if (parts.length != 4) return null;
    final v = <int>[];
    for (final p in parts) {
      final n = int.tryParse(p);
      if (n == null || n < 0 || n > 255) return null;
      v.add(n);
    }
    return (v[0], v[1], v[2], v[3]);
  }
}
