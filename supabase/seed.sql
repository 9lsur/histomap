-- Test seed: Roman Empire at three points in time
-- Geometries are rough approximations for rendering verification only

insert into entity (id, name, type) values
  ('00000000-0000-0000-0000-000000000001', 'Roman Empire', 'EMPIRE');

insert into entity_volume (id, entity_id) values
  ('00000000-0000-0000-0000-000000000002', '00000000-0000-0000-0000-000000000001');

-- 27 BCE — Augustus, early empire: Italy + coasts
insert into volume_keyframe (volume_id, year, geometry_inner, geometry_outer, confidence_spatial, origin_type) values (
  '00000000-0000-0000-0000-000000000002',
  -27,
  st_geomfromgeojson('{"type":"Polygon","coordinates":[[[-5,35],[20,35],[30,42],[25,48],[12,47],[8,44],[-5,38],[-5,35]]]}'),
  st_geomfromgeojson('{"type":"Polygon","coordinates":[[[-8,33],[23,33],[33,41],[27,50],[10,49],[5,46],[-8,36],[-8,33]]]}'),
  0.75,
  'BOOTSTRAP'
);

-- 117 CE — Trajan, maximum extent
insert into volume_keyframe (volume_id, year, geometry_inner, geometry_outer, confidence_spatial, origin_type) values (
  '00000000-0000-0000-0000-000000000002',
  117,
  st_geomfromgeojson('{"type":"Polygon","coordinates":[[[-8,30],[42,30],[44,42],[30,48],[12,50],[0,50],[-5,44],[-8,36],[-8,30]]]}'),
  st_geomfromgeojson('{"type":"Polygon","coordinates":[[[-10,28],[44,28],[47,42],[32,50],[10,52],[-2,52],[-7,44],[-10,34],[-10,28]]]}'),
  0.80,
  'BOOTSTRAP'
);

-- 395 CE — division of empire, western half only
insert into volume_keyframe (volume_id, year, geometry_inner, geometry_outer, confidence_spatial, origin_type) values (
  '00000000-0000-0000-0000-000000000002',
  395,
  st_geomfromgeojson('{"type":"Polygon","coordinates":[[[-8,30],[18,30],[20,42],[15,50],[0,50],[-5,44],[-8,36],[-8,30]]]}'),
  st_geomfromgeojson('{"type":"Polygon","coordinates":[[[-10,28],[20,28],[22,43],[16,52],[-2,52],[-7,44],[-10,34],[-10,28]]]}'),
  0.65,
  'BOOTSTRAP'
);
