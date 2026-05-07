# 🛒 Fake Store App - Mini Project Mobile Computing

Aplikasi **Fake Store App** adalah sebuah purwarupa platform *e-commerce* berbasis mobile yang dibangun menggunakan **Flutter**. Aplikasi ini mengintegrasikan data dinamis dari REST API publik dan pengelolaan basis data lokal menggunakan SQLite untuk fitur *Wishlist*. 

Proyek dengan nama direktori `flutter_application_2` ini dibuat untuk memenuhi tugas **Mini Project - Mata Kuliah Praktek Komputasi Bergerak**.

## 👤 Identitas Pengembang
- **Nama** : Dien Putri Alexa
- **NIM** : 224443028
- **Program Studi** : Teknik Otomasi Manufaktur dan Mekatronika
- **Institusi** : Politeknik Manufaktur Bandung

---

## ✨ Fitur Utama (Sesuai Rubrik)

### 1. Splash Screen
* Tampilan transisi selama 3 detik sebelum masuk ke halaman utama.
* Latar belakang biru solid dengan logo keranjang belanja dan nama aplikasi yang responsif di tengah layar.

### 2. Integrasi REST API (Home Screen)
* Menampilkan katalog produk secara *real-time* dengan memanggil data dari [Fakestoreapi.com](https://fakestoreapi.com).
* **Live Search**: Fitur pencarian pintar untuk memfilter produk berdasarkan nama secara langsung.

### 3. Detail Produk
* Transisi antar halaman (*Data Passing*) yang menampilkan informasi mendalam mengenai produk (gambar ukuran penuh, harga, dan deskripsi).

### 4. Manajemen Database Lokal (Wishlist - CRUD)
* **Create**: Menyimpan produk favorit ke dalam basis data lokal SQLite (baik lewat ikon hati di katalog maupun ketik manual).
* **Read**: Menampilkan daftar *wishlist* yang tersimpan permanen di memori perangkat.
* **Update**: Tombol edit untuk mengubah nama, harga, deskripsi, dan gambar produk.
* **Delete**: Tombol hapus untuk menyingkirkan data dari *database*.
* **Validation**: Verifikasi isian data (memunculkan peringatan merah jika *field* dikosongkan).
* **Search**: Pencarian khusus untuk data lokal di halaman Wishlist.

### 5. Profil Mahasiswa
* Desain antarmuka rapi yang menampilkan identitas pengembang.
* **Message Box**: Fitur pop-up dialog interaktif saat nama diklik.
* **Smart Profile Photo**: Fitur ganti foto profil dengan kemampuan otomatis (*auto-convert*) mendeteksi dan mengubah tautan Google Drive menjadi *direct link*.

---

## 🛠️ Library & Dependencies
Berdasarkan konfigurasi pada `pubspec.yaml`, proyek ini bergantung pada:
* `flutter`: SDK Utama
* `sqflite` (^2.3.0) & `sqflite_common_ffi`: Mesin *database* lokal (termasuk dukungan untuk OS Desktop selama masa *development*).
* `path` (^1.8.3): Utilitas direktori *file*.
* `http` (^1.1.0): Klien untuk melakukan permintaan *network/REST API*.
* `shared_preferences` (^2.2.3): Penyimpanan *key-value* lokal.
* `url_launcher` & `image_picker`: Dukungan utilitas ekstra.

---

## 📂 Struktur Direktori Proyek

```text
flutter_application_2/
├── android/        # File konfigurasi sistem Android (termasuk build.gradle)
├── ios/            # File konfigurasi sistem iOS
├── lib/            
│   └── main.dart   # KODE SUMBER UTAMA (Berisi UI, Model, DB Helper, & API Request)
├── build/          # Folder hasil kompilasi aplikasi (seperti .apk)
├── pubspec.yaml    # Daftar library dan pengaturan environment proyek
└── README.md       # Dokumentasi proyek (File ini)