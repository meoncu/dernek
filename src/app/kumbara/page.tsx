import { buildRouteStops, selectDailyTaskCandidates } from '@/features/kumbara/application/planning';
import { boxStatusColor, type MapLayerKey } from '@/features/kumbara/domain/types';
import { mockFirmPoints } from '@/features/kumbara/infrastructure/mockData';

const layers: Array<{ key: MapLayerKey; label: string }> = [
  { key: 'firm_names', label: 'Firma İsimleri' },
  { key: 'boxes', label: 'Kumbara Konumları' },
  { key: 'due_boxes', label: 'Toplanacak Kumbaralar' },
  { key: 'overdue_boxes', label: 'Geciken Kumbaralar' },
  { key: 'teams', label: 'Ekip Konumları' },
  { key: 'routes', label: 'Toplama Rotaları' },
  { key: 'heatmap', label: 'Isı Haritası' },
  { key: 'districts', label: 'İlçe Sınırları' },
  { key: 'neighborhoods', label: 'Mahalleler' },
  { key: 'recent_events', label: 'Son İşlemler' },
  { key: 'photo_points', label: 'Fotoğraflı Noktalar' },
];

const dailyCandidates = selectDailyTaskCandidates(mockFirmPoints, 50);
const routeStops = buildRouteStops(dailyCandidates);

export default function KumbaraOperationsPage() {
  const overdueCount = mockFirmPoints.filter((point) => point.status === 'overdue').length;
  const dueSoonCount = mockFirmPoints.filter((point) => point.status === 'due_this_week' || point.status === 'due_this_month').length;

  return (
    <main className="min-h-screen bg-slate-950 text-white">
      <section className="grid min-h-screen grid-cols-1 lg:grid-cols-[320px_1fr_420px]">
        <aside className="border-b border-white/10 bg-slate-900/95 p-5 lg:border-b-0 lg:border-r">
          <p className="text-xs font-semibold uppercase tracking-[0.28em] text-cyan-300">Kumbara GIS</p>
          <h1 className="mt-3 text-2xl font-bold">Saha Operasyon Yönetimi</h1>
          <p className="mt-2 text-sm text-slate-300">
            MapLibre, OpenStreetMap, Supabase ve PostGIS tabanlı Google bağımsız kurumsal takip ekranı.
          </p>

          <div className="mt-6 grid grid-cols-2 gap-3">
            <Metric label="Firma" value="50K+" />
            <Metric label="Kumbara" value="100K+" />
            <Metric label="Geciken" value={String(overdueCount)} tone="danger" />
            <Metric label="Yaklaşan" value={String(dueSoonCount)} tone="warning" />
          </div>

          <h2 className="mt-8 text-sm font-semibold text-slate-200">Katmanlar</h2>
          <div className="mt-3 space-y-2">
            {layers.map((layer, index) => (
              <label key={layer.key} className="flex items-center justify-between rounded-2xl bg-white/5 px-3 py-2 text-sm">
                <span>{layer.label}</span>
                <input type="checkbox" defaultChecked={index < 7} className="h-4 w-4 accent-cyan-400" />
              </label>
            ))}
          </div>
        </aside>

        <section className="relative min-h-[620px] overflow-hidden bg-[radial-gradient(circle_at_top,#155e75_0%,#0f172a_38%,#020617_100%)]">
          <div className="absolute inset-0 opacity-30 [background-image:linear-gradient(rgba(255,255,255,.08)_1px,transparent_1px),linear-gradient(90deg,rgba(255,255,255,.08)_1px,transparent_1px)] [background-size:48px_48px]" />
          <div className="absolute left-6 top-6 z-10 rounded-2xl border border-white/10 bg-slate-950/70 p-4 shadow-2xl backdrop-blur">
            <p className="text-sm font-semibold">Ankara / Çankaya Operasyonu</p>
            <p className="text-xs text-slate-300">Cluster: (320) → (180) → (52) • Zoom bazlı açılım</p>
          </div>

          <div className="absolute right-6 top-6 z-10 rounded-2xl border border-cyan-300/30 bg-cyan-950/70 p-4 text-sm shadow-2xl backdrop-blur">
            <p className="font-semibold text-cyan-200">OSRM Rota</p>
            <p className="text-slate-200">{routeStops.length} durak • 1 → 2 → 3</p>
          </div>

          {mockFirmPoints.map((point, index) => (
            <div
              key={point.id}
              className="group absolute z-20"
              style={{ left: `${22 + index * 17}%`, top: `${34 + (index % 2) * 18}%` }}
            >
              <div className={`flex h-12 w-12 items-center justify-center rounded-full ${boxStatusColor[point.status]} font-bold shadow-2xl ring-4 ring-white/20`}>
                {point.boxCount}
              </div>
              <div className="pointer-events-none absolute left-12 top-0 hidden w-72 rounded-2xl border border-white/10 bg-slate-950/95 p-4 text-sm shadow-2xl group-hover:block">
                <p className="font-bold text-white">{point.name}</p>
                <p className="text-slate-300">Yetkili: {point.contactName}</p>
                <p className="text-slate-300">Telefon: {point.phone}</p>
                <p className="text-slate-300">Kumbara: {point.boxCount}</p>
                <p className="text-slate-300">Son değişim: {point.lastChangeDate}</p>
                <p className="text-slate-300">Sonraki: {point.nextChangeDate}</p>
                <p className="text-slate-300">Toplam bağış: ₺{point.totalDonation.toLocaleString('tr-TR')}</p>
                <p className="text-cyan-200">Sorumlu ekip: {point.teamName}</p>
              </div>
            </div>
          ))}

          <svg className="absolute inset-0 z-10 h-full w-full" viewBox="0 0 100 100" preserveAspectRatio="none" aria-hidden="true">
            <polyline points="22,34 39,52 56,34 73,52" fill="none" stroke="#22d3ee" strokeWidth="0.7" strokeDasharray="2 2" />
          </svg>
        </section>

        <aside className="border-t border-white/10 bg-white text-slate-950 lg:border-l lg:border-t-0">
          <div className="p-5">
            <p className="text-xs font-semibold uppercase tracking-[0.2em] text-slate-500">Google Maps benzeri panel</p>
            <h2 className="mt-2 text-2xl font-bold">Kızılay Kitabevi</h2>
            <p className="mt-1 text-sm text-slate-600">Firma, kumbara, istatistik, ziyaret geçmişi, fotoğraf ve görev sekmeleri.</p>

            <div className="mt-5 flex flex-wrap gap-2 text-xs font-medium">
              {['Genel', 'Firma', 'İletişim', 'Kumbara', 'İstatistik', 'Ziyaret', 'Fotoğraf', 'Belgeler', 'Notlar', 'Görevler'].map((tab) => (
                <span key={tab} className="rounded-full bg-slate-100 px-3 py-1 text-slate-700">{tab}</span>
              ))}
            </div>

            <h3 className="mt-8 font-bold">Bugünkü optimize rota</h3>
            <div className="mt-3 space-y-3">
              {routeStops.map((stop) => (
                <div key={stop.firmId} className="rounded-2xl border border-slate-200 p-4 shadow-sm">
                  <div className="flex items-center gap-3">
                    <span className="flex h-8 w-8 items-center justify-center rounded-full bg-cyan-600 text-sm font-bold text-white">{stop.order}</span>
                    <div>
                      <p className="font-semibold">{stop.firmName}</p>
                      <p className="text-xs text-slate-500">ETA {stop.eta} • {stop.status}</p>
                    </div>
                  </div>
                </div>
              ))}
            </div>
          </div>
        </aside>
      </section>
    </main>
  );
}

function Metric({ label, value, tone = 'default' }: { label: string; value: string; tone?: 'default' | 'danger' | 'warning' }) {
  const toneClass = tone === 'danger' ? 'text-red-300' : tone === 'warning' ? 'text-amber-300' : 'text-cyan-200';
  return (
    <div className="rounded-2xl border border-white/10 bg-white/5 p-3">
      <p className={`text-2xl font-bold ${toneClass}`}>{value}</p>
      <p className="text-xs text-slate-300">{label}</p>
    </div>
  );
}
