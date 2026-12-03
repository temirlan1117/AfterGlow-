import 'package:flutter/material.dart';

class TripsScreen extends StatelessWidget {
  const TripsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Мои выезды')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Icon(
            Icons.photo_camera_outlined,
            size: 72,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(height: 24),
          Text('Место для ваших планов', style: theme.textTheme.headlineMedium),
          const SizedBox(height: 12),
          const Text(
            'Здесь будут сохранённые фотопрогулки. Создание и редактирование выездов появятся на следующих этапах.',
          ),
        ],
      ),
    );
  }
}
