/// Where the app's data comes from. Override for testing with
/// `flutter run --dart-define=API_BASE=http://10.0.2.2:3000`.
const String kApiBase =
    String.fromEnvironment('API_BASE', defaultValue: 'https://saafera.com');

/// Public website, used for share links and legal pages.
const String kSiteUrl = 'https://saafera.com';
const String kPrivacyUrl = '$kSiteUrl/privacy';
const String kTermsUrl = '$kSiteUrl/terms';
const String kSupportEmail = 'saafera@rexovitechnologies.com';
