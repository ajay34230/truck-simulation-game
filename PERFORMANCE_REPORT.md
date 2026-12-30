# Performance report
## Measured baseline
v0.3 GitHub CI reported 54 MiB APK, arm64-v8a + armeabi-v7a, minimum Android API 24. 204 prior checks plus geometry suite passed. This is build/headless evidence; physical phone FPS, frame pacing, thermals and RSS still unmeasured.

## v0.4 asset/CPU budget
- Original procedural cloud and pine artwork runtime imported ETC2 files: 174,852 B and 43,780 B; original synthesized thunder import: 17,247 B. Source HD PNGs are regenerated outside runtime.
- Up to 6 streamed 250 m chunks, same world route geometry. Weather reactive road uses one additional mesh per active chunk.
- Weather particles use one camera-local CPU particle pool, target caps 55/100 or 100/180 depending on intensity and graphics. One cloud plane. Fog/sky updated at 5 Hz, sky tint quantized to limit cubemap regeneration.
- Mountain trees use existing near geometry and crossed alpha-cutout MultiMesh for mid-distance. Pooled falling-cargo packet visualization max 16.
- Fixed driving timestep remains 30 Hz; visual quality does not alter the weather force model. No new external Android dependencies.
- Local stress checks retained at most six streamed chunks and completed all ten roads. Full v0.4 size and physical-device RAM, GPU, FPS still to be measured. No claim of 30 FPS on specific devices.

## Device QA procedure
Profile a 20-minute journey on 3–4 GB RAM hardware, both chase and FPP, with default Ultra Lite/Low and storm profiles. Record APK bytes, process RSS (adb dumpsys meminfo), frame pacing / FPS counter, thermal throttling, and stable memory after route chunks unload. Compare clear-vs-storm, far-LOD and mirrors, then adjust visual—not physical—settings.
