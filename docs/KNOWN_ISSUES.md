# Known limitations — Mountain Edition v0.2

- Android export remains blocked by missing matching export templates, SDK configuration and debug keystore. Actual FPS, APK size and phone RAM are unverified.
- Road-coordinate assisted physics is an approximation, not full free-driving rigid-body physics. Arbitrary off-road exploration, full cabin interior, manual transmission and true free camera are not implemented.
- Graphics features such as realistic textures, shadows beyond simple directional truck shadows, mirror renders, water, reflections, bloom, motion blur, weather and expensive effects are not exposed as working settings. Renderer-specific scale/shadow behavior requires device validation.
- Touch buttons, left-handed layout and input preview are present; steering wheel, gyro, controller remapping, haptics, arbitrary button positioning and full accessibility suite are not implemented.
- Engine and horn are the only audio layers. Unsupported volume sliders are intentionally omitted. No music or network content.
- Camera and HUD options are limited to implemented views and indicators. Optional HUD hide keeps driving/pause controls usable. UI language is English; translation-ready text helpers and language category are scaffolding, not complete localization. Units apply to live driving UI; named route/contract distances remain in kilometres.
- Journey snapshots are local app-private files. Export/import uses local exchange files, not a native Android file chooser or cloud sync. Resume starts stationary at the saved route station; it does not replay the exact velocity/contact state. Snapshot integrity checks prevent corruption, not deliberate local file tampering.
- Quick Drive is independent of career progression. Career rule changes apply to the next journey; difficulty and simulation settings affect payout and gameplay severity. Further testing of edge cases and balance on actual phones is essential.
- Combined legacy upgrade functions remain for save compatibility; the new garage exposes independent implemented component upgrades. Transmission upgrade, fuel station/refueling and servicing beyond damage repair are future features.
- Native safe-area calculations and multi-touch are implemented but cannot be physically verified in this headless host. No real-render or manual Android interaction test was performed. Headless UI layout, schema, signals and core interactions were tested; not every physical touch gesture or platform-specific device behavior.
- Other nine regions and realistic graphics are deliberately unimplemented.
