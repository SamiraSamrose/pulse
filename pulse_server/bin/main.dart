import 'dart:io';
import 'package:serverpod/serverpod.dart';
import 'package:pulse_server/src/server.dart';
import 'package:pulse_server/src/services/background_scraper_service.dart';

void main(List<String> args) async {
  final pod = Serverpod(
    args,
    Protocol(),
    Endpoints(),
  );

  await pod.start();

  print('Pulse Server running on port ${pod.port}');
  
  final session = await pod.createSession();
  final scraperService = BackgroundScraperService();
  await scraperService.scheduleHourlyScraping(session);
  
  print('Background scraping scheduled');
}
