# World map data

The game map uses simplified country boundaries from Natural Earth, 1:110m cultural vectors, Admin 0 – Countries.

- Source: https://github.com/nvkelso/natural-earth-vector
- Dataset: ne_110m_admin_0_countries.geojson
- Natural Earth data is public domain.
- The game stores simplified outer boundary rings in `data/world_map.json`.

The 176 drawn country outlines are geographic display data. Only the 24 countries listed in `data/countries.json` are currently playable. Boundaries are generalized for a mobile prototype and are not intended for navigation or legal boundary determination.
