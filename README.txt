GatherGlow 0.1.42 for World of Warcraft

Recent herb and ore pins fade for two minutes and brighten by five minutes.
This shows gathering history only. Older pins start at one recorded gather.
Settings include profession switches, minimap pin size, combat dimming and
a confirmed reset of saved herb and ore locations across characters.

Hover over any minimap pin from GatherGlow for approximate distance to the saved spot.
Hover over herb and ore minimap pins to see when you last gathered there.
Classic variants are experimental and have only been tested in simulations.

Game                            Version     Known fishing spots
Retail                          12.1.7      128 in Outland and Northrend
Forever                         1.60.1      337 in original Azeroth
Classic Era and Hardcore         1.15.9      337 in original Azeroth
Burning Crusade Anniversary      2.5.6      439 in Azeroth and Outland
Titan Reforged                   3.80.2     465 in Azeroth, Outland and Northrend
Mists of Pandaria Classic        5.5.4      128 in Outland and Northrend

The fishing list is partial. Herb and ore spots are learned as you gather.
Your settings and learned spots stay separate for each WoW installation.

Install
1. Close the game.
2. Copy the entire GatherGlow folder into your client's Interface\AddOns folder.
   For Retail, use World of Warcraft\_retail_\Interface\AddOns. For Forever,
   use World of Warcraft\_forever_\Interface\AddOns. Keep all .toc files together
   directly inside GatherGlow.
3. Start the game and enable GatherGlow in the AddOns list.

On or off
Open Esc > Options > AddOns > GatherGlow and use Enable GatherGlow.
It starts enabled and remembers your choice. Turn it off before uninstalling
so it can restore any Interact Key settings it changed.
On Retail and Forever, use Alert volume to adjust both herb and ore sounds from
0% to 100% in 5% steps. The default is 100%. At 0%, gathering alerts are muted
while the markers keep working. The chosen volume is saved. Changing it does
not play a preview or repeat the current node's alert; listen at the next node.
It affects GatherGlow's alerts without changing the game's audio settings.
On Classic, use Gathering sounds to turn the alerts on or off. Their volume
follows the game sound settings. Skinning stays silent on every client.
Use Marker size in the same panel to resize herb, ore and skinning markers
from 75% to 175% in 5% steps. The default is 100%. Icons, glows and range flashes
resize together, apply immediately and remember your choice. Minimap pins keep
their usual size. The existing Enable GatherGlow switch controls all sizes.
Markers and sounds only appear for professions this character has learned:
Herbalism for herbs, Mining for ore, Skinning for corpses, and Fishing for saved
fishing pins. The filter updates when you learn or unlearn a profession.
Nodes remain visible if your profession rank is too low to gather them.
Each icon dropdown offers six designs with previews, plus None. The original
GatherGlow, profession and resource icons are still available. Here are the new choices.
  Herbs        Sunbloom, Twin sprout and Violet lotus
  Ore          Ruby, Gold nugget and Amethyst cluster
  Skinning     Paw print, Claw marks and Ivory fang
  Fishing      Bobber, Wave and Goldfish
Choices apply immediately and are saved. Herb and ore pins use the same artwork
as their world markers. Your choice changes the artwork for the whole category.
For herbs, ore, and skinning, None hides the whole
GatherGlow marker and glow, including its range flash. Herb and ore sounds
still follow your sound setting. Skinning stays silent. For fishing, None hides the
saved minimap pins and their tooltips. Choose another icon to show it again.
For herbs and ore, None hides only the world marker. Their saved minimap pins
use the default GatherGlow leaf or crystal and follow Show minimap pins.
WoW's own icons are controlled by the game's settings; None only affects
GatherGlow. The existing master toggle still controls the addon as a whole.

WoW interaction icons
When available, use Hide WoW interaction icons to hide the game's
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
For a skinning marker, learn Skinning and enable Enemy Unit Nameplate under Esc > Options >
Gameplay > Nameplates so WoW can provide a corpse nameplate.
The Skinning setup note in GatherGlow's options always remains available.
Hover it for the nameplate setup instructions.

Herbs chime and ore plays an anvil strike once per encounter.
GatherGlow checks WoW's current gathering target without waiting for its
nameplate. A readable herb or ore cursor can trigger the existing sound
before a world marker is available. World markers still need a nameplate.
Actual cursor availability and detection distance are controlled by WoW.
The same node can chime again after it has been out of view for 25 seconds. Without a readable node ID, a one-second gap starts a new encounter. A previously known ID gets three seconds to return.
During combat, the addon waits and only chimes if WoW still detects the node
as the current gathering target after the fight. Skinning is silent.

On Retail and Forever, the marker flashes once and holds steady when WoW
reports the target in range. On Classic the marker keeps pulsing.

On the minimap
Herb and ore spots are learned after successful gathering with loot confirmation.
Hover over a herb or ore pin to see when you last gathered there. The tooltip
starts with "Last gathered just now" and updates in minutes, hours and days.
Times carry over between sessions. Pins from older versions show a time once
you gather there again. The spot may still be empty.

Repeat gathers of the same type within 10 yards update the saved time and
keep the original pin position. Characters on the same account and client
share up to 10,000 herb and ore spots. Once full, GatherGlow still updates
times for existing spots. Each type requires the matching profession.
Skinning locations are never recorded.

Show minimap pins under Esc > Options > AddOns > GatherGlow is a separate saved
checkbox for all herb, ore and fishing pins. It starts on. Turn it off to hide
the pins while keeping world markers and sounds. New herb and ore spots still
save while GatherGlow is enabled. The master toggle stops recording and hides
the pins without deleting saved spots. Marker size changes world markers only.

Faint fishing pins use your selected icon, a blue fish by default.
Hover a saved pin to see
Known fishing spot—may be empty
These pins mark possible locations, not confirmed active pools. Check the water
for an active pool when you get there. GatherGlow uses a separate tooltip and leaves native tooltips intact.
Classic estimates pin scale from minimap zoom. Indoor locations may be less
precise. See PoolData-LICENSE.txt and PoolDataExpansion-LICENSE.txt for credits.

Using saved gathering spots
1. Start the game with GatherGlow enabled on a character with Herbalism or Mining.
2. Gather and loot a herb or ore node with GatherGlow enabled.
3. Move a short distance away and hover over its pin. Look for "Last gathered
   just now". After a minute it changes to "Last gathered 1 minute ago".
4. Turn Show minimap pins off to hide all GatherGlow pins, then back on.
   World markers and sounds keep working while pins are off.
5. Reload or log back in and check that the learned spot is remembered.

Changes in 0.1.39
- Herb and ore tooltips show Last Gathered under Show minimap pins.
- Gathering again updates the time at the saved position.
- Fishing pins, world markers and sounds are unchanged.

Changes in 0.1.37
- Switching to another herb or ore node on the same nameplate now gives
  the new node its own in-range flash.
- Changing nameplates on the same node or briefly losing distance information
  no longer repeats the flash.
- The Interact Key target helps identify a new node for its chime when
  the nameplate cannot identify it.
- Saved settings, pins and detection range are unchanged. Skinning stays silent.

Changes in 0.1.36
- Added three original icons to each of the four existing dropdowns.
- Existing selections, sounds, minimap visibility and None still work as before.

Changes in 0.1.35
- One download now supports Retail 12.1.7 and Forever 1.60.1.
- Added Retail profession checks and gathering spells for alerts and pins.
- Added 128 known fishing spots in Outland and Northrend for Retail.
  Forever keeps its 337 locations across 17 original Azeroth zones.
- Each client has separate settings and saved spots. Existing Forever
  settings and learned spots carry over.
- Classic support is experimental and still needs in-game testing.
- Restart WoW after installing or updating.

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
