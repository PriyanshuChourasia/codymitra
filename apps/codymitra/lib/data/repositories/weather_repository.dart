import 'package:codymitra/domain/models/weather.dart';

/// Source of the current weather.
abstract interface class WeatherRepository {
  Future<Weather> loadWeather();
}
