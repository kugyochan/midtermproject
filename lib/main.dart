import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'data/nextwatch_repository.dart';
import 'data/weather_service.dart';
import 'providers/history_provider.dart';
import 'providers/mood_provider.dart';
import 'screens/root_tabs.dart';
import 'theme.dart';

void main() {
  final repo = NextwatchRepository();
  final mood = MoodProvider();
  // 외부 API(날씨)는 기다리지 않는다 — 도착하면 상황만 바꾸고, 실패하면 그대로.
  WeatherService().now().then(mood.applyWeather);

  runApp(
    MultiProvider(
      providers: [
        Provider<NextwatchRepository>.value(value: repo),
        ChangeNotifierProvider<MoodProvider>.value(value: mood),
        ChangeNotifierProvider<HistoryProvider>(create: (_) => HistoryProvider(repo)),
      ],
      child: const NextwatchApp(),
    ),
  );
}

class NextwatchApp extends StatelessWidget {
  const NextwatchApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Nextwatch',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: const RootTabs(),
    );
  }
}
