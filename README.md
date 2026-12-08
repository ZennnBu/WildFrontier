# Wild Frontier

**An Open World Survival Adventure** for Android.

Wild Frontier is a mobile-first 3D exploration and survival game built with Godot 4. It targets a colorful cinematic wilderness atmosphere with realistic lighting and environments while keeping rendering scalable for Android devices.

## Current prototype
- Godot 4 project using the Compatibility renderer.
- Procedurally assembled forest environment, terrain, rocks and a small cabin.
- Third-person player controller with first-person / third-person camera toggle.
- Basic keyboard movement and an on-screen jump/view HUD.
- GitHub Actions workflow for Android APK export.

## Build
Run the **Build Wild Frontier Android APK** workflow from the Actions tab. The APK is uploaded as the **WildFrontier-Android-APK** artifact when export succeeds.

## Mobile performance
The project starts with the Compatibility renderer and conservative shadow distance. Higher-quality assets, terrain streaming, touch movement controls, survival systems, wildlife and graphics presets will be added in later development phases.

## Important
This is an early playable foundation, not a finished game. Android export requires Godot 4.4.1 export templates and Android SDK tooling in the GitHub runner.
