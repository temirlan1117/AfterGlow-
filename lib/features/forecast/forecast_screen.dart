import 'package:flutter/material.dart';

class ForecastScreen extends StatelessWidget {
  const ForecastScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Прогноз')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Icon(Icons.wb_twilight, size: 72, color: theme.colorScheme.primary),
          const SizedBox(height: 24),
          Text('Поймайте вечерний свет', style: theme.textTheme.headlineMedium),
          const SizedBox(height: 12),
          const Text(
            'Планируйте фотопрогулки на закате в Бишкеке, Оше и Караколе.',
          ),
          const SizedBox(height: 24),
          const Card(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Text(
                'Прогноз погоды появится на следующем этапе разработки.',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
