# ShaggyBars: credits

- ShaggyBars: new code by **Shaggy**. Bar numbering and the layout import follow Bartender4 (by Nevcairiel) so an
  existing Bartender4 setup carries over, and the cast bar position import reads Quartz's settings; no Bartender4 or
  Quartz code is used.
- The pet, focus and target's-target frames (`Units.lua`): new code by Shaggy. With the orbs, the target bar and
  the heal frames they do the job **SimpleUnitFrames** does; none of its code or art is used.
- The damage meter (`Meter.lua`): new code by Shaggy, a simple take on what **Details!** (by Tercio) does; none of
  its code or art is used. The names in its test are made up.
- The nameplates (`Plates.lua`): new code by Shaggy. They do the job **TidyPlates** (by danltiger) and
  **PlateBuffs** (by Cyprias) do, with the threat colours of **Threat Plates** (by Suicidal Katt); none of their code or art is used.
- The heal frames (`Heal.lua`): new code by Shaggy. They do the job **HealBot** does (HealBot Continued, by Strife);
  none of its code or art is used. Healing on its way is read from **LibHealComm-4.0** (by Shadowed) when another
  addon has loaded that library; the library is not included. The cure square on each frame does the
  job **Decursive** does (by John Wellesz, Archarodim); none of its code or art is used.
- The Diablo parts (`DiabloArt.lua`, `DiabloUnits.lua`, `PerfBar.lua`) and the Overlay (`Overlay.lua`, from ShaggyOverlay):
  Shaggy's own code from the ShaggyAIO pack.
  The orb drawing follows DiabolicUI's orb handler.
- Artwork and the Exocet font in `media/` come from **DiabolicUI** by **Lars Norberg** (Goldpaw), used unchanged under
  the MIT License (see `media/LICENSE-DiabolicUI.txt`).
- The look of the settings window (`skin/`, shared by the Shaggy addons): DiabolicUI artwork as above (see
  `skin/LICENSE-DiabolicUI.txt`); the Exocet font in `skin/` is the same face as the one in `media/fonts/`.
- `skin/ExocetSmallCaps.ttf` is `skin/ExocetSmall.ttf` with its small letters redrawn as smaller capitals (so capital
  letters stand out); made by Shaggy from the same font file.
- The Blizzard bar (`BlizzardArt.lua`): new code by Shaggy; the artwork is the game's own (Interface\MainMenuBar), not
  shipped here.
- `media/fonts/ExocetRoundO.ttf` is the Exocet font with a plain round O (the original O has a cross in it), as
  ShaggyOverlay used it.
- `skin/ExocetSmallCapsBig.ttf` is `ExocetSmallCaps.ttf` with its letters drawn a fifth bigger, for the game's
  floating names (which have no size to set); made by Shaggy from the same font file.
