# ShaggyTooltips: credits

- ShaggyTooltips: new code by **Shaggy**.
- GearScore (`GearScore.lua`) is new code too. It works the number out with the scale that the **GearScore** addon by
  **Mirrikat45** made the common one in 3.3.5, so that it matches what players quote; none of that addon's code is used.
- Where items come from (`Sources.lua`): a list of facts (who drops, sells, rewards or makes an item) worked out from
  the world database of **AzerothCore** (azerothcore.org, GNU AGPL v3), with the profession items taken from the
  game's own tables. The list is data only; the code that reads it is new.
- Creatures (`Mobs.lua`): new code by Shaggy. It does what **MobInfo2** does (by Skeeve, Dizzarian and others); none of its
  code or data is used. The list (`Creatures.lua`) is worked out from the same AzerothCore world database.
- Appearances (`Transmog.lua`): new code by Shaggy. It does the job **transmogTip** does; none of its code is used.
  The collection comes from the server's own messages (AzerothCore's mod-transmog).
- The look (`skin/`, shared by the Shaggy addons): artwork in `skin/textures` and `skin/statusbars` comes from
  **DiabolicUI** by **Lars Norberg** (Goldpaw), used unchanged under the MIT License (see
  `skin/LICENSE-DiabolicUI.txt`).
- `skin/ExocetSmallCaps.ttf` is `skin/ExocetSmall.ttf` with its small letters redrawn as smaller capitals (so capital
  letters stand out); made by Shaggy from the same font file.
