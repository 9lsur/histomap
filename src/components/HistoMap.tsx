import DeckGL from '@deck.gl/react'
import { GeoJsonLayer } from '@deck.gl/layers'
import { Map } from 'react-map-gl/maplibre'
import type { Feature, Polygon } from 'geojson'
import { useMapSlice } from '../hooks/useMapSlice'
import type { EntityType, SliceRow } from '../types'

const MAP_STYLE = 'https://demotiles.maplibre.org/style.json'

const INITIAL_VIEW = {
  longitude: 20,
  latitude: 35,
  zoom: 2.5,
  pitch: 0,
  bearing: 0,
}

// Muted historical palette per entity type
const TYPE_COLOR: Record<EntityType, [number, number, number]> = {
  EMPIRE:  [180,  40,  40],
  KINGDOM: [ 50,  90, 160],
  CITY:    [200, 160,  30],
  BATTLE:  [200,  90,  20],
  CULTURE: [ 60, 130,  70],
  OTHER:   [120, 120, 120],
}

function toFeature(row: SliceRow, useOuter = false): Feature<Polygon> | null {
  const geom = useOuter ? row.geometry_outer : row.geometry_inner
  if (!geom) return null
  return {
    type: 'Feature',
    geometry: geom,
    properties: {
      entity_id: row.entity_id,
      entity_name: row.entity_name,
      entity_type: row.entity_type,
      confidence: row.confidence_spatial ?? 0.7,
    },
  }
}

interface Props {
  year: number
}

export default function HistoMap({ year }: Props) {
  const slice = useMapSlice(year)

  const innerFeatures = slice.flatMap(r => {
    const f = toFeature(r)
    return f ? [f] : []
  })

  const outerFeatures = slice.flatMap(r => {
    const f = toFeature(r, true)
    return f ? [f] : []
  })

  const layers = [
    // Uncertainty buffer (geometry_outer) — faint halo
    new GeoJsonLayer({
      id: 'outer',
      data: outerFeatures,
      filled: true,
      stroked: false,
      getFillColor: f => {
        const color = TYPE_COLOR[(f.properties?.entity_type as EntityType) ?? 'OTHER']
        return [...color, 40] as [number, number, number, number]
      },
      pickable: false,
    }),
    // Core polygon (geometry_inner)
    new GeoJsonLayer({
      id: 'inner',
      data: innerFeatures,
      filled: true,
      stroked: true,
      getLineColor: f => {
        const color = TYPE_COLOR[(f.properties?.entity_type as EntityType) ?? 'OTHER']
        return [...color, 200] as [number, number, number, number]
      },
      lineWidthMinPixels: 1,
      getFillColor: f => {
        const color = TYPE_COLOR[(f.properties?.entity_type as EntityType) ?? 'OTHER']
        const alpha = Math.round((f.properties?.confidence ?? 0.7) * 160)
        return [...color, alpha] as [number, number, number, number]
      },
      pickable: true,
      onClick: ({ object }) => {
        if (object?.properties) {
          console.info(object.properties.entity_name, object.properties)
        }
      },
    }),
  ]

  return (
    <DeckGL
      initialViewState={INITIAL_VIEW}
      controller={true}
      layers={layers}
    >
      <Map mapStyle={MAP_STYLE} />
    </DeckGL>
  )
}
