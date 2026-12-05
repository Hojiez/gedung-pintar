/// All user-facing text in one place (Indonesian).
abstract final class AppStrings {
  static const appName = 'Gedung Pintar';
  static const tagline = 'Satu aplikasi untuk seluruh layanan gedung';
  static const brandDescription =
      'Absensi, poin loyalitas, dan layanan gedung dalam satu tempat.';
  static const demoNotice = 'Versi demo · semua data adalah contoh';

  static const loginTitle = 'Masuk sebagai';
  static const loginSubtitle =
      'Pilih akun demo. Login sungguhan akan ditambahkan nanti.';

  static const featureAttendance = 'Absensi';
  static const featurePoints = 'Poin';
  static const featureServices = 'Layanan';

  static const navHome = 'Beranda';
  static const navServices = 'Layanan';
  static const navProfile = 'Profil';
  static const navEmployees = 'Karyawan';
  static const navCompanies = 'Perusahaan';
  static const navRewards = 'Hadiah';

  static const logout = 'Keluar';
  static const retry = 'Coba lagi';
  static const comingSoonTitle = 'Segera hadir';
  static const comingSoonBody =
      'Halaman ini akan dibuat pada langkah berikutnya.';

  // Beranda
  static const greeting = 'Halo';
  static const floors = 'Lantai';
  static const pointsBalance = 'Saldo Poin';
  static const pointsUnit = 'poin';
  static const checkInTitle = 'Absen Masuk';
  static const checkInNotYet = 'Belum absen hari ini';
  static const checkedInTitle = 'Sudah Absen';
  static const checkedInAt = 'Hari ini pukul';
  static const checkInNote = 'Verifikasi wajah & lokasi menyusul';
  static const recentPoints = 'Riwayat poin terbaru';
  static const noTransactions = 'Belum ada riwayat poin.';

  // Layanan
  static const tabOrder = 'Pesan';
  static const tabHistory = 'Riwayat';
  static const allCategories = 'Semua';
  static const add = 'Tambah';
  static const cart = 'Keranjang';
  static const cartEmpty =
      'Keranjang masih kosong. Pilih layanan di sebelah kiri.';
  static const cartEmptyShort = 'Keranjang masih kosong.';
  static const total = 'Total';
  static const pointsToEarn = 'Poin didapat';
  static const paymentNote =
      'Pembayaran masih simulasi (belum ada pembayaran asli).';
  static const placeOrder = 'Bayar';
  static const viewCart = 'Lihat keranjang';
  static const items = 'item';
  static const confirmOrderTitle = 'Konfirmasi pesanan';
  static const confirmOrderBody = 'Bayar pesanan ini? (simulasi)';
  static const cancel = 'Batal';
  static const confirm = 'Ya, bayar';
  static const webOnlyAccount =
      'Aplikasi ini khusus karyawan. Akun HR dan Admin Gedung hanya bisa '
      'dipakai di versi web.';
  static const orderSuccess = 'Pembayaran berhasil. Poin sudah ditambahkan.';
  static const noOrders = 'Belum ada pesanan.';

  // Online payment (Midtrans, mobile app)
  static const paymentNoteOnline =
      'Dibayar lewat Midtrans (mode Sandbox, tanpa uang asli).';
  static const confirmOrderBodyOnline =
      'Lanjut ke pembayaran Midtrans? Poin ditambahkan setelah pembayaran '
      'berhasil.';
  static const paymentTitle = 'Pembayaran';
  static const paymentPaid = 'Pembayaran berhasil. Poin sudah ditambahkan.';
  static const paymentWaiting =
      'Menunggu pembayaran. Setelah membayar, buka Riwayat lalu tekan '
      '"Cek pembayaran".';
  static const paymentCancelled =
      'Pembayaran dibatalkan. Keranjang masih tersimpan.';
  static const paymentContinue = 'Lanjutkan bayar';
  static const paymentCheck = 'Cek pembayaran';
  static const paymentAppMissing =
      'Aplikasi pembayaran tidak ditemukan di HP ini.';
  static const noServices = 'Belum ada layanan di kategori ini.';

  // Profil
  static const company = 'Perusahaan';
  static const building = 'Gedung';
  static const accountId = 'ID Akun';
  static const role = 'Peran';

  // HR
  static const employeeCount = 'karyawan';
  static const addEmployee = 'Tambah karyawan';
  static const employeeName = 'Nama karyawan';
  static const employeeNameHint = 'Contoh: Karyawan Demo Baru';
  static const nameRequired = 'Nama wajib diisi.';
  static const save = 'Simpan';
  static const employeeAdded = 'Karyawan berhasil ditambahkan.';
  static const noEmployees = 'Belum ada karyawan.';

  // Admin
  static const companyCount = 'perusahaan';
  static const serviceCount = 'layanan';
  static const noCompanies = 'Belum ada perusahaan di gedung ini.';
  static const noBuildingServices = 'Belum ada layanan di gedung ini.';

  // Streak
  static const streakTitle = 'Streak Mingguan';
  static const streakWeeks = 'minggu berturut-turut';
  static const streakDaysThisWeek = 'hari kerja minggu ini';
  static const streakNextBonus = 'Bonus minggu ini';
  static const streakDone = 'Minggu ini selesai! Bonus sudah masuk.';

  // Loyalty Shop
  static const shopTitle = 'Loyalty Shop';
  static const tabRewards = 'Tukar';
  static const tabMyVouchers = 'Voucher saya';
  static const redeem = 'Tukar';
  static const pointsShort = 'Kurang';
  static const confirmRedeemTitle = 'Tukar poin';
  static const confirmRedeem = 'Ya, tukar';
  static const voucherTitle = 'Voucher berhasil dibuat';
  static const voucherHint = 'Tunjukkan kode ini ke petugas.';
  static const close = 'Tutup';
  static const noVouchers = 'Belum ada voucher.';
  static const noRewards = 'Belum ada hadiah di gedung ini.';
  static const yourPoints = 'Poin kamu';

  // Login with email
  static const orEmailLogin = 'Atau masuk dengan email';
  static const email = 'Email';
  static const password = 'Password';
  static const signIn = 'Masuk';
  static const demoPasswordHint = 'Password akun demo:';
  static const emailRequired = 'Email wajib diisi.';
  static const passwordRequired = 'Password wajib diisi.';

  // HR: accounts and CSV
  static const employeeNumber = 'Nomor karyawan';
  static const emailHint = 'nama@perusahaan.com';
  static const employeeNumberAuto =
      'Nomor karyawan dibuat otomatis (contoh: EMP-003).';
  static const downloadTemplate = 'Template CSV';
  static const uploadCsv = 'Upload CSV';
  static const accountsCreatedTitle = 'Akun karyawan dibuat';
  static const accountsCreatedBody =
      'Berikan email dan password sementara ini ke karyawan. Password hanya ditampilkan sekali.';
  static const temporaryPassword = 'Password sementara';
  static const downloadPasswords = 'Download daftar password';
  static const copyAll = 'Salin semua';
  static const copied = 'Disalin ke clipboard.';
  static const importConfirmTitle = 'Import karyawan';
  static const importConfirmBody = 'karyawan akan ditambahkan dari file';
  static const importAction = 'Import';
  static const importErrorsTitle = 'Ada data yang salah';
  static const importErrorsBody =
      'Tidak ada yang disimpan. Perbaiki baris berikut di file, lalu upload lagi:';
  static const row = 'Baris';
  static const andMore = 'dan lainnya';
}
