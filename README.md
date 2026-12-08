# Wild Frontier

**A mobile-first 3D wilderness survival adventure** built with Godot 4 and the Compatibility renderer.

Wild Frontier uses an original colorful cinematic wilderness direction. It does not use GTA assets or copied game content.

## Implemented prototype systems

- Procedural rolling terrain mesh, forest scatter, rocks, cabin, lake surface and cave landmark.
- Third-person and first-person camera toggle.
- On-screen mobile virtual joystick, camera drag, jump, sprint, interact, eat, drink, craft, save/load, graphics and action controls.
- Survival values: health, hunger, thirst and stamina.
- Harvestable wood, stone, berry and herb resource nodes.
- Inventory counters, food/water/medicine consumption and a campfire crafting recipe.
- Wildlife prototypes with wander, flee and chase behaviours: deer, rabbits, boars, wolves and bears.
- Frontier guide NPC with a starter gathering quest.
- Day/night lighting cycle and a simple weather/fog state cycle.
- Four lightweight graphics presets that adjust fog and shadow distance/enabling.
- Local JSON save data stored in the Android app's user data directory.
- GitHub Actions workflow for cloud Android APK export.

## Controls

**Touch:** left virtual joystick to move; drag the right side to look. Use the on-screen buttons for jump, sprint, interact, eat, drink, craft, save/load, graphics and attack.

**Keyboard:** WASD / arrow keys to move, Space to jump, V to switch camera, E to interact, F to attack, F5 to save. Click to capture the mouse and right-click to release it on desktop.

## Build an Android APK

1. Open the repository's **Actions** tab.
2. Select **Build Wild Frontier Android APK**.
3. Choose **Run workflow**.
4. When the workflow succeeds, open its run and download the **WildFrontier-Android-APK** artifact.

The workflow uses Godot 4.4.1, its matching export templates, Java 17 and Android SDK packages. The APK is built on GitHub's runner; gameplay runs on the Android device.

## Current development status

This is an expanded gameplay prototype, **not yet a finished commercial-scale open-world game**. The current terrain is a single bounded region rather than an endless streamed world. Character and animal visuals are procedural placeholder meshes; full rigged models, animation sets, advanced pathfinding, proper swimming/climbing, full weather particles, deeper quest chains, boss encounters, a complete building-placement system and device-tested performance tuning still need dedicated implementation and testing.

The Android export workflow has not been run as part of this development pass. Do not treat the APK as verified until a workflow run succeeds and the game is tested on a phone.
