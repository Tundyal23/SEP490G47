/// CARTO raster tile configuration shared by CareNest map views.
///
/// Supply the key at build time, for example:
/// `flutter run -d chrome --dart-define=CARTO_BASEMAP_KEY=$env:CARTO_BASEMAP_KEY`
abstract final class CartoBasemapConfig {
  static const _apiKey = String.fromEnvironment('CARTO_BASEMAP_KEY');

  static bool get isConfigured => _apiKey.isNotEmpty;

  static String get positronTileUrl {
    const baseUrl =
        'https://basemaps.cartocdn.com/rastertiles/light_all/{z}/{x}/{y}.png';
    if (_apiKey.isEmpty) return baseUrl;
    return '$baseUrl?key=${Uri.encodeQueryComponent(_apiKey)}';
  }
}
