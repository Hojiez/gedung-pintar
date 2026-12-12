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
  static const navBuildings = 'Gedung';
  static const navRewards = 'Hadiah';
  static const navPoints = 'Poin';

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
  static const checkInNote = 'Lokasi & verifikasi wajah';
  static const checkInWebOnly = 'Absen hanya lewat aplikasi HP';
  static const faceCancelled = 'Verifikasi wajah dibatalkan atau tidak cocok.';

  // Data wajah
  static const faceConsentTitle = 'Daftarkan wajah';
  static const faceConsentBody =
      'Untuk absen, wajahmu perlu didaftarkan dulu.\n\n'
      'Sebelum mulai: lepas kacamata, topi, dan masker, pastikan cahaya cukup, '
      'lalu hadap lurus ke kamera.\n\n'
      'Data wajah (angka, bukan foto) hanya disimpan di HP ini. Data ini tidak '
      'dikirim ke server mana pun, dan bisa dihapus kapan saja di Profil.\n\n'
      'Ini aplikasi demo. Kalau kamu tidak setuju, absen tidak bisa dilakukan.';
  static const faceConsentAgree = 'Setuju & daftar';
  static const faceConsentDecline = 'Tidak setuju';
  static const faceDataTitle = 'Data wajah';
  static const faceDataSaved = 'Tersimpan di HP ini saja';
  static const faceDataNone = 'Belum terdaftar';
  static const faceDataDelete = 'Hapus data wajah';
  static const faceDataDeleted = 'Data wajah dihapus.';

  // Syarat layanan
  static const termsTitle = 'Syarat & Ketentuan';
  static const termsAgree = 'Saya sudah membaca dan menyetujui syarat di atas.';
  static const termsContinue = 'Lanjut';
  static const termsDecline = 'Keluar';
  static const termsSections = <(String, String)>[
    (
      'Aplikasi demo',
      'Gedung Pintar adalah aplikasi demonstrasi. Data yang tampil adalah data '
          'contoh dan bisa dihapus kapan saja.',
    ),
    (
      'Lokasi',
      'Saat absen, aplikasi membaca lokasimu untuk memastikan kamu berada di '
          'dalam area gedung. Lokasi hanya dipakai untuk pengecekan itu.',
    ),
    (
      'Kamera & data wajah',
      'Absen memakai kamera untuk memverifikasi wajahmu. Data wajah berupa '
          'angka (bukan foto) dan hanya disimpan di HP ini. Data itu tidak '
          'dikirim ke server dan bisa dihapus di menu Profil. Kamu akan diminta '
          'persetujuan lagi sebelum mendaftarkan wajah.',
    ),
    (
      'Data akun',
      'Nama, nomor telepon, poin, dan pesanan layananmu disimpan di server '
          'aplikasi agar fitur poin dan layanan gedung bisa berjalan.',
    ),
    (
      'Pembayaran',
      'Pembayaran layanan di aplikasi memakai mode uji (sandbox). Tidak ada '
          'uang sungguhan yang dipotong.',
    ),
  ];
  static const recentPoints = 'Riwayat poin terbaru';
  static const noTransactions = 'Belum ada riwayat poin.';

  // Tur aplikasi
  static const tourStart = 'Tur aplikasi';
  static const tourSkip = 'Lewati';
  static const tourBack = 'Kembali';
  static const tourNext = 'Lanjut';
  static const tourDone = 'Selesai';
  static const tourPointsTitle = 'Saldo poin kamu';
  static const tourPointsBody =
      'Setiap belanja Rp 1.000 dapat 1 poin. Poin bisa ditukar hadiah.';
  static const tourCheckInTitle = 'Absen 1 ketuk';
  static const tourCheckInBody =
      'Absen masuk di sini. Hanya bisa dari dalam gedung, dan wajahmu '
      'dicek dulu, jadi tidak bisa titip absen.';
  static const tourStreakTitle = 'Streak mingguan';
  static const tourStreakBody =
      'Masuk 5 hari kerja berturut-turut untuk bonus poin. Makin panjang '
      'streak, makin besar bonusnya.';
  static const tourHistoryTitle = 'Riwayat poin';
  static const tourHistoryBody =
      'Semua poin yang masuk dan keluar tercatat di sini.';
  static const tourMenuTitle = 'Menu';
  static const tourMenuBody =
      'Pesan galon, jajan, atau laundry di Layanan. Tukar poin di Hadiah.';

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
  // Pengiriman
  static const deliveryTitle = 'Pengiriman';
  static const deliveryRegular = 'Reguler';
  static const deliveryRegularHint = 'Gratis · pilih jadwal';
  static const deliveryInstant = 'Instan';
  static const deliveryInstantHint = 'Maks. 1 jam setelah lunas';
  static const deliveryInstantFull = 'Sedang penuh, pilih Reguler';
  static const deliveryInstantFree = 'Gratis';
  static const deliverySlotFull = 'Penuh';
  static const deliveryNoFreeSlot = 'Semua jam di hari ini penuh.';
  static const deliveryPickFirst = 'Pilih jadwal pengiriman dulu.';
  static const deliveryFeeLabel = 'Biaya Instan';
  static const deliveryDay = 'Hari';
  static const deliveryHour = 'Jam (WIB)';
  static const deliveryInstantReceipt = 'Instan (maks. 1 jam setelah lunas)';
  static const confirmOrderTitle = 'Konfirmasi pesanan';
  static const confirmOrderBody = 'Bayar pesanan ini? (simulasi)';
  static const cancel = 'Batal';
  static const confirm = 'Ya, bayar';
  static const webOnlyAccount =
      'Aplikasi ini khusus karyawan. Akun HR dan Admin Gedung hanya bisa '
      'dipakai di versi web.';
  static const orderSuccess = 'Pembayaran berhasil. Poin sudah ditambahkan.';
  static const noOrders = 'Belum ada pesanan.';
  static const viewReceipt = 'Lihat struk';
  static const receiptTitle = 'Struk Pembayaran';
  static const orderReceipt = 'Struk Pesanan';
  static const paymentReceipts = 'Riwayat Struk';
  static const laundryDropoffNote =
      'Tinggalkan pakaian di drop-off point (tempat baju) di lantai Anda';

  // Attendance
  static const resetAttendanceDemo = 'Reset Absen (Demo)';
  static const resetAttendance = 'Reset Absen';
  static const resetAttendanceConfirmTitle = 'Reset absen karyawan?';
  static const resetAttendanceConfirmBody =
      'Absen hari ini akan dihapus. Karyawan bisa absen ulang.';
  static const resetAttendanceSuccess = 'Absen berhasil direset.';
  static const attendanceHistory = 'Riwayat Absen';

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
  static const paymentChangeMethod = 'Ganti metode';
  static const paymentTimeLeft = 'Bayar dalam';
  static const paymentTimeUp = 'Waktu bayar habis';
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
  static const employeeFloor = 'Lantai kerja';
  static const floorRequired = 'Pilih lantai karyawan.';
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
  static const voucherDetailTitle = 'Voucher';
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

  // HR: initial password view & in-app password reset
  static const viewInitialPassword = 'Lihat password awal';
  static const initialPasswordTitle = 'Password awal karyawan';
  static const initialPasswordHint =
      'Password ini hanya tersedia selama karyawan belum mengganti password.';
  static const passwordAlreadyChanged = 'Password sudah diganti';
  static const copyPassword = 'Salin password';
  static const resetPassword = 'Reset password';
  static const resetPasswordConfirmTitle = 'Reset password karyawan?';
  static const resetPasswordConfirmBody =
      'Karyawan akan mendapat notifikasi di aplikasi HP untuk segera '
      'mengganti password akunnya.';
  static const resetPasswordRequestedBadge = 'Reset password diminta';
  static const resetPasswordSent =
      'Permintaan reset password dikirim ke aplikasi karyawan.';

  // Mandatory change password
  static const changePasswordTitle = 'Buat Password Baru';
  static const changePasswordFirstLoginBody =
      'Anda masuk menggunakan password awal. Demi keamanan, wajib ganti '
      'password sebelum melanjutkan.';
  static const changePasswordResetBody =
      'HR meminta Anda mereset password akun ini. Silakan buat password baru '
      'untuk melanjutkan.';
  static const newPassword = 'Password baru';
  static const confirmNewPassword = 'Konfirmasi password baru';
  static const passwordTooShort = 'Password minimal 6 karakter.';
  static const passwordMismatch = 'Konfirmasi password tidak cocok.';
  static const saveNewPassword = 'Simpan password baru';
  static const passwordChangedSuccess = 'Password berhasil diperbarui.';

  // Admin: points adjustment
  static const adminPointsSubtitle =
      'Tambah, kurangi, atau atur poin karyawan di gedung ini.';
  static const searchEmployeeHint = 'Cari nama, email, nomor, atau perusahaan';
  static const adjustPoints = 'Atur poin';
  static const adjustPointsTitle = 'Atur Poin Karyawan';
  static const currentPoints = 'Poin saat ini';
  static const modeAdd = 'Tambah';
  static const modeSubtract = 'Kurangi';
  static const modeSet = 'Set Poin';
  static const pointsAmountLabel = 'Jumlah poin';
  static const targetPointsLabel = 'Target saldo poin';
  static const pointsReasonLabel = 'Alasan';
  static const customReasonLabel = 'Tulis alasan lainnya';
  static const customReasonRequired = 'Alasan lainnya wajib diisi.';
  static const invalidPointsAmount = 'Masukkan angka poin yang valid.';
  static const pointsResultPreview = 'Saldo setelah diubah';
  static const pointsAdjusted = 'Poin karyawan berhasil diperbarui.';

  // Profile edit & security
  static const editProfile = 'Edit profil';
  static const editProfileTitle = 'Edit Profil';
  static const phone = 'No. HP';
  static const phoneHint = 'Contoh: 081234567890';
  static const avatarUrl = 'Link foto profil (URL)';
  static const avatarUrlHint = 'https://contoh.com/foto.jpg';
  static const invalidAvatarUrl =
      'Link foto profil harus diawali http:// atau https://.';
  static const notSet = 'Belum diisi';
  static const profileUpdated = 'Profil berhasil diperbarui.';
  static const changePasswordAction = 'Ganti password';
  static const securitySection = 'Keamanan';
}
