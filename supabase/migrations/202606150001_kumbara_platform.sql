-- Kumbara Takip Platformu - Supabase/PostgreSQL/PostGIS baseline
create extension if not exists postgis;
create extension if not exists pgcrypto;

create type public.user_role as enum ('owner','admin','planner','field_lead','field_staff','viewer');
create type public.box_status as enum ('new','due_this_month','due_this_week','overdue','collected','problem','passive');
create type public.visit_status as enum ('planned','in_progress','completed','cancelled','failed');
create type public.dynamic_entity_type as enum ('firm','collection_box','visit','route_plan');

create table public.organizations (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  tax_number text,
  country_code text not null default 'TR',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);

create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  organization_id uuid not null references public.organizations(id),
  full_name text not null,
  phone text,
  avatar_url text,
  role public.user_role not null default 'viewer',
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);

create table public.firms (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id),
  name text not null,
  firm_type text,
  contact_name text,
  contact_phone text,
  alternative_phone text,
  whatsapp text,
  email text,
  address text not null,
  city text not null default 'Ankara',
  district text not null,
  neighborhood text,
  street text,
  building_no text,
  latitude double precision not null,
  longitude double precision not null,
  geom geography(point, 4326) generated always as (st_setsrid(st_makepoint(longitude, latitude), 4326)::geography) stored,
  description text,
  status text not null default 'active',
  tags text[] not null default '{}',
  notes text,
  search_vector tsvector generated always as (
    setweight(to_tsvector('simple', coalesce(name,'')), 'A') ||
    setweight(to_tsvector('simple', coalesce(contact_name,'')), 'B') ||
    setweight(to_tsvector('simple', coalesce(contact_phone,'')), 'B') ||
    setweight(to_tsvector('simple', coalesce(address,'')), 'C')
  ) stored,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);
create index firms_org_idx on public.firms(organization_id) where deleted_at is null;
create index firms_geom_gix on public.firms using gist(geom);
create index firms_search_idx on public.firms using gin(search_vector);
create index firms_location_idx on public.firms(city, district, neighborhood);

create table public.collection_boxes (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id),
  firm_id uuid not null references public.firms(id),
  box_number text not null,
  qr_code text,
  barcode text,
  box_type text,
  placement_date date not null,
  last_change_date date,
  next_change_date date not null,
  period_days integer not null default 90 check (period_days > 0),
  status public.box_status not null default 'new',
  total_collection_count integer not null default 0,
  total_donation numeric(14,2) not null default 0,
  last_donation numeric(14,2),
  notes text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  unique (organization_id, box_number)
);
create index boxes_org_status_idx on public.collection_boxes(organization_id, status) where deleted_at is null;
create index boxes_due_idx on public.collection_boxes(organization_id, next_change_date) where deleted_at is null;
create index boxes_firm_idx on public.collection_boxes(firm_id) where deleted_at is null;

create table public.field_teams (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id),
  name text not null,
  color text not null default '#2563eb',
  vehicle_info jsonb not null default '{}',
  status text not null default 'active',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);

create table public.team_members (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id),
  team_id uuid not null references public.field_teams(id),
  profile_id uuid references public.profiles(id),
  name text not null,
  phone text,
  role text,
  photo_url text,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);

create table public.route_plans (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id),
  team_id uuid references public.field_teams(id),
  planned_date date not null,
  status public.visit_status not null default 'planned',
  optimization_provider text not null default 'osrm',
  total_distance_m integer,
  total_duration_s integer,
  route_geometry jsonb,
  created_by uuid references public.profiles(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);
create index route_plans_date_idx on public.route_plans(organization_id, planned_date) where deleted_at is null;

create table public.route_stops (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id),
  route_plan_id uuid not null references public.route_plans(id) on delete cascade,
  firm_id uuid not null references public.firms(id),
  collection_box_id uuid references public.collection_boxes(id),
  stop_order integer not null,
  eta timestamptz,
  status public.visit_status not null default 'planned',
  distance_from_previous_m integer,
  duration_from_previous_s integer,
  notes text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  unique(route_plan_id, stop_order)
);
create index route_stops_plan_idx on public.route_stops(route_plan_id, stop_order);

create table public.visits (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id),
  route_stop_id uuid references public.route_stops(id),
  firm_id uuid not null references public.firms(id),
  collection_box_id uuid references public.collection_boxes(id),
  team_id uuid references public.field_teams(id),
  status public.visit_status not null default 'planned',
  old_box_collected boolean not null default false,
  new_box_placed boolean not null default false,
  donation_amount numeric(14,2),
  note text,
  signature_url text,
  client_event_id uuid,
  visited_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  unique(organization_id, client_event_id)
);

create table public.box_events (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id),
  collection_box_id uuid not null references public.collection_boxes(id),
  visit_id uuid references public.visits(id),
  event_type text not null,
  amount numeric(14,2),
  payload jsonb not null default '{}',
  created_by uuid references public.profiles(id),
  created_at timestamptz not null default now()
);

create table public.dynamic_field_definitions (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id),
  entity_type public.dynamic_entity_type not null,
  key text not null,
  label text not null,
  field_type text not null check (field_type in ('text','number','date','boolean','select','multiselect','json')),
  config jsonb not null default '{}',
  is_required boolean not null default false,
  sort_order integer not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  unique(organization_id, entity_type, key)
);

create table public.dynamic_field_values (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id),
  definition_id uuid not null references public.dynamic_field_definitions(id),
  entity_id uuid not null,
  value jsonb not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique(definition_id, entity_id)
);

create table public.files (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id),
  entity_type public.dynamic_entity_type not null,
  entity_id uuid not null,
  bucket text not null,
  path text not null,
  mime_type text,
  size_bytes bigint,
  metadata jsonb not null default '{}',
  created_by uuid references public.profiles(id),
  created_at timestamptz not null default now(),
  deleted_at timestamptz
);

create table public.audit_logs (
  id bigint generated always as identity primary key,
  organization_id uuid,
  actor_id uuid,
  table_name text not null,
  record_id uuid,
  action text not null,
  old_data jsonb,
  new_data jsonb,
  created_at timestamptz not null default now()
);

create or replace function public.current_org_id()
returns uuid language sql stable security definer set search_path = public as $$
  select organization_id from public.profiles where id = auth.uid() and deleted_at is null and is_active = true
$$;

create or replace function public.touch_updated_at()
returns trigger language plpgsql as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

create or replace function public.audit_row()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into public.audit_logs(organization_id, actor_id, table_name, record_id, action, old_data, new_data)
  values (coalesce(new.organization_id, old.organization_id), auth.uid(), tg_table_name, coalesce(new.id, old.id), tg_op, to_jsonb(old), to_jsonb(new));
  return coalesce(new, old);
end;
$$;

do $$
declare t text;
begin
  foreach t in array array['organizations','profiles','firms','collection_boxes','field_teams','team_members','route_plans','route_stops','visits','dynamic_field_definitions','dynamic_field_values'] loop
    execute format('create trigger %I_touch before update on public.%I for each row execute function public.touch_updated_at()', t, t);
  end loop;
  foreach t in array array['firms','collection_boxes','field_teams','team_members','route_plans','route_stops','visits','box_events','dynamic_field_definitions','dynamic_field_values','files'] loop
    execute format('create trigger %I_audit after insert or update or delete on public.%I for each row execute function public.audit_row()', t, t);
  end loop;
end $$;

alter table public.organizations enable row level security;
alter table public.profiles enable row level security;
alter table public.firms enable row level security;
alter table public.collection_boxes enable row level security;
alter table public.field_teams enable row level security;
alter table public.team_members enable row level security;
alter table public.route_plans enable row level security;
alter table public.route_stops enable row level security;
alter table public.visits enable row level security;
alter table public.box_events enable row level security;
alter table public.dynamic_field_definitions enable row level security;
alter table public.dynamic_field_values enable row level security;
alter table public.files enable row level security;
alter table public.audit_logs enable row level security;

create policy org_read on public.organizations for select using (id = public.current_org_id());
create policy profile_org_all on public.profiles for all using (organization_id = public.current_org_id()) with check (organization_id = public.current_org_id());

create policy tenant_all_firms on public.firms for all using (organization_id = public.current_org_id()) with check (organization_id = public.current_org_id());
create policy tenant_all_boxes on public.collection_boxes for all using (organization_id = public.current_org_id()) with check (organization_id = public.current_org_id());
create policy tenant_all_teams on public.field_teams for all using (organization_id = public.current_org_id()) with check (organization_id = public.current_org_id());
create policy tenant_all_members on public.team_members for all using (organization_id = public.current_org_id()) with check (organization_id = public.current_org_id());
create policy tenant_all_routes on public.route_plans for all using (organization_id = public.current_org_id()) with check (organization_id = public.current_org_id());
create policy tenant_all_stops on public.route_stops for all using (organization_id = public.current_org_id()) with check (organization_id = public.current_org_id());
create policy tenant_all_visits on public.visits for all using (organization_id = public.current_org_id()) with check (organization_id = public.current_org_id());
create policy tenant_all_events on public.box_events for all using (organization_id = public.current_org_id()) with check (organization_id = public.current_org_id());
create policy tenant_all_defs on public.dynamic_field_definitions for all using (organization_id = public.current_org_id()) with check (organization_id = public.current_org_id());
create policy tenant_all_values on public.dynamic_field_values for all using (organization_id = public.current_org_id()) with check (organization_id = public.current_org_id());
create policy tenant_all_files on public.files for all using (organization_id = public.current_org_id()) with check (organization_id = public.current_org_id());
create policy tenant_read_audit on public.audit_logs for select using (organization_id = public.current_org_id());

create or replace function public.get_due_boxes(p_from date, p_to date)
returns table(box_id uuid, firm_id uuid, firm_name text, next_change_date date, status public.box_status, latitude double precision, longitude double precision)
language sql stable as $$
  select b.id, f.id, f.name, b.next_change_date, b.status, f.latitude, f.longitude
  from public.collection_boxes b
  join public.firms f on f.id = b.firm_id
  where b.organization_id = public.current_org_id()
    and b.deleted_at is null
    and f.deleted_at is null
    and b.next_change_date between p_from and p_to
  order by b.next_change_date asc;
$$;
