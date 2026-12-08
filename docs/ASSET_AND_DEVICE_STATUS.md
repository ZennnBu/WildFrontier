# WildFrontier — Imported Models, Animation and Mobile Test Status

## Imported character and wildlife

- Imported one rigged full-body Quaternius explorer model (CC0 1.0).
- Imported four rigged wildlife models: deer, fox, wolf and stag (used for the elk species).
- Animal GLB files retain idle, eating, walking, galloping and jumping/transition clips. Only calm idle and locomotion clips are kept in the project.
- The explorer uses a runtime Skeleton3D rig with generated AnimationPlayer clips for idle, walk, run, jump and swim.
- Imported model scale is normalized before it is attached to the player or wildlife actor.
- Other wildlife species keep the existing procedural model fallback until matching imported models are added.

## Environment assets

- Six verified CC0 Poly Haven GLTF props are included: tree stump, pine roots, fern, grass, shrub and flower.
- Five 1K biome texture sets are included for Forest, Desert, Snow, Autumn and Swamp.
- Terrain shaders blend imported diffuse maps with the procedural biome palette. Roughness and normal-map support is wired into the material path; the normal-map importer is being expanded to include the provider's OpenGL normal-map key.
- Procedural terrain and scenery remain as fallback when an imported asset is unavailable.

## Validation

- The isolated Godot 4.4.1 imported-rig smoke test passed for the explorer and all four imported animal models.
- A separate full-project parse still reports a pre-existing parser error in another gameplay script. That unrelated section has not been changed as part of this asset task.
- The imported-rig workflow also checks the biome ground shaders for compilation errors.

## Android device testing

- A small FPS button has been added to the player HUD code. It toggles a diagnostics panel showing FPS, frame time, draw calls and video memory.
- The Galaxy A55 has not been physically tested from this workflow. Real FPS, touch response, thermals and visual quality still require running the game on the phone.
- No Android APK has been exported in this pass. The imported source assets currently add about 43.9 MiB before the latest normal-map expansion; this is not an APK-size measurement.
- The Android build remains held until the agreed APK-size milestone is reached.