/// MVP 24 互动本地资源路径（与 scripts/generate_mvp_assets.py 输出一致）
class InteractionAssets {
  InteractionAssets._();

  static const mvpCodes = [
    'miss_you',
    'call',
    'nudge_me',
    'good_morning',
    'good_night',
    'kiss',
    'hug_tight',
    'poke',
    'spank',
    'sleepy',
    'hungry',
    'tired',
    'working',
    'happy',
    'wronged',
    'need_comfort',
    'drink_water',
    'eat_reminder',
    'wait_me',
    'safe_trip',
    'cheer_up',
    'sorry',
    'forgiven',
    'anniversary',
  ];

  static bool hasBundledAssets(String code) => mvpCodes.contains(code);

  static String lottieAsset(String code) => 'assets/lottie/$code.json';

  static String soundAsset(String code) => 'assets/sounds/$code.wav';
}
