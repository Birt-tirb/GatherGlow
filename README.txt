GatherGlow 0.1.34 for World of Warcraft: Forever 1.60.1

Install
1. Close WoW: Forever.
2. Extract the GatherGlow folder to World of Warcraft\_forever_\Interface\AddOns.
   GatherGlow_Camelot.toc should be directly inside the GatherGlow folder.
3. Start WoW: Forever and make sure GatherGlow is enabled in the AddOns list.

On or off
Open Esc > Options > AddOns > GatherGlow and use Enable GatherGlow.
It starts enabled and remembers your choice. Turn it off before uninstalling
so it can restore any Interact Key settings it changed.
Use Alert volume in the same panel to adjust both herb and ore sounds from
0% to 100% in 5% steps. The default is 100%. At 0%, gathering alerts are muted
while the markers keep working. The chosen volume is saved. Changing it does
not play a preview or repeat the current node's alert; listen at the next node.
It affects GatherGlow's alerts without changing the game's audio settings.
Use Marker size in the same panel to resize herb, ore and skinning markers
from 75% to 175% in 5% steps. The default is 100%. Icons, glows and range flashes
resize together, apply immediately and remember your choice. Minimap pins keep
their usual size. The existing Enable GatherGlow switch controls all sizes.
Markers and sounds only appear for professions this character has learned:
Herbalism for herbs, Mining for ore, Skinning for corpses, and Fishing for saved
fishing pins. The filter updates when you learn or unlearn a profession.
Nodes remain visible if your profession rank is too low to gather them.
Use the four icon dropdowns in the same panel to pick built-in icons for herbs,
ore, skinning, and fishing pins. Each has the original artwork, a profession icon,
and a resource icon. Choices are saved and update the displayed icons as you
change them.
Each dropdown also has None. For herbs, ore, and skinning, None hides the whole
GatherGlow marker and glow, including its range flash. Herb and ore sounds
still follow Alert volume. Skinning stays silent. For fishing, None hides the
saved minimap pins and their tooltips. Choose another icon to show it again.
For herbs and ore, None hides only the world marker. Their saved minimap pins
use the default GatherGlow leaf or crystal and follow Show minimap pins.
WoW's own icons are controlled by the game's settings; None only affects
GatherGlow. The existing master toggle still controls the addon as a whole.

WoW interaction icons
Use Hide WoW interaction icons in the same options panel to hide the game's
Interact Key icons as a group, including vendors, NPCs, furniture, corpse
prompts, herbs and ore. It is off by default and does not hide nameplates or
minimap tracking. GatherGlow's own markers and sounds keep their settings.
Your previous WoW setting is restored when you untick this option or disable
GatherGlow. Changes wait until combat ends. If an existing icon stays visible,
move away and back so WoW refreshes the interaction target.

In the world
A glowing marker shows the nearby gathering target WoW picks for your Interact
Key. The default icons are a green leaf for herbs, an icy-blue crystal for ore,
and an amber hide for corpses ready to skin.
Skinning uses one silent marker on the corpse WoW selects for your Interact Key.
Your selected skinnable corpse is a fallback when its nameplate is available.
GatherGlow uses WoW's widest Interact Key angle, so the marker can appear on
targets off to the side. It requests a 60-yard range, and WoW determines
which nearby target is actually available.
With a skinning icon selected on a character who knows Skinning, GatherGlow
temporarily requests an Interact Key nameplate for a dead creature.
It restores the previous setting when you move away. Changes wait until combat
ends when necessary.
For the amber hide, learn Skinning and enable Enemy Unit Nameplate under Esc > Options >
Gameplay > Nameplates so WoW can provide a corpse nameplate.
The Skinning setup note in GatherGlow's options always remains available.
Hover it for the nameplate setup instructions.

Herbs chime and ore plays an anvil strike once per encounter.
GatherGlow checks WoW's current gathering target without waiting for its
nameplate. A readable herb or ore cursor can trigger the existing sound
before a world marker is available. World markers still need a nameplate.
Actual cursor availability and detection distance are controlled by WoW.
The same node can chime again after it has been out of view for 25 seconds.
During combat, the addon waits and only chimes if WoW still detects the node
as the current gathering target after the fight. Skinning is silent.

The marker flashes once and holds steady when the target comes within Interact
Key range. It resumes pulsing if you move out of reach.

On the minimap
Herb and ore spots are learned after successful gathering with loot confirmation.
Faint pins use your selected herb and ore icons and show:
Known herb spot—may be empty
Known ore spot—may be empty
They mark approximate gathering locations for future visits, not confirmed
active nodes. Nearby repeat gathers merge. Saved spots are shared by characters
on this account, and each type requires the corresponding learned profession.
Skinning locations are not recorded. The account can store 10,000 herb and ore
spots in total. At that limit, existing spots stay and new spots stop saving.

Show minimap pins under Esc > Options > AddOns > GatherGlow is a separate saved
checkbox for all herb, ore and fishing pins. It starts on. Turn it off to hide
the pins while keeping world markers and sounds. New herb and ore spots still
save while GatherGlow is enabled. The master toggle stops recording and hides
the pins without deleting saved spots. Marker size changes world markers only.

Faint blue fish mark 337 known fishing spots across 17 Azeroth zones, including
fishable wreckage and debris. Hover a saved pin to see:
Known fishing spot—may be empty
These pins mark possible locations, not confirmed active pools. Check the water
for an active pool when you get there. Native minimap tooltips take priority.
The included locations do not cover Forever's new zones.

Using saved gathering spots
1. Use /reload after updating from 0.1.32 or 0.1.33. Restart WoW for a new
   installation or an upgrade from 0.1.31 or earlier.
2. Gather and loot a herb or ore node with GatherGlow enabled.
3. Move away and check its faint minimap pin. It marks a known spot that may
   be empty, not an active spawn.
4. Turn Show minimap pins off to hide all GatherGlow pins, then back on.
   World markers and sounds keep working while pins are off.
5. Reload or log back in and check that the learned spot is remembered.

Changes in 0.1.34
- Keeps original WoW interaction settings through temporary read failures.
  Retries blocked changes at longer intervals and respects manual changes.
- Waits for a skinning cursor or confirmation that looting is complete.
  Keeps the same selected corpse steady when nearby targets change.
- Saves gathers even if unrelated loot windows open. Preserves valid spots
  after gaps in the saved list and merges repeat gathers exactly 10 yards apart.
- Checks a smaller area for nearby minimap pins, shows the closest pin's
  tooltip and retries fishing locations that could not load.

Changes in 0.1.33
- Fixed None hiding saved herb and ore minimap pins. It now hides only their
  world marker, glow and range flash.
- Herb and ore pins follow Show minimap pins, using the default GatherGlow
  leaf or crystal when None is selected. Other icon choices still apply to pins.
- Preserves saved icon choices and learned spots. Sounds and fishing's None
  option keep their existing behavior. Skinning stays silent.

Changes in 0.1.32
- Added learned herb and ore spots with faint minimap pins and clear tooltips.
- Added the separate Show minimap pins checkbox; hiding pins keeps recording on
  while the master toggle remains enabled.
- Keeps the existing alerts and world markers. Skinning stays silent.

Changes in 0.1.31
- Added the saved Marker size slider for world gathering markers and effects.
- Fixed restoring an older WoW preference over a manual setting change made
  while GatherGlow was running, including changing a setting away and back.
- Keeps the same master toggle and sound behavior. Skinning stays silent.
