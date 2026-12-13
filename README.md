# PC Building Society — mobile game prototype

**Current development target:** Android 12 / POCO X3 Pro (8 GB RAM). APK packaging is paused while we build the game world and improve the 3D scene.

## Current playable scene source

The main game scene is in `game/index.html`. It uses lightweight WebGL rendered locally on the device, with no external 3D library or network requests at runtime.

### Apartment reference update

The uploaded reference archive contained 18 JPG photos of the apartment (including a duplicate hallway angle). The current apartment scene was rebuilt from the visible room details: warm patterned wallpaper, laminate floor, balcony window with peach curtains, dark-blue star-pattern bed cover, wooden wardrobe/display cabinet, desk and PC setup, compact kitchen corner. People and children's toys from the photographs are not reproduced in the game. Mom and Dad remain separate fictional game NPCs for the opening story. No exterior district photos were found in this archive, so the Administrative District remains a separate blockout until its reference photos are supplied.

### District map layout update

The user's supplied standalone HTML map is treated as a layout reference, not copied verbatim: its building and road positions are compressed into the game's walkable WebGL scene. The update adds the Ordzhonikidze main road, Promyshlennaya and cross streets, a stepped main residential block, five- and nine-storey Soviet-style quarters, the Dom Druzhby Narodov public-building landmark, Neftemash stadium field and stand, private-house/garage sector, bus stop, winter road surfaces and streetlights. Walking bounds were expanded so the player can explore more of the block. The supplied HTML's external script tags do not load Three.js/OrbitControls, so its code would not run as pasted; the game keeps its existing lightweight WebGL renderer instead.

### Residential block update

Added a generic nine-storey apartment block with three entrance bays, repeated window rows and alternating balconies. The design is inspired by the user-provided local reference and public building-type information; the game files do not store the exact home address or apartment details.

### Administrative District reference update

The second uploaded archive contains six night-time winter photos. The outdoor blockout was rebuilt around the visible reference cues: a long illuminated road, broad junction and marked crossing, snow-covered verges and sidewalks, bare roadside trees, utility cables, a large many-windowed institutional building to the left, distant residential towers to the right, a pale two-storey building across the junction, small stop-side structures, a glass bus shelter, streetlights and parked cars. The district is represented as a winter evening rather than the earlier generic daytime street. It is still a geometric blockout; exact surveyed dimensions and photogrammetry assets are not present in the archive.

### World plan

1. **Starting apartment — current scene:** player starts at home with parents. The apartment contains a living room, kitchen, furniture and family NPCs. Players can talk to Mom and Dad.
2. **Administrative District — current outdoor scene:** road, sidewalks, apartment buildings, district administration building, local shop, bus stop, cars, trees and streetlights. The player can walk around using the touch joystick.
3. **Airport — planned expansion:** not included yet; it will be added after the apartment and first district are polished.

### Current controls

- Left virtual joystick: move.
- Drag on the 3D view: rotate camera.
- Camera button: switch first-person / third-person view.
- Action button: talk to parents, leave the apartment, inspect the district.
- Phone button: open the in-game apps **Елда** and **Озонка**.

### Project files

- `game/index.html` — primary game scene and gameplay prototype.
- `PC_Building_Society_3D_Android_Project.zip` — Android wrapper project used later to package the game as an APK.
- `.github/workflows/build-apk.yml` — manual-only cloud APK packaging workflow. It copies the current `game/index.html` into the Android wrapper before building.

## APK packaging (later)

APK builds are intentionally **manual only** while development continues. When the game is ready, open **Actions → Build PC Building Society 3D APK → Run workflow**. The resulting APK will be uploaded as an artifact.

This is an early prototype. The 3D scene currently uses generated geometric models, not final production assets. Lighting, textures, animation, sound, quests, vehicle interactions and more detailed buildings will be improved in later milestones.
