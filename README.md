# 5G Haberleşme Takip Uygulaması

Bu proje, Flutter ve Dart kullanılarak geliştirilmiş bir mobil uygulamadır. 
Uygulama, 5G haberleşme kapsamında cihazın bağlantı bilgilerini görüntülemeyi amaçlamaktadır.

## Uygulama Özellikleri

- Operatör bilgisi görüntüleme
- Bağlantı türü (Wi-Fi / Mobil veri)
- Ağ nesli (4G / 5G vb.)
- Sinyal kalitesi (platforma bağlı)
- Cihazın anlık konum bilgisi
- Son güncelleme zamanı

## Kullanılan Teknolojiler

- Flutter
- Dart
- Geolocator
- Connectivity Plus

## Geliştirme Ortamı

- macOS işletim sistemi
- Visual Studio Code
- Android Emulator

## Notlar

- Bazı bilgiler (operatör, sinyal kalitesi) emülatörde tam olarak alınamayabilir.
- Bu veriler gerçek cihazlarda daha doğru şekilde görüntülenmektedir.
- Web platformunda bazı izinler desteklenmemektedir.

## Çalıştırma

Projeyi çalıştırmak için:

```bash
flutter pub get
flutter run
