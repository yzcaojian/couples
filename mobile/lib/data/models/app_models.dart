class UserSettings {
  const UserSettings({
    this.hapticEnabled = true,
    this.soundEnabled = true,
    this.soundVolume = 0.8,
  });

  factory UserSettings.fromJson(Map<String, dynamic> json) {
    return UserSettings(
      hapticEnabled: json['hapticEnabled'] as bool? ?? true,
      soundEnabled: json['soundEnabled'] as bool? ?? true,
      soundVolume: (json['soundVolume'] as num?)?.toDouble() ?? 0.8,
    );
  }

  final bool hapticEnabled;
  final bool soundEnabled;
  final double soundVolume;

  UserSettings copyWith({bool? hapticEnabled, bool? soundEnabled, double? soundVolume}) {
    return UserSettings(
      hapticEnabled: hapticEnabled ?? this.hapticEnabled,
      soundEnabled: soundEnabled ?? this.soundEnabled,
      soundVolume: soundVolume ?? this.soundVolume,
    );
  }

  Map<String, dynamic> toJson() => {
        'hapticEnabled': hapticEnabled,
        'soundEnabled': soundEnabled,
        'soundVolume': soundVolume,
      };
}

class WidgetConfig {
  const WidgetConfig({
    this.smallCode = 'miss_you',
    this.mediumCodes = const ['miss_you', 'call', 'good_night', 'poke'],
    this.quickActionThirdCode = 'cheer_up',
  });

  factory WidgetConfig.fromJson(Map<String, dynamic> json) {
    return WidgetConfig(
      smallCode: json['smallCode'] as String? ?? 'miss_you',
      mediumCodes: (json['mediumCodes'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          const ['miss_you', 'call', 'good_night', 'poke'],
      quickActionThirdCode: json['quickActionThirdCode'] as String? ?? 'cheer_up',
    );
  }

  final String smallCode;
  final List<String> mediumCodes;
  final String quickActionThirdCode;

  Map<String, dynamic> toJson() => {
        'smallCode': smallCode,
        'mediumCodes': mediumCodes,
        'quickActionThirdCode': quickActionThirdCode,
      };

  WidgetConfig copyWith({
    String? smallCode,
    List<String>? mediumCodes,
    String? quickActionThirdCode,
  }) {
    return WidgetConfig(
      smallCode: smallCode ?? this.smallCode,
      mediumCodes: mediumCodes ?? List<String>.from(this.mediumCodes),
      quickActionThirdCode: quickActionThirdCode ?? this.quickActionThirdCode,
    );
  }
}

class UserMe {
  UserMe({
    required this.id,
    required this.nickname,
    required this.intimateEnabled,
    required this.intimateAvailable,
    this.partner,
    this.pair,
    this.settings = const UserSettings(),
    this.widgetConfig = const WidgetConfig(),
    this.unreadCount = 0,
    this.widgetAdded = false,
  });

  factory UserMe.fromJson(Map<String, dynamic> json) {
    return UserMe(
      id: json['id'] as String,
      nickname: json['nickname'] as String,
      intimateEnabled: json['intimateEnabled'] as bool? ?? false,
      intimateAvailable: json['intimateAvailable'] as bool? ?? false,
      partner: json['partner'] != null
          ? PartnerSummary.fromJson(json['partner'] as Map<String, dynamic>)
          : null,
      pair: json['pair'] != null
          ? PairSummary.fromJson(json['pair'] as Map<String, dynamic>)
          : null,
      settings: json['settings'] != null
          ? UserSettings.fromJson(json['settings'] as Map<String, dynamic>)
          : const UserSettings(),
      widgetConfig: json['widgetConfig'] != null
          ? WidgetConfig.fromJson(json['widgetConfig'] as Map<String, dynamic>)
          : const WidgetConfig(),
      unreadCount: json['unreadCount'] as int? ?? 0,
      widgetAdded: json['widgetAdded'] as bool? ?? false,
    );
  }

  final String id;
  final String nickname;
  final bool intimateEnabled;
  final bool intimateAvailable;
  final PartnerSummary? partner;
  final PairSummary? pair;
  final UserSettings settings;
  final WidgetConfig widgetConfig;
  final int unreadCount;
  final bool widgetAdded;

  bool get isPaired => partner != null;

  UserMe copyWith({
    UserSettings? settings,
    WidgetConfig? widgetConfig,
    bool? widgetAdded,
    PartnerSummary? partner,
    PairSummary? pair,
  }) {
    return UserMe(
      id: id,
      nickname: nickname,
      intimateEnabled: intimateEnabled,
      intimateAvailable: intimateAvailable,
      partner: partner ?? this.partner,
      pair: pair ?? this.pair,
      settings: settings ?? this.settings,
      widgetConfig: widgetConfig ?? this.widgetConfig,
      unreadCount: unreadCount,
      widgetAdded: widgetAdded ?? this.widgetAdded,
    );
  }
}

class PartnerSummary {
  PartnerSummary({
    required this.id,
    required this.nickname,
    this.presetStatusText,
    this.online = false,
  });

  factory PartnerSummary.fromJson(Map<String, dynamic> json) {
    final status = json['presetStatus'] as Map<String, dynamic>?;
    return PartnerSummary(
      id: json['id'] as String,
      nickname: json['nickname'] as String,
      presetStatusText: status?['text'] as String?,
      online: json['online'] as bool? ?? false,
    );
  }

  final String id;
  final String nickname;
  final String? presetStatusText;
  final bool online;
}

class PairSummary {
  PairSummary({required this.daysTogether});

  factory PairSummary.fromJson(Map<String, dynamic> json) {
    return PairSummary(daysTogether: json['daysTogether'] as int? ?? 1);
  }

  final int daysTogether;
}

class LoginResult {
  LoginResult({
    required this.accessToken,
    required this.refreshToken,
    required this.isNewUser,
    required this.userId,
    required this.nickname,
  });

  factory LoginResult.fromJson(Map<String, dynamic> json) {
    final user = json['user'] as Map<String, dynamic>;
    return LoginResult(
      accessToken: json['accessToken'] as String,
      refreshToken: json['refreshToken'] as String,
      isNewUser: json['isNewUser'] as bool? ?? false,
      userId: user['id'] as String,
      nickname: user['nickname'] as String,
    );
  }

  final String accessToken;
  final String refreshToken;
  final bool isNewUser;
  final String userId;
  final String nickname;
}

class InteractionItem {
  InteractionItem({
    required this.code,
    required this.name,
    required this.copyText,
    required this.categoryId,
    required this.requiresIntimate,
    this.hapticPattern = 'V-01',
  });

  factory InteractionItem.fromJson(Map<String, dynamic> json) {
    return InteractionItem(
      code: json['code'] as String,
      name: json['name'] as String,
      copyText: json['copyText'] as String,
      categoryId: json['categoryId'] as String,
      requiresIntimate: json['requiresIntimate'] as bool? ?? false,
      hapticPattern: json['hapticPattern'] as String? ?? 'V-01',
    );
  }

  final String code;
  final String name;
  final String copyText;
  final String categoryId;
  final bool requiresIntimate;
  final String hapticPattern;
}

class InteractionCategory {
  InteractionCategory({required this.id, required this.name});

  factory InteractionCategory.fromJson(Map<String, dynamic> json) {
    return InteractionCategory(id: json['id'] as String, name: json['name'] as String);
  }

  final String id;
  final String name;
}

class InteractionCatalog {
  InteractionCatalog({required this.categories, required this.interactions});

  factory InteractionCatalog.fromJson(Map<String, dynamic> json) {
    return InteractionCatalog(
      categories: (json['categories'] as List<dynamic>)
          .map((e) => InteractionCategory.fromJson(e as Map<String, dynamic>))
          .toList(),
      interactions: (json['interactions'] as List<dynamic>)
          .map((e) => InteractionItem.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  final List<InteractionCategory> categories;
  final List<InteractionItem> interactions;

  InteractionItem? find(String code) {
    for (final item in interactions) {
      if (item.code == code) return item;
    }
    return null;
  }
}

class UnreadInteraction {
  UnreadInteraction({
    required this.eventId,
    required this.interactionCode,
    required this.interactionName,
    required this.senderNickname,
    required this.copyText,
    this.burstCount = 1,
  });

  final String eventId;
  final String interactionCode;
  final String interactionName;
  final String senderNickname;
  final String copyText;
  final int burstCount;
}

class PairInvite {
  PairInvite({required this.inviteCode});

  factory PairInvite.fromJson(Map<String, dynamic> json) {
    return PairInvite(inviteCode: json['inviteCode'] as String);
  }

  final String inviteCode;
}

class InviteStatus {
  InviteStatus({required this.status, this.inviteCode});

  factory InviteStatus.fromJson(Map<String, dynamic> json) {
    return InviteStatus(
      status: json['status'] as String,
      inviteCode: json['inviteCode'] as String?,
    );
  }

  final String status;
  final String? inviteCode;
}

class WidgetTokenResult {
  WidgetTokenResult({required this.widgetToken, required this.expiresIn});

  factory WidgetTokenResult.fromJson(Map<String, dynamic> json) {
    return WidgetTokenResult(
      widgetToken: json['widgetToken'] as String,
      expiresIn: json['expiresIn'] as int? ?? 0,
    );
  }

  final String widgetToken;
  final int expiresIn;
}
