import 'dart:convert';
import 'models.dart';

/// Builds a hardened sing-box 1.11+ JSON configuration for Android libbox TUN mode.
///
/// Fails closed (throws [StateError]) if the server node does not carry a real
/// proxy outbound/endpoint configuration.
class SingboxConfigBuilder {
  static const String proxyTag = 'proxy';
  static const String directTag = 'direct';

  static Map<String, dynamic> buildConfigMap(
    VpnServerNode node, {
    bool killSwitch = true,
    String directDomain = '',
  }) {
    if (!node.hasRealOutbound) {
      throw StateError(
        'NO_OUTBOUND_CONFIG: Server "${node.id}" does not include a valid sing-box proxy configuration.',
      );
    }

    final proxyNode = _deepCopyMap(node.singboxConfig);
    proxyNode['tag'] = proxyTag;
    final isEndpoint = node.singboxSection == 'endpoints';
    // Resolve a domain-valued proxy server through the bootstrap resolver that
    // uses the physical interface. Otherwise remote-dns itself detours through
    // this not-yet-resolved proxy and creates a DNS bootstrap loop.
    if (!isEndpoint) proxyNode['domain_resolver'] = 'bootstrap-dns';
    _sanitizeTls(proxyNode);

    final List<Map<String, dynamic>> outbounds = isEndpoint
        ? [
            {'type': 'direct', 'tag': directTag},
          ]
        : [
            proxyNode,
            {'type': 'direct', 'tag': directTag},
          ];

    final Map<String, dynamic> config = {
      // Logging stays on at warn level: libbox forwards these lines to the app, and
      // they are the only way to explain "tunnel up, nothing flows" (bad handshake,
      // DNS loop, rejected outbound). The ring buffer keeps just the last line.
      'log': {
        'disabled': false,
        'level': 'warn',
      },
      'dns': {
        'servers': [
          {
            'tag': 'remote-dns',
            'address': 'https://1.1.1.1/dns-query',
            'address_resolver': 'bootstrap-dns',
            'detour': proxyTag,
          },
          {
            'tag': 'bootstrap-dns',
            'address': '1.1.1.1',
            'detour': directTag,
          },
        ],
        'final': 'remote-dns',
        'strategy': 'prefer_ipv4',
      },
      'inbounds': [
        {
          'type': 'tun',
          'tag': 'tun-in',
          'address': [
            '172.19.0.1/30',
            'fdfe:dcba:9876::1/126',
          ],
          'mtu': 1400,
          'auto_route': true,
          'strict_route': killSwitch,
          'stack': 'system',
        },
      ],
      if (isEndpoint) 'endpoints': [proxyNode],
      'outbounds': outbounds,
      'route': {
        'auto_detect_interface': true,
        'final': proxyTag,
        'rules': [
          {'action': 'sniff'},
          {'protocol': 'dns', 'action': 'hijack-dns'},
          {'ip_is_private': true, 'outbound': directTag},
          // Control-plane traffic for our own API must not ride the proxy: with
          // strict_route on, an unreachable proxy would otherwise take the app's
          // own API (and therefore the tunnel verification) down with it.
          if (directDomain.isNotEmpty)
            {'domain': [directDomain], 'outbound': directTag},
          // Iranian domestic sites (including .ir banking/government domains)
          // are routed directly to avoid unnecessary international detours.
          {'domain_suffix': ['.ir'], 'outbound': directTag},
        ],
      },
    };

    return config;
  }

  static String buildConfigJson(
    VpnServerNode node, {
    bool killSwitch = true,
    String directDomain = '',
  }) {
    return jsonEncode(
      buildConfigMap(
        node,
        killSwitch: killSwitch,
        directDomain: directDomain,
      ),
    );
  }

  /// TLS keys the pinned libbox (v1.11.15) rejects with
  /// `decode config: unknown field ...`, which surfaced to users as
  /// INVALID_SINGBOX_CONFIG on Reality nodes. The backend strips these too; this is
  /// the client-side belt-and-braces so an older/newer panel can never brick a
  /// connection. Keep in sync with backend `normalizer.UNSUPPORTED_TLS_FIELDS`.
  static const Set<String> unsupportedTlsFields = {
    'certificate_public_key_sha256',
    'certificate_sha256',
  };

  static List<String> _sanitizeTls(Map<String, dynamic> proxyNode) {
    final tls = proxyNode['tls'];
    if (tls is! Map) return const [];
    final dropped = <String>[];
    for (final field in unsupportedTlsFields) {
      if (tls.containsKey(field)) {
        dropped.add(field);
        tls.remove(field);
      }
    }
    return dropped;
  }

  static Map<String, dynamic> _deepCopyMap(Map<String, dynamic> source) {
    final encoded = jsonEncode(source);
    return Map<String, dynamic>.from(jsonDecode(encoded) as Map);
  }
}
