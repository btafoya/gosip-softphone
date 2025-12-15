/// Application route paths
abstract class Routes {
  /// Login screen
  static const String login = '/login';

  /// Dialer/keypad screen (home)
  static const String dialer = '/dialer';

  /// Call history screen
  static const String callHistory = '/history';

  /// Contacts screen
  static const String contacts = '/contacts';

  /// Messages/conversations screen
  static const String messages = '/messages';

  /// Chat screen with specific conversation
  static String chat(String conversationId) => '/messages/$conversationId';

  /// Voicemail screen
  static const String voicemail = '/voicemail';

  /// Settings screen
  static const String settings = '/settings';

  /// Active call screen
  static const String activeCall = '/call';
}
