# GatherGlow

**GatherGlow 0.1.42** improves gather recording, alerts and minimap performance for **WoW Retail 12.1.7** and **WoW Forever 1.60.1**. [Download the latest stable release](https://github.com/Birt-tirb/GatherGlow/releases/latest).

GatherGlow marks the gathering target WoW selects for the Interact Key. By default, a green leaf marks herbs, a blue crystal marks ore, and an amber hide marks skinnable corpses. Each character sees only the professions they know.

## Install

Extract the entire `GatherGlow` folder into the chosen client's `Interface/AddOns` folder. For example, Retail uses `World of Warcraft/_retail_/Interface/AddOns/GatherGlow` and Forever uses `World of Warcraft/_forever_/Interface/AddOns/GatherGlow`. Keep the six `.toc` files directly in that folder. Each client picks its own file and stores settings and spots independently.

Start the game and enable GatherGlow in the AddOns list. Open **Esc > Options > AddOns > GatherGlow**. Turn the addon off in this panel before uninstalling so it can restore its temporary interaction settings.

## Client coverage

Retail and Forever are the supported clients. All Classic variants below are experimental and have only been checked in simulations.

| Client | Build targeted | Included fishing spots |
| --- | --- | --- |
| Retail | 12.1.7 | 128 across Outland and Northrend |
| Forever | 1.60.1 | 337 across 17 original Azeroth zones |
| Classic Era, including Hardcore and seasonal realms using the Era client | 1.15.9 | 337 across 17 original Azeroth zones |
| Burning Crusade Classic Anniversary | 2.5.6 | 439 across original Azeroth and Outland |
| Titan Reforged | 3.80.2 | 465 across original Azeroth, Outland and Northrend |
| Mists of Pandaria Classic | 5.5.4 | 128 across Outland and Northrend |

A world marker needs a nameplate. WoW controls which target is available and how far away it can be detected. On Retail and Forever, the marker flashes once when WoW confirms the target is in range. On Classic it continues pulsing. Classic minimap placement uses zoom levels and can be approximate indoors.

## Controls

- **Enable GatherGlow** controls world markers, sounds, spot recording and minimap pins.
- **Show minimap pins** hides or shows the pins independently. GatherGlow keeps learning spots while the master switch is on.
- **Marker size** scales world markers and their effects from 75% to 175%. Minimap pins keep their usual size.
- **Alert volume** sets herb and ore volume from 0% to 100% on Retail and Forever. On Classic, **Gathering sounds** turns both alerts on or off at the game's normal volume.
- **Hide WoW interaction icons**, where available, affects WoW's own icons for NPCs, vendors, furniture and gathering targets together. The default is off. Untick it or turn GatherGlow off to restore the previous setting. Changes wait until combat ends.

## Icon choices

Each dropdown offers six designs with previews, plus **None**. You can keep the original GatherGlow, profession or resource icon, or choose one of the new designs.

![The twelve new herb, ore, skinning and fishing icons](docs/icons-0.1.36.png)

| Dropdown | New icons |
| --- | --- |
| Herb icon | Sunbloom, Twin sprout, Violet lotus |
| Ore icon | Ruby, Gold nugget, Amethyst cluster |
| Skinning icon | Paw print, Claw marks, Ivory fang |
| Fishing icon | Bobber, Wave, Goldfish |

Choices apply immediately and are saved. Each design covers its whole category. For example, selecting Ruby marks all ore veins with a ruby. Herb and ore pins match their world markers. **None** hides the world marker, keeps herb and ore sounds and uses the default leaf or crystal for saved pins. For fishing, **None** hides the pins.

## What to expect

Herbs chime and ore plays an anvil strike once per encounter. A readable interaction cursor can trigger a cue before a nameplate appears. Combat delays the cue until WoW still detects the node after the fight. A node can chime again after 25 seconds out of view. With no readable node ID, a one-second gap starts a new encounter. A previously known ID gets three seconds to return.

Skinning stays silent. Enable **Enemy Unit Nameplate** under **Gameplay > Nameplates** and loot the corpse. GatherGlow shows one skinning marker, using the selected corpse as a fallback when its nameplate and skinning information are available. It temporarily requests a corpse interaction nameplate if a skinning icon is selected, then restores the previous setting when you move away.

GatherGlow learns approximate herb and ore locations after a successful gather with loot confirmation. Repeat gathers of the same type within 10 yards merge. Characters on the same account and client share up to 10,000 learned spots. At the limit, existing records stay and new spots stop saving. Skinning locations are never recorded.

Hover over a herb or ore pin to see **Last gathered just now** or how many minutes, hours or days have passed. The time updates after a successful gather and carries over between sessions. Older pins show a time once you gather there again. A spot may still be empty, regardless of how long ago you visited.

Faint minimap pins mark possible locations that may be empty. Herb and ore pins come from your own gathers. The fishing catalogue is partial and covers only the areas listed above. Fishing pins mark known pools and some wreckage. GatherGlow uses a separate tooltip and leaves native tooltips intact.

## Icon source and credits

The 16 TGA textures ship with the addon. The Python scripts in [tools](tools) regenerate them with Pillow.

GatherGlow's original code, documentation and artwork use the [MIT License](LICENSE). The fishing data comes from GatherLite and Extreme FishingKit. See the [Azeroth data notice](PoolData-LICENSE.txt) and [expansion data notice](PoolDataExpansion-LICENSE.txt) for attribution and licensing.

## Changelog

### 0.1.42

- Fixed empty loot windows and duplicate cast events inflating gather counts. GatherGlow checks the loot source when WoW provides a matching node ID.
- Preserved late loot across unrelated spell casts and cancelled pending records when a profession is switched off.
- Merged duplicate spot counts and corrected future timestamps on the next timed gather.
- Reduced missed chimes when node IDs are unavailable and repeat flashes when the same nameplate briefly disappears.
- Reduced redundant minimap and marker updates. Updated tooltip instructions. No new settings.

### 0.1.41

- Recently gathered herb and ore pins stay faint for two minutes, then brighten gradually until five minutes have passed. This shows gathering history only. The spot may still be empty.
- Adjust minimap pin size from 8 to 28 independently of world markers.
- Hover over herb and ore pins to see Times gathered. Older spots start at one because earlier versions did not track repeat gathers.
- Turn Herbalism, Mining, Skinning and Fishing on or off individually. Learned professions start enabled.
- Optionally dim world markers in combat. This starts off.
- Clear saved herb and ore locations, times and counts after confirmation. This affects all characters on the same account and game client. Fishing spots and settings stay intact.

### 0.1.40

Fixed missing tooltips on saved herb, ore and fishing pins. GatherGlow now uses its own tooltip to improve compatibility with other minimap addons.

Hover over a pin to see the approximate distance in yards. Herb and ore pins also show Last Gathered when a timestamp is available. No settings changes are needed.

### 0.1.39

Hover over a saved herb, ore or fishing pin to see the approximate distance in yards. The distance updates as you move, alongside Last Gathered for herbs and ore.

This is the straight-line distance to the saved spot. The spot may be empty. Use **Show minimap pins** to turn pins on or off.

### 0.1.38

**Last Gathered** is now on herb and ore minimap pins.

- Hover over a pin to see when you last gathered there, from **just now** to minutes, hours or days ago.
- Older pins keep their positions and show a time after your next successful gather there. Gathering again updates the time without adding a duplicate pin.
- Times carry over between sessions. With GatherGlow enabled, gathering still updates them when **Show minimap pins** is off.

The time shows your gathering history. The spot may still be empty. Fishing pins, world markers and sounds are unchanged.

### 0.1.37

Fixed missed and repeated alerts for nearby herbs and ore.

- Switching between two herbs or two ore nodes now gives the second node its own in-range flash when WoW reuses a nameplate.
- If WoW changes the nameplate on the same node or briefly stops reporting distance, the marker stays steady. Moving out of range and back in still triggers a fresh flash.
- GatherGlow can now use the Interact Key target to distinguish nearby nodes when the nameplate alone cannot identify them. This fixes a missed chime on the next node.

Your saved icons, volume and minimap pins carry over. Skinning stays silent. Detection range is unchanged.

### 0.1.36

Added **12 new icons** for WoW Retail and Forever. Each dropdown now offers six designs with previews, plus **None**.

- **Herbs** – Sunbloom, Twin sprout and Violet lotus
- **Ore** – Ruby, Gold nugget and Amethyst cluster
- **Skinning** – Paw print, Claw marks and Ivory fang
- **Fishing pins** – Bobber, Wave and Goldfish

**Restart WoW after updating** to load the new artwork. Open **Esc > Options > AddOns > GatherGlow** to choose your icons.

Your saved choices carry over, including **None**. Herb and ore pins follow your chosen icons and use the original leaf or crystal when the world marker is hidden. Skinning stays silent. Detection range and sounds are unchanged.

### 0.1.35

- Added support for **Retail 12.1.7** alongside **Forever 1.60.1** in one download. WoW loads the right files for your client.
- GatherGlow recognises Retail gathering professions and spells. Herb and ore alerts, silent skinning markers and learned minimap pins follow the professions your character knows.
- Retail includes **128 known fishing spots** in Outland and Northrend. Forever keeps its 337 locations across 17 original Azeroth zones. Faint pins mark places that may be empty.
- Each client keeps its own settings and learned spots. Your existing Forever settings and spots carry over.

**Classic compatibility is experimental.** Classic clients passed simulated checks and still need in-game testing.

**Installation**

Restart WoW after installing or updating. Open **Esc > Options > AddOns > GatherGlow** to adjust your markers, sounds and pins.

### 0.1.34

- GatherGlow now keeps your original WoW interaction settings if a value is temporarily unavailable. It retries blocked changes at longer intervals and respects manual changes.
- Skinning markers wait for a skinning cursor or confirmation that looting is complete. The same selected corpse stays steady when nearby targets change. Skinning stays silent.
- Unrelated loot windows no longer cancel a successful herb or ore gather. Saved spots survive gaps in the list, and repeat gathers exactly 10 yards apart merge correctly.
- The minimap checks a smaller area when you have many saved spots. Overlapping pins show the tooltip for the closest pin, and missing fishing locations get another chance to load.

Use **/reload** after updating from 0.1.32 or 0.1.33. If upgrading from 0.1.31 or earlier, restart WoW to load the gathering spot file.

### 0.1.33

- Fixes **None** hiding saved herb and ore minimap pins. It now hides only their world marker, glow and range flash.
- Keeps herb and ore pins under **Show minimap pins**, using the default leaf or crystal when the icon choice is **None**. Other icon choices still customize both world markers and pins.
- Preserves saved icon choices and learned spots. Gathering sounds and fishing's **None** option keep their existing behavior; skinning stays silent.

### 0.1.32

- Automatically learns herb and ore locations after successful gathers with loot confirmation, and saves them for later visits.
- Shows faint herb and ore minimap pins using your selected icons, profession filters and clear "may be empty" tooltips.
- Adds a saved **Show minimap pins** checkbox for herb, ore and fishing pins, separate from world markers and sounds. Hiding pins still allows new spots to be learned while the master toggle is on.
- Keeps the existing gathering alerts, world marker size and silent skinning. Skinning locations are not recorded.

### 0.1.31

- Added a saved **Marker size** slider from 75% to 175%, defaulting to 100%, under **Esc > Options > AddOns > GatherGlow**.
- Scales herb, ore and skinning icons, their glows and range flashes together. Changes apply immediately and follow the existing master toggle.
- Fixed restoring an older WoW preference over a manual change made while GatherGlow was running, including changing a setting away and back.
- Keeps the existing fishing pin size, profession filters and gathering sound behavior. Skinning stays silent.

### 0.1.30

- Added an optional **Hide WoW interaction icons** checkbox, off by default, for WoW's NPC, vendor, furniture, corpse and gathering interaction icons.
- Keeps GatherGlow's markers, None choices and gathering sounds under their existing controls.
- Restores the previous WoW icon setting when the option or GatherGlow is turned off, and waits until combat ends before changing it when needed.
- Works independently of learned professions and preserves the Options search fix.

### 0.1.29

- Added **None** to the herb, ore, skinning, and fishing icon dropdowns.
- None hides GatherGlow's marker and glow, or its saved fishing pins, while herb and ore sounds continue to follow Alert volume. Skinning stays silent.
- Choices apply immediately and are saved. The existing master toggle still controls the addon as a whole.
- WoW's native interaction-icon setting is unchanged by this update.

### 0.1.28

- Fixed the GatherGlow blocked-action warning when typing in WoW's Options search bar.
- Replaced the conditional skinning setup warning with an always-available Skinning setup note. Hover it for the Enemy Unit Nameplate instructions.

### 0.1.27

- Added one saved Alert volume slider for herb and ore sounds, from 0% to 100% in 5% steps.
- At 0%, alerts are muted while gathering markers keep working. Muted encounters do not queue a sound when you raise the volume.
- Combat-delayed alerts use the volume selected when combat ends, if the node is still detected. The existing encounter cooldown and profession filters remain in use; skinning stays silent.
- Uses the existing GatherGlow toggle and does not change game audio settings.

### 0.1.26

- Show gathering markers and sounds only for the current character's learned professions; saved fishing pins require Fishing.
- Update automatically when professions are learned or unlearned, using the same master toggle and saved icon choices.
- Only request corpse interaction nameplates and show the skinning setup warning for characters with Skinning. Skinning remains silent.
- Reduced saved fishing pins to half opacity to make their status as possible locations clearer.
- Added "Known fishing spot—may be empty" on hover while preserving minimap clicks and native tooltips.
- Herb and ore chimes can play before a nameplate is available when WoW provides a readable gathering cursor.
- Keeps the same encounter when a nameplate or readable node identity appears later, preventing duplicate chimes.
- World markers still require a nameplate. WoW controls whether cursor information is available and how far away a target can be detected.

### 0.1.25

- Fixed unwanted interaction nameplates on nearby friendly NPCs.
- Requests a corpse interaction nameplate only while needed and restores the previous setting when you move away.
- Nameplate setting changes wait until combat ends when necessary.
- Skinning remains silent and requires **Enemy Unit Nameplate** to be enabled.
