export type EntityType = 'EMPIRE' | 'KINGDOM' | 'CITY' | 'BATTLE' | 'CULTURE' | 'OTHER'

export interface SliceRow {
  entity_id: string
  entity_name: string
  entity_type: EntityType
  keyframe_id: string
  keyframe_year: number
  geometry_inner: GeoJSON.Polygon | null
  geometry_outer: GeoJSON.Polygon | null
  confidence_spatial: number | null
  confidence_temporal: number | null
  confidence_thematic: number | null
}
