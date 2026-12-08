# Wild Frontier

**Wild Frontier** is a mobile-first 3D wilderness survival prototype built with Godot 4.4.1 and the Compatibility renderer.

The visual direction is original: colorful cinematic skies, forests, lakes and frontier landmarks. It does not use GTA assets or copied game content.

## Implemented systems

- Procedural terrain streaming: 64x64 world chunks load around the player and unload when far away.
- MultiMesh gravel trails connect the starting camp, guide cabin, lake and cave approach.
- Lakeside timber dock landmark with individually placed planks, support posts, end beam and warm lantern lighting.
- Guide cabin windows use warm emissive glass for a cozy dusk/night landmark accent.
- Per-chunk terrain collision and deterministic terrain generation.
- Forest rendering with MultiMesh batches rather than hundreds of separate tree nodes.
- BSL-inspired visual treatment: layered terrain with grass/soil/moss/rock breakup, procedural bark grain, multi-layer wind animation for foliage and grass, animated turquoise water with caustic highlights, filmic tonemapping, atmospheric fog, colour grading, soft shadows and restrained glow. A custom sky shader adds day-to-sunset gradients, drifting procedural cloud patterns, night stars and animated aurora curtains. Dynamic lighting shifts through cool nights and warm golden hours. This is a custom Godot approximation, not an exact port of Minecraft's BSL shaderpack.
- Four visual quality tiers tune shadow distance/softness, fog, ambient light, glow and colour grading.
- Sparse per-chunk scatter of imported CC0 forest props when the verified asset manifest is installed, with procedural scenery retained as fallback. The asset list now includes additional tree variants, shrubs, ferns, grasses and flowering plants (including a jacaranda and several flower species).
- Third-person and first-person camera toggle.
- Mobile virtual joystick, right-side touch camera drag, jump, sprint, interact, eat, drink, craft, place, save/load and graphics controls.
- Procedural player silhouette with a simple walk-cycle animation.
- Survival values: health, hunger, thirst and stamina.
- Collectable wood, stone, berries and herbs.
- Inventory, food/water/medicine consumption and campfire crafting.
- Placeable campfires with a light source and a rest interaction.
- Craftable field shelters (8 wood + 4 stone) that can be placed and used as a rest point.
- Version 3 saves retain player-built campfires, shelters and discovered locations across reloads.
- Wildlife roster: deer, elk, moose, rabbits, foxes, boars, wolves, bears, mountain goats, bison and lynx, with species-specific silhouettes, horns/antlers/tufts/tails and basic wandering, fleeing and chase states. Population expanded to 20 spawned animals per world session.
- Frontier Guide with a three-stage gathering, campfire and exploration quest.
- Discoverable lake and cave locations with saved exploration progress.
- Achievement notifications for gathering, quest progress and first campfire.
- Day/night lighting, fog changes and a local rain-particle effect.
- Swimming movement in the lake area.
- Versioned JSON saves that retain inventory, quest progress and achievements while defaulting newly introduced fields when reading older saves.
- Optional imported forest-prop loader with safe procedural fallback when the external asset pack is absent.
- Manual GitHub Actions workflow for importing verified Poly Haven CC0 GLTF models and their texture dependencies; asset credits are exposed in the in-game menu.
- Manual-only GitHub Actions workflow for cloud Android APK export; automatic APK runs are paused while the production asset pack is being assembled.

## Controls

**Touch:** left virtual joystick to move; drag the right side to look. On-screen buttons provide jump, sprint, view, interact, eat, drink, craft campfire, craft shelter, place campfire/shelter, save/load and graphics controls. Swimming activates automatically in the lake; use jump to rise.

**Keyboard:** WASD / arrow keys to move, Space to jump or rise in water, V to switch camera, E to interact and F5 to save. Click to capture the mouse and right-click to release it on desktop.

## Asset import

The repository includes a manual **Import CC0 Forest Assets** workflow. The expanded selection includes additional tree silhouettes, shrubs, fern and grass variants, and flowering plant models. It downloads selected GLTF models and their required texture files from the Poly Haven public API, verifies the published MD5 checksums, writes a manifest, and commits the asset pack. The game loads imported props when the manifest is present and keeps its procedural scenery as a fallback. Imported forest models are credited in the in-game **Credits & Licenses** menu. The model pack must be imported before its contribution to the APK size can be measured.

## Android APK

1. Open the repository's **Actions** tab.
2. Select **Build Wild Frontier Android APK**.
3. Choose **Run workflow** only when an APK milestone is requested.
4. When the workflow succeeds, open its run and download the **WildFrontier-Android-APK** artifact.

The workflow uses Godot 4.4.1, matching export templates, Java 17 and Android SDK packages. The APK is built on GitHub's runner; gameplay runs on the Android device. Automatic APK builds are currently disabled so asset work does not create repeated APK artifacts.

## Current limitations

This is an evolving prototype, not a finished commercial-scale open-world game. The terrain now streams procedural chunks, but the world still needs authored regions, roads, settlements and richer points of interest. Character and animal visuals are still procedural models rather than imported production rigs. Authored high-detail models, full skeletal animation sets, advanced navigation, climbing, deeper quests, boss encounters, a full modular building-placement system, robust device-specific performance profiling and actual phone testing still need dedicated work. The latest sky, lighting, water and landmark changes have not been build-tested or visually verified in Godot. The expanded Poly Haven asset workflow has not yet been run, so those imported models are not in the repository yet and have not increased the APK size. Character and animal visuals are still procedural models rather than imported production rigs. Authored high-detail character rigs, full skeletal animation sets, advanced navigation, climbing, deeper quests, boss encounters, a full modular building-placement system, robust device-specific performance profiling and actual phone testing still need dedicated work.
