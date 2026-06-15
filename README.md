# Hayır Takip 🤲

Modern, cross-platform bağış ve proje yönetim sistemi. Next.js App Router + TypeScript + Firebase (Auth/Firestore) + PWA.

## Özellikler

- Google ile giriş/çıkış (`[Firebase Auth](src/lib/firebase.ts)`)
- Proje yönetimi (yardım projeleri oluşturma, takip etme, tamamlama)
- Bağışçı/rehber yönetimi (kişi ekleme, düzenleme, silme)
- Bağış takibi (bağış ekleme, düzenleme, durum yönetimi)
- Gecikmiş bağış uyarıları ve hatırlatmalar
- WhatsApp entegrasyonu (mesaj gönderme, zamanlama)
- Proje istatistikleri ve raporlama
- Light/Dark tema desteği
- PWA kurulum desteği
- Mobil öncelikli responsive tasarım

## Teknoloji

- Next.js 16 (App Router)
- TypeScript
- Tailwind CSS v4
- Framer Motion
- Firebase Firestore + Auth + Storage

## Lokal Kurulum

1. Bağımlılıkları kur:

```bash
npm install
```

2. Ortam değişkenlerini hazırla:

- `[.env.example](.env.example)` dosyasını `[.env.local](.env.local)` olarak kopyala.
- Firebase Console'dan gerçek değerleri doldur.

3. Geliştirme sunucusunu başlat (port **3748**):

```bash
npm run dev
```

veya

```bash
hayir-takip-baslat.bat
```

4. Tarayıcıda aç:

- `http://localhost:3748`

## Firebase Kurulumu

1. Firebase projesi oluştur.
2. Authentication > Sign-in method > Google sağlayıcısını aç.
3. Firestore Database oluştur (production mode önerilir).
4. Storage oluştur (dosya yükleme için).
5. Kuralları `[firestore.rules](firestore.rules)` ve `[storage.rules](storage.rules)` ile güncelle.
6. Firebase Web App oluşturup env değerlerini al.

### Firestore Veri Modeli

- `users/{uid}`
- `users/{uid}/projects/{projectId}`
  - `name: string`
  - `description: string`
  - `targetAmount: number`
  - `status: 'aktif' | 'tamamlandi' | 'iptal'`
  - `createdAt, updatedAt: serverTimestamp`
- `users/{uid}/contacts/{contactId}`
  - `firstName: string`
  - `lastName: string`
  - `phone: string`
  - `email: string`
  - `referredById: string`
  - `createdAt, updatedAt: serverTimestamp`
- `users/{uid}/donations/{donationId}`
  - `projectId: string`
  - `donorId: string`
  - `amount: number`
  - `status: 'soz_verildi' | 'banka_ulasti' | 'iptal'`
  - `promisedDate: string (YYYY-MM-DD)`
  - `receivedDate: string (YYYY-MM-DD)`
  - `createdAt, updatedAt: serverTimestamp`
- `users/{uid}/scheduledMessages/{messageId}`
  - `projectId: string`
  - `message: string`
  - `scheduledDate: string (YYYY-MM-DD)`
  - `status: 'pending' | 'sent'`
  - `createdAt, updatedAt: serverTimestamp`

## PWA

- Manifest: `[src/app/manifest.ts](src/app/manifest.ts)`
- Service worker: `[public/sw.js](public/sw.js)`
- Iconlar: `[public/icons](public/icons)`

> Not: Bu repoda ikonlar SVG placeholder’dır. İsterseniz CI/CD veya build adımında PNG (`192x192`, `512x512`, `maskable`, `apple-touch-icon`) çıktısı üretip manifest’e ekleyebilirsiniz.

## Arka Plan Bildirimleri (Spark Plan Uyumlu)

Bu repo, Firebase Functions kullanmadan Spark plan üzerinde arka plan bildirimi gönderecek şekilde güncellendi.

Bileşenler:

- Admin SDK init: `[src/lib/firebase-admin.ts](src/lib/firebase-admin.ts)`
- Cron endpoint: `[POST /api/cron/send-notifications](src/app/api/cron/send-notifications/route.ts)`
- GitHub cron job: `[.github/workflows/notify-cron.yml](.github/workflows/notify-cron.yml)`

Akış:

1. GitHub Actions her 5 dakikada bir cron endpoint'ini çağırır.
2. Endpoint `users/{uid}/donations` ve `users/{uid}/fcmTokens` verilerini okur.
3. Gecikmiş bağışlar için hatırlatma bildirimleri üretir.
4. `users/{uid}/notificationLogs/{eventId}` ile idempotent rezervasyon yapar.
5. FCM ile push gönderir, geçersiz tokenları temizler.

Neden 5 dakika?

- GitHub Actions minimum 5 dakikalık cron destekler.
- Endpoint içinde `CRON_LOOKBACK_MINUTES` (varsayılan 6) ile geçmiş dakika penceresi tarandığı için kaçan dakikalar yakalanır.

Gerekli ENV (Vercel):

- `NEXT_PUBLIC_FIREBASE_API_KEY`
- `NEXT_PUBLIC_FIREBASE_AUTH_DOMAIN`
- `NEXT_PUBLIC_FIREBASE_PROJECT_ID`
- `NEXT_PUBLIC_FIREBASE_STORAGE_BUCKET`
- `NEXT_PUBLIC_FIREBASE_MESSAGING_SENDER_ID`
- `NEXT_PUBLIC_FIREBASE_APP_ID`
- `NEXT_PUBLIC_FIREBASE_VAPID_KEY`
- `CRON_SECRET` (zorunlu, endpoint koruması)
- `CRON_LOOKBACK_MINUTES` (opsiyonel, öneri: `6`)
- `FIREBASE_SERVICE_ACCOUNT_JSON` (zorunlu, Firebase service account JSON string)
- `FIREBASE_PROJECT_ID` (opsiyonel, override için)

Gerekli GitHub Secrets:

- `APP_BASE_URL` (ör. `https://senin-vercel-domainin.vercel.app`)
- `CRON_SECRET` (Vercel'dekiyle aynı değer)

Notlar:

- Tarayıcıdan token alımı için `NEXT_PUBLIC_FIREBASE_VAPID_KEY` zorunludur.
- Web push'in cihazda görünmesi için bildirim izni açık olmalıdır.

## Build / Production

```bash
npm run lint
npm run build
npm run start
```

## Vercel Deploy

1. Repoyu GitHub’a push et.
2. Vercel’de “New Project” ile repo bağla.
3. Environment Variables bölümüne `[.env.local](.env.local)` içeriğini ve sunucu değişkenlerini ekle:
    - `NEXT_PUBLIC_FIREBASE_API_KEY`
    - `NEXT_PUBLIC_FIREBASE_AUTH_DOMAIN`
    - `NEXT_PUBLIC_FIREBASE_PROJECT_ID`
    - `NEXT_PUBLIC_FIREBASE_STORAGE_BUCKET`
    - `NEXT_PUBLIC_FIREBASE_MESSAGING_SENDER_ID`
    - `NEXT_PUBLIC_FIREBASE_APP_ID`
    - `NEXT_PUBLIC_FIREBASE_VAPID_KEY`
    - `CRON_SECRET`
    - `CRON_LOOKBACK_MINUTES`
    - `FIREBASE_SERVICE_ACCOUNT_JSON`
    - `FIREBASE_PROJECT_ID`
4. Deploy et.
5. GitHub repo secret’larına `APP_BASE_URL` ve `CRON_SECRET` ekle.
6. Her push sonrası Vercel CI/CD ve cron workflow otomatik tetiklenir.

## Firestore Rule Testleri

- Senaryolar: `[docs/firestore-rules-tests.md](docs/firestore-rules-tests.md)`

## Kabul Kriteri Kontrol Listesi

- [x] Google login/logout
- [x] Kullanıcı izolasyonu (rules)
- [x] Proje oluşturma/düzenleme/silme
- [x] Bağışçı/rehber yönetimi
- [x] Bağış ekleme/düzenleme/silme
- [x] Gecikmiş bağış uyarıları
- [x] WhatsApp entegrasyonu
- [x] Proje tamamlama akışı
- [x] İstatistik kartları
- [x] PWA install butonu (destekli cihazlarda)
- [x] Mobil öncelikli responsive tasarım

---

## Kumbara Takip ve GIS Saha Operasyonu

Bu repo artık dernek/vakıf bağış kumbaraları için Google bağımsız bir GIS ve saha operasyon mimarisi iskeleti de içerir.

### Yeni Çıktılar

- Kurumsal sistem mimarisi, modüller, ER diagram, API tasarımı, rota yaklaşımı ve deployment planı: [`docs/kumbara-platform-architecture.md`](docs/kumbara-platform-architecture.md)
- Supabase + PostgreSQL + PostGIS migration dosyası: [`supabase/migrations/202606150001_kumbara_platform.sql`](supabase/migrations/202606150001_kumbara_platform.sql)
- Web harita operasyon ekranı prototipi: [`src/app/kumbara/page.tsx`](src/app/kumbara/page.tsx)
- Ortak domain tipleri ve görev planlama use-case iskeleti: [`src/features/kumbara`](src/features/kumbara)
- Expo mobil offline saha senkronizasyon iskeleti: [`apps/mobile/src/features/field-ops/offlineSync.ts`](apps/mobile/src/features/field-ops/offlineSync.ts)

### Harita ve Rota Prensipleri

- Google Maps kullanılmaz; MapLibre GL JS + OpenStreetMap tile kaynakları hedeflenir.
- Türkiye adres araması Nominatim/Pelias, rota optimizasyonu OSRM/GraphHopper adapter katmanlarıyla soyutlanır.
- Büyük veri için PostGIS spatial index, viewport bazlı GeoJSON, clustering, heatmap ve layer filtreleri kullanılır.
- Mobil saha uygulaması offline-first çalışır ve internet geldiğinde idempotent `clientEventId` ile senkronize olur.
