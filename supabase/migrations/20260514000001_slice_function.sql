-- Cross-section query: given a year, return the active keyframe per entity volume.
-- Implements STEPWISE (default): latest keyframe with year <= p_year wins.
-- Interpolation variants come in a later migration.
create or replace function get_slice(p_year integer)
returns table (
  entity_id         uuid,
  entity_name       text,
  entity_type       entity_type,
  keyframe_id       uuid,
  keyframe_year     integer,
  geometry_inner    json,
  geometry_outer    json,
  confidence_spatial  numeric,
  confidence_temporal numeric,
  confidence_thematic numeric
)
language sql stable as $$
  select distinct on (vk.volume_id)
    e.id,
    e.name,
    e.type,
    vk.id,
    vk.year,
    st_asgeojson(vk.geometry_inner)::json,
    st_asgeojson(vk.geometry_outer)::json,
    vk.confidence_spatial,
    vk.confidence_temporal,
    vk.confidence_thematic
  from volume_keyframe vk
  join entity_volume ev on ev.id = vk.volume_id
  join entity e on e.id = ev.entity_id
  where vk.year <= p_year
    and vk.geometry_inner is not null
  order by vk.volume_id, vk.year desc
$$;
