/// The kinds of weather the app can show.
enum WeatherCondition {
  clear,
  partlyCloudy,
  cloudy,
  fog,
  rain,
  snow,
  thunderstorm,
}

/// The current weather for one place.
class Weather {
  const Weather({
    required this.place,
    required this.temperatureC,
    required this.feelsLikeC,
    required this.highC,
    required this.lowC,
    required this.condition,
    this.isDay = true,
  });

  final String place;
  final int temperatureC;
  final int feelsLikeC;
  final int highC;
  final int lowC;
  final WeatherCondition condition;
  final bool isDay;
}
