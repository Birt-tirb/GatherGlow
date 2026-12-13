# GatherGlow

GatherGlow highlights nearby gathering targets in **World of Warcraft: Forever 1.60.1**. One master switch in **Esc > Options > AddOns > GatherGlow** controls the markers, sounds, spot recording and minimap pins. The separate **Show minimap pins** checkbox lets you hide pins while keeping the other features on. Four dropdowns let you pick built-in icons for herbs, ore, skinning, and fishing pins. Choices are saved and update the displayed icons as you change them.

The **Alert volume** slider in the same panel controls both herb and ore sounds from 0% to 100% in 5% steps. It defaults to 100% and remembers your choice. At 0%, alerts are muted while markers keep working. Changing the slider plays no preview and does not repeat a node's alert; the next eligible encounter uses the new volume. Game audio settings are unchanged, and skinning stays silent.

The **Marker size** slider changes herb, ore and skinning markers from **75% to 175%** in 5% steps, with **100%** as the default. The icon, glow and range flash resize together, apply immediately and remember your choice. Minimap pins keep their usual size. The existing Enable GatherGlow switch controls the markers at every size.

Each icon dropdown also includes **None**. For herbs, ore, and skinning, this hides GatherGlow's entire world marker, glow, and range flash. Herb and ore minimap pins follow **Show minimap pins**; when their icon choice is **None**, pins use the default GatherGlow leaf or crystal. Herb and ore sounds continue to follow **Alert volume**; skinning stays silent. For fishing, **None** hides the saved minimap pins and their tooltips. Choose another icon to show the world marker or fishing pins again. The saved None choice only affects GatherGlow's visuals.

## Saved gathering spots

GatherGlow automatically remembers herb and ore spots after you successfully gather and open their loot. Faint minimap pins use your chosen herb and ore icons and show **Known herb spot—may be empty** or **Known ore spot—may be empty** on hover. Repeat gathers of the same type within 10 yards merge into one spot. At 10,000 learned spots across the account, GatherGlow keeps existing spots and stops adding new ones.

Spots are learned from your gathers, using your location within gathering range; they are approximate possible locations rather than live spawn detection. They are saved for future visits and shared by characters on this account, with pins shown only for the current character's learned professions. Skinning is not recorded.

The separate **Show minimap pins** checkbox under **Esc > Options > AddOns > GatherGlow** controls all GatherGlow minimap pins, including fishing. It starts on. Turn it off to hide the pins while keeping world markers and sounds; new herb and ore spots continue to be saved while GatherGlow is enabled. Turning **Enable GatherGlow** off stops recording and hides the pins without deleting your saved spots. The world **Marker size** slider does not resize minimap pins.

The optional **Hide WoW interaction icons** checkbox in the same panel hides WoW's Interact Key icons as a group, including vendors, NPCs, furniture, corpse prompts, herbs and ore. It is **off by default** and leaves nameplates and minimap tracking alone. GatherGlow's own markers and sounds keep their existing settings. Your previous WoW setting is restored when you untick it or disable GatherGlow. Changes wait until combat ends. If an existing icon remains visible, move away and back so WoW refreshes the interaction target.

Markers and sounds follow the professions this character has learned: herbs need Herbalism, ore needs Mining, corpses need Skinning, and saved fishing pins need Fishing. This updates when a profession is learned or unlearned. Having the profession is enough; markers are not filtered by the node's required skill level.

- The default icons are a green leaf for herbs, an icy-blue crystal for ore, and an amber hide for corpses ready to skin. The marker pulses as you approach and flashes once when the target comes within Interact Key range.
- Skinning uses one silent marker on the corpse WoW selects for your Interact Key, with your selected skinnable corpse as a fallback when its nameplate is available.
- Herbs chime and ore plays an anvil strike once per encounter. During combat the cue waits until WoW can still detect a gathering target after the fight. Skinning is silent.
- Faint blue fish on the minimap mark 337 known fishing pool and wreckage locations across 17 established Azeroth zones. Hover a pin for "Known fishing spot—may be empty". Native minimap tooltips take priority. Pins indicate saved locations. A pool may be empty when you arrive.

GatherGlow follows the gathering target WoW selects for your Interact Key. With a skinning icon selected on a character who knows Skinning, it temporarily requests an Interact Key nameplate for a dead creature and restores the previous setting when you move away. Changes wait until combat ends when necessary.

For the amber hides to appear, learn Skinning and enable **Enemy Unit Nameplate** under **Esc > Options > Gameplay > Nameplates** so WoW can provide corpse nameplates. Hover the **Skinning setup** note in GatherGlow's options for these instructions; the note is always available.

## Install

Use the [CurseForge project](https://www.curseforge.com/wow/addons/gatherglow) or download this repository as a ZIP. If you are installing the source, extract it and rename the extracted folder to `GatherGlow`. Put that folder in `World of Warcraft/_forever_/Interface/AddOns` so that `GatherGlow_Camelot.toc` is directly inside it. Restart WoW to load the addon and its icon textures.

Turn GatherGlow off before uninstalling so it can restore any Interact Key settings it changed.

## Icon source

The four TGA textures ship with the addon. The Python scripts in [tools](tools) regenerate them with Pillow. Install Pillow with `python -m pip install Pillow`, then run the script for the icon you want to rebuild.

## License and credits

GatherGlow's original code, documentation, and artwork are available under the [MIT License](LICENSE).

The fishing locations are adapted from Wuild's GatherLite Forever database. See [the fishing data notice](PoolData-LICENSE.txt) for provenance and the accompanying license notice.

## Changelog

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
