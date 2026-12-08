# WildFrontier — Asset and Device Status

## Imported playable character

- The explorer model is stored at `assets/imported_models/character/explorer/Explorer.gltf`.
- The player controller loads the imported model at runtime and hides its procedural visual fallback when the imported scene and animation player are available.
- The imported-rig library generates fallback locomotion clips only when an imported character has a skeleton but no animation player.
- The rig validation checks the explorer skeleton and idle, walk, run, jump and swim animation selection.

## Imported wildlife roster

The current manifest contains 11 rigged animal scenes:

- Alpaca
- Bull
- Cow
- Deer
- Donkey
- Elk (Stag model)
- Fox
- Horse
- Husky
- Shiba Inu
- Wolf

The world spawn roster includes the imported species. Species without a matching imported scene continue to use the procedural creature fallback. The validation workflow now iterates the manifest instead of checking only the original four models, and verifies a skeleton plus idle, walk and run clip selection for every imported animal.

All listed Quaternius models are recorded as CC0-1.0 in the manifest. Review the source URLs and manifest before redistributing the project.

## Environment and world content

- The five biome ground-material sets use imported Poly Haven PBR maps when the asset importer has populated them.
- Imported forest props are optional; procedural foliage and scenery remain fallback content.
- Pinewatch Village has five walk-in cottages with basic furniture, lighting and interactive doors.
- The Sunken Sanctum has a walkable corridor, rune sequence, vault cache and a second four-stone echo sequence.
- Procedural terrain streaming remains the fallback for the wider wilderness.

## Automated validation

- Godot 4.4.1 headless project import and script/shader parsing run in GitHub Actions.
- Imported-rig validation checks the explorer and every animal in the manifest.
- The imported-rig workflow now runs for matching pull-request changes as well as pushes and manual dispatches.
- A green headless validation means resources and scripts passed the automated checks. It does not prove that animation looks correct in real-time gameplay or that the Android build runs on a physical device.

## Android and size status

- No physical Android device test has been performed by GitHub Actions.
- FPS, touch layout, heat, memory pressure, long-session stability and visual quality still require a real-device play test.
- The 100 MB source/asset milestone is not confirmed by this validation workflow. Check the repository's current size separately; GitHub's repository size value is reported in KiB and is not the exported APK size.
- The Android APK workflow remains manual. Do not treat a headless project validation as an APK build or a device test.
