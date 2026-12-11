# Knate & Elara — Game Design Overview

*Working title: **Knate & Elara: Fate of the Fight** (Episode I of IV)*

## Pitch

A hand-painted, top-down action-adventure in the spirit of classic 2D Zelda,
told like an animated storybook. A carefree prince who never wanted the throne is
betrayed by his own family, and wakes in a living forest, is taken in by a girl made half of vines — and carries a
necromancer's grimoire whose empty pages fill with the souls of the warriors he
defeats. When she is stolen by the King of the Dead, he must turn the dead
themselves into his army to bring her home.

**Pillars**

1. **Warm story, dark magic.** Cosy forest life and found family, set against a
   creeping necromantic threat. Every chapter has a quiet moment and a loud one.
2. **Readable, punchy combat.** Three-hit combos, i-frame dash, hit-stop and
   clear enemy telegraphs. Easy to learn, satisfying to master.
3. **The Grimoire.** Defeated champions become pages; pages become summons.
   Your army grows with the story — and changes how you fight.
4. **Painted worlds.** Every screen is hand-painted; characters have expressive
   dialogue portraits with a dozen emotions each.

## Characters

| Character | Role |
| --- | --- |
| **Knate** (16) | Exiled prince of Aldermere, keeper of the Grimoire. Carefree, kind, treats everyone as equal; trusts people too easily. Must learn what it means to protect people. |
| **Elara** (170) | Tree-Folk girl with vine hair and flowering shoulders. Bossy, warm, the best cook in Willowmere. |
| **King Aldric** | Knate's grandfather, the old king ("Prince!"). Sends his grandson and the Grimoire through a portal and stays behind, promising to come back. |
| **The relative** *(no name yet)* | A member of Knate's family who takes the treasury, soldiers and advisors, then the throne. |
| **Elder Willowbark** (1000) | Wise leader of the Tree-Folk; recognises the Grimoire. |
| **Thorn** (50) | Elara's loyal Tree-Folk friend; Knate's first ally after the abduction. |
| **Draegon** (500) | The Forest King, gone rotten, now serving Mortis. Episode I boss. |
| **Mortis** | The Dead Soldiers' King. Steals the finest cooks from every realm. |
| **The Dead Swordsman** | First soul bound to the Grimoire. Laughs a lot. Hits hard. |

**Theme:** a prince who never wanted to be king must learn what it means to protect people.
The opening is designed in [`OPENING_STORY.md`](OPENING_STORY.md).

## Core loop

Explore a painted region → talk, help, gather → fight through telegraphed
encounters → solve a light environmental puzzle → face a story boss → bind a new
soul to the Grimoire.

## Systems in the demo

* 8-direction movement, 3-hit combo with heavy finisher, dash with invulnerability.
* Companion AI (Knate follows and fights while you play Elara).
* Necro meter: landing hits fills the Grimoire; spend 50% to summon the Dead Swordsman.
* Enemy archetypes: ambush vipers, knights (armoured), Thornguards (heavy).
* Boss with three attack patterns and an enraged second phase.
* Puzzles: crystal push-block rune seal; Grimoire command choice.
* Activities: fishing minigame, foraging.
* Dialogue with emotion portraits, choices, voice blips; cinematic Director.
* Objective tracker + on-screen objective arrow; area banners; chapter cards.
* Checkpoint autosave, Continue, settings (audio, fullscreen, screen-shake, text speed,
  touch controls), keyboard / gamepad / touch support with matching button prompts.

## Season roadmap

| Episode | Region | New souls / mechanics |
| --- | --- | --- |
| **I — Fate of the Fight** *(this demo)* | Heartwood & Castle Thornhold | Dead Swordsman summon |
| II — The Frostveil | Snow peaks (painted *Valley* map exists) | Dead Archer (ranged summon), ice traversal |
| III — The Shattered Sea | Islands & ship | Dead Spearman (lane-clearing charge), sailing |
| IV — The Dead Lands | Mortis's necropolis | Command multiple souls, final rescue |

Sprite sheets for the Dead Archer and Dead Spearman are already in the project
(`assets/characters/dead_archer`, `dead_spearman`).

## Target platforms

PC (Steam) first, then Nintendo Switch and mobile (touch controls are built in).
Rendering uses Godot's Compatibility renderer so the same build runs on low-end
laptops, browsers and phones.
