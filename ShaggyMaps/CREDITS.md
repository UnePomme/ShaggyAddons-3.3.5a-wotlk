# ShaggyMaps: credits

- ShaggyMaps: new code by **Shaggy**. It does jobs that these addons do; none of their code, their lists or their
  pictures is used:
  - **Questie** (by its authors): quests on the map, the minimap and in tooltips
  - **TomTom** (by Cladhaire): an arrow that points to a place, and `/way`
  - **GatherMate** (by kagaro, xinhuan, nevcairiel and Ammo): nodes on the map and minimap
  - **Cromulent** (by phyber; after Cartographer_ZoneInfo by ckknight): a zone's levels, fishing skill and dungeons
  - **Mapster** (by nevcairiel): the map as a window, also in a fight
  - **Atlas** (by Dan Gilbert): maps of dungeons (see below for its pictures and their key)
  - **AtlasLoot** (by Hegarol and others): what bosses drop. None of its lists is used: what drops, and how often,
    is made from the server's own data by `build-loot.py`.
  - **NPCScan** (by Saiket): an alert when a rare creature is near
- Everything in `Data.lua` (where nodes are, zones' levels and fishing skill, dungeons and the ways into them) is
  made from the server's own world data (AzerothCore) by `build-maps.py`.
- The pictures of the Classic and Outland dungeons (`maps/*.blp`) are from **Atlas** by **Dan Gilbert**, unchanged,
  under the GNU General Public License, version 2 (see `maps/LICENSE-Atlas-GPLv2.txt`). So is the key to them
  (`legend` and `pages` in `Loot.lua`): which number on a picture is which boss or place. They are the one thing here
  that is another addon's: the game itself has no map of those dungeons. The Northrend maps are the game's own.
- `People.lua` (trainers and flight masters) is made from the same data by `build-people.py`.
- `RareData.lua` (rares, and where they are found) is made from the same data by `build-rares.py`. The horn (`sounds/`, in three
  loudnesses) was made for this addon from plain tones.
- `QuestData.lua` (quests, who gives them, where things are) is made from the same data by `build-quests.py`.
- `Arrow.tga` (the arrow, seen from 128 sides) is drawn by `build-arrow.py`.
- The icons are the game's own item and spell pictures.
- The look (`skin/`, shared by the Shaggy addons): artwork in `skin/textures` and `skin/statusbars` comes from
  **DiabolicUI** by **Lars Norberg** (Goldpaw), used unchanged under the MIT License (see
  `skin/LICENSE-DiabolicUI.txt`).
- The font `ShaggyReliquary.ttf` was drawn by Shaggy for these addons.
