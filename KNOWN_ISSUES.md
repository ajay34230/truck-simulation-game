# Known issues and explicit scope limits
- Route-coordinate vehicle solver remains an approximation; no calibrated real-truck model, articulated trailer, proper wheel contact solver, full free-roam collision bodies or rigid-body cargo field.
- Road hazard strips show deterministic locations; physical response is analytic, not individual mesh collider deformation.
- Cargo loss uses a compact packet ledger and pooled visual crate proxies; recovery requires stopping nearby. Simple worker proxies and representative loading motion exist; item-specific equipment/worker animations, staged unloading, liquid slosh, tarpaulin and weather damage are not fully implemented.
- Lighting and weather use low-cost procedural artwork, not true sampled HDRI, volumetric clouds, genuine reflection captures, physically accurate haze distortion, wipers or accumulation.
- Near/mid mountain LOD changes happen at chunk-batch distance. Visual LOD transitions need real-device review.
- The other nine region visual identities remain at v0.3 low-poly level; weather and physical systems are shared, but individual HD imagery passes remain approval-gated.
- Android phone FPS/RAM, mirror and weather rendering, audio and multitouch require testing.
- Independent trial application ID may preserve old app installations, but app-private v0.3 progress is not automatically transferred. Existing save schema handling must remain backward compatible.
