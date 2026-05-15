-- Extensions
create extension if not exists postgis;
create extension if not exists "uuid-ossp";

-- ============================================================
-- Enums
-- ============================================================

create type entity_type as enum (
  'EMPIRE', 'KINGDOM', 'CITY', 'BATTLE', 'CULTURE', 'OTHER'
);

create type interpolation_type as enum (
  'STEPWISE', 'LINEAR', 'WEIGHTED_START', 'WEIGHTED_END'
);

create type process_type as enum (
  -- Militære
  'CONQUEST', 'CAMPAIGN', 'SIEGE', 'RETREAT', 'GUERRILLA',
  -- Diplomatiske
  'TREATY', 'SUCCESSION', 'PARTITION', 'UNION', 'SECESSION',
  -- Eksploratoriske
  'EXPLORATION', 'COLONIZATION', 'SETTLEMENT',
  -- Demografiske
  'MIGRATION', 'PLAGUE', 'FAMINE', 'CLIMATE',
  -- Administrative
  'ADMINISTRATIVE_REFORM', 'DEVOLUTION', 'COLLAPSE'
);

create type origin_type as enum (
  'BOOTSTRAP', 'USER_CREATED', 'EVALUATED'
);

create type source_type as enum (
  'PRIMARY', 'SECONDARY', 'ARCHAEOLOGY', 'ORAL', 'DIGITAL'
);

create type uncertainty_category as enum (
  'WEAK_SOURCES', 'DIVERGING_SOURCES', 'POLITICAL_CONFLICT',
  'HISTORIOGRAPHIC_REVISION', 'DIFFUSE_CONTROL',
  'OVERLAPPING_SOVEREIGNTY', 'SEASONAL_BOUNDARY',
  'SPHERE_OF_INFLUENCE', 'UNCERTAIN_DATES',
  'GRADUAL_TRANSITION', 'RETROACTIVE_CONSTRUCTION',
  'UNCLEAR_ENTITY_DEFINITION', 'ANACHRONISTIC_PROJECTION'
);

create type discussion_status as enum (
  'OPEN', 'EVALUATING', 'RESOLVED'
);

create type post_type as enum (
  'ARGUMENT', 'COUNTER_ARGUMENT', 'SOURCE_REFERENCE', 'PROPOSAL'
);

-- ============================================================
-- Tables
-- ============================================================

create table entity (
  id   uuid primary key default uuid_generate_v4(),
  name text not null,
  type entity_type not null
);

create table entity_volume (
  id        uuid primary key default uuid_generate_v4(),
  entity_id uuid not null references entity(id) on delete cascade,
  notes     text
);

create table volume_keyframe (
  id                 uuid primary key default uuid_generate_v4(),
  volume_id          uuid not null references entity_volume(id) on delete cascade,
  year               integer not null,  -- negative = BCE
  geometry_inner     geometry(Polygon, 4326),
  geometry_outer     geometry(Polygon, 4326),
  interpolation_type interpolation_type not null default 'STEPWISE',
  process_type       process_type,
  notes              text,
  -- stored confidence scores (recomputed via trigger)
  confidence_spatial  numeric(4,3) check (confidence_spatial  between 0 and 1),
  confidence_temporal numeric(4,3) check (confidence_temporal between 0 and 1),
  confidence_thematic numeric(4,3) check (confidence_thematic between 0 and 1),
  created_by         text,
  created_at         timestamptz not null default now(),
  origin_type        origin_type not null default 'USER_CREATED'
);

create table evidence_source (
  id          uuid primary key default uuid_generate_v4(),
  title       text not null,
  author      text,
  year        integer,
  source_type source_type not null,
  url         text,
  doi         text,
  reliability numeric(4,3) not null default 0.5
    check (reliability between 0 and 1)
);

create table uncertainty_contribution (
  id              uuid primary key default uuid_generate_v4(),
  keyframe_id     uuid not null references volume_keyframe(id) on delete cascade,
  category        uncertainty_category not null,
  weight          numeric(4,3) not null check (weight between 0 and 1),
  affects_spatial  boolean not null default false,
  affects_temporal boolean not null default false,
  affects_thematic boolean not null default false,
  notes           text,
  created_by      text,
  created_at      timestamptz not null default now()
);

-- Junction: which sources back which uncertainty contribution
create table uncertainty_source (
  uncertainty_id uuid not null references uncertainty_contribution(id) on delete cascade,
  source_id      uuid not null references evidence_source(id) on delete cascade,
  primary key (uncertainty_id, source_id)
);

create table discussion_thread (
  id             uuid primary key default uuid_generate_v4(),
  keyframe_id    uuid not null references volume_keyframe(id) on delete cascade,
  uncertainty_id uuid references uncertainty_contribution(id) on delete set null,
  status         discussion_status not null default 'OPEN',
  created_by     text,
  created_at     timestamptz not null default now()
);

create table discussion_post (
  id         uuid primary key default uuid_generate_v4(),
  thread_id  uuid not null references discussion_thread(id) on delete cascade,
  user_id    text not null,
  content    text not null,
  post_type  post_type not null,
  vote_score integer not null default 0,
  created_at timestamptz not null default now()
);

create table evaluation_event (
  id                    uuid primary key default uuid_generate_v4(),
  thread_id             uuid not null references discussion_thread(id) on delete cascade,
  evaluated_by          text not null,
  date                  timestamptz not null default now(),
  resulting_keyframe_id uuid references volume_keyframe(id) on delete set null,
  change_summary        text
);

-- ============================================================
-- Indexes
-- ============================================================

create index on entity_volume (entity_id);

create index on volume_keyframe (volume_id, year);
create index on volume_keyframe using gist (geometry_inner);
create index on volume_keyframe using gist (geometry_outer);

create index on uncertainty_contribution (keyframe_id);
create index on uncertainty_source (source_id);

create index on discussion_thread (keyframe_id);
create index on discussion_post (thread_id);

-- ============================================================
-- Confidence score function + trigger
-- ============================================================

-- Computes (spatial, temporal, thematic) confidence for a keyframe.
-- Algorithm: for each dimension x, confidence_x = ∏(1 − w_adjusted)
-- where w_adjusted = w × (0.5 + 0.5 × mean_source_reliability).
-- Without sources mean_reliability = 0, giving w_adjusted = w × 0.5.
create or replace function compute_keyframe_confidence(p_keyframe_id uuid)
returns table (spatial numeric, temporal numeric, thematic numeric)
language sql stable as $$
  with contributions as (
    select
      uc.id,
      uc.weight,
      uc.affects_spatial,
      uc.affects_temporal,
      uc.affects_thematic,
      coalesce(
        (select avg(es.reliability)
         from uncertainty_source us
         join evidence_source es on es.id = us.source_id
         where us.uncertainty_id = uc.id),
        0
      ) as mean_reliability
    from uncertainty_contribution uc
    where uc.keyframe_id = p_keyframe_id
  ),
  adjusted as (
    select
      affects_spatial,
      affects_temporal,
      affects_thematic,
      weight * (0.5 + 0.5 * mean_reliability) as w
    from contributions
  )
  select
    coalesce(exp(sum(ln(1 - w)) filter (where affects_spatial)),  1)::numeric(4,3),
    coalesce(exp(sum(ln(1 - w)) filter (where affects_temporal)), 1)::numeric(4,3),
    coalesce(exp(sum(ln(1 - w)) filter (where affects_thematic)), 1)::numeric(4,3)
  from adjusted
$$;

create or replace function trg_refresh_confidence()
returns trigger language plpgsql as $$
declare
  v_keyframe_id uuid;
begin
  -- uncertainty_contribution rows carry keyframe_id directly;
  -- uncertainty_source rows need a join to find it
  if tg_table_name = 'uncertainty_contribution' then
    v_keyframe_id := coalesce(new.keyframe_id, old.keyframe_id);
  else
    select uc.keyframe_id into v_keyframe_id
    from uncertainty_contribution uc
    where uc.id = coalesce(new.uncertainty_id, old.uncertainty_id);
  end if;

  update volume_keyframe kf
  set
    confidence_spatial  = c.spatial,
    confidence_temporal = c.temporal,
    confidence_thematic = c.thematic
  from compute_keyframe_confidence(v_keyframe_id) c
  where kf.id = v_keyframe_id;

  return null;
end;
$$;

create trigger trg_confidence_on_contribution
  after insert or update or delete on uncertainty_contribution
  for each row execute function trg_refresh_confidence();

create trigger trg_confidence_on_source
  after insert or delete on uncertainty_source
  for each row execute function trg_refresh_confidence();
