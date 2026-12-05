-- STEP 1: CREATE THE DATABASE

CREATE DATABASE Charlotte_Park_Analysis;

-- STEP 2: ENABLE POSTGIS

CREATE EXTENSION IF NOT EXISTS postgis;

SELECT PostGIS_Full_Version();

-- STEP 3: CREATE THE PARKS TABLE

CREATE TABLE IF NOT EXISTS parks (
    objectid INTEGER PRIMARY KEY,
    park_type TEXT,
    status TEXT,
    property TEXT,
    sum_acres DECIMAL(12,4),
    geom geometry(MultiPolygon, 4326)
);

SELECT *
FROM parks
LIMIT 5;

-- STEP 4: INSPECT PARK CATEGORIES AND ACREAGE

-- STEP 4A: CHECK THE PARK CATEGORIES.

SELECT DISTINCT park_type
FROM parks
ORDER BY park_type;

-- STEP 4B: COUNT PARKS BY CATEGORY.

SELECT
    park_type,
    COUNT(*) AS total_parks
FROM parks
GROUP BY park_type
ORDER BY total_parks DESC;

-- STEP 4C: CALCULATE TOTAL PARK ACREAGE (1 acre = 4,046.86 square meters).

SELECT
    ROUND(SUM(sum_acres), 2) AS total_acres
FROM parks;

-- STEP 5: SELECT PARK CATEGORIES FOR ANALYSIS

SELECT
    park_type,
    COUNT(*) AS total_parks
FROM parks
WHERE park_type IN (
    'NEIGHBORHOOD PARK',
    'COMMUNITY PARK',
    'REGIONAL PARK',
    'TOWN PARK'
)
GROUP BY park_type
ORDER BY park_type;

-- STEP 6: INSPECT PARK GEOMETRIES

-- STEP 6A: CHECK GEOMETRY TYPE AND COORDINATE SYSTEM.

SELECT
    ST_SRID(geom) AS srid,
    GeometryType(geom) AS geometry_type,
    COUNT(*) AS total
FROM parks
GROUP BY
    ST_SRID(geom),
    GeometryType(geom);

-- STEP 6B: CHECK GEOMETRY VALIDITY.

SELECT
    COUNT(*) AS total_parks ,
    COUNT(*) FILTER (
        WHERE ST_IsValid(geom)
    ) AS valid_geometries,
    COUNT(*) FILTER (
        WHERE NOT ST_IsValid(geom)
    ) AS invalid_geometries
FROM parks;

-- STEP 6C: TEST COORDINATE TRANSFORMATION.

SELECT
    ST_SRID(
        ST_Transform(geom, 32119)
    ) AS new_srid
FROM parks
LIMIT 5;

-- STEP 7: CREATE 500-METER PARK BUFFERS

DROP TABLE IF EXISTS park_buffers;

CREATE TABLE park_buffers AS
SELECT
    objectid,
    park_type,
    ST_Buffer(
        ST_Transform(geom, 32119),
        500
    ) AS geom
FROM parks
WHERE park_type IN (
    'NEIGHBORHOOD PARK',
    'COMMUNITY PARK',
    'REGIONAL PARK',
    'TOWN PARK'
);

-- STEP 7A: COUNT THE CREATED PARK BUFFERS.

SELECT
    COUNT(*) AS total_buffers
FROM park_buffers;

-- STEP 7B: VERIFY BUFFER GEOMETRIES.

SELECT
    ST_SRID(geom) AS srid,
    GeometryType(geom) AS geometry_type,
    COUNT(*) AS total
FROM park_buffers
GROUP BY
    ST_SRID(geom),
    GeometryType(geom);

-- STEP 8: DISSOLVE OVERLAPPING PARK BUFFERS

DROP TABLE IF EXISTS park_buffers_dissolved;

CREATE TABLE park_buffers_dissolved AS
SELECT
    ST_UnaryUnion(
        ST_Collect(geom)
    ) AS geom
FROM park_buffers;

-- STEP 8A: VERIFY THE DISSOLVED TABLE.

SELECT
    COUNT(*) AS total_features,
    ST_GeometryType(geom) AS geometry_type,
    ST_SRID(geom) AS srid
FROM park_buffers_dissolved
GROUP BY
    ST_GeometryType(geom),
    ST_SRID(geom);

-- STEP 8B: COUNT SEPARATE COVERAGE AREAS.

SELECT
    ST_NumGeometries(geom) AS separate_areas
FROM park_buffers_dissolved;

-- STEP 8C: CALCULATE TOTAL BUFFER COVERAGE AREA.

SELECT
    ROUND(
        (ST_Area(geom) / 1000000)::numeric,
        2
    ) AS coverage_area_km2
FROM park_buffers_dissolved;

-- STEP 9: CREATE SPATIAL INDEXES

-- STEP 9A: CREATE AN INDEX ON INDIVIDUAL PARK BUFFERS.

CREATE INDEX IF NOT EXISTS idx_park_buffers_geom
ON park_buffers
USING GIST (geom);

-- STEP 9B: CREATE AN INDEX ON DISSOLVED PARK BUFFERS.

CREATE INDEX IF NOT EXISTS idx_park_buffers_dissolved_geom
ON park_buffers_dissolved
USING GIST (geom);

-- STEP 9C: VERIFY CREATED INDEXES.

SELECT
    tablename,
    indexname,
    indexdef
FROM pg_indexes
WHERE tablename IN (
    'parks',
    'park_buffers',
    'park_buffers_dissolved'
)
ORDER BY
    tablename,
    indexname;

-- STEP 10: INSPECT CENSUS TRACT BOUNDARIES

-- STEP 10A: INSPECT CENSUS TABLE COLUMNS.

SELECT
    column_name,
    data_type
FROM information_schema.columns
WHERE table_name = 'tl_2024_37_tract'
ORDER BY ordinal_position;

-- STEP 10B: COUNT CENSUS TRACTS.

SELECT
    COUNT(*) AS total_tracts
FROM tl_2024_37_tract;

-- STEP 10C: CHECK COUNTY CODES.

SELECT
    countyfp,
    COUNT(*) AS total_tracts
FROM tl_2024_37_tract
GROUP BY countyfp
ORDER BY countyfp;

-- STEP 10D: INSPECT CENSUS TRACT IDENTIFIERS.

SELECT
    geoid,
    name,
    countyfp
FROM tl_2024_37_tract
LIMIT 5;

-- STEP 10E: CHECK CENSUS COORDINATE SYSTEM.

SELECT
    ST_SRID(geom) AS srid,
    COUNT(*) AS total_tracts
FROM tl_2024_37_tract
GROUP BY ST_SRID(geom);

-- STEP 11: CREATE THE ACS POPULATION TABLE

CREATE TABLE IF NOT EXISTS acs_population (
    geo_id VARCHAR(30),
    name TEXT,
    population_estimate INTEGER,
    margin_of_error INTEGER
);

-- STEP 11A: CHECK IMPORTED ACS RECORDS.

SELECT
    COUNT(*) AS total_acs_records
FROM acs_population;

-- STEP 11B: INSPECT ACS POPULATION DATA.

SELECT
    geo_id,
    name,
    population_estimate,
    margin_of_error
FROM acs_population
LIMIT 5;

-- STEP 12: MATCH ACS DATA WITH CENSUS TRACT BOUNDARIES

-- STEP 12A: JOIN ACS DATA WITH CENSUS BOUNDARIES.

SELECT
    a.geo_id,
    a.name,
    a.population_estimate,
    t.geoid
FROM acs_population AS a
JOIN tl_2024_37_tract AS t
    ON SUBSTRING(a.geo_id FROM 10) = t.geoid
LIMIT 5;

-- STEP 12B: CHECK MATCHED AND UNMATCHED CENSUS TRACTS.

SELECT
    COUNT(*) AS total_tracts,
    COUNT(a.geo_id) AS matched_tracts,
    COUNT(*) - COUNT(a.geo_id) AS unmatched_tracts
FROM tl_2024_37_tract AS t
LEFT JOIN acs_population AS a
    ON t.geoid = SUBSTRING(a.geo_id FROM 10);

-- STEP 12C: CHECK FOR DUPLICATE ACS GEOGRAPHIC IDENTIFIERS.

SELECT
    SUBSTRING(geo_id FROM 10) AS geoid,
    COUNT(*) AS record_count
FROM acs_population
GROUP BY SUBSTRING(geo_id FROM 10)
HAVING COUNT(*) > 1;

-- STEP 13: CREATE THE PROJECTED CENSUS TRACT TABLE

DROP TABLE IF EXISTS census_tracts_projected;

CREATE TABLE census_tracts_projected AS
SELECT
    geoid,
    name,
    countyfp,
    ST_Transform(geom, 32119) AS geom
FROM tl_2024_37_tract
WHERE countyfp::text = '119';

-- STEP 13A: VERIFY PROJECTED CENSUS RECORDS.

SELECT
    COUNT(*) AS total_tracts
FROM census_tracts_projected;

-- STEP 13B: VERIFY THE NEW COORDINATE SYSTEM.

SELECT
    ST_SRID(geom) AS srid,
    COUNT(*) AS total_tracts
FROM census_tracts_projected
GROUP BY ST_SRID(geom);

-- STEP 13C: CREATE A SPATIAL INDEX.

CREATE INDEX idx_census_tracts_projected_geom
ON census_tracts_projected
USING GIST (geom);

-- STEP 14: CREATE THE PARK COVERAGE ANALYSIS TABLE

DROP TABLE IF EXISTS tract_park_coverage;

CREATE TABLE tract_park_coverage AS
SELECT
    t.geoid,
    t.name AS tract_name,
    a.population_estimate,
    a.margin_of_error,

    ST_Area(t.geom) AS tract_area_sqm,

    CASE
        WHEN ST_Intersects(t.geom, b.geom)
        THEN ST_Area(
            ST_Intersection(t.geom, b.geom)
        )
        ELSE 0
    END AS park_coverage_sqm

FROM census_tracts_projected AS t

LEFT JOIN acs_population AS a
    ON t.geoid = SUBSTRING(a.geo_id FROM 10)

CROSS JOIN park_buffers_dissolved AS b;

-- STEP 14A: INSPECT THE COVERAGE TABLE.

SELECT *
FROM tract_park_coverage
LIMIT 10;

-- STEP 14B: COUNT THE COVERAGE RECORDS.

SELECT
    COUNT(*) AS total_tracts
FROM tract_park_coverage;

-- STEP 15: CALCULATE PARK-BUFFER COVERAGE PERCENTAGE

DROP TABLE IF EXISTS tract_park_coverage_percent;

CREATE TABLE tract_park_coverage_percent AS
SELECT
    geoid,
    tract_name,
    population_estimate,
    margin_of_error,
    tract_area_sqm,
    park_coverage_sqm,

    ROUND(
        (
            park_coverage_sqm /
            NULLIF(tract_area_sqm, 0) * 100
        )::numeric,
        2
    ) AS coverage_percent

FROM tract_park_coverage;

-- STEP 15A: IDENTIFY THE TEN LOWEST-COVERAGE CENSUS TRACTS.

SELECT
    geoid,
    tract_name,
    population_estimate,
    coverage_percent
FROM tract_park_coverage_percent
ORDER BY coverage_percent ASC
LIMIT 10;

-- STEP 16: ANALYZE OVERALL COVERAGE RESULTS

SELECT
    COUNT(*) AS total_tracts,

    COUNT(*) FILTER (
        WHERE coverage_percent = 0
    ) AS zero_coverage,

    COUNT(*) FILTER (
        WHERE coverage_percent > 0
    ) AS with_coverage,

    ROUND(
        AVG(coverage_percent),
        2
    ) AS average_coverage_percent

FROM tract_park_coverage_percent;

-- STEP 17: IDENTIFY THE HIGHEST-COVERAGE CENSUS TRACTS

SELECT
    geoid,
    tract_name,
    population_estimate,
    coverage_percent
FROM tract_park_coverage_percent
ORDER BY coverage_percent DESC
LIMIT 10;

-- STEP 18: ANALYZE POPULATION IN ZERO-COVERAGE TRACTS

SELECT
    SUM(population_estimate) AS total_population,

    SUM(
        CASE
            WHEN coverage_percent = 0
            THEN population_estimate
            ELSE 0
        END
    ) AS population_in_zero_coverage_tracts

FROM tract_park_coverage_percent;

-- STEP 19: CALCULATE OVERALL GEOGRAPHIC LAND COVERAGE

SELECT
    ROUND(
        (
            SUM(park_coverage_sqm) /
            NULLIF(SUM(tract_area_sqm), 0) * 100
        )::numeric,
        2
    ) AS overall_land_coverage_percent

FROM tract_park_coverage;

-- STEP 20: FINAL DATA QUALITY CHECKS

-- STEP 20A: CHECK THE NUMBER OF CENSUS TRACTS.

SELECT
    COUNT(*) AS total_tracts
FROM census_tracts_projected;

-- STEP 20B: CHECK THE NUMBER OF COVERAGE RECORDS.

SELECT
    COUNT(*) AS total_coverage_records
FROM tract_park_coverage;

-- STEP 20C: CHECK MISSING POPULATION RECORDS.

SELECT
    COUNT(*) AS missing_population_records
FROM tract_park_coverage
WHERE population_estimate IS NULL;

-- STEP 20D: CHECK COVERAGE PERCENTAGES.

SELECT *
FROM tract_park_coverage_percent
WHERE coverage_percent < 0
   OR coverage_percent > 100;

-- STEP 20E: CHECK MISSING OR EMPTY GEOMETRIES.

SELECT
    COUNT(*) AS missing_or_empty_geometries
FROM census_tracts_projected
WHERE geom IS NULL
   OR ST_IsEmpty(geom);

-- STEP 20F: CHECK INVALID CENSUS GEOMETRIES.

SELECT
    COUNT(*) AS invalid_geometries
FROM census_tracts_projected
WHERE NOT ST_IsValid(geom);

-- STEP 20G: DISPLAY THE FINAL ANALYSIS RESULTS.

SELECT
    geoid,
    tract_name,
    population_estimate,
    margin_of_error,
    tract_area_sqm,
    park_coverage_sqm,
    coverage_percent

FROM tract_park_coverage_percent

ORDER BY coverage_percent ASC;

-- STEP 21: PREPARE FINAL RESULTS FOR QGIS

SELECT
    t.geoid,
    t.name AS tract_name,
    p.population_estimate,
    p.margin_of_error,
    p.coverage_percent,
    t.geom

FROM census_tracts_projected AS t

JOIN tract_park_coverage_percent AS p
    ON t.geoid = p.geoid;

-- STEP 22: COUNT PARK BUFFERS OVERLAPPING EACH CENSUS TRACT

SELECT
    t.geoid,
    t.name AS tract_name,
    COUNT(DISTINCT pb.objectid) AS nearby_park_count

FROM census_tracts_projected AS t

LEFT JOIN park_buffers AS pb
    ON ST_Intersects(t.geom, pb.geom)

GROUP BY
    t.geoid,
    t.name

ORDER BY
    nearby_park_count ASC;

-- STEP 23: IDENTIFY THE 10 CENSUS TRACTS WITH THE MOST PARKS

SELECT
    t.geoid,
    t.name AS tract_name,
    COUNT(DISTINCT pb.objectid) AS nearby_park_count

FROM census_tracts_projected AS t

LEFT JOIN park_buffers AS pb
    ON ST_Intersects(t.geom, pb.geom)

GROUP BY
    t.geoid,
    t.name

ORDER BY
    nearby_park_count DESC

LIMIT 10;

-- STEP 24: IDENTIFY CENSUS TRACTS WITH ZERO NEARBY PARKS

SELECT
    t.geoid,
    t.name AS tract_name,
    COUNT(pb.objectid) AS nearby_park_count

FROM census_tracts_projected AS t

LEFT JOIN park_buffers AS pb
    ON ST_Intersects(t.geom, pb.geom)

GROUP BY
    t.geoid,
    t.name

HAVING COUNT(pb.objectid) = 0

ORDER BY t.geoid;

-- STEP 25: IDENTIFY THE 10 HIGHEST-COVERAGE CENSUS TRACTS

SELECT
    geoid,
    tract_name,
    coverage_percent
FROM tract_park_coverage_percent
ORDER BY coverage_percent DESC
LIMIT 10;

-- STEP 26: COMPARE POPULATION WITH PARK AVAILABILITY

SELECT
    geoid,
    tract_name,
    population_estimate,
    coverage_percent
FROM tract_park_coverage_percent
ORDER BY population_estimate DESC
LIMIT 20;
