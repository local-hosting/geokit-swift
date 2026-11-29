# Repository folder structure (Utils vs UI)

Canonical cross-platform layout: [`geokit/docs/folder-structure.md`](../../geokit/docs/folder-structure.md).

## SPM targets ↔ folders

| Target | `Sources/` folder | TypeScript |
|--------|-----------------|------------|
| **GeoKitCore** | `GeoKitCore/` — **Utils**, Types, Constants | `geokit/src/utils/geo`, `geokit/src/utils/h3` |
| **GeoKitContract** | `GeoKitContract/` | `geokit/src/utils/geo/src/contract` |
| **GeoKitUI** | `GeoKitUI/` | `geokit/src/ui/` (components + core facades) |
| **GeoKitUIMapbox** | `GeoKitUIMapbox/` | `geokit/src/providers/mapbox/ui` |
| **GeoKit** | `GeoKit/Register/` | App registration helper |

```text
Sources/
├── GeoKitCore/
│   ├── Utils/           ← UTILS (parity with geokit geo/utils/*)
│   │   ├── bounds/
│   │   ├── bearing/
│   │   ├── coordinates/
│   │   ├── geohash/
│   │   ├── geojson/
│   │   ├── h3/
│   │   ├── turf/
│   │   └── …
│   ├── Types/
│   └── Constants/
├── GeoKitContract/      ← shared map contract (offline, lifecycle policy)
│   ├── Types/
│   ├── Lifecycle/
│   ├── Policy/
│   ├── Providers/
│   └── Runtime/
├── GeoKitUI/            ← UI (MapKit + shared SwiftUI)
│   ├── Components/
│   ├── Bootstrap/
│   ├── Utils/
│   ├── Stores/
│   └── Providers/
├── GeoKitUIMapbox/      ← Mapbox-specific UI
│   ├── Components/
│   ├── Bootstrap/
│   └── Utils/
└── GeoKit/
    └── Register/
```

## Utils vs UI rules

| Put here | Examples |
|----------|----------|
| **Utils** (`GeoKitCore/Utils`) | Bearings, bounds, geohash, GeoJSON repair, H3 cells, Turf-backed area/length |
| **Contract** (`GeoKitContract`) | Offline prefetch policy, map lifecycle constants, provider ids |
| **UI** (`GeoKitUI`, `GeoKitUIMapbox`) | Map views, snapshots, pins, style bootstrap, viewport settled |

**No DOM / custom elements in Swift.** Web-only: `@local-hosting/geokit/ui/elements-lite`.

## Utils domain parity

Each `GeoKitCore/Utils/<name>/` folder should have a sibling under `geokit/src/utils/geo/src/utils/<name>/` (or `utils/h3` for H3-only APIs). READMEs in both trees link to [parity.md](parity.md).

## Tests

| Suite | Fixtures |
|-------|----------|
| `GeoKitCoreTests` | `Tests/GeoKitCoreTests/Fixtures/parity-fixtures.json` (generated from Node) |
| `GeoKitUITests` | UI-specific fixtures under `Tests/GeoKitUITests/Fixtures/` |

Regenerate shared fixtures: `bash ../geokit/src/utils/geo/scripts/verify-parity.sh` from this repo’s sibling `geokit/`.