GatherGlow 0.1.31 for World of Warcraft: Forever 1.60.1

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
resize together, apply immediately and remember your choice. Fishing pins keep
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
On characters with Skinning, GatherGlow temporarily requests an Interact Key
nameplate for a dead creature.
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
Faint blue fish mark 337 known fishing spots across 17 Azeroth zones, including
fishable wreckage and debris. Hover a saved pin to see:
Known fishing spot—may be empty
These pins mark possible locations, not confirmed active pools. Check the water
for an active pool when you get there. Native minimap tooltips take priority.
The included locations do not cover Forever's new zones.

Changes in 0.1.31
- Added the saved Marker size slider for world gathering markers and effects.
- Fixed restoring an older WoW preference over a manual setting change made
  while GatherGlow was running, including changing a setting away and back.
- Keeps the same master toggle and sound behavior. Skinning stays silent.
