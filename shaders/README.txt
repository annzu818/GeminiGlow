============================================================
  GeminiGlow Shader Pack  v0.1.0-beta.1
  Author: acl403
  (Japanese README is available in README_ja.txt)
============================================================

■ Overview
GeminiGlow is a lightweight, atmospheric Iris-exclusive shader pack
for Minecraft Java Edition.
Designed to balance clean vanilla-friendly playability with rich
environmental immersion, it combines natural sky, water, and shadow
rendering with a collection of toggleable unique visual gimmicks.

------------------------------------------------------------
■ Requirements
------------------------------------------------------------
- Minecraft Java Edition: 26.3 (Tested version)
- Required Shader Mod: Iris Shaders
* Note: This shader pack relies on Iris-specific optimizations
  (reduced-resolution buffers, conditional shadow pass skipping,
  and automatic block emission attributes). It is NOT compatible
  with OptiFine.

------------------------------------------------------------
■ Installation
------------------------------------------------------------
1. Place the downloaded ZIP file directly into your
   ".minecraft/shaderpacks" folder (do NOT unzip it).
2. Launch Minecraft 26.3 with Iris Shaders and open:
   [Options] -> [Video Settings] -> [Shader Packs].
3. Select "GeminiGlow" from the list and click [Apply].
4. Open [Shader Pack Settings] to switch performance presets or
   toggle individual features (English & Japanese menus supported).

------------------------------------------------------------
■ Key Features
------------------------------------------------------------
[Sky, Weather & Time]
- Time-of-day atmospheric scattering (sunrise, blue sky, sunset, night)
- Dynamic weather lighting across Clear, Rain, and Thunderstorm
- Procedural clouds, moving cloud shadows, and double rainbows after rain
- Lunar-linked night lighting (moonlight & Milky Way scale with moon phase)
- Lunar halos, Blood Moon on full moons, and auroras on select nights
- Twinkling stars, Milky Way band, and high-altitude cloud seas

[Lighting & Shadows]
- Smooth hardware-filtered real-time shadows
- Contact shadows (SSAO) for enhanced depth in corners and crevices
- Tinted environmental shadows and long sunset shadows
- Colored indirect lighting (vibrant blocks and lights bounce onto surfaces)
- Godrays (crepuscular rays) both above ground and underwater
- Smooth indoor/outdoor auto exposure and fast quarter-res bloom
- Dynamic hand light (torches, soul lights, lanterns, redstone with flicker)
- Automatic modded light block emission support via Iris attributes

[Water, Snow, Rain & Biomes]
- Depth-based water transparency, sky/sunset reflections, and rain ripples
- Translucent cascading waterfalls with spray and coastal shore foam
- Underwater lens distortion and sunlit underwater caustics
- Dedicated fog for powder snow and lava
- Sparkling snow crystals in sunlight
- Reflective rain puddles (with cloud reflections & ripples) and glossy wet leaves
- Pitch-responsive camera raindrops (intensifies when looking up outdoors,
  automatically turns off under roofs)
- Biome-specific atmosphere (humid cave mist & dust, eerie sculk fog,
  glowing swamp gas at night, bamboo forest light transmission)
- Custom lighting and atmosphere for the Nether and The End

[Unique Gimmicks (All Toggleable in Settings)]
- Bioluminescent Plants & 3D Fireflies (drifts outdoors, culled indoors)
- Sprint & Elytra Radial Blur + Edge Chromatic Aberration
- Cave Heartbeat Immersion (visual tension in unlit pitch-dark caves)
- Living Energy Pulse (glowing waves across redstone, sculk, and amethyst)
- Portal Gravitational Distortion & Chromatic Aberration
- Spyglass Thermography (thermal vision mode)
- Alien Sky (ringed planet & shooting stars; OFF by default)

------------------------------------------------------------
■ Controls & Usage Tips
------------------------------------------------------------
* Spyglass Thermography
  Move a spyglass to your offhand (default: F key) and right-click
  to zoom in and activate thermal vision mode.
  (Also activates with a spyglass in mainhand + a redstone item in offhand.)

* Dynamic Hand Light
  Simply hold a torch, soul torch, lantern, redstone torch, or other
  light-emitting item in either hand to illuminate your surroundings.

* Enabling Alien Sky
  Disabled by default. Go to:
  [Shader Pack Settings] -> [Unique Gimmicks] -> [Alien Sky] -> ON.

* Performance Tuning
  - Start by switching the profile preset to "Low".
  - Around bases with many chests, signs, or item frames, disabling
    "Block Entity Shadows" and "Entity Shadows" in [Shadow Settings]
    significantly improves FPS.
  - Turning off "Real-time Shadows" skips the shadow pass entirely.

------------------------------------------------------------
■ Technical Notes
------------------------------------------------------------
- Designed to keep the vanilla crosshair clean and readable.
- Uses Iris resolution scaling for performance: quarter-resolution
  bloom and half-resolution godrays, indirect lighting, and SSAO.

------------------------------------------------------------
■ License & Terms
------------------------------------------------------------
Please refer to LICENSE.txt for full license details.
- Videos, streams & screenshots: Allowed
- Personal modifications: Allowed
- Unauthorized redistribution or re-uploading: Prohibited

Official Page: https://modrinth.com/shader/geminiglow-shader-pack/

------------------------------------------------------------
■ Changelog
------------------------------------------------------------
v0.1.0-beta.1 (2026/12/31)
- Initial public beta release (tested on Minecraft 26.3 with Iris Shaders)