import 'dart:convert';

import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;

class FarmWeather {
  const FarmWeather({
    required this.temperatureC,
    required this.humidityPercent,
    required this.precipitationMm,
    required this.windKph,
    required this.weatherCode,
    required this.updatedAt,
  });

  final double temperatureC;
  final int humidityPercent;
  final double precipitationMm;
  final double windKph;
  final int weatherCode;
  final DateTime updatedAt;

  bool get wetOrHumid => precipitationMm >= 0.2 || humidityPercent >= 85;
}

/// Fetches local conditions from Open-Meteo after the farmer grants location
/// permission. Weather is general crop context, never an automatic pesticide
/// recommendation.
class WeatherService {
  WeatherService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Future<FarmWeather> currentForDeviceLocation() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const WeatherLocationException(
        WeatherLocationIssue.serviceDisabled,
      );
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      throw WeatherLocationException(
        permission == LocationPermission.deniedForever
            ? WeatherLocationIssue.permissionPermanentlyDenied
            : WeatherLocationIssue.permissionDenied,
      );
    }

    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.low,
        timeLimit: Duration(seconds: 12),
      ),
    );
    final uri = Uri.https('api.open-meteo.com', '/v1/forecast', {
      'latitude': position.latitude.toString(),
      'longitude': position.longitude.toString(),
      'current': 'temperature_2m,relative_humidity_2m,precipitation,wind_speed_10m,weather_code',
      'timezone': 'auto',
      'forecast_days': '1',
    });
    final response = await _client.get(uri).timeout(const Duration(seconds: 8));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw const FormatException('Local weather is not available right now.');
    }
    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic> ||
        decoded['current'] is! Map<String, dynamic>) {
      throw const FormatException('The weather response was incomplete.');
    }
    final current = decoded['current'] as Map<String, dynamic>;
    double number(String key) => (current[key] as num?)?.toDouble() ?? 0;
    return FarmWeather(
      temperatureC: number('temperature_2m'),
      humidityPercent: number('relative_humidity_2m').round(),
      precipitationMm: number('precipitation'),
      windKph: number('wind_speed_10m'),
      weatherCode: (current['weather_code'] as num?)?.round() ?? 0,
      updatedAt:
          DateTime.tryParse(current['time'] as String? ?? '') ?? DateTime.now(),
    );
  }

  void dispose() => _client.close();

  Future<void> openLocationSettings() => Geolocator.openLocationSettings();

  Future<void> openAppSettings() => Geolocator.openAppSettings();
}

class WeatherLocationException implements Exception {
  const WeatherLocationException(this.issue);
  final WeatherLocationIssue issue;
}

enum WeatherLocationIssue {
  serviceDisabled,
  permissionDenied,
  permissionPermanentlyDenied,
}
