class ApiConstants {
  ApiConstants._();

  static const String anilistGraphqlUrl = 'https://graphql.anilist.co';
  static const int anilistClientId = int.fromEnvironment(
    'ANILIST_CLIENT_ID',
    defaultValue: 16101,
  );
  static const String anilistRedirectUri = 'mankai://auth';
  static const String anilistWebsiteUrl = 'https://anilist.co';
  static const String anilistAuthUrl =
      '$anilistWebsiteUrl/api/v2/oauth/authorize?client_id=$anilistClientId&response_type=token';
  static const String anilistSignupUrl = '$anilistWebsiteUrl/signup';
  static const String anilistSettingsUrl = '$anilistWebsiteUrl/settings';
  static const String anilistDeveloperUrl =
      '$anilistWebsiteUrl/settings/developer';
  static const String githubRepoUrl =
      'https://github.com/tomi-prastiyo/anilist-app';
  static const String githubReleasesUrl = '$githubRepoUrl/releases';
  static const String githubLatestReleaseApiUrl =
      'https://api.github.com/repos/tomi-prastiyo/anilist-app/releases/latest';
  static const String appVersionFallback = '1.12.0';
  static const List<String> amqCdnBases = [
    'https://eudist.animemusicquiz.com',
    'https://naedist.animemusicquiz.com',
  ];

  // MyAnimeList (MAL) Add-on OAuth2 PKCE & API v2 endpoints
  static const String malClientId = String.fromEnvironment(
    'MAL_CLIENT_ID',
    defaultValue: '27a12c9a5b256d3d2bd5974ef9229737',
  );
  static const String malRedirectUri = 'mankai://mal-callback';
  static const String malAuthUrl = 'https://myanimelist.net/v1/oauth2/authorize';
  static const String malTokenUrl = 'https://myanimelist.net/v1/oauth2/token';
  static const String malApiBaseUrl = 'https://api.myanimelist.net/v2';

  // API rate limit values
  static const int maxRequestsPerMinute = 85; // Safe threshold under 90
  static const Duration requestTimeout = Duration(seconds: 20);
}
