import 'package:dart_mcp/stdio.dart';
import 'dart:io' as io;

import 'weather_mcp.dart';

void main() {
  // Create the server and connect it to stdio.
  final server = WeatherMCP(stdioChannel(input: io.stdin, output: io.stdout));

  server.initialized;
}
