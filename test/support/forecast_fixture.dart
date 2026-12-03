Map<String, dynamic> forecastFixture() => {
  'location': {'tz_id': 'Asia/Bishkek'},
  'forecast': {
    'forecastday': [
      for (final day in [3, 4, 5])
        {
          'date': '2026-12-${day.toString().padLeft(2, '0')}',
          'astro': {'sunset': '05:40 PM'},
          'hour': [
            for (final hour in [17, 18])
              {
                'time_epoch':
                    DateTime.utc(
                      2026,
                      12,
                      day,
                      hour - 6,
                    ).millisecondsSinceEpoch ~/
                    1000,
                'cloud': hour == 18 ? 25 : 90,
                'chance_of_rain': hour == 18 ? '10' : '80',
                'condition': {
                  'text': 'Переменная облачность',
                  'icon': '//cdn.weatherapi.com/weather/64x64/day/116.png',
                },
              },
          ],
        },
    ],
  },
};
