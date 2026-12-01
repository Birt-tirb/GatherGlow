# GatherGlow

GatherGlow highlights nearby gathering targets in **World of Warcraft: Forever 1.60.1**. One switch in **Esc > Options > AddOns > GatherGlow** controls the markers, sounds, and fishing pins. Four dropdowns let you pick built-in icons for herbs, ore, skinning, and fishing pins. Choices are saved and update the displayed icons as you change them.

The **Alert volume** slider in the same panel controls both herb and ore sounds from 0% to 100% in 5% steps. It defaults to 100% and remembers your choice. At 0%, alerts are muted while markers keep working. Changing the slider plays no preview and does not repeat a node's alert; the next eligible encounter uses the new volume. Game audio settings are unchanged, and skinning stays silent.

Markers and sounds follow the professions this character has learned: herbs need Herbalism, ore needs Mining, corpses need Skinning, and saved fishing pins need Fishing. This updates when a profession is learned or unlearned. Having the profession is enough; markers are not filtered by the node's required skill level.

- The default icons are a green leaf for herbs, an icy-blue crystal for ore, and an amber hide for corpses ready to skin. The marker pulses as you approach and flashes once when the target comes within Interact Key range.
- Skinning uses one silent marker on the corpse WoW selects for your Interact Key, with your selected skinnable corpse as a fallback when its nameplate is available.
- Herbs chime and ore plays an anvil strike once per encounter. During combat the cue waits until WoW can still detect a gathering target after the fight. Skinning is silent.
- Faint blue fish on the minimap mark 337 known fishing pool and wreckage locations across 17 established Azeroth zones. Hover a pin for "Known fishing spot—may be empty". Native minimap tooltips take priority. Pins indicate saved locations. A pool may be empty when you arrive.

GatherGlow follows the gathering target WoW selects for your Interact Key. On characters with Skinning, it temporarily requests an Interact Key nameplate for a dead creature and restores the previous setting when you move away. Changes wait until combat ends when necessary.

For the amber hides to appear, learn Skinning and enable **Enemy Unit Nameplate** under **Esc > Options > Gameplay > Nameplates** so WoW can provide corpse nameplates. Characters with Skinning see a setup warning while GatherGlow is enabled and enemy nameplates are off.

## Install

Use the [CurseForge project](https://www.curseforge.com/wow/addons/gatherglow) or download this repository as a ZIP. If you are installing the source, extract it and rename the extracted folder to `GatherGlow`. Put that folder in `World of Warcraft/_forever_/Interface/AddOns` so that `GatherGlow_Camelot.toc` is directly inside it. Restart WoW to load the addon and its icon textures.

Turn GatherGlow off before uninstalling so it can restore any Interact Key settings it changed.

## Icon source

The four TGA textures ship with the addon. The Python scripts in [tools](tools) regenerate them with Pillow. Install Pillow with `python -m pip install Pillow`, then run the script for the icon you want to rebuild.

## License and credits

GatherGlow's original code, documentation, and artwork are available under the [MIT License](LICENSE).

The fishing locations are adapted from Wuild's GatherLite Forever database. See [the fishing data notice](PoolData-LICENSE.txt) for provenance and the accompanying license notice.

## Changelog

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
