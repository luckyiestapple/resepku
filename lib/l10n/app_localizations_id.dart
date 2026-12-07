// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Indonesian (`id`).
class AppLocalizationsId extends AppLocalizations {
  AppLocalizationsId([String locale = 'id']) : super(locale);

  @override
  String get appTitle => 'ResepKu';

  @override
  String get appSubtitle =>
      'Inspirasi masakan Nusantara & dunia ala dapur rumahan';

  @override
  String get navRecipes => 'Resep';

  @override
  String get navFavorites => 'Favorit';

  @override
  String get navPlanner => 'Planner';

  @override
  String get navShopping => 'Belanja';

  @override
  String get navProfile => 'Profil';

  @override
  String get settingsTitle => 'Profil & Pengaturan';

  @override
  String get accountInfoTitle => 'Info Akun';

  @override
  String get guestUserTitle => 'Mode Tamu';

  @override
  String get guestUserSubtitle =>
      'Masuk untuk membuka detail resep, favorit, meal planner, dan daftar belanja.';

  @override
  String get accountStatusLabel => 'Status';

  @override
  String get guestStatusValue => 'Belum masuk (Tamu)';

  @override
  String get signedInStatusValue => 'Sudah masuk';

  @override
  String get logoutButton => 'Keluar';

  @override
  String get logoutConfirmTitle => 'Keluar dari akun?';

  @override
  String get logoutConfirmMessage =>
      'Sesi akun saat ini akan dihapus. Anda dapat masuk kembali kapan saja.';

  @override
  String get logoutSuccessMessage => 'Berhasil keluar dari akun.';

  @override
  String get guestLogoutNotice =>
      'Anda sedang menggunakan mode tamu dan belum masuk ke akun.';

  @override
  String get languageSectionTitle => 'Bahasa';

  @override
  String get languageSubtitle => 'Pilih bahasa tampilan aplikasi';

  @override
  String get languageIndonesian => 'Bahasa Indonesia';

  @override
  String get languageEnglish => 'Bahasa Inggris';

  @override
  String get themeSectionTitle => 'Tema Tampilan';

  @override
  String get themeSubtitle => 'Sesuaikan tema terang, gelap, atau ikuti sistem';

  @override
  String get themeSystem => 'Ikuti Sistem';

  @override
  String get themeLight => 'Terang';

  @override
  String get themeDark => 'Gelap';

  @override
  String get appInfoTitle => 'Tentang Aplikasi';

  @override
  String get appInfoDescription =>
      'ResepKu membantu mencari resep masakan, merencanakan menu mingguan, dan membuat daftar belanja otomatis.';

  @override
  String appVersionLabel(String version) {
    return 'Versi $version';
  }

  @override
  String get retryButton => 'Coba lagi';

  @override
  String get reloadButton => 'Muat ulang';

  @override
  String get cancelButton => 'Batal';

  @override
  String get saveButton => 'Simpan';

  @override
  String get addButton => 'Tambah';

  @override
  String get deleteButton => 'Hapus';

  @override
  String get closeButton => 'Tutup';

  @override
  String get errorNoInternet =>
      'Tidak ada koneksi internet. Periksa jaringan Anda lalu coba lagi.';

  @override
  String get errorQuotaExceeded =>
      'Kuota permintaan API telah habis. Coba lagi nanti atau gunakan resep tersimpan.';

  @override
  String get errorEmptyData => 'Belum ada data yang dapat ditampilkan.';

  @override
  String get errorInvalidInput =>
      'Input tidak valid. Periksa kembali isian Anda.';

  @override
  String get searchHint => 'Cari resep (mis. rendang, papeda, soto, sushi)…';

  @override
  String get clearSearchTooltip => 'Bersihkan kata kunci';

  @override
  String get searchButtonTooltip => 'Cari resep';

  @override
  String get cuisineOriginLabel => 'Asal masakan';

  @override
  String get filterAll => 'Semua';

  @override
  String get filterSnack => 'Makanan ringan';

  @override
  String get filterMain => 'Makanan berat';

  @override
  String get filterAllRegions => 'Semua daerah';

  @override
  String recipeCount(int count) {
    return '$count resep';
  }

  @override
  String get recipesEmptyMessage =>
      'Resep belum ditemukan. Coba kata kunci atau filter lain.';

  @override
  String get favoritesTitle => 'Resep Favorit';

  @override
  String get favoritesEmptyMessage =>
      'Resep favorit yang kamu simpan ke SQLite akan muncul otomatis di sini.';

  @override
  String ingredientCount(int count) {
    return '$count bahan';
  }

  @override
  String get viewIngredientsHint => 'Lihat detail bahan';

  @override
  String get plannerTitle => 'Meal Planner Mingguan';

  @override
  String get plannerToday => 'Hari ini';

  @override
  String get plannerPickDateTooltip => 'Pilih tanggal di kalender';

  @override
  String get plannerPrevWeekTooltip => 'Minggu sebelumnya';

  @override
  String get plannerNextWeekTooltip => 'Minggu berikutnya';

  @override
  String plannerScheduledCount(int count) {
    return '$count menu terjadwal minggu ini';
  }

  @override
  String get plannerEmptySlotSubtitle =>
      'Ketuk untuk memilih resep dari API atau Favorit';

  @override
  String get plannerChangeMealTooltip => 'Ganti jadwal menu';

  @override
  String get plannerRemoveMealTooltip => 'Hapus jadwal menu';

  @override
  String get plannerTodayShoppingButton => 'Belanja Hari Ini';

  @override
  String get plannerWeekShoppingButton =>
      'Buat Daftar Belanja dari Meal Planner';

  @override
  String get plannerCookingNotesTitle => 'Catatan Memasak';

  @override
  String get plannerCookingNotesHint =>
      'Contoh: marinasi ayam malam sebelumnya, siapkan santan segar…';

  @override
  String get plannerScopeWeek => 'Meal Planner minggu ini';

  @override
  String get plannerScopeToday => 'menu hari ini';

  @override
  String plannerShoppingAllExist(String scope) {
    return 'Semua bahan $scope sudah ada di Daftar Belanja.';
  }

  @override
  String plannerShoppingAdded(int count, String scope) {
    return '$count bahan dari $scope ditambahkan ke Daftar Belanja.';
  }

  @override
  String get plannerPickerTitle => 'Pilih Resep untuk Jadwal';

  @override
  String get plannerPickerTabApi => 'Resep API & Nusantara';

  @override
  String get plannerPickerTabFavorites => 'Resep Favorit';

  @override
  String get plannerPickerSearchHint =>
      'Cari resep API atau masakan Nusantara…';

  @override
  String get plannerPickerSearchFailed => 'Pencarian resep gagal. Coba lagi.';

  @override
  String get plannerPickerEmptyApi => 'Resep tidak ditemukan.';

  @override
  String get plannerPickerEmptyFavorites =>
      'Belum ada resep favorit tersimpan di SQLite.';

  @override
  String get shoppingTitle => 'Daftar Belanja Otomatis';

  @override
  String get shoppingDeleteChecked => 'Hapus dibeli';

  @override
  String get shoppingClearAllTooltip => 'Kosongkan semua';

  @override
  String get shoppingAddIngredient => 'Tambah Bahan';

  @override
  String get shoppingEmptyMessage =>
      'Daftar belanja masih kosong. Ekstrak bahan otomatis dari Detail Resep atau Meal Planner, atau tekan \"Tambah Bahan\".';

  @override
  String get shoppingAddDialogTitle => 'Tambah Bahan Manual';

  @override
  String get shoppingIngredientNameLabel => 'Nama bahan';

  @override
  String get shoppingIngredientNameHint => 'Contoh: Minyak goreng';

  @override
  String get shoppingMeasureLabel => 'Takaran / jumlah (opsional)';

  @override
  String get shoppingMeasureHint => 'Contoh: 1 liter';

  @override
  String get shoppingClearDialogTitle => 'Kosongkan daftar belanja?';

  @override
  String get shoppingClearDialogMessage =>
      'Semua bahan yang ada di daftar belanja akan dihapus dari SQLite.';

  @override
  String get shoppingClearAllConfirm => 'Hapus semua';

  @override
  String get shoppingAllPurchased => 'Semua bahan sudah dibeli!';

  @override
  String shoppingRemainingCount(int count) {
    return '$count bahan belum dibeli';
  }

  @override
  String shoppingCheckedSummary(int checked, int total) {
    return '$checked dari $total item sudah dicentang';
  }

  @override
  String shoppingForRecipe(String recipes) {
    return 'Untuk: $recipes';
  }

  @override
  String get shoppingDeleteItemTooltip => 'Hapus item';

  @override
  String detailIngredientsTitle(int count) {
    return 'Bahan-bahan ($count)';
  }

  @override
  String get detailAddToShoppingButton => '+ Tambah ke Daftar Belanja';

  @override
  String get detailNoIngredients => 'Daftar bahan belum tersedia.';

  @override
  String get detailStepsTitle => 'Langkah Memasak';

  @override
  String get detailNoInstructions => 'Instruksi memasak belum tersedia.';

  @override
  String get detailRemoveFavoriteTooltip => 'Hapus dari favorit';

  @override
  String get detailSaveFavoriteTooltip => 'Simpan ke favorit';

  @override
  String get detailSavedFavoriteLabel => 'Tersimpan di Favorit';

  @override
  String get detailSaveFavoriteLabel => 'Simpan ke Favorit (SQLite)';

  @override
  String get detailScheduleButton => 'Jadwalkan ke Meal Planner';

  @override
  String get detailFavoriteAddedSnack => 'Resep disimpan ke Favorit (SQLite).';

  @override
  String get detailFavoriteRemovedSnack => 'Resep dihapus dari Favorit.';

  @override
  String get detailShoppingAllExistSnack =>
      'Semua bahan resep ini sudah ada di Daftar Belanja.';

  @override
  String detailShoppingAddedSnack(int count) {
    return '$count bahan ditambahkan ke Daftar Belanja.';
  }

  @override
  String get detailScheduleDialogTitle => 'Jadwalkan ke Meal Planner';

  @override
  String get detailPickDayLabel => 'Pilih Hari (Senin – Minggu)';

  @override
  String detailOtherDateLabel(String date) {
    return 'Tanggal lain: $date';
  }

  @override
  String get detailMealTimeLabel => 'Waktu Makan';

  @override
  String get detailSaveScheduleButton => 'Simpan Jadwal';

  @override
  String detailScheduledSnack(String slot, String date) {
    return 'Dijadwalkan ke $slot ($date).';
  }
}
