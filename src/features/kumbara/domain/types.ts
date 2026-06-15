export type BoxStatus =
  | 'new'
  | 'due_this_month'
  | 'due_this_week'
  | 'overdue'
  | 'collected'
  | 'problem'
  | 'passive';

export type MapLayerKey =
  | 'firm_names'
  | 'boxes'
  | 'due_boxes'
  | 'overdue_boxes'
  | 'teams'
  | 'routes'
  | 'heatmap'
  | 'districts'
  | 'neighborhoods'
  | 'recent_events'
  | 'photo_points';

export interface FirmMapPoint {
  id: string;
  name: string;
  contactName: string;
  phone: string;
  boxCount: number;
  lastChangeDate: string;
  nextChangeDate: string;
  totalCollectionCount: number;
  totalDonation: number;
  status: BoxStatus;
  teamName: string;
  latitude: number;
  longitude: number;
}

export interface RouteStopDto {
  order: number;
  firmId: string;
  firmName: string;
  address: string;
  latitude: number;
  longitude: number;
  eta: string;
  status: 'planned' | 'in_progress' | 'completed' | 'failed';
}

export const boxStatusColor: Record<BoxStatus, string> = {
  new: 'bg-blue-500',
  due_this_month: 'bg-yellow-400',
  due_this_week: 'bg-orange-500',
  overdue: 'bg-red-600',
  collected: 'bg-green-600',
  problem: 'bg-purple-600',
  passive: 'bg-slate-400',
};
