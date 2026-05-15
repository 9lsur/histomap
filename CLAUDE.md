

# CLAUDE.md — HistoMap Project Context

## Prosjektbeskrivelse
En web-applikasjon for å vise, navigere og editere verdenshistorien
som et interaktivt kart med tidsskala som tredje dimensjon.
Primær visning: flatt kart med z-akse (tid). Datamodellen skal
være presentasjonsuavhengig slik at samme data kan vises som
globe, tidslinje, tabell etc.

Entiteter lagres som implisitte 3D-volumer (rom × tid).
Vi visualiserer aldri volumet direkte — kun snittflater/linjer.
3D-operasjoner håndteres i applikasjonslaget.

## Brukerprofil
Utvikler er GIS-ekspert — tekniske GIS-konsepter (PostGIS, GeoJSON,
koordinatsystemer, romlige operasjoner) trenger ikke forklares.

## Teknologistack
- Frontend: React + Vite + TypeScript
- Kart: deck.gl + MapLibre GL
- Backend/DB: Supabase (Postgres + PostGIS)
- Geodataformat: GeoJSON

## Kjerneprinsipp
Entiteter eksisterer som 3D-volumer i rom-tid-rommet.
Volumet er implisitt definert av en ordnet sekvens av
2D-keyframes med tidsstempler. Mellom keyframes gjelder
siste kjente tilstand (STEPWISE) inntil interpolasjon
er eksplisitt valgt på en keyframe.

All visualisering er snitt gjennom dette volumet:
- t = konstant        → klassisk historiekart
- x,y = konstant      → stedshistorie over tid
- entity = konstant   → ett rikes liv
- t = intervall       → en epoke
- diagonal            → rute gjennom rom og tid

## Datamodell

### ENTITY
- id
- name
- type: EMPIRE | KINGDOM | CITY | BATTLE | CULTURE | OTHER

### ENTITY_VOLUME
- id
- entity_id → ENTITY
- notes

### VOLUME_KEYFRAME
- id
- volume_id → ENTITY_VOLUME
- year                               ← z-verdi, negativt for f.Kr.
- geometry_inner  GEOMETRY(Polygon)  ← sikker kjerne
- geometry_outer  GEOMETRY(Polygon)  ← usikker buffer

Hvordan denne keyframe overgår til neste:
- interpolation_type:
    STEPWISE        ← default, gjelder fremover inntil neste keyframe
    LINEAR
    WEIGHTED_START  ← rask endring tidlig, stabilisering
    WEIGHTED_END    ← gradvis oppbygging, rask avslutning
- process_type:
    Militære:     CONQUEST | CAMPAIGN | SIEGE | RETREAT | GUERRILLA
    Diplomatiske: TREATY | SUCCESSION | PARTITION | UNION | SECESSION
    Eksploratoriske: EXPLORATION | COLONIZATION | SETTLEMENT
    Demografiske: MIGRATION | PLAGUE | FAMINE | CLIMATE
    Administrative: ADMINISTRATIVE_REFORM | DEVOLUTION | COLLAPSE
- notes

Usikkerhet for denne perioden:
- confidence_spatial    (0.0–1.0, beregnet)
- confidence_temporal   (0.0–1.0, beregnet)
- confidence_thematic   (0.0–1.0, beregnet)

- created_by, created_at
- origin_type: BOOTSTRAP | USER_CREATED | EVALUATED

### UNCERTAINTY_CONTRIBUTION
- id
- keyframe_id → VOLUME_KEYFRAME
- category (enum):
    WEAK_SOURCES | DIVERGING_SOURCES | POLITICAL_CONFLICT |
    HISTORIOGRAPHIC_REVISION | DIFFUSE_CONTROL |
    OVERLAPPING_SOVEREIGNTY | SEASONAL_BOUNDARY |
    SPHERE_OF_INFLUENCE | UNCERTAIN_DATES |
    GRADUAL_TRANSITION | RETROACTIVE_CONSTRUCTION |
    UNCLEAR_ENTITY_DEFINITION | ANACHRONISTIC_PROJECTION
- weight (0.0–1.0)
- affects_spatial   (boolean)
- affects_temporal  (boolean)
- affects_thematic  (boolean)
- notes
- created_by, created_at

Naturlige defaults per kategori:
| Kategori                    | spatial | temporal | thematic |
|-----------------------------|---------|----------|----------|
| WEAK_SOURCES                |    ✓    |    ✓     |    ✓     |
| DIVERGING_SOURCES           |    ✓    |    ✓     |    ✓     |
| POLITICAL_CONFLICT          |    ✓    |    —     |    ✓     |
| HISTORIOGRAPHIC_REVISION    |    ✓    |    ✓     |    ✓     |
| DIFFUSE_CONTROL             |    ✓    |    —     |    —     |
| OVERLAPPING_SOVEREIGNTY     |    ✓    |    —     |    ✓     |
| SEASONAL_BOUNDARY           |    ✓    |    ✓     |    —     |
| SPHERE_OF_INFLUENCE         |    ✓    |    —     |    ✓     |
| UNCERTAIN_DATES             |    —    |    ✓     |    —     |
| GRADUAL_TRANSITION          |    —    |    ✓     |    —     |
| RETROACTIVE_CONSTRUCTION    |    —    |    ✓     |    ✓     |
| UNCLEAR_ENTITY_DEFINITION   |    —    |    —     |    ✓     |
| ANACHRONISTIC_PROJECTION    |    —    |    —     |    ✓     |

### EVIDENCE_SOURCE
- id, title, author, year
- source_type: PRIMARY | SECONDARY | ARCHAEOLOGY | ORAL | DIGITAL
- url, doi
- reliability (0.0–1.0)

### UNCERTAINTY_SOURCE (junction)
- uncertainty_id → UNCERTAINTY_CONTRIBUTION
- source_id → EVIDENCE_SOURCE

### DISCUSSION_THREAD
- id
- keyframe_id → VOLUME_KEYFRAME
- uncertainty_id → UNCERTAINTY_CONTRIBUTION  (valgfri)
- status: OPEN | EVALUATING | RESOLVED
- created_by, created_at

### DISCUSSION_POST
- id
- thread_id → DISCUSSION_THREAD
- user_id
- content (tekst)
- post_type: ARGUMENT | COUNTER_ARGUMENT | SOURCE_REFERENCE | PROPOSAL
- vote_score
- created_at

### EVALUATION_EVENT
- id
- thread_id → DISCUSSION_THREAD
- evaluated_by
- date
- resulting_keyframe_id → VOLUME_KEYFRAME  ← ny versjon opprettes
- change_summary

## Snitt-algoritme (applikasjonslaget)

```
snitt(t):
  K = siste keyframe der K.year <= t

  hvis K.interpolation_type = STEPWISE
  eller ingen neste keyframe finnes:
    returner K.geometry

  ellers:
    N = neste keyframe
    α = (t − K.year) / (N.year − K.year)
    α_justert = vekt(α, K.interpolation_type)
    returner interpoler(K.geometry, N.geometry, α_justert)
```

## Usikkerhetsscore-algoritme

Beregnes separat for spatial, temporal og thematic per keyframe.
For hver dimensjon x:

```
wᵢ_justert = wᵢ × (0.5 + 0.5 × mean(reliability for tilknyttede kilder))
confidence_x = ∏(1 − wᵢ_justert)  for alle i der affects_x = true
```

Uten kilder: bidraget får halv vekt.
Score 1.0 = full sikkerhet, 0.0 = total usikkerhet.

## Visuell mapping av usikkerhet
- confidence_spatial  → opasitet på sky rundt polygon på kartet
- confidence_temporal → uskarphet på start/slutt langs tidsaksen
- confidence_thematic → fargesetting + info-ikon på entiteten

## Viktige designbeslutninger
- Keyframes er immutable — erstattes av nye versjoner etter evaluering
- Bootstrap-assertions importeres fra åpne datasett (GeaCron, Natural Earth, AWMC)
- Usikkerhet har tre separate dimensjoner (spatial / temporal / thematic)
- Keyframe gjelder STEPWISE fremover inntil neste keyframe avløser den
- Interpolasjon er et eksplisitt valg på den startende keyframen
- 3D-volumer visualiseres aldri direkte, kun snittflater
- Politisk omstridte grenser håndteres redaksjonelt, ikke via ren stemming
- Grensebegrepet fra Westfalerfreden (1648) gjelder ikke for eldre enheter

## Åpne datasett
- Natural Earth — moderne og historiske landegrenser
- AWMC (Ancient World Mapping Center) — antikkens geografi
- Wikidata — strukturert historisk data via API
- GeaCron — historiske grenser per år (begrenset gratis)

## Konkurrerende løsninger
- GeaCron: mest komplett data, men treg, lukket, ingen editor
- OpenHistoricalMap: åpen, men teknisk og upolert
- Omniatlas: vakker, men statiske snapshots — ingen fri navigasjon
- time-travel.app: nærmeste konkurrent, ingen editor

## Status / Neste steg
- [x] Prosjekt scaffoldet med Vite + React + TypeScript
- [x] Sett opp Supabase-prosjekt (lokal instans på port 55021–55027)
- [x] Lag db/schema.sql med komplett PostGIS-skjema (supabase/migrations/)
- [x] Integrer MapLibre GL (bakgrunnskart)
- [x] Legg til tidslinje-slider (Fase 1)
- [x] Integrer deck.gl for 3D-visualisering (Fase 2) — GeoJsonLayer med STEPWISE-snitt
- [ ] Bygg editeringsgrensesnitt for keyframes (Fase 3)
