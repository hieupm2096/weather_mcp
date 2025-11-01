import 'dart:convert';

import 'package:dart_mcp/server.dart';
import 'package:http/http.dart' as http;

const NWS_API_URL = "https://api.weather.gov";
const USER_AGENT = "weather-app/1.0";

final class WeatherMCP extends MCPServer with ToolsSupport {
  WeatherMCP(super.channel)
    : super.fromStreamChannel(
        implementation: Implementation(name: 'weather_mcp', version: '1.0.0'),
        instructions: 'A MCP server to provide weather data.',
      ) {
    registerTool(getForecast, getForecastImpl);
  }

  final getForecast = Tool(
    name: 'get_forecast',
    inputSchema: ObjectSchema(
      properties: {
        'lat': Schema.num(description: 'The latitude of the location.'),
        'long': Schema.num(description: 'The longitude of the location.'),
      },
      required: ['lat', 'long'],
    ),
  );

  // The implementation of the get_forecast tool.
  Future<CallToolResult> getForecastImpl(CallToolRequest input) async {
    final args = input.arguments;

    if (args == null) {
      return CallToolResult(content: [Content.text(text: 'No arguments provided.')], isError: true);
    }

    final lat = args['lat'] as num?;
    final long = args['long'] as num?;

    if (lat == null || long == null) {
      return CallToolResult(content: [Content.text(text: 'Latitude and longitude are required.')], isError: true);
    }

    final pointUrl = "$NWS_API_URL/points/${lat.toDouble()},${long.toDouble()}";
    final pointData = await makeNWSRequest(pointUrl);

    if (pointData == null || !pointData.containsKey('properties')) {
      return CallToolResult(content: [Content.text(text: 'Failed to get point data.')], isError: true);
    }

    final properties = pointData['properties'] as Map<String, dynamic>;

    final forecastUrl = properties['forecast'] as String?;

    if (forecastUrl == null) {
      return CallToolResult(content: [Content.text(text: 'Failed to get forecast URL.')], isError: true);
    }

    final forecastData = await makeNWSRequest(forecastUrl);

    if (forecastData == null || !forecastData.containsKey('properties')) {
      return CallToolResult(content: [Content.text(text: 'Failed to get forecast data.')], isError: true);
    }

    final periods = forecastData['properties']['periods'] as List<dynamic>?;

    if (periods == null || periods.isEmpty) {
      return CallToolResult(content: [Content.text(text: 'Failed to get forecast periods.')], isError: true);
    }

    // Only show next 5 periods.
    final next5Periods = periods.sublist(0, 5);

    final forecastText = next5Periods
        .map((period) {
          final name = period['name'] as String? ?? 'Unknown';
          final temp = period['temperature'] as int? ?? 0;
          final tempUnit = period['temperatureUnit'] as String? ?? 'F';
          final shortForecast = period['shortForecast'] as String? ?? 'Unknown';

          return '$name: $temp$tempUnit, $shortForecast';
        })
        .join('\n---\n');

    return CallToolResult(content: [Content.text(text: forecastText)]);
  }
}

/// Help functions for the WeatherMCP server.
Future<Map<String, dynamic>?> makeNWSRequest(String url) async {
  final headers = {'User-Agent': USER_AGENT, "Accept": "application/geo+json"};

  try {
    final response = await http.get(Uri.parse(url), headers: headers);

    if (response.statusCode != 200) {
      return null;
    }

    final responseBody = response.body;

    final responseJson = jsonDecode(responseBody) as Map<String, dynamic>;

    return responseJson;
  } catch (e) {
    return null;
  }
}
