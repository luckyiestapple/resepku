/// Shared Indonesian labels and date helpers used across ResepKu.
const indonesianIslandFilters = <String>[
  'semua',
  'Sumatra',
  'Jawa',
  'Bali & Nusa Tenggara',
  'Kalimantan',
  'Sulawesi',
  'Papua & Maluku',
  'Nusantara',
];

String areaLabel(String area) =>
    const {
      'Indonesian': 'Indonesia',
      'American': 'Amerika Serikat',
      'Argentine': 'Argentina',
      'Australian': 'Australia',
      'British': 'Britania Raya',
      'Canadian': 'Kanada',
      'Chinese': 'Tiongkok',
      'Croatian': 'Kroasia',
      'Dutch': 'Belanda',
      'Egyptian': 'Mesir',
      'Filipino': 'Filipina',
      'French': 'Prancis',
      'German': 'Jerman',
      'Greek': 'Yunani',
      'Indian': 'India',
      'Irish': 'Irlandia',
      'Italian': 'Italia',
      'Jamaican': 'Jamaika',
      'Japanese': 'Jepang',
      'Kenyan': 'Kenya',
      'Korean': 'Korea Selatan',
      'Malaysian': 'Malaysia',
      'Mexican': 'Meksiko',
      'Moroccan': 'Maroko',
      'Polish': 'Polandia',
      'Portuguese': 'Portugal',
      'Russian': 'Rusia',
      'Saudi Arabian': 'Arab Saudi',
      'South Korean': 'Korea Selatan',
      'Spanish': 'Spanyol',
      'Thai': 'Thailand',
      'Tunisian': 'Tunisia',
      'Turkish': 'Turki',
      'Ukrainian': 'Ukraina',
      'Uruguayan': 'Uruguay',
      'Vietnamese': 'Vietnam',
    }[area] ??
    area;

String categoryLabel(String category) =>
    const {
      'Beef': 'Daging sapi',
      'Chicken': 'Ayam',
      'Dessert': 'Hidangan penutup',
      'Lamb': 'Daging domba',
      'Miscellaneous': 'Lainnya',
      'Pasta': 'Pasta',
      'Pork': 'Daging babi',
      'Seafood': 'Hidangan laut',
      'Side': 'Lauk',
      'Starter': 'Hidangan pembuka',
      'Vegan': 'Vegan',
      'Vegetarian': 'Vegetarian',
      'Breakfast': 'Sarapan',
      'Goat': 'Daging kambing',
      'Hidangan utama': 'Hidangan utama',
      'Camilan': 'Camilan',
      'Minuman': 'Minuman',
    }[category] ??
    category;

const _indonesianDays = [
  'Senin',
  'Selasa',
  'Rabu',
  'Kamis',
  'Jumat',
  'Sabtu',
  'Minggu',
];

const _indonesianShortDays = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];

const _indonesianMonths = [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

const _indonesianShortMonths = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

DateTime dateOnly(DateTime date) => DateTime(date.year, date.month, date.day);

DateTime mondayOfWeek(DateTime date) {
  final clean = dateOnly(date);
  return clean.subtract(Duration(days: clean.weekday - 1));
}

String dateKey(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

String shortDayName(DateTime date) => _indonesianShortDays[date.weekday - 1];

String fullDayName(DateTime date) => _indonesianDays[date.weekday - 1];

String formatIndonesianDate(DateTime date) =>
    '${_indonesianDays[date.weekday - 1]}, ${date.day} ${_indonesianMonths[date.month - 1]} ${date.year}';

String formatWeekRange(DateTime weekStart) {
  final weekEnd = weekStart.add(const Duration(days: 6));
  if (weekStart.month == weekEnd.month && weekStart.year == weekEnd.year) {
    return '${weekStart.day} – ${weekEnd.day} ${_indonesianShortMonths[weekEnd.month - 1]} ${weekEnd.year}';
  }
  if (weekStart.year == weekEnd.year) {
    return '${weekStart.day} ${_indonesianShortMonths[weekStart.month - 1]} – ${weekEnd.day} ${_indonesianShortMonths[weekEnd.month - 1]} ${weekEnd.year}';
  }
  return '${weekStart.day} ${_indonesianShortMonths[weekStart.month - 1]} ${weekStart.year} – ${weekEnd.day} ${_indonesianShortMonths[weekEnd.month - 1]} ${weekEnd.year}';
}
