# Kumbara Takip ve Saha Operasyon Yönetim Sistemi

## 1. Hedef Mimari

Bu tasarım Türkiye'de faaliyet gösteren dernek/vakıflar için firmalara bırakılan bağış kumbaralarının konum bazlı takibi, periyodik değişimi, saha operasyonu, rota optimizasyonu ve raporlamasını kapsar.

### Teknoloji Kararları

| Katman | Teknoloji | Not |
| --- | --- | --- |
| Web | Next.js App Router, TypeScript, TailwindCSS, Shadcn UI | Harita ana ekran olacak şekilde feature-based yapı |
| Mobil | React Native, Expo, TypeScript | Offline-first saha operasyonu |
| Backend | Supabase Auth, PostgreSQL, PostGIS, Storage, Realtime | RLS, audit log, soft delete ve migration zorunlu |
| Harita | MapLibre GL JS, OpenStreetMap vector/raster tiles | Google Maps/API bağımlılığı yok |
| Geocoding | Nominatim / self-hosted Pelias opsiyonu | Türkiye il/ilçe/mahalle/sokak/kapı no araması |
| Routing | OSRM veya GraphHopper | Çok duraklı rota ve günlük görev optimizasyonu |

## 2. Clean Architecture Katmanları

```text
src/features/kumbara
├── domain          # Entity, value object, domain rules
├── application     # Use case, DTO, service contracts
├── infrastructure  # Supabase repository, OSRM adapter, Nominatim adapter
└── presentation    # React components, hooks, map panels
```

Mobil uygulama aynı domain DTO'larını ve API sözleşmelerini paylaşır. Web tarafında Server Actions + TanStack Query; mobilde offline queue + background sync kullanılır.

## 3. Ana Modüller

- **Firma Yönetimi:** firma, yetkili, adres, koordinat, etiket, belge, fotoğraf, özel alan.
- **Kumbara Yönetimi:** QR/barkod, yerleştirme, değişim periyodu, durum, bağış ve işlem geçmişi.
- **Harita Yönetimi:** cluster, layer switcher, heatmap, hover kartı, sağ detay paneli.
- **Görev Planlama:** bugün/bu hafta/bu ay/geciken kumbaraları bulma, 30-50 noktalık günlük iş paketi oluşturma.
- **Rota Optimizasyonu:** OSRM trip/table veya GraphHopper route optimization adapter.
- **Saha Mobil:** görev listesi, firma detayı, fotoğraf, not, imza, offline senkronizasyon.
- **Raporlama:** ilçe/mahalle dağılımı, ekip performansı, bağış/toplama grafikleri, heatmap metrikleri.
- **Yetkilendirme:** Supabase Auth + kurum bazlı tenant izolasyonu + rol tabanlı RLS.

## 4. ER Diagram

```mermaid
erDiagram
  organizations ||--o{ profiles : owns
  organizations ||--o{ firms : manages
  organizations ||--o{ collection_boxes : owns
  organizations ||--o{ field_teams : owns
  firms ||--o{ collection_boxes : has
  firms ||--o{ visits : receives
  collection_boxes ||--o{ box_events : logs
  field_teams ||--o{ team_members : includes
  field_teams ||--o{ route_plans : assigned
  route_plans ||--o{ route_stops : contains
  route_stops }o--|| firms : targets
  route_stops }o--o| collection_boxes : services
  visits }o--|| firms : for
  visits }o--o| collection_boxes : changes
  dynamic_field_definitions ||--o{ dynamic_field_values : defines
  files }o--o| firms : attaches
  files }o--o| collection_boxes : attaches
```

## 5. Harita Deneyimi

### Zoom Seviyeleri

- Düşük zoom: ilçe ve mahalle etiketleri, yoğunluk cluster değerleri.
- Orta zoom: sokak isimleri, rota çizgileri, görev kümeleri.
- Yakın zoom: bina numarası, firma adı, kumbara ikonu, işlem durumu.

### Katmanlar

Kullanıcı şu katmanları açıp kapatabilir: firma isimleri, kumbara konumları, toplanacak kumbaralar, geciken kumbaralar, ekip konumları, toplama rotaları, ısı haritası, ilçe sınırları, mahalleler, son işlemler, fotoğraflı noktalar.

### Durum Renkleri

| Renk | Durum |
| --- | --- |
| Mavi | Yeni yerleştirildi |
| Sarı | Bu ay değişecek |
| Turuncu | Bu hafta değişecek |
| Kırmızı | Gecikmiş |
| Yeşil | Toplandı |
| Mor | Sorunlu |
| Gri | Pasif |

## 6. API Tasarımı

| Endpoint/Action | Amaç |
| --- | --- |
| `createFirm(dto)` | Firma, adres ve PostGIS konumu oluşturur |
| `searchFirms(query, filters)` | firma adı, yetkili, telefon, adres, kumbara no arar |
| `getMapPoints(bounds, zoom, filters)` | viewport bazlı cluster/point GeoJSON döndürür |
| `getFirmPanel(firmId)` | sağ panel sekmeleri için detaylı veri döndürür |
| `createBox(dto)` | kumbara oluşturur ve firmaya bağlar |
| `markBoxCollected(dto)` | eski kumbarayı aldı işlem kaydı |
| `markBoxPlaced(dto)` | yeni kumbara bıraktı işlem kaydı |
| `planDailyTasks(date, teamId)` | 30-50 yakın adresi günlük göreve dönüştürür |
| `optimizeRoute(routePlanId)` | OSRM/GraphHopper ile sıralı rota üretir |
| `syncOfflineEvents(events)` | mobil offline işlem kuyruğunu idempotent işler |

## 7. Rota Optimizasyonu Yaklaşımı

1. Tarih aralığına göre değişmesi gereken ve geciken kumbaralar bulunur.
2. PostGIS `ST_ClusterDBSCAN` veya grid tabanlı yakınlık kümesi ile lokasyonlar gruplanır.
3. Kümeler günlük 30-50 durak sınırına göre route plan olarak yazılır.
4. OSRM `table` matrisi ile süre/mesafe hesaplanır.
5. Nearest-neighbor + 2-opt ile hızlı sıralama yapılır; büyük senaryoda GraphHopper VRP kullanılır.
6. Haritada `1 → 2 → 3 → 4` sıra numarası ve polyline çizilir.

## 8. Offline Mobil Senkronizasyon

- SQLite/Expo SQLite lokal görev ve firma cache'i.
- Fotoğraflar cihazda dosya kuyruğunda tutulur.
- İşlemler `client_event_id` ile idempotent gönderilir.
- İnternet geldiğinde önce dosyalar Storage'a, sonra transaction kayıtları Supabase'e yazılır.
- Çakışmalarda sunucu `updated_at` ve audit log ile son güvenilir operasyonu korur.

## 9. Deployment Planı

1. Supabase projesinde PostGIS extension açılır ve migration çalıştırılır.
2. Storage bucket'ları: `firm-files`, `box-photos`, `visit-signatures`.
3. Vercel web deploy: Next.js app + environment variables.
4. Expo EAS: Android/iOS build, push notification credentials.
5. OSRM self-host: Türkiye OSM PBF üzerinden Docker tabanlı servis.
6. Nominatim/Pelias self-host opsiyonu: yoğun kullanımda public servis limitlerine takılmamak için.
7. Observability: Supabase logs, Vercel analytics, Sentry, audit dashboard.
