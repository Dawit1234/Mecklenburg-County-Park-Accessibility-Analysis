# Mecklenburg County Park Accessibility Analysis

**Author:** Dawit Kahsay  
**Education:** M.S. Data Science and Engineering, University of Maine  
**Tools:** PostgreSQL, PostGIS, SQL, and QGIS  
**Project Date:** November 2026

## Project Overview

This project analyzes the distribution of public parks and their geographic accessibility across Mecklenburg County, North Carolina.

Using PostgreSQL, PostGIS, spatial SQL, and QGIS, the project evaluates the proximity of selected parks to residential census tracts using 500-meter buffer analysis. Census tract population data from the American Community Survey (ACS) was incorporated to examine the relationship between park coverage and population distribution.

## Project Objectives

- Analyze the geographic distribution of public parks.
- Perform spatial analysis using PostgreSQL and PostGIS.
- Calculate 500-meter proximity buffers around selected parks.
- Measure park buffer coverage across census tracts.
- Identify census tracts with zero overlap from selected park buffers.
- Examine population distribution in relation to park coverage.
- Visualize spatial analysis results using QGIS.

## Technologies and Tools

| Technology | Purpose |
|---|---|
| PostgreSQL | Relational database management |
| PostGIS | Spatial database operations |
| SQL | Data processing and spatial queries |
| QGIS | Geographic visualization and mapping |
| GeoJSON | Park boundary data |
| U.S. Census TIGER/Line | Census tract boundaries |
| ACS 2024 5-Year Estimates | Population data |

## Data Sources

**1. Park Boundaries**
- Source: City of Charlotte Open Data Portal
- Dataset: Park Boundaries
- Original features: 387
- Geometry: MultiPolygon
- Coordinate Reference System: EPSG:4326

**2. Census Tract Boundaries**
- Source: U.S. Census Bureau
- Dataset: 2024 TIGER/Line Census Tracts
- Geographic area: North Carolina, Mecklenburg County
- Census tracts analyzed: 305

**3. Population Data**
- Source: American Community Survey (ACS)
- Dataset: 2024 ACS 5-Year Estimates
- Population data joined to census tract boundaries.

## Spatial Analysis Methodology

The analysis was performed using PostgreSQL and PostGIS.

### Step 1: Data Preparation
- Imported park boundary data into PostgreSQL.
- Prepared census tract boundary data.
- Integrated ACS population data with census tracts.
- Checked spatial reference systems and geometry types.

### Step 2: Park Selection

Selected four park categories for the accessibility analysis:

- Neighborhood Parks
- Community Parks
- Regional Parks
- Town Parks

**Total selected parks: 263**

### Step 3: Buffer Analysis
- Created 500-meter buffers around selected parks.
- Used PostGIS spatial functions to generate buffer geometries.
- Dissolved overlapping buffers using `ST_UnaryUnion` and `ST_Collect`.

### Step 4: Census Tract Coverage Analysis
- Transformed spatial data into EPSG:32119 for area calculations.
- Intersected dissolved park buffers with census tract boundaries.
- Calculated the percentage of each census tract covered by park buffers.

### Step 5: Population Analysis
- Joined population data with census tract coverage results.
- Identified census tracts with zero park-buffer overlap.
- Compared population distribution with park coverage percentages.

### Step 6: Spatial Visualization
- Used QGIS to visualize park distribution and accessibility.
- Created a final map showing the relationship between park buffers and census tract boundaries.

## Key Findings

| Indicator | Result |
|---|---:|
| Total park boundary features | 387 |
| Selected parks | 263 |
| Census tracts analyzed | 305 |
| Tracts with some buffer coverage | 269 |
| Tracts with zero buffer coverage | 36 |
| Average tract coverage | 32.85% |
| Total population analyzed | 1,154,681 |
| Population in zero-coverage tracts | 136,175 |

Approximately 11.79% of the total analyzed population lived in census tracts where none of the selected park buffers overlapped the tract.

## Important Spatial SQL Functions

The project used the following PostGIS functions:

- `ST_Buffer()` – Creates distance-based buffers.
- `ST_Intersects()` – Identifies intersecting geometries.
- `ST_Intersection()` – Calculates overlapping geometry.
- `ST_UnaryUnion()` – Dissolves overlapping geometries.
- `ST_Area()` – Calculates polygon area.
- `ST_Transform()` – Converts geometries between coordinate reference systems.

## Coordinate Reference Systems

Two coordinate reference systems were used:

- **EPSG:4326 (WGS 84):** Original geographic coordinate system.
- **EPSG:32119 (NAD83 / North Carolina):** Projected coordinate system used for spatial analysis and area calculations.

## Project Limitations

- A 500-meter buffer represents straight-line proximity, not actual walking distance.
- Zero buffer overlap does not necessarily mean residents have no access to parks outside their census tract.
- Census tract coverage percentages represent the proportion of tract land area intersecting the selected park buffers, not the percentage of residents with park access.
- The analysis does not account for road networks, pedestrian routes, park entrances, or physical barriers.

## Project Files

| File | Description |
|---|---|
| `park_accessibility_analysis.sql` | PostgreSQL/PostGIS spatial analysis queries |
| `Charlotte_Park_Analysis.qgz` | Editable QGIS project |
| `Mecklenburg_County_Park_Accessibility_Map.png` | Final park accessibility map |
