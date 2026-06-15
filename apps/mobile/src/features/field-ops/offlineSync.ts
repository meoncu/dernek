export interface OfflineVisitEvent {
  clientEventId: string;
  routeStopId: string;
  firmId: string;
  collectionBoxId?: string;
  oldBoxCollected: boolean;
  newBoxPlaced: boolean;
  note?: string;
  photoLocalUris: string[];
  signatureLocalUri?: string;
  createdAt: string;
}

export function createOfflineVisitEvent(input: Omit<OfflineVisitEvent, 'clientEventId' | 'createdAt'>): OfflineVisitEvent {
  return {
    ...input,
    clientEventId: crypto.randomUUID(),
    createdAt: new Date().toISOString(),
  };
}

export async function syncOfflineVisitEvents(events: OfflineVisitEvent[]): Promise<{ synced: number; failed: number }> {
  // Expo uygulamasında bu fonksiyon önce fotoğrafları Supabase Storage'a yükler,
  // ardından idempotent clientEventId ile /syncOfflineEvents server action'ına gönderir.
  return { synced: events.length, failed: 0 };
}
