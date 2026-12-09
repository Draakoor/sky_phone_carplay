# Sky Phone CarPlay

Sky Phone CarPlay is a standalone FiveM resource for in-vehicle infotainment. Drivers and passengers share playback in the same car. CarPlay reads the active Sky Phone's music library and plays YouTube tracks alongside server-hosted MP3 and OGG files. A CarPlay-specific version of xSound handles playback in the vehicle.

CarPlay also includes a mini-player, vehicle information and controls, front and rear cameras, and autopilot navigation to a waypoint.

## Requirements

- FiveM with OneSync enabled. [OneSync documentation](https://docs.fivem.net/docs/scripting-reference/onesync/)
- Sky Phone 1.7.0 or later, installed as `sky_phone`. CarPlay reads the library through `GetMusicLibrary`. [Sky Phone installation](https://github.com/sky-systems/sky_phone/blob/1.7.0/sky_phone/INSTALL.md) · [Music API](https://github.com/sky-systems/sky_phone/blob/1.7.0/MUSIC_API.md)
- ox_lib for CarPlay callbacks and the default notification and progress UI. Start it before CarPlay. [ox_lib releases](https://github.com/CommunityOx/ox_lib/releases)
- oxmysql with a working database connection. [oxmysql releases](https://github.com/CommunityOx/oxmysql/releases)
- ESX, QBCore, or Qbox with its supported inventory.

## Installation

1. Download `sky_phone_carplay.zip` from the release. Extract the `sky_phone_carplay` folder into your FiveM resources directory or a resource group. The ZIP includes the built interface. [Download the install package](https://github.com/Draakoor/sky_phone_carplay/releases/latest/download/sky_phone_carplay.zip)
2. Register the `radioinstaller` and `carplay` items. Set the allowed mechanic jobs and minimum grades in the resource's `config/config.lua`.
3. Configure the startup order in `server.cfg`. This example uses ESX. Substitute your framework and start your inventory and any selected UI providers before CarPlay.

   ```cfg
   ensure oxmysql
   ensure ox_lib
   ensure es_extended
   # ensure ox_inventory
   ensure sky_phone
   ensure sky_phone_carplay
   ```

4. CarPlay creates the `sky_phone_carplay` table on startup through oxmysql. The database user needs `CREATE`, `SELECT`, `INSERT`, and `DELETE` permissions. If the same database contains the legacy `homestory_carplay` table, CarPlay imports its vehicle installations and gives precedence to existing records in the new table.
5. Park the vehicle and switch off the engine. As an eligible mechanic, use the Radio Installer beside the vehicle. A successful installation consumes one CarPlay Module. The Radio Installer is reusable. Start the engine and press **F6** or run `/carplay`.

### Frameworks, vehicle ownership, and mechanic jobs

| Framework | `Config.CarPlay.Framework` | Inventory | Default vehicle table |
| --- | --- | --- | --- |
| ESX | `esx` | Native ESX inventory or `ox_inventory` | `owned_vehicles` |
| QBCore | `qb` | `qb-inventory` or `ox_inventory` | `player_vehicles` |
| Qbox | `qbox` | `ox_inventory` | `player_vehicles` |

The default framework setting, `auto`, detects a running core. For QBCore, start `qb-core` and your inventory. For Qbox, start `qbx_core` and `ox_inventory`.

`Config.CarPlay.MechanicJobs` maps each job name to its minimum grade. The default allows `mechanic` from grade 0. CarPlay validates the player's active job and grade on the server. With Qbox, select the mechanic job as the active job before starting the installation. [Qbox player data](https://docs.qbox.re/resources/qbx_core/types/player#playerjob)

```lua
Config.CarPlay.MechanicJobs = { mechanic = 1, tuner = 2 }
```

With `RequireOwnedVehicle = true`, CarPlay looks up the license plate in the framework's vehicle table. For a custom schema, set `OwnedTable` and `OwnedPlateColumn`.

### Inventory items

For `ox_inventory`, add these entries to `data/items.lua`.

```lua
['radioinstaller'] = { label = 'Radio Installer', weight = 750, stack = false, close = true, consume = 0 },
['carplay'] = { label = 'CarPlay Module', weight = 500, stack = true, close = true, consume = 0 },
```

For `qb-inventory`, add the entries to `qb-core/shared/items.lua`. Use images available in your inventory.

```lua
radioinstaller = {
    name = 'radioinstaller', label = 'Radio Installer', weight = 750, type = 'item',
    image = 'repairkit.png', unique = true, useable = true, shouldClose = true,
    description = 'Tool for installing CarPlay'
},
carplay = {
    name = 'carplay', label = 'CarPlay Module', weight = 500, type = 'item',
    image = 'electronickit.png', unique = false, useable = false, shouldClose = true,
    description = 'CarPlay installation module'
},
```

For native ESX inventory, register both items in the framework's `items` table. CarPlay registers `radioinstaller` as a usable item at startup. Follow your inventory or framework's setup instructions to reload item definitions after editing them.

## Notification and progress providers

Choose a notification and a progress provider independently in `config/config.lua`.

```lua
Config.Notify = 'ox_lib'
Config.Progress = 'ox_circle'
```

CarPlay calls each provider's client API directly and uses `ox_lib` for its own callbacks. [Notification adapters](https://github.com/Draakoor/sky_phone_carplay/tree/dev/sky_phone_carplay/source/bridge/client/notify) · [Progress adapters](https://github.com/Draakoor/sky_phone_carplay/tree/dev/sky_phone_carplay/source/bridge/client/progress)

Provider keys are case-sensitive. Use `auto` for either setting to select an available provider. If your selected resource is unavailable, CarPlay uses the corresponding Ox default. Start any optional provider before CarPlay.

### Notifications

| Config key | Resource |
| --- | --- |
| `ox_lib` (default) | `ox_lib` |
| `esx` | `es_extended` and its `esx_notify` |
| `esx_notify` | `esx_notify` |
| `qb` | `qb-core` |
| `qbox` | `qbx_core` |
| `17mov_Hud` | `17mov_Hud` |
| `RxNotify` | `RxNotify` |
| `Venice-Notification` | `Venice-Notification` |
| `ZSX_UIV2`, `ZSX_UIV2_default` | `ZSX_UIV2` |
| `aty_ui` | `aty_ui` |
| `aty_uikitv2` | `aty_uikitv2` |
| `brutal_notify` | `brutal_notify` |
| `codem-notification` | `codem-notification` |
| `codem-supreme-notification` | `codem-supreme-notification` |
| `core_notify` | `core_notify` |
| `cp_notify` | `cp_notify` |
| `cs_hud` | `cs_hud` |
| `frkn-uikit` | `frkn-uikit` |
| `hex_1_hud`, `hex_2_hud`, `hex_4_hud`, `hex_final_hud`, `hex_finalhud_v2`, `hex_future_hud`, `hex_genesis_hud`, `hex_hud_prem` | Matching HEX HUD resource |
| `lation_ui` | `lation_ui` |
| `msk_core` | `msk_core` |
| `mythic_notify` | `mythic_notify` |
| `okokNotify` (`okok_notify` alias) | `okokNotify` |
| `pnotify` | `pNotify` |
| `prims_hud` | `prims_hud` |
| `prism_uipack` | `prism_uipack` |
| `qs-interface` | `qs-interface` |
| `risk-notify` | `risk-notify` |
| `rtx_notify` | `rtx_notify` |
| `vms_notifyv2` | `vms_notifyv2` |
| `wasabi_notify` | `wasabi_notify` |
| `wasabi_uikit` | `wasabi_uikit` |
| `zenit_hud` | `zenit_hud` |

`default` is an alias for `ox_lib`. See the provider documentation for configuration and UI options. [17 Movement](https://docs.17movement.net/advanced-hud/usage-in-other-resources) · [ZSX notifications](https://zsx-development.gitbook.io/docs/resources/user-interface-v2/exports/interfaces/notifications) · [Lation UI notifications](https://lationscripts.com/docs/ui/notifications)

### Progress bars

| Config key | Resource |
| --- | --- |
| `ox_circle` (default) | `ox_lib` |
| `ox_bar` (`ox` alias) | `ox_lib` |
| `esx` | `esx_progressbar` |
| `qb` | `progressbar` |
| `mythic_progbar` (`mythic` alias) | `mythic_progbar` |
| `17mov_Hud` | `17mov_Hud` |
| `ZSX_UIV2` | `ZSX_UIV2` |
| `aty_uikitv2` | `aty_uikitv2` |
| `codem-supreme-hud` | `codem-supreme-hud` |
| `frkn-uikit` | `frkn-uikit` |
| `hex` | Running HEX HUD from the list above, excluding `hex_1_hud` |
| `jaksam` | `robberies_creator`, `jobs_creator`, or `drugs_creator` |
| `lation_ui` | `lation_ui` |
| `msk_core` | `msk_core` 4.1.0 or later |
| `prism_uipack` | `prism_uipack` |
| `risk-notify` | `risk-notify` |
| `rprogress` | `rprogress` |
| `wasabi` | `wasabi_uikit` |

A cancellation reported by the selected provider aborts installation. The HEX HUD and Jaksam APIs display timed bars, so CarPlay waits for the configured duration and the server then revalidates the installation. [ZSX progress bar](https://zsx-development.gitbook.io/docs/resources/user-interface-v2/exports/interfaces/progress-bar) · [Lation UI progress bar](https://lationscripts.com/docs/ui/progress) · [Wasabi UI Kit](https://docs.wasabiscripts.com/wasabi-scripts/core-ui-series/wasabi_uikit/exports)

## Controls

- Open the music library under **Musik → Mediathek**. Edit playlists in Sky Phone's Music app and use CarPlay's refresh button to reload the library. CarPlay plays songs in playlist order, starting at the selected track if you choose one directly.
- Press **Left Alt** to switch between using the interface and driving. Press **Esc** to close the interface or active camera. Music continues with the interface closed and stops for each player when they leave the vehicle. Turning off the engine or changing drivers ends the session for everyone.
- Set a waypoint on the GTA map. The driver can start or stop autopilot with **F7** or `/carplay_autopilot`.

## Build from source

| Path | Contents |
| --- | --- |
| `frontend/` | Vue source, assets, and build configuration |
| `sky_phone_carplay/config/` | Resource configuration |
| `sky_phone_carplay/source/bridge/` | Client UI adapters and server playlist integration |
| `sky_phone_carplay/source/client/`, `sky_phone_carplay/source/server/`, `sky_phone_carplay/source/shared/` | FiveM Lua scripts |
| `sky_phone_carplay/source/html/` | Generated NUI files loaded by the manifest |
| `sky_phone_carplay/sql/` | Database schema |

Use Node.js 22.13 or later and pnpm 11.25.0. Run these commands from the repository root.

```sh
cd frontend
pnpm install --frozen-lockfile
pnpm test
pnpm build
```

`pnpm build` writes the UI directly to `sky_phone_carplay/source/html/`. For a source installation, copy the inner `sky_phone_carplay/` folder into your FiveM resources directory after building. `pnpm dev` starts a browser preview with demo data.

## Third-party licenses

The bundled audio player adapts the positional volume calculation from Xogy's MIT-licensed xSound. The notices cover the bundled code and font. [Third-party notices](THIRD_PARTY_NOTICES.md) · [xSound source revision](https://github.com/Xogy/xsound/tree/7b345f8b409ccc165efec1f55123bf56106d37ac)
