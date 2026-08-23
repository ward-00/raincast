import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'providers/forecast_provider.dart';
import 'screens/home_screen.dart';
import 'theme/app_theme.dart';

void main() {
  runApp(
    ChangeNotifierProvider(
      create: (_) => ForecastProvider(),
      child: const RainfallApp(),
    ),
  );
}

class RainfallApp extends StatelessWidget {
  const RainfallApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Rainfall Forecast',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: const HomeScreen(),
    );
  }
}
