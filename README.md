# PC Building Society — mobile game prototype

**Current development target:** Android 12 / POCO X3 Pro (8 GB RAM). The debug APK is built automatically by GitHub Actions whenever the game scene, asset folder, or packaging workflow changes.

## Current playable scene source

The main game scene is in `game/index.html`. It uses lightweight WebGL rendered locally on the device, with no external 3D library or network requests at runtime.

### Apartment reference update

The uploaded reference archive contained 18 JPG photos of the apartment (including a duplicate hallway angle). The current apartment scene was rebuilt from the visible room details: warm patterned wallpaper, laminate floor, balcony window with peach curtains, dark-blue star-pattern bed cover, wooden wardrobe/display cabinet, desk and PC setup, compact kitchen corner. People and children's toys from the photographs are not reproduced in the game. Mom and Dad remain separate fictional game NPCs for the opening story. No exterior district photos were found in this archive, so the Administrative District remains a separate blockout until its reference photos are supplied.

### District map layout update

The user's supplied standalone HTML map is treated as a layout reference, not copied verbatim: its building and road positions are compressed into the game's walkable WebGL scene. The update adds the Ordzhonikidze main road, Promyshlennaya and cross streets, a stepped main residential block, five- and nine-storey Soviet-style quarters, the Dom Druzhby Narodov public-building landmark, Neftemash stadium field and stand, private-house/garage sector, bus stop, clear-season road surfaces and streetlights. Walking bounds were expanded so the player can explore more of the block. The supplied HTML's external script tags do not load Three.js/OrbitControls, so its code would not run as pasted; the game keeps its existing lightweight WebGL renderer instead.

### Residential block update

Added a generic nine-storey apartment block with three entrance bays, repeated window rows and alternating balconies. The design is inspired by the user-provided local reference and public building-type information; the game files do not store the exact home address or apartment details.

### Administrative District reference update

The second uploaded archive contains six night-time winter photos. The outdoor blockout was rebuilt around the visible reference cues: a long illuminated road, broad junction and marked crossing, grass verges and sidewalks, leafy roadside trees, utility cables, a large many-windowed institutional building to the left, distant residential towers to the right, a pale two-storey building across the junction, small stop-side structures, a glass bus shelter, streetlights and parked cars. The district is represented as a clear-season daytime scene with no snow. It is still a geometric blockout; exact surveyed dimensions and photogrammetry assets are not present in the archive.

### World plan

1. **Starting apartment — current scene:** player starts at home with parents. The apartment contains a living room, kitchen, furniture and family NPCs. Players can talk to Mom and Dad.
2. **Administrative District — current outdoor scene:** road, sidewalks, apartment buildings, district administration building, local shop, bus stop, cars, trees and streetlights. The player can walk around using the touch joystick. The district has been expanded into a larger walkable area with additional collector roads, outer residential blocks, and a park. It includes fictional supermarkets: ЧЕТВЁРКА (white/red), ГАГНИТ (black/green), and КРАСНОЕ & БЕЛОЕ (black/green signage). The character has a walk/run cycle with counter-swinging arms, foot lift, body sway and head bob; NPCs walk around the district, traffic moves along the avenue, and tree crowns sway.
3. **Airport — planned expansion:** not included yet; it will be added after the apartment and first district are polished.

### Current controls

- Left virtual joystick: move.
- Drag on the 3D view: rotate camera.
- Camera button: switch first-person / third-person view.
- Action button: talk to parents, leave the apartment, inspect the district.
- Phone button: open the in-game apps **Елда** and **Озонка**.

### Project files

- `game/index.html` — primary game scene and gameplay prototype.
- `game/assets/material_atlas.svg` — 16-tile material atlas loaded by the WebGL renderer.
- `PC_Building_Society_3D_Android_Project.zip` — Android wrapper project used later to package the game as an APK.
- `.github/workflows/build-apk.yml` — cloud APK packaging workflow. It copies the current HTML scene and the complete `game/assets/` folder into the Android wrapper before building.

## APK packaging (later)

APK builds run automatically on relevant pushes to `main`. You can also start a manual build from **Actions → Build PC Building Society 3D APK → Run workflow**. The resulting APK is uploaded as an artifact.

This is still an early prototype. The material atlas improves surface detail, but buildings, furniture, vehicles and characters are still assembled from generated low-poly geometry rather than final production-grade models. Production-grade external meshes, dynamic shadows, sound, quests, store interiors and vehicle interactions remain future work.
