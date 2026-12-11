# ⚓ Amiral Battı (Taktiksel Deniz Savaşı)

Flutter ile geliştirilmiş; stratejik **Mana Sistemi**, **6 Özel Yetenek**, **Gemi Pasifleri**, **Doğal Engelli Harita Temaları** ve **Yerel 2 Oyunculu (Hotseat)** desteği sunan çok platformlu Amiral Battı oyunu.

---

## 🌟 Öne Çıkan Özellikler

- **🎮 Oyun Modları**:
  - **🤖 Bota Karşı (Tek Oyunculu)**: Taktiksel yapay zekaya karşı mücadele.
  - **👥 Aynı Cihazda Sırayla (Local PvP / Hotseat)**: Tek cihazda sırayla 2 oyunculu maç ve akıllı gizlilik perdesi.

- **🗺️ Harita Boyutları & Temalar**:
  - **Boyutlar**: `8×8 Hızlı`, `10×10 Standart`, `12×12 Epik`.
  - **Temalar**: 🌊 Açık Okyanus, 🧊 Kutup & Buzullar, 🏝️ Takımada, 🪨 Fırtınalı Kayalıklar (çözülebilirlik garantili engel üretimi).

- **🚢 Donanma & Gemi Pasifleri**:
  - **Uçak Gemisi (5)** — *Son Direniş Zırhı*: Filoda ≤3 canlı gemi kaldığında her bloğu 2 vuruşa dayanır.
  - **Kruvazör (4)** — *Ayna Gövde*: Vurulan parçası rakip koordinata anında misilleme ateşi açar.
  - **Muhrip (3)** — *Hayalet Kamuflaj*: Battığında düşmana bildirim vermez, enkazı gizli kalır.
  - **Denizaltı (3)** — *Derin Dalış*: 3×3 Bomba alan hasarından etkilenmez.
  - **Devriye Botu (2)** — *Dinamik Devriye*: Her tur rotası boyunca 1 kare kayar; ilk isabette motoru kilitlenir.
  - **L-Hücumbot (4, L-Şekilli)** — *Zincirleme İnfilak*: Batırıldığında komşu karelere şarapnel hasarı verir.

- **💧 Mana Sistemi & 6 Taktiksel Yetenek**:
  - **💣 Bomba (4 Mana, `1`)**: 3×3 alanda yaylım ateşi.
  - **📡 Radar (2 Mana, `2`)**: 3×3 alanı hasarsız tarar.
  - **☢️ Nükleer (6 Mana, `3`)**: İsabet ettiği gemiyi tek atışta batırır.
  - **🧭 Enkaz Keşfi (3 Mana, `4`)**: Batmış gemi enkazı merkezli 5×5 alanı tarar.
  - **🛡️ EMP Kalkan (3 Mana, `5`)**: Kendi filonda 2×2 alanı korur; isabeti engeller ve rakipten 2 Mana çalar.
  - **🔄 Taktiksel Manevra (4 Mana, `6`)**: Hasarsız bir gemini rotasında 1 kare kaydırır.
  - **⚡ Overcharge (Aşırı Yük)**: Art arda 3 isabet sonrası 4. atışta `+` desenli alan patlaması.

- **📓 Kareli Defter Arayüzü & 4 Ekran**:
  - **Ana Menü (Defter Kapağı)**, **Savaş & Kurulum Ekranı**, **📓 Seyir Defteri (Skor & Maç Geçmişi)** ve **📖 Kaptan El Kitabı (Gemiler, Yetenekler & Kurallar)**.
  - Prosedürel kurşun kalemle gemi karalama animasyonu (`CustomPainter`), kırmızı kalemle isabet çizimi ve Türkçe destekli el yazısı tipografisi (`Caveat` & `Patrick Hand`).
  - **💾 Gömülü SQLite Veritabanı (`sqflite` + `sqflite_common_ffi`)**: Her biten maç otomatik olarak yerel `battleship_logbook.db` dosyasına kaydedilir (Docker, sunucu veya internet bağlantısı gerektirmez; Web'de bellek içi yedek katman devreye girer).
  - Masaüstü (Windows / Web) 3 panelli düzen, mobil (Android / iOS) 3 sekmeli düzen, klavye kısayolları (`1`–`6`, `R`, `Esc`) ve `audioplayers` ile prosedürel ses efektleri.

---

## 📁 Proje Yapısı

```text
lib/
├── main.dart                     # Uygulama giriş noktası
├── core/
│   ├── constants.dart            # Harita boyutları, temalar, yetenekler, filo şablonları
│   ├── ship.dart                 # Gemi modeli, koordinat üretimi ve pasif durumları
│   ├── board.dart                # Tahta kuralları, atış/alan çözümleme ve devriye hareketi
│   ├── terrain_generator.dart    # Çözülebilirlik garantili engel üretici
│   └── game_engine.dart          # Tur akışı, mana, kombo (Overcharge), AI ve yetenek motoru
├── data/
│   ├── match_record.dart             # Maç kaydı ve özet istatistik (MatchStats) modelleri
│   └── match_history_repository.dart # Gömülü SQLite (sqflite/FFI) + Web bellek içi yedek deposu
├── services/
│   └── sound_manager.dart            # Prosedürel ses efektleri yöneticisi
├── view_models/
│   └── game_view_model.dart          # UI durumu, hotseat akışı ve otomatik maç kaydı
└── ui/
    ├── theme/notebook_theme.dart     # Kareli defter renk paleti ve el yazısı tipografisi
    ├── painters/                     # Kareli kağıt, kurşun kalem ve el çizimi karalama painter'ları
    ├── screens/                      # battleship_screen, logbook_screen, handbook_screen
    └── widgets/                      # header_bar, hud_bar, modals, pencil_draw_overlay, shot_stroke_overlay, tactical_grid ...
```

---

## 🚀 Kurulum ve Başka Bir Cihazda Çalıştırma (Sunum Hazırlığı)

Ön koşul: Flutter SDK (`>= 3.13.5` Dart SDK). **Docker, harici veritabanı sunucusu veya internet bağlantısı gerekmez** — SQLite veritabanı (`battleship_logbook.db`) uygulama ilk açıldığında cihazda otomatik oluşturulur.

```bash
# 1. Repoyu klonlayın ve klasöre girin
git clone https://github.com/HsHappy/Battleship.git
cd Battleship

# 2. Bağımlılıkları yükleyin
flutter pub get

# 3. Uygulamayı çalıştırın (Windows, macOS, Linux, Android, iOS veya Chrome)
flutter run
```

> **Windows Notu:** Windows'ta masaüstü eklentileri için geliştirici modu (symlink desteği) kapalıysa Ayarlar → Geliştiriciler için (`start ms-settings:developers`) üzerinden Geliştirici Modunu bir kez açmanız yeterlidir.

---

## 🧪 Analiz ve Testler

```bash
# Statik kod analizi
flutter analyze

# Birim ve widget testleri
flutter test
```
