# İş Defteri (Web • macOS • Windows)

Saha ve vinç kiralama iş kayıtlarını tutmak için tasarlanmış, **sade, büyük yazılı, kolay kullanımlı** iş takip ve defter uygulaması.

> **Not:** Bu depo kişisel veya kurumsal hiçbir gerçek veri içermez; başlangıçta yalnızca 5 adet hayali örnek kayıtla açılır.

## Özellikler

- **14 Sütunlu İş Kaydı**: Tarih, Firma, Yetkili, Çalışma Semti, Vinç, Başlangıç, Bitiş, Çalışma Süresi, Fiyat, Alınan Ödeme, Masraf, Yapılan Ödeme, Çalışan, Açıklama.
- **Otomatik Hesaplamalar**:
  - Başlangıç ve bitiş saatinden **Çalışma Süresi** otomatik hesaplanır (gece yarısını geçen işler dahil) ve istenirse elle düzenlenebilir.
  - Sayı alanlarına yazarken otomatik binlik noktalama (`1.000`, `10.000`, `1.000.000`) uygulanır.
  - Üst özet kartlarında iş sayısı, toplam fiyat, toplam masraf, alınan/yapılan ödemeler ve net kalan anlık hesaplanır.
- **Excel İçe / Dışa Aktarma (Çevrimdışı)**:
  - Mevcut `.xlsx` dosyalarını içe aktarır.
  - 1A–1N arası kırmızı kalın başlıklı, alternatif mavi satırlı ve alt toplamlı `.xlsx` dosyası oluşturur.
- **Masaüstü + Mobil Uyumlu**:
  - Bilgisayarda tam 14 sütunlu tablo, telefonda dokunmatik kart görünümü ve sade form arayüzü.
  - Yazı boyutu büyütme / küçültme (`A− / A＋`) ve yazdırma desteği.
- **Çoklu Cihaz Canlı Senkronizasyon (İsteğe Bağlı)**:
  - `web/bulut_ayarlari.js` içine kendi Firebase Realtime Database adresinizi ekleyerek birden fazla bilgisayar ve telefondan aynı anda canlı kullanabilir, sağ altta o an aktif kişileri görebilirsiniz.

## Klasör Yapısı

```text
├── web/                  # Tarayıcı / hosting sürümü (statik HTML + JS)
│   ├── index.html
│   ├── bulut_ayarlari.js # İsteğe bağlı Firebase Realtime Database ayarı
│   ├── baslangic_verileri.js
│   ├── logo.svg
│   └── .htaccess
├── mac/                  # Yerel macOS WKWebView uygulaması (Swift)
│   ├── main.swift
│   └── build_mac.sh
└── windows/              # Kurulumsuz Windows başlatıcıları (PowerShell + Edge/Chrome)
    ├── İş Defteri.vbs
    ├── İş Defteri Başlat.bat
    ├── Masaüstüne Kısayol Oluştur.vbs
    └── app/server.ps1
```

## Kurulum ve Çalıştırma

### 1. Web / Hosting
`web/` klasörünü doğrudan herhangi bir statik web sunucusuna (cPanel, Plesk, GitHub Pages, Netlify, Cloudflare Pages) yükleyebilirsiniz. Yerelde denemek için `web/index.html` dosyasını tarayıcıda açmanız yeterlidir.

### 2. macOS Uygulaması Derleme
Xcode Command Line Tools yüklü bir Mac'te:
```bash
chmod +x mac/build_mac.sh
./mac/build_mac.sh
```
Derlenen uygulama `dist/İş Defteri.app` altında oluşturulur (Apple Silicon ve Intel uyumlu universal ikili).

### 3. Windows
Ekstra kurulum (Python, Node.js vb.) gerekmez. `windows/İş Defteri.vbs` dosyasına çift tıklayarak açabilirsiniz. Masaüstüne kısayol eklemek için `windows/Masaüstüne Kısayol Oluştur.vbs` dosyasını bir kez çalıştırmanız yeterlidir.

## Canlı Çoklu PC Senkronizasyonu (Firebase)

1. [Firebase Console](https://console.firebase.google.com) üzerinden ücretsiz bir **Realtime Database** oluşturun.
2. `web/bulut_ayarlari.js` dosyasındaki `databaseURL` alanına kendi veritabanı adresinizi yazın:
   ```js
   window.BULUT_AYARI = {
     databaseURL: "https://proje-adiniz-default-rtdb.europe-west1.firebasedatabase.app",
     odaKodu: "is_defteri"
   };
   ```
3. `databaseURL` boş bırakıldığında uygulama tamamen yerel/çevrimdışı olarak çalışmaya devam eder.

## Lisans

[MIT](LICENSE)
