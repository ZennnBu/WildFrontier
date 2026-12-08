# WildFrontier — Asset and Device Status

## Wildlife and animation
- The imported manifest currently contains 11 rigged animal models plus the imported explorer.
- Wildlife now shares danger alarms with nearby non-hostile animals, scans for nearby predators, uses species-sensitive awareness ranges and varies grazing behaviour by species.
- The imported-rig validation checks the explorer and all manifest animals. Visual animation quality still needs in-game review.

## Village and interactions
- Pinewatch Village contains five enterable cottages with furniture, shelves, storage, rugs, warm lighting and interactive doors.
- The Frontier Guide advances the existing multi-stage exploration quest and offers a once-per-game-day supply exchange after the main quest: 3 berries for 2 water.

## Dungeon progression
- The Sunken Sanctum includes the three-rune vault and four-stone echo chamber.
- Vault, treasure and echo rewards now restore their claimed/unlocked state from saved achievements, preventing reward re-claim after reloading.
- The main cache also awards one Ancient Relic.

## Environment and audio
- Five biome ground/foliage shader sets, streamed terrain chunks, instanced foliage, rocks, flowers and mushrooms are used for the wilderness.
- Procedural wind, birds, rain, material-specific footsteps and species calls are synthesized locally.
- Audio mix changes when entering Pinewatch Village or the cave region.

## Android performance and validation
- Mobile/medium/high/ultra foliage instance budgets are scaled by quality preset; the mobile preset is deliberately conservative.
- Godot headless validation and imported-rig checks run in GitHub Actions.
- Android APK export now also runs on pull requests that touch game source, project settings, export settings or assets.
- A successful CI export is not a physical-device test. FPS, touch controls, heat, memory use and long-session stability must still be checked on a real Android phone.

## Asset-size milestone
- The repository size last checked before this development pass was 45,090 KiB (about 44 MiB), not 100 MB.
- Do not add duplicate or filler files just to reach a size target. The 100 MB milestone requires additional useful, licensed models, textures, animation clips and audio assets, followed by an asset audit.
- The asset importer workflow is available for verified CC0 Poly Haven and Quaternius assets. Actual imported asset size must be checked after that workflow completes.
