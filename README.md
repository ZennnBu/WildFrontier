# Wild Frontier

**Wild Frontier** is a mobile-first 3D wilderness survival prototype built with Godot 4.5.2 and the Compatibility renderer.

The visual direction is original: colorful cinematic skies, forests, lakes and frontier landmarks. It does not use GTA assets or copied game content.

## Implemented systems

- Procedural terrain streaming: 64x64 world chunks load around the player and unload when far away. Five directional biome regions are assigned as the player explores: central Forest, eastern Desert, northern Snowfields, western Autumnwood and southern Swamplands.
- MultiMesh gravel trails connect the starting camp, guide cabin, lake and cave approach.
- Lakeside timber dock landmark with individually placed planks, support posts, end beam and warm lantern lighting.
- Pinewatch Village landmark with five timber-and-plaster cottages, warm windows, a central well, sign and lantern lighting; cottages now have walk-in room layouts, beds/tables, wall/floor collision and animated interactable doors.
- The Sunken Sanctum is now a walkable underground corridor and vault chamber with collision walls/floor, an interactable entry gate, three rune plinths (solve in order 3 → 1 → 2), a rising vault gate and a one-time ancient supply cache.
- Guide cabin windows use warm emissive glass for a cozy dusk/night landmark accent.
- Per-chunk terrain collision and deterministic terrain generation.
- Forest rendering with MultiMesh batches rather than hundreds of separate tree nodes.
- Ten biome-specific shaders: each of the five biomes has its own ground-surface shader and foliage shader (Forest, Desert, Snow, Autumn and Swamp). Ground shaders add biome-tinted surface breakup; foliage shaders add biome palettes and animated wind sway.
- BSL-inspired visual treatment: layered terrain with grass/soil/moss/rock breakup, procedural bark grain, multi-layer wind animation for foliage and grass, animated turquoise water with directional flowing surface patterns, layered ripples, moving normal highlights, foam streaks and caustic highlights, filmic tonemapping, atmospheric fog, colour grading, soft shadows and restrained glow. A custom sky shader adds day-to-sunset gradients, drifting procedural cloud patterns, night stars and animated aurora curtains. Dynamic lighting shifts through cool nights and warm golden hours. This is a custom Godot approximation, not an exact port of Minecraft's BSL shaderpack.
- Four visual quality tiers tune shadow distance/softness, fog, ambient light, glow and colour grading.
- Sparse per-chunk scatter of imported CC0 forest props when the verified asset manifest is installed, with procedural scenery retained as fallback. The asset list includes tree variants, shrubs, ferns, grasses and flowering plants. The importer also selects small 1K-first Poly Haven PBR ground-texture sets for the five biomes (diffuse, roughness and normal maps when available), verifies each download checksum, and blends the diffuse maps into the matching terrain shader.
- Third-person and first-person camera toggle.
- Mobile virtual joystick, right-side touch camera drag, jump, sprint, interact, eat, drink, craft, place, save/load and graphics controls.
- Procedural player animation pass: smoother walk/run arm-and-leg gait, body bob, sprint lean, head motion, swimming gait blend and landing response.
- Added runtime `Skeleton3D` rigs for the explorer and all wildlife actors: independently posed arm/leg bones, quadruped leg bones, head look/graze poses, ear motion and tail motion. These are code-generated rigs driving the existing meshes; they are not imported production character/animal models or pre-authored animation clips. These are original procedural animations inspired by animated Minecraft resource-pack styles; imported skeletal character rigs are still a separate future upgrade.
- Survival values: health, hunger, thirst and stamina.
- Collectable wood, stone, berries and herbs with subtle idle motion and richer detail: bark grooves and cut wood rings, stone chips, berry stems and leafy herb accents.
- Inventory, food/water/medicine consumption and campfire crafting.
- Placeable campfires with layered animated flame meshes, flickering warm light, rising smoke particles, glowing ember particles, detailed stone ring/logs and a rest interaction.
- Craftable field shelters (8 wood + 4 stone) that can be placed and used as a rest point.
- Version 3 saves retain player-built campfires, shelters and discovered locations across reloads.
- Wildlife roster: deer, elk, moose, rabbits, foxes, boars, wolves, bears, mountain goats, bison and lynx, with species-specific silhouettes, antlers/horns, ear tufts, coat spots, chest patches, eye catchlights, cheek and muzzle markings, shoulder fur, tails, alternating gait, body bob, idle breathing and tail motion alongside wandering, fleeing and chase states. Population expanded to 24 spawned animals per world session, distributed across the Forest, Desert, Snowfields, Autumnwood and Swamplands habitats.
- Detailed Frontier Guide NPC with ranger hat, eyes, scarf, backpack flap/clasp, cross-body strap, belt, utility pouches and a three-stage gathering, campfire and exploration quest.
- Branching Frontier Guide conversations powered by SELODEV Dialogue Lite: choose quest updates, supply exchanges or end the conversation; dialogue choices trigger the existing quest and trade logic without replacing the game's inventory or save system.
- SELODEV Equipment Lite and Stats Lite are integrated into the Trail Hatchet: the equipment rig tracks the weapon slot, and the stat modifier changes melee damage from 9 to 22 while equipped, then restores it on unequip.
- Discoverable lake and cave locations with saved exploration progress.
- Achievement notifications for gathering, quest progress and first campfire.
- Day/night lighting, fog changes and a local rain-particle effect.
- Original procedural wilderness ambience synthesized locally at runtime (soft wind and distant bird chirps); no large audio file is required.
- Swimming movement in the lake area.
- Versioned JSON saves that retain inventory, quest progress and achievements while defaulting newly introduced fields when reading older saves.
- Optional imported forest-prop loader with safe procedural fallback when the external asset pack is absent.
- Manual GitHub Actions workflow for importing verified Poly Haven CC0 GLTF environment props plus biome-selected 1K PBR ground maps; asset credits are exposed in the in-game menu.
- Manual-only GitHub Actions workflow for cloud Android APK export; automatic APK runs are paused while the production asset pack is being assembled.

## What the player does (core gameplay loop)

Wild Frontier is a third-person wilderness survival and exploration game. You begin near the ranger cabin with basic supplies and meet the Frontier Guide, who introduces the valley's objectives.

1. **Gather:** explore the forest and collect wood, stone, berries and herbs. Keep an eye on hunger, thirst, health and stamina.
2. **Craft a safe camp:** collect at least 4 wood and 3 stone, craft a campfire kit, then place the campfire. It lets you rest and restore health/stamina.
3. **Prepare shelter:** collect 8 wood and 4 stone to craft a field shelter kit, then place it as another rest point.
4. **Explore:** find the lake to the west and the cave near the eastern ridge. Swim in the lake, follow trails and discover locations.
5. **Survive wildlife:** watch for hostile wolves, bears, boars and lynx. Other animals may flee when you approach. Gather food and water to keep your survival meters up.
6. **Complete the guide's quests:** return to the Frontier Guide after gathering, after placing your first campfire, and after discovering both the lake and cave. Completing the final exploration task opens the valley for free exploration.
7. **Continue your own run:** build camps, collect resources, explore, manage supplies and save your progress.

There is no fixed ending implemented yet; the current goal is to complete the guide's introductory quest chain and then survive and explore the valley freely.

## Controls

**Touch:** left virtual joystick to move; drag the right side to look. On-screen buttons provide jump, sprint, crouch, dodge, hit, equip, use, interact, view and menu actions. Open **MENU → Customize Touch Controls** to drag supported HUD controls, then adjust button size and opacity; choose **Save Control Layout** to keep the arrangement on the device or **Reset Control Layout** to restore defaults. The FPS and contextual interaction buttons can also be repositioned. Swimming activates automatically in the lake; use jump to rise.

**Keyboard:** WASD / arrow keys to move, Space to jump or rise in water, V to switch camera, E to interact and F5 to save. Click to capture the mouse and right-click to release it on desktop.

## Asset import

The repository includes a manual **Import CC0 Forest Assets** workflow. It downloads selected GLTF environment props and chooses 1K-first PBR ground textures for Forest, Desert, Snow, Autumn and Swamp from the Poly Haven public API. Each model dependency and texture map is checksum-verified; the generated manifest is committed with the imported assets. Terrain shaders blend the matching imported diffuse map into their existing biome palette, while roughness and normal maps are retained in the pack for the next material pass. The game keeps procedural scenery as a fallback when the manifest or an individual model is absent. Poly Haven assets are CC0; the importer records source pages and the in-game credits mention the provider. Run the workflow before measuring the asset pack's contribution to APK size.

## Android APK

1. Open the repository's **Actions** tab.
2. Select **Build Wild Frontier Android APK**.
3. Choose **Run workflow** only when an APK milestone is requested.
4. When the workflow succeeds, open its run and download the **WildFrontier-Android-APK** artifact.

The workflow uses Godot 4.5.2, matching export templates, Java 17 and Android SDK packages. The APK is built on GitHub's runner; gameplay runs on the Android device. Automatic APK builds are currently disabled so asset work does not create repeated APK artifacts.

## Current limitations

This is an evolving prototype, not a finished commercial-scale open-world game. The five biome regions currently use procedural terrain and shader palettes; they still need biome-exclusive vegetation, wildlife, climate hazards, resources and handcrafted traversal. Pinewatch cottages now have basic walk-in layouts and the Sunken Sanctum has a walkable rune-puzzle prototype; villagers with schedules/dialogue, dungeon enemies, deeper loot and boss progression still need implementation. Character and animal visuals are still procedural meshes rather than imported high-detail production models. The explorer and wildlife now have runtime `Skeleton3D` bone rigs with procedural pose blending, but imported character/animal meshes and authored animation clips still need a compatible, verified asset pack and Godot validation. Imported high-detail character/animal models, authored animation clips, deeper quests, boss encounters, a modular building-placement system, device-specific performance profiling and actual phone testing still need dedicated work. The latest shader, imported-texture pipeline and skeletal-rig changes have not yet been validated by the new headless Godot workflow or visually verified on a device. The expanded Poly Haven asset workflow has not yet been run, so those environment models and PBR maps are not in the repository yet and have not increased the APK size.


## Mobile controls and character polish
- Added circular HIT, EQUIP, and USE action controls with a gold-trimmed survival-game style.
- HIT performs a short-range wildlife strike; EQUIP toggles a visible trail hatchet; USE prioritizes healing, hydration, food, then nearby interaction.
- Reworked the virtual joystick to track active screen touches in viewport-to-control coordinates.
- Restored grass clumps close to the starting area and assigned an explicit MultiMesh visibility AABB to the grass batch.
- Improved the explorer's face, harness, backpack fittings, utility pouches, and equipment presentation.
- Expanded Arin's imported-rig field outfit with bone-attached shoulder harness straps, backpack bedroll and side pouches, cargo knee pads and hiking boots. The pieces follow the imported skeleton rather than floating as world-space props.
- Increased streamed forest trees from 38 to 42 per chunk and added a fourth varied canopy cluster per tree, with wider and more irregular crown silhouettes. Trees remain MultiMesh-batched to limit draw-call growth.
- Added weather-aware sky presentation: cloud cover builds during rain, aurora intensity responds to night and graphics quality, and fog color shifts with daylight and storms. Atmospheric fog density now follows the selected mobile quality preset instead of overriding it with one fixed value.
- Added animal idle head/ear motion and extra species-specific silhouette details, plus a subtle guide idle animation and collectible resource glows.
- Expanded the deterministic world resource field with up to 56 additional biome-weighted gathering spots across the wider map (desert stone/herbs, snowfield stone/wood, autumn berries/herbs/wood and swamp herbs/berries).
- Gathered resource nodes now enter a regrowth cycle instead of disappearing permanently: wood/stone return after 150 seconds, while berries/herbs return after 75 seconds.
- Improved wildlife ecology with grazing/foraging idle poses for herbivores, stronger nocturnal movement, and a per-animal attack cooldown with species-scaled contact damage.

These are procedural Godot models and code changes. The updated game has not yet been run on-device or build-tested; the movement and grass fixes still need visual confirmation in the next permitted build.


## Android performance pass
- Default world streaming radius reduced from a 5x5 chunk grid to a 3x3 grid around the player.
- Default terrain density reduced for trees, grass, shrubs, flowers, rocks, fallen logs and mushrooms while retaining MultiMesh batching.
- Default startup quality is now the **MOBILE** preset: lower shadow and glow cost, reduced foliage instance visibility, fewer wildlife actors and a smaller rain particle budget.
- Internal render viewport reduced to 960x540 in landscape orientation to lower GPU fill cost on mid-range phones; UI stretches to the screen.
- The existing graphics menu still allows players to raise quality manually. Higher presets may reduce frame rate on mobile.
- These are code-level performance reductions, not measured FPS claims; Galaxy A55 and other Android device testing is still pending.


## Character and creature rig roadmap

- The current player and wildlife still use the original procedural meshes and procedural gait. The latest asset-import pass is focused on verified environment models and biome PBR maps; it does **not** silently replace those meshes with unrelated characters.
- A production character/animal model pass still needs compatible, redistributable rigs that match the game's explorer and wildlife roster, plus a Godot import-and-animation validation pass. Those model files are not included yet.
- Do not treat the current procedural gait as a finished skeletal animation system. Imported rigged character and species-specific animal animation remain separate milestones.


## Project validation

A separate **Validate Godot Project** GitHub Actions workflow runs a headless Godot 4.5.2 resource import and script/shader parse pass. It does not export an Android APK, so it can catch project errors while the APK remains on hold until the agreed size milestone.

## Third-party code and licenses

- `addons/dialogue_lite/`, `addons/equipment_lite/`, and `addons/stats_skills_lite/` include selected SELODEV Lite source code, used under their MIT Licenses. Original copyright and license notices are preserved in each addon's `LICENSE` file. The rest of Wild Frontier's game systems remain its existing project code.
