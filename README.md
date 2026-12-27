# Web Developer Simulator

A playable Roblox Studio simulator project built with Luau and Rojo.

## Gameplay
- Bright cartoon office generated automatically at server start, with a guaranteed spawn and workstation.
- First-person movement; walk to the computer and press **E**.
- Complete client website orders to earn coins and XP; level progression unlocks better-paying contracts.
- Upgrade your PC to reduce build time.
- Expand your office and hire developers for a bonus on every delivery.
- Cash, XP, level, PC, office and employee progress are saved with Roblox DataStoreService (periodic, leave and shutdown saves).

## Open and run
1. Install Roblox Studio and Rojo 7.8.1 (CLI and Studio plugin).
2. Clone this repository and run `rojo serve` in its folder.
3. In Roblox Studio, open a Baseplate and connect the Rojo plugin.
4. Press **Play**. Publish the place and enable **Game Settings → Security → Enable Studio Access to API Services** to test DataStore saving in Studio.
5. For a downloadable place file, open the repository's **Actions** tab and wait for **Build Roblox place** to finish; the workflow publishes `WebDeveloperSimulator.rbxl` as the `latest-build` release.

## Controls
- WASD: move; mouse: look.
- E: interact with the computer.
- Escape: close the computer panel.

## Structure
- `src/server/Main.server.lua`: world, orders, progression, server-side purchase checks, DataStore saving.
- `src/client/Main.client.lua`: first-person controls and UI.
- `default.project.json`: Rojo mapping.

Note: the source is committed here; Roblox Studio runtime testing and publishing the experience to Roblox still require opening the generated place in Studio.
