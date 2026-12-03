enum City {
  bishkek('Бишкек', '42.8746,74.5698'),
  osh('Ош', '40.5283,72.7985'),
  karakol('Каракол', '42.4907,78.3936');

  const City(this.label, this.query);
  final String label;
  final String query;

  static City? fromCode(String? code) {
    for (final city in values) {
      if (city.name == code) return city;
    }
    return null;
  }
}
