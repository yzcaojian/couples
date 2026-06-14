/// MVP 24 互动对应表情（主页卡片与发送动效）
const interactionEmojis = <String, String>{
  'miss_you': '💕',
  'call': '📞',
  'nudge_me': '🥺',
  'good_morning': '🌤️',
  'good_night': '🌙',
  'kiss': '😘',
  'hug_tight': '🤗',
  'poke': '👆',
  'spank': '🍑',
  'sleepy': '😴',
  'hungry': '🍜',
  'tired': '😮‍💨',
  'working': '💼',
  'happy': '😊',
  'wronged': '🥹',
  'need_comfort': '🫂',
  'drink_water': '💧',
  'eat_reminder': '🍱',
  'wait_me': '⏳',
  'safe_trip': '🛡️',
  'cheer_up': '💪',
  'sorry': '🙏',
  'forgiven': '💚',
  'anniversary': '🎉',
};

String emojiForInteraction(String code) => interactionEmojis[code] ?? '💕';
