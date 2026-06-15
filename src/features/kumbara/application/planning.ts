import type { FirmMapPoint, RouteStopDto } from '../domain/types';

export function selectDailyTaskCandidates(points: FirmMapPoint[], maxStops = 50): FirmMapPoint[] {
  return [...points]
    .filter((point) => point.status === 'overdue' || point.status === 'due_this_week' || point.status === 'due_this_month')
    .sort((a, b) => priority(a.status) - priority(b.status) || a.nextChangeDate.localeCompare(b.nextChangeDate))
    .slice(0, maxStops);
}

export function buildRouteStops(points: FirmMapPoint[], startHour = 9): RouteStopDto[] {
  return points.map((point, index) => ({
    order: index + 1,
    firmId: point.id,
    firmName: point.name,
    address: `${point.latitude.toFixed(5)}, ${point.longitude.toFixed(5)}`,
    latitude: point.latitude,
    longitude: point.longitude,
    eta: `${String(startHour + Math.floor(index / 4)).padStart(2, '0')}:${String((index % 4) * 15).padStart(2, '0')}`,
    status: 'planned',
  }));
}

function priority(status: FirmMapPoint['status']): number {
  switch (status) {
    case 'overdue':
      return 0;
    case 'due_this_week':
      return 1;
    case 'due_this_month':
      return 2;
    default:
      return 3;
  }
}
