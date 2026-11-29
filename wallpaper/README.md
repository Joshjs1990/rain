# Rain Wallpaper (experimental personal fork)

A desktop-level, click-through AppKit window per display hosts the original Rain Metal renderer. The existing screen saver and its workflow are unchanged. The wallpaper camera is fixed, with no camera overscan or zoom: the glass, street and clock no longer drift with the camera, while rain, traffic, reflections and condensation remain animated.

Build: run **Build Rain Wallpaper** in Actions, download the Rain-Wallpaper artifact, unzip it and then unzip RainWallpaper.zip. Move the app into Applications before launching. macOS 26+ on Apple Silicon required. The app is ad-hoc signed, not notarized. Verify the artifact came from your own workflow before using Apple's Open Anyway approval.

Use the cloud-and-rain menu bar icon to enable or disable, toggle the clock, choose 15/30/60 FPS, cap to 15 FPS, regenerate the scene, or enable launch at login. Quit restores the original desktop wallpaper. The rendering width is capped at 1920 pixels to reduce GPU load. Rendering pauses on display sleep and session switch; it does not yet detect obscured desktops or automatically detect battery state. No private APIs, no network access. Custom photos can be added at build time using the original background file convention.

Desktop stacking, Spaces, Stage Manager, multiple monitors, login item approval and actual GPU use require testing on a real Mac. The cloud build only verifies compilation, packaging and the signature, not runtime behavior. This is an experimental personal modification of the original project; no upstream license was found, so do not redistribute outside the permissions granted by the author.
