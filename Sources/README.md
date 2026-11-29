# `Sources/` — Utils vs UI

| Folder | Layer | TypeScript |
|--------|--------|------------|
| **`GeoKitCore/`** | Utils + shared types | `geokit/src/utils/geo`, `geokit/src/utils/h3` |
| **`GeoKitContract/`** | Map contract | `geokit/src/utils/geo/src/contract` |
| **`GeoKitUI/`** | Shared map UI (MapKit) | `geokit/src/ui/` |
| **`GeoKitUIMapbox/`** | Mapbox map UI | `geokit/src/providers/mapbox/ui` |
| **`GeoKit/`** | Umbrella registration | — |

```text
Utils     → GeoKitCore/Utils/*
Contract  → GeoKitContract/*
UI        → GeoKitUI/*, GeoKitUIMapbox/*
```

Full map: [docs/folder-structure.md](../docs/folder-structure.md).