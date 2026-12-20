class RemoteAppConfig {
  final bool emailOtpEnabled;
  final bool playIntegrityEnforced;
  final String? minSupportedVersion;
  final String? latestVersion;
  final bool forceUpdate;
  final bool maintenanceMode;
  final String maintenanceMessage;
  final bool broadcastBannerEnabled;
  final String broadcastBannerFa;
  final String broadcastBannerEn;
  final bool showNoLogsClaim;
  final String supportHandle;
  final String supportTelegramUrl;

  const RemoteAppConfig({
    this.emailOtpEnabled = false,
    this.playIntegrityEnforced = false,
    this.minSupportedVersion,
    this.latestVersion,
    this.forceUpdate = false,
    this.maintenanceMode = false,
    this.maintenanceMessage = '',
    this.broadcastBannerEnabled = false,
    this.broadcastBannerFa = '',
    this.broadcastBannerEn = '',
    this.showNoLogsClaim = false,
    this.supportHandle = '@Echclub_Admin',
    this.supportTelegramUrl = 'https://t.me/Echclub_Admin',
  });

  String? get minAppVersion => minSupportedVersion;

  factory RemoteAppConfig.fromJson(Map<String, dynamic> json) {
    return RemoteAppConfig(
      emailOtpEnabled: json['email_otp_enabled'] == true,
      playIntegrityEnforced: json['play_integrity_enforce'] == true ||
          json['play_integrity_enforced'] == true,
      minSupportedVersion: (json['min_supported_version'] ??
              json['min_app_version'])
          ?.toString(),
      latestVersion: json['latest_version']?.toString(),
      forceUpdate: json['force_update'] == true,
      maintenanceMode: json['maintenance_mode'] == true,
      maintenanceMessage: (json['maintenance_message'] ?? '').toString(),
      broadcastBannerEnabled: json['broadcast_banner_enabled'] == true,
      broadcastBannerFa: (json['broadcast_banner_fa'] ?? '').toString(),
      broadcastBannerEn: (json['broadcast_banner_en'] ?? '').toString(),
      showNoLogsClaim: json['show_no_logs_claim'] == true,
      supportHandle: (json['support_handle'] ?? '@Echclub_Admin').toString(),
      supportTelegramUrl:
          (json['support_telegram_url'] ?? 'https://t.me/Echclub_Admin')
              .toString(),
    );
  }

  /// Compares dot-separated semantic versions (major.minor.patch).
  /// Returns true when [current] is strictly below [minimum].
  static bool isVersionBelow(String current, String? minimum) {
    if (minimum == null || minimum.trim().isEmpty) return false;
    final curParts = _parseVersion(current);
    final minParts = _parseVersion(minimum);
    for (int i = 0; i < 3; i++) {
      if (curParts[i] < minParts[i]) return true;
      if (curParts[i] > minParts[i]) return false;
    }
    return false;
  }

  static List<int> _parseVersion(String raw) {
    final cleaned = raw.trim().split('+').first.split('-').first;
    final segments = cleaned.split('.');
    return List<int>.generate(3, (index) {
      if (index >= segments.length) return 0;
      return int.tryParse(segments[index].trim()) ?? 0;
    });
  }
}

class AuthSession {
  final String accessToken;
  final String refreshToken;
  final String userId;
  final String email;
  final String? displayName;

  const AuthSession({
    required this.accessToken,
    required this.refreshToken,
    required this.userId,
    required this.email,
    this.displayName,
  });

  AuthSession copyWith({
    String? accessToken,
    String? refreshToken,
    String? userId,
    String? email,
    String? displayName,
  }) {
    return AuthSession(
      accessToken: accessToken ?? this.accessToken,
      refreshToken: refreshToken ?? this.refreshToken,
      userId: userId ?? this.userId,
      email: email ?? this.email,
      displayName: displayName ?? this.displayName,
    );
  }

  factory AuthSession.fromJson(Map<String, dynamic> json) {
    final user = (json['user'] as Map<String, dynamic>?) ?? const {};
    return AuthSession(
      accessToken: (json['access_token'] ?? '').toString(),
      refreshToken: (json['refresh_token'] ?? '').toString(),
      userId: (user['id'] ?? json['user_id'] ?? '').toString(),
      email: (user['email'] ?? json['email'] ?? '').toString(),
      displayName: user['display_name']?.toString() ??
          user['name']?.toString() ??
          json['display_name']?.toString(),
    );
  }
}

class UserEntitlement {
  final String planName;
  final String planNameFa;
  final String planNameEn;
  final String status;
  final String kind;
  final bool isPaid;
  final bool isTrial;
  final bool isFreeActive;
  final bool trialEligible;
  final int trialDay;
  final int trialTotalDays;
  final int daysLeft;
  final int dailyLimitMb;
  final int dailyUsedMb;
  final int maxDevices;
  final int devicesUsed;
  final bool hasGaming;
  final DateTime? expiresAt;

  const UserEntitlement({
    this.planName = 'Free Tier',
    this.planNameFa = 'سهمیه رایگان',
    this.planNameEn = 'Free Tier',
    this.status = 'free',
    this.kind = 'free',
    this.isPaid = false,
    this.isTrial = false,
    this.isFreeActive = false,
    this.trialEligible = true,
    this.trialDay = 1,
    this.trialTotalDays = 3,
    this.daysLeft = 0,
    this.dailyLimitMb = 100,
    this.dailyUsedMb = 0,
    this.maxDevices = 1,
    this.devicesUsed = 0,
    this.hasGaming = false,
    this.expiresAt,
  });

  bool get canConnect => isPaid || isTrial || isFreeActive;

  bool get isAllowanceExhausted =>
      !isPaid && dailyLimitMb > 0 && dailyUsedMb >= dailyLimitMb;

  bool get isLowRemaining =>
      !isPaid && !isAllowanceExhausted && dailyLimitMb > 0 && usageRatio >= 0.8;

  int get remainingMb =>
      isPaid ? 0 : (dailyLimitMb - dailyUsedMb).clamp(0, dailyLimitMb);

  String localizedPlanName(bool isPersian) {
    if (isPersian && planNameFa.isNotEmpty) return planNameFa;
    if (!isPersian && planNameEn.isNotEmpty) return planNameEn;
    return planName;
  }

  double get usageRatio {
    if (isPaid || dailyLimitMb <= 0) return 0;
    return (dailyUsedMb / dailyLimitMb).clamp(0.0, 1.0);
  }

  factory UserEntitlement.fromJson(Map<String, dynamic> json) {
    final nestedSub = json['subscription'];
    final Map<String, dynamic> sub = nestedSub is Map
        ? Map<String, dynamic>.from(
            nestedSub.map((k, v) => MapEntry(k.toString(), v)),
          )
        : json;

    final rawKind = (sub['kind'] ?? '').toString().toLowerCase();
    final rawStatus = (sub['status'] ??
            (json['claimed'] == true ? 'active' : 'free'))
        .toString()
        .toLowerCase();

    final isTrial = rawKind == 'trial' ||
        rawStatus == 'trial' ||
        sub['is_trial'] == true ||
        json['claimed'] == true;
    final isFreeActive = !isTrial && rawKind == 'free' && rawStatus == 'active';
    final isUnlimited = sub['is_unlimited'] == true;
    final isPaid = !isTrial &&
        !isFreeActive &&
        (rawKind == 'paid' ||
            isUnlimited ||
            rawStatus == 'paid' ||
            (rawKind.isEmpty && rawStatus == 'active') ||
            sub['is_paid'] == true);

    final explicitDailyMb = (sub['daily_limit_mb'] as num?)?.toInt();
    final dataLimitBytes = (sub['data_limit_bytes'] as num?)?.toInt();
    final usedTrafficBytes = (sub['used_traffic_bytes'] as num?)?.toInt();
    final computedLimitMb = isUnlimited
        ? 0
        : (explicitDailyMb != null && explicitDailyMb > 0
            ? explicitDailyMb
            : (dataLimitBytes != null && dataLimitBytes > 0
                ? (dataLimitBytes / (1024 * 1024)).round()
                : (isTrial ? 1024 : 100)));
    final computedUsedMb = usedTrafficBytes != null && usedTrafficBytes >= 0
        ? (usedTrafficBytes / (1024 * 1024)).round()
        : (sub['daily_used_mb'] as num?)?.toInt() ?? 0;

    final daysLeft = (sub['days_left'] as num?)?.toInt() ?? 0;
    final totalTrialDays = (sub['trial_days'] as num?)?.toInt() ??
        (sub['trial_total_days'] as num?)?.toInt() ??
        3;
    final computedTrialDay = (sub['trial_day'] as num?)?.toInt() ??
        (isTrial
            ? (totalTrialDays - daysLeft + 1).clamp(1, totalTrialDays)
            : 1);

    final planNameEn = (sub['plan_name_en'] ??
            sub['plan_name'] ??
            (isPaid
                ? 'Pro Unlimited'
                : isTrial
                    ? 'Free Trial'
                    : 'Free Daily Allowance'))
        .toString();
    final planNameFa = (sub['plan_name_fa'] ??
            (isPaid
                ? 'اشتراک نامحدود'
                : isTrial
                    ? 'تست رایگان'
                    : 'سهمیه رایگان روزانه'))
        .toString();

    final trialEligible = json.containsKey('trial_eligible')
        ? json['trial_eligible'] == true
        : (!isPaid && !isTrial && !isFreeActive);

    return UserEntitlement(
      planName: planNameEn,
      planNameFa: planNameFa,
      planNameEn: planNameEn,
      status: rawStatus,
      kind: rawKind.isNotEmpty
          ? rawKind
          : (isPaid
              ? 'paid'
              : isTrial
                  ? 'trial'
                  : 'free'),
      isPaid: isPaid,
      isTrial: isTrial,
      isFreeActive: isFreeActive,
      trialEligible: trialEligible,
      trialDay: computedTrialDay,
      trialTotalDays: totalTrialDays,
      daysLeft: daysLeft,
      dailyLimitMb: computedLimitMb,
      dailyUsedMb: computedUsedMb,
      maxDevices: (sub['max_devices'] as num?)?.toInt() ??
          (json['max_devices'] as num?)?.toInt() ??
          1,
      devicesUsed: (json['devices_used'] as num?)?.toInt() ?? 0,
      hasGaming: sub['has_gaming'] == true && isPaid,
      expiresAt: sub['expires_at'] != null
          ? DateTime.tryParse(sub['expires_at'].toString())
          : null,
    );
  }
}

class VpnServerNode {
  static const Set<String> _nonProxyTypes = {
    'direct',
    'block',
    'dns',
    'selector',
    'urltest',
  };

  final String id;
  final String countryCode;
  final String countryName;
  final String countryNameFa;
  final String city;
  final String cityFa;
  final String labelEn;
  final String labelFa;
  final String host;
  final int port;
  final int latencyMs;
  final int loadPercent;
  final bool premiumOnly;
  final List<String> categories;
  final String iconType;
  final String? subtitleFa;
  final String? subtitleEn;
  final String singboxSection;
  final Map<String, dynamic> singboxConfig;

  const VpnServerNode({
    required this.id,
    required this.countryCode,
    required this.countryName,
    required this.countryNameFa,
    required this.city,
    required this.cityFa,
    this.labelEn = '',
    this.labelFa = '',
    required this.host,
    required this.port,
    required this.latencyMs,
    required this.loadPercent,
    this.premiumOnly = false,
    this.categories = const ['all'],
    this.iconType = 'flag',
    this.subtitleFa,
    this.subtitleEn,
    this.singboxSection = 'outbounds',
    this.singboxConfig = const {},
  });

  /// True only when this server node carries a real proxy outbound/endpoint
  /// configuration that sing-box can actually forward traffic through.
  bool get hasRealOutbound {
    if (singboxConfig.isEmpty) return false;
    final type = (singboxConfig['type'] ?? '').toString().trim().toLowerCase();
    if (type.isEmpty) return false;
    if (singboxSection == 'endpoints') return true;
    return !_nonProxyTypes.contains(type);
  }

  /// True for Iran Gateway nodes (Group 6). Always rendered with a neutral shield,
  /// NEVER with an Iran flag.
  bool get isIranGateway =>
      countryCode.trim().toUpperCase() == 'IR' ||
      iconType == 'shield' ||
      categories.contains('iran');

  bool get isGaming => premiumOnly || categories.contains('gaming');

  String get protocolLabel {
    final raw = (singboxConfig['type'] ?? '').toString().trim();
    if (raw.isEmpty) return 'SING-BOX';
    return raw.toUpperCase();
  }

  String localizedCountry(bool isPersian) =>
      isPersian && countryNameFa.isNotEmpty ? countryNameFa : countryName;

  String localizedCity(bool isPersian) {
    final c = isPersian && cityFa.isNotEmpty ? cityFa : city;
    return c.isNotEmpty ? c : localizedCountry(isPersian);
  }

  String localizedLabel(bool isPersian) {
    final l = isPersian ? labelFa : labelEn;
    if (l.isNotEmpty) return l;
    return localizedCity(isPersian);
  }

  String? localizedSubtitle(bool isPersian) {
    if (isIranGateway) {
      return isPersian
          ? (subtitleFa ?? 'ویژه ایرانیان خارج از کشور')
          : (subtitleEn ?? 'For Iranians abroad');
    }
    return isPersian ? subtitleFa : subtitleEn;
  }

  /// Returns a flag emoji for standard server locations.
  /// Guards against mislabeling Iran or invalid 2-letter codes.
  String get flagEmoji {
    final code = countryCode.trim().toUpperCase();
    if (code.length != 2 || code == 'IR') {
      return '🌐';
    }
    final first = code.codeUnitAt(0) - 0x41 + 0x1F1E6;
    final second = code.codeUnitAt(1) - 0x41 + 0x1F1E6;
    return String.fromCharCodes([first, second]);
  }

  factory VpnServerNode.fromJson(Map<String, dynamic> json) {
    final code = (json['country_code'] ?? '').toString().trim().toUpperCase();
    final countryEn =
        (json['country_en'] ?? json['country'] ?? json['country_name'] ?? code)
            .toString();
    final cityEn = (json['city_en'] ?? json['city'] ?? json['name'] ?? '')
        .toString();
    final rawSection =
        (json['config_section'] ?? json['singbox_section'] ?? 'outbounds')
            .toString();
    final section = rawSection == 'endpoints' ? 'endpoints' : 'outbounds';

    Map<String, dynamic> sbConfig = const {};
    final candidate = json['singbox_config'] ?? json['outbound'];
    if (candidate is Map) {
      sbConfig = Map<String, dynamic>.from(
        candidate.map((k, v) => MapEntry(k.toString(), v)),
      );
    }

    String resolvedHost =
        (json['host'] ?? json['endpoint'] ?? sbConfig['server'] ?? '')
            .toString();
    int resolvedPort =
        (json['port'] as num?)?.toInt() ??
        (sbConfig['server_port'] as num?)?.toInt() ??
        443;

    if (resolvedHost.isEmpty && sbConfig['peers'] is List) {
      final peers = sbConfig['peers'] as List;
      if (peers.isNotEmpty && peers.first is Map) {
        final firstPeer = peers.first as Map;
        resolvedHost = (firstPeer['address'] ?? '').toString();
        resolvedPort = (firstPeer['port'] as num?)?.toInt() ?? resolvedPort;
      }
    }

    final rawCategories = json['categories'];
    final parsedCategories = rawCategories is List
        ? rawCategories
            .map((e) => e.toString().trim().toLowerCase())
            .where((e) => e.isNotEmpty)
            .toList()
        : const <String>['all'];
    final normalizedCategories =
        parsedCategories.isEmpty ? const <String>['all'] : parsedCategories;
    final isIran = code == 'IR' ||
        normalizedCategories.contains('iran') ||
        (json['icon_type']?.toString() == 'shield');
    final iconType = isIran
        ? 'shield'
        : (json['icon_type']?.toString() ?? 'flag');

    return VpnServerNode(
      id: (json['id'] ?? json['server_id'] ?? '$code-$cityEn').toString(),
      countryCode: code,
      countryName: countryEn.isNotEmpty ? countryEn : code,
      countryNameFa:
          (json['country_fa'] ?? _persianCountry(code, countryEn)).toString(),
      city: cityEn,
      cityFa: (json['city_fa'] ?? cityEn).toString(),
      labelEn: (json['label_en'] ?? '').toString(),
      labelFa: (json['label_fa'] ?? '').toString(),
      host: resolvedHost,
      port: resolvedPort,
      latencyMs: (json['latency_ms'] as num?)?.toInt() ?? 0,
      loadPercent: (json['load_percent'] as num?)?.toInt() ?? 0,
      premiumOnly: json['premium_only'] == true ||
          json['tier'] == 'paid' ||
          normalizedCategories.contains('gaming'),
      categories: normalizedCategories,
      iconType: iconType,
      subtitleFa: json['subtitle_fa']?.toString(),
      subtitleEn: json['subtitle_en']?.toString(),
      singboxSection: section,
      singboxConfig: sbConfig,
    );
  }

  static String _persianCountry(String code, String fallback) {
    switch (code) {
      case 'DE':
        return 'آلمان';
      case 'NL':
        return 'هلند';
      case 'SE':
        return 'سوئد';
      case 'FR':
        return 'فرانسه';
      case 'TR':
        return 'ترکیه';
      case 'FI':
        return 'فنلاند';
      case 'GB':
        return 'انگلستان';
      case 'US':
        return 'آمریکا';
      case 'AE':
        return 'امارات';
      case 'SG':
        return 'سنگاپور';
      case 'JP':
        return 'ژاپن';
      case 'CA':
        return 'کانادا';
      case 'CH':
        return 'سوئیس';
      case 'IR':
        return 'ایران';
      default:
        return fallback;
    }
  }
}

class VpnConnectResult {
  final bool connected;
  final String state;
  final String? errorCode;
  final String? errorMessage;
  final String? coreVersion;
  final String? serverName;
  final int? connectedSinceMs;

  /// Last line sing-box logged that looked like an error (start or runtime).
  final String? coreLogHint;

  const VpnConnectResult({
    required this.connected,
    required this.state,
    this.errorCode,
    this.errorMessage,
    this.coreVersion,
    this.serverName,
    this.connectedSinceMs,
    this.coreLogHint,
  });

  factory VpnConnectResult.fromMap(Map<String, dynamic> map) {
    final state = (map['state'] ?? 'disconnected').toString();
    final connected = map['connected'] == true && state == 'connected';
    return VpnConnectResult(
      connected: connected,
      state: state,
      errorCode: map['errorCode']?.toString(),
      errorMessage: map['errorMessage']?.toString(),
      coreVersion: map['coreVersion']?.toString(),
      serverName: map['serverName']?.toString(),
      connectedSinceMs: (map['connectedSinceMs'] as num?)?.toInt(),
      coreLogHint: map['coreLogHint']?.toString(),
    );
  }

  String get displayError {
    final code = errorCode?.trim();
    final msg = errorMessage?.trim();
    if (code != null && code.isNotEmpty && msg != null && msg.isNotEmpty) {
      return '$code: $msg';
    }
    if (msg != null && msg.isNotEmpty) return msg;
    if (code != null && code.isNotEmpty) return code;
    return 'VPN tunnel failed to start.';
  }
}

class SubscriptionPlan {
  final String id;
  final String code;
  final String name;
  final String nameFa;
  final String nameEn;
  final String description;
  final int durationDays;
  final int priceAmount;
  final String currency;
  final int maxDevices;
  final bool isUnlimited;

  const SubscriptionPlan({
    required this.id,
    required this.code,
    required this.name,
    this.nameFa = '',
    this.nameEn = '',
    this.description = '',
    required this.durationDays,
    required this.priceAmount,
    this.currency = 'Toman',
    required this.maxDevices,
    this.isUnlimited = true,
  });

  String localizedName(bool isPersian) {
    if (isPersian && nameFa.isNotEmpty) return nameFa;
    if (!isPersian && nameEn.isNotEmpty) return nameEn;
    return name;
  }

  factory SubscriptionPlan.fromJson(Map<String, dynamic> json) {
    final nameEn = (json['name_en'] ?? json['name'] ?? 'Plan').toString();
    final nameFa = (json['name_fa'] ?? nameEn).toString();
    final priceToman = (json['price_toman'] as num?)?.toInt();
    final fallbackPrice = (json['price_amount'] as num?)?.toInt() ??
        (json['price_irr'] as num?)?.toInt() ??
        0;
    return SubscriptionPlan(
      id: (json['id'] ?? '').toString(),
      code: (json['code'] ?? json['slug'] ?? '').toString(),
      name: nameEn,
      nameFa: nameFa,
      nameEn: nameEn,
      description: (json['description'] ?? '').toString(),
      durationDays: (json['duration_days'] as num?)?.toInt() ?? 30,
      priceAmount: priceToman ?? fallbackPrice,
      currency: (json['currency'] ?? (priceToman != null ? 'Toman' : 'IRR'))
          .toString(),
      maxDevices: (json['max_devices'] as num?)?.toInt() ?? 1,
      isUnlimited: json['is_unlimited'] != false,
    );
  }
}

class OrderInfo {
  final String id;
  final String orderCode;
  final String planId;
  final int amountToman;
  final int amountRial;
  final int discountToman;
  final int bonusDays;
  final String currency;
  final String status;
  final String? paymentUrl;

  const OrderInfo({
    required this.id,
    required this.orderCode,
    required this.planId,
    required this.amountToman,
    required this.amountRial,
    this.discountToman = 0,
    this.bonusDays = 0,
    this.currency = 'IRR',
    required this.status,
    this.paymentUrl,
  });

  bool get isPaid => status.toLowerCase() == 'paid';

  factory OrderInfo.fromJson(Map<String, dynamic> json) {
    return OrderInfo(
      id: (json['id'] ?? '').toString(),
      orderCode: (json['order_code'] ?? '').toString(),
      planId: (json['plan_id'] ?? '').toString(),
      amountToman: (json['amount_toman'] as num?)?.toInt() ?? 0,
      amountRial: (json['amount_rial'] as num?)?.toInt() ?? 0,
      discountToman: (json['discount_toman'] as num?)?.toInt() ?? 0,
      bonusDays: (json['bonus_days'] as num?)?.toInt() ?? 0,
      currency: (json['currency'] ?? 'IRR').toString(),
      status: (json['status'] ?? 'pending').toString(),
      paymentUrl: json['payment_url']?.toString(),
    );
  }
}

class SpeedTestResult {
  final int latencyMs;
  final int jitterMs;
  final double downloadMbps;
  final int bytesDownloaded;
  final bool isMeasured;
  final DateTime measuredAt;

  const SpeedTestResult({
    required this.latencyMs,
    required this.jitterMs,
    required this.downloadMbps,
    this.bytesDownloaded = 0,
    this.isMeasured = true,
    required this.measuredAt,
  });
}

class DeviceInfo {
  final String id;
  final String deviceLabel;
  final String platform;
  final int? slotIndex;
  final bool isCurrent;
  final bool canRemove;
  final DateTime? lastSeenAt;

  const DeviceInfo({
    required this.id,
    required this.deviceLabel,
    required this.platform,
    this.slotIndex,
    required this.isCurrent,
    this.canRemove = true,
    this.lastSeenAt,
  });

  factory DeviceInfo.fromJson(Map<String, dynamic> json) {
    return DeviceInfo(
      id: (json['id'] ?? '').toString(),
      deviceLabel: (json['device_label'] ?? 'Android Device').toString(),
      platform: (json['platform'] ?? 'android').toString(),
      slotIndex: (json['slot_index'] as num?)?.toInt(),
      isCurrent: json['is_current'] == true,
      // Older builds do not send the flag; the current device is never removable.
      canRemove: json['can_remove'] == null
          ? json['is_current'] != true
          : json['can_remove'] == true,
      lastSeenAt: json['last_seen_at'] != null
          ? DateTime.tryParse(json['last_seen_at'].toString())
          : null,
    );
  }
}

enum VpnConnectionPhase {
  disconnected,
  connecting,

  /// sing-box reported a live TUN interface, but traffic has not been proven yet.
  /// The UI must NOT show "connected" in this state: a tunnel can come up and
  /// still carry nothing (blocked exit node, wrong protocol, dead server).
  verifying,
  connected,

  /// The tunnel came up but the connectivity probe never succeeded.
  degraded,
}
