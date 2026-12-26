# Episode I — Fate of the Fight (Forest Realm) · Redesign

*Built from the two Canva docs ("Project Knate" scene plan and "ProjectNecromancer" overview), plus what is
already built in the game (`src/levels/*`). Most of Episode I already works, so this is a **fix-up**:
every scene here maps to a level that already exists. Names marked **(proposed)** are placeholders.*

---

## 1. What needs fixing

| # | Problem | Where | Fix |
|---|---|---|---|
| 1 | **The Swordsman's page fills by itself** while Knate is knocked down. Nobody was defeated. | `elara_home.gd` abduction | During the abduction Knate lands **one hit that breaks a dead soldier's sword**. That soldier crumbles, and his soul goes into the book. The page art is already "a skeleton with a broken sword", so the story now matches the picture. This sets the Grimoire rule for the whole saga. |
| 2 | **Three souls at once** (Swordsman, Spearman and Archer in the castle basement, one Canva doc). | Canva "Knate Get Free" | Dropped. **One soul per episode**, as GAME_DESIGN.md says: Swordsman (I), Archer (II), Spearman (III). |
| 3 | **Draegon's page is a "winged silhouette"**, which clashes with the Archer as page two. | `throne_arena.gd` | Draegon's soul **refuses** the book. The page fills with **thorns, not ink**: a locked page that pays off in Episode IV. Or remove the line. |
| 4 | **Elara's magical cooking** is the reason Mortis takes her, but it never matters in gameplay. | Whole episode | **Elara's Flasks**: every dish she teaches becomes a carried item that heals *and refills the Necro meter*, because her food feeds the dead too. The theme becomes a mechanic. |
| 5 | **How does Mortis know about Elara?** Nothing sets it up. | Heartwood | Tree-Folk custom: they leave food for their ancestors at the **Three Statues** (Water, Forest, Land, from your Canva notes). Elara's offerings are so good *the dead notice*. Rumours of missing cooks grow over time. |
| 6 | **Knate gets captured by losing an unwinnable fight** (Canva: "fight… Knate defeated and caught"). | `castle_grounds.gd` | Players hate scripted losses. Knate **wins** the patrol fight, then gets caught in a **thorn snare** Draegon sets off from the walls. A cutscene, not a fail state. |
| 7 | **Thorn's rescue mission** (Canva) and **Rook in the prison** (game) are two versions of the same scene. | Prison / vault | Merge them: Rook guides Knate, and **Thorn arrives through the roots** in the vault to help with the puzzle, then frees Rook. Each Tree-Folk character gets a payoff. |
| 8 | **52 days with 13 events** | Life | The calendar starts after the first dinner. See Act II. |
| 9 | **Knate never thinks about his grandfather** after the prologue. | Prologue / Day 30 | One quiet beat on Day 30 (Grandpa promised to come back), and the King's line in the prologue sets the Grimoire rule. |
| 10 | **Nothing links the forest to the snow.** | Ending | **Elara plucks her own shoulder blossoms** and drops them as a trail. Knate finds the first one at Thornhold, which leads straight into Episode II Scene 1. |

---

## 2. Story in one paragraph

Aldermere falls to Knate's own family: a relative he trusted takes the treasury, the soldiers and the advisors.
Knate's grandfather, **King Aldric**, holds the basement long enough to throw his grandson, and the Grimoire,
through a portal, and promises to come back for him. Knate wakes in the Heartwood, where **Elara**, a Tree-Folk girl
who cooks "the way other people sing", takes him in. Over the following weeks he stops looking for a way home.
But her offerings at the Three Statues draw something from the other side, and in other
villages cooks start disappearing. On the last night **Mortis's dead soldiers** take her. Knate breaks
one soldier's sword, and his first soul writes itself into the book. The only road east runs through
**Castle Thornhold**, where **Draegon**, the rotting Forest King, sells travellers to Mortis in exchange for a
cure. Captured, freed by the dead, helped by Thorn and Rook, Knate defeats Draegon. He finds Elara's first
blossom on the castle road and follows it into the snow.

**Theme:** *home is what you choose.* Knate loses one home and finds another, then loses that one too, and
sets out to bring it back.

---

## 3. Cast

| Character | Role | Change |
|---|---|---|
| **Knate** (16) | Exiled prince, Grimoire keeper | A carefree prince who never wanted the throne and trusts too easily (see `OPENING_STORY.md`). Gets the Grimoire from his grandfather in the prologue. |
| **Elara** (170) | Tree-Folk cook, love interest | Her recipes become **Elara's Flasks**. She leaves the blossom trail (her choice, even while captured). |
| **King Aldric** | Knate's grandfather, the old king; calls him "Prince" | One line sets the rule: *"It keeps only the souls of those who fall to you. Never take what isn't given."* |
| **Elder Willowbark** (1000) | Tree-Folk leader | Recognises the Grimoire. Warns about the statues' offerings on Day 20. |
| **Thorn** (50) | Elara's friend | Brings the news and the flasks (already in the game). **New:** comes through the roots in the vault, helps with the puzzle and frees Rook. |
| **Rook** (exists) | Prisoner in Thornhold | Brannoch's brother. Gives the puzzle hint. **New:** gets home in the epilogue. |
| **Brannoch** (exists) | Willowmere villager | Rook's brother. Mentioned on Day 7 so the prison meeting means something. |
| **Draegon** (500) | Forest King, boss | Motive: **the rot.** He is dying from the inside, and Mortis promised to stop it if Draegon sends him travellers and cooks. |
| **Mortis** | Big bad | Seen only in the abduction. *"The master hungers for her cooking."* |
| **Dead Swordsman** | First soul | Now *earned*: the soldier whose sword Knate broke. Laughs. Hits hard. |

---

## 4. Mechanics used in Episode I

* **Combat:** 3-hit combo, dash i-frames, hit-stop (already built).
* **Grimoire:** hits fill the Necro meter; summon the Swordsman at 50% (already built). Rule set: *souls are earned*.
* **Elara's Flasks (new, small):** a 2–3 slot healing item. Each recipe learned at home = +1 slot or a
  stronger flask. A flask also gives **+25% Necro**. This replaces generic heart pickups as the main healing.
* **Snake bestiary (from Canva):** Basic, Ambush (exists as viper), **Speedy**, **Tank** (rock-scaled, slow) and
  **Spitter** (ranged venom). Spread them over the forest scenes, one new snake per area, so each map teaches something.
* **Life activities:** fishing, foraging, market errands, chasing chickens into the basket net (Canva, a small fun extra).
* **Puzzles:** crystal pylon rune plates (exists). Optional extra from Canva: **3-ring rotate lock** on the throne door.

---

## 5. Scene by scene (mapped to existing levels)

### PROLOGUE — The Boy Who Didn't Want to Be King · `prologue_basement`
*Redesigned December 2026 from the owner's opening story. Full design: [`OPENING_STORY.md`](OPENING_STORY.md).*
* **Story:** An illustrated storybook tells Parts One to Three: the carefree prince, the relative who takes
  control, the night Grandpa wakes him ("Prince! Get up!").
* **Gameplay:** A playable chase up the basement stairwell with Knate's own soldiers behind him. Stop too long and
  they catch him (restart from a checkpoint). Then hold the stairs while the portal opens.
* **Ending:** "Being a king isn't about wearing a crown." Grandpa stays behind and promises to come back.

### ACT I — The Heartwood *(Elara's chapter)*

#### 1 · The Clearing · `heartwood_clearing`
Part Five of the opening: a storm circle in the sky, Knate drifts down, calls for Grandpa, is completely alone and
collapses. Elara (playable) picks up his book and skull-hilt sword, wakes him from a nightmare, hands them back and
says "Come with me." He follows her. **Quiet moment.** (See `OPENING_STORY.md` 3.6.)

#### 2 · Whispering Falls · `whispering_falls`
Fish with Elara, first **Ambush Snake**. She talks about the falls. **Teach:** fishing and basic combat (as Elara).

#### 3 · The Bramble Maze · `berry_maze`
Berries + Sweet Fresh Water. **Speedy Snake** introduced. Elara explains her cooking: *"Gran's recipes. She said good
food is a kind of magic."* (foreshadowing)

#### 4 · Willowmere · `treefolk_village`
Market, Elder Willowbark, Thorn, Brannoch. **The Three Statues** (Water, Forest, Land): Elara leaves an offering,
*"for the ones who came before."* A cold wind blows out the candles. (First hint that the dead are listening.)

#### 5 · Elara's Home — First Dinner · `elara_home`
The dinner already in the game ("River-fish, crisped over applewood…"). **New:** Elara gives Knate his **first flask**.
The tutorial for Elara's Flasks.

#### 4–13 · The Heartwood tour · `src/levels/heartwood.gd` (built December 2026)
From the owner's gameplay storyboards. After the maze Elara walks Knate through every place in Willowmere on the
way home, with an introduction at each map and the objective arrow pointing the way across maps:

| Map | Storyboard scene | Story beat / task |
|---|---|---|
| `forest_bridge` River Bridge | 4 · flower garden | Pick three flowers for the Statues (required). |
| `forest_farm` Forest Farm | 5 · farm | Farmers at work. Optional: plant Bramble's 4 seedlings (carrots for dinner). |
| `forest_lake` Lakeside Dock | 6 · fruit grove | Optional: shake loose a mango, a banana and a coconut. |
| `forest_south` Sandy Approach | 7 · Thorn's home, animals | Meet Thorn (required). Cows, sheep, chickens. |
| `forest_bank` East Riverbank | 8 · colony entrance, statues | Leave the flowers at the Three Statues; the candles gutter (required). |
| `forest_crossroads` Crossroads | 9 · park, Elder's home | Children playing; meet Elder Willowbark at his tree (required). |
| `forest_east` Eastern Road | 11 · colony | Optional: catch Mother Moss's three runaway hens (eggs for dinner). |
| `forest_bend` Market Approach | 12 · colony, stalls | Optional: find Burdock's ball. |
| `village` Willowmere Market | 13 · market | Shopkeepers calling out; then the south road home. |
| `home` Elara's Glade | 10 · Elara's home | The first night, playable as Knate: look around while she cooks (her parents' empty chairs), dinner uses what you gathered, choose where to sleep, and next morning she finds him on the floor. |

Every map is populated in code: villagers with jobs (farmers hoe, shopkeepers call out, Rootwarden guards patrol,
children play) and animals/insects (`src/world/critter.gd`). After the abduction the same people say worried
lines instead. New props are drawn by `tools/story/heartwood_art.py`; new sounds by `tools/story/world_sfx.py`.

### ACT II — 52 days in Heartwood · `life.gd`

The forest tour and first dinner take place before the calendar starts. The first
morning at Elara’s home is Day 1. Job resets and story dates share one clock.
The downstairs bed advances one day or skips to the next event. Outing evenings
advance to the next morning. The other 39 days are available for free play.

| Day | Event | What happens |
|---|---|---|
| 1 | A Place to Stay | Elara finds Knate on the floor and introduces free exploration. |
| 2 | The Spare Key | Elara shows Knate the hidden latch. |
| 3 | Two Places at the Table | They choose where to sit together. |
| 5 | Market Day | Knate runs errands in Willowmere and hears about a missing cook. |
| 7 | The Fishing Contest | Elara leads at the falls. Knate cooks dinner. |
| 10 | The Neighbours | The farmers ask for help by name. |
| 15 | A Cooking Lesson | Knate tries the fish again. |
| 20 | The Harvest | Collect cherries in the maze and learn Elara’s family tune. |
| 30 | Grandfather’s Hands | Knate shares a memory of Aldric. |
| 40 | The Waiting Tree | Knate gets the tune right. |
| 50 | Where We Met | Walk to the clearing and receive the vine bracelet. |
| 51 | Plans for Tomorrow | They imagine a bench for two. |
| 52 | An Evening Together | Choosing dinner in the garden starts Act III. Declining keeps free play open. |

The four outings reuse the existing playable scenes. The new home conversations are draft story beats.

### ACT III — The Night They Came · `elara_home`
* **Abduction (changed):** Mortis's dead soldiers come in. Knate gets **one playable moment**: a 10-second fight where
  he can't win, but his third combo hit **breaks one soldier's sword**. That soldier collapses, and his soul is pulled into the book.
  Then Knate is knocked down. Mortis: *"The boy is nothing."*
* Ink spreads on page one: **the skeleton with the broken sword**.
* Thorn arrives, gives the news and the flasks (already in the game). *"The only road east runs through Thornhold."*

### ACT IV — Castle Thornhold

#### 6 · The Thornwood · `thornwood_path`
Knate travels alone for the first time. A scout (exists) warns about the Thornguard. All five snake types mixed, plus the first Thornguard patrol.
**New:** a crushed blossom on the path. *She's alive.*

#### 7 · The Castle Grounds · `castle_grounds`
Thornguard ambush. **Change:** Knate **wins** the fight. Then the ground opens: **thorn snare** set off by Draegon from the wall.
*"The Mortis boy. Bring him down."* Fade out.

#### 8 · The Dungeon · `castle_prison`
Wake in a cell, sword gone. The Grimoire opens: **first summon** of the Swordsman, who breaks the bars, with the "Dance?" joke choice (keep it,
it's great). Meet **Rook**. Get the sword back from the rack. Escape.

#### 9 · The Crossroads Vault · `castle_vault`
Clear the Thornguard, then the **crystal pylon** rune puzzle (exists).
**New (built):** after the guards fall, **Thorn rises through the roots** in the floor: *"Tree-Folk can go anywhere the stone is old enough."*
He goes back to free Rook and the other prisoners, and Knate solves the seal alone. (Possible later addition: Thorn holds a pylon as a co-op step.)

#### 10 · The Throne · `throne_arena`
* **Draegon** boss (3 attack patterns + enraged phase 2, already built).
* **Motive reveal mid-fight:** at 50% his bark cracks open and **black rot** shows underneath. *"He promised me spring again. One more
  season. That's all I wanted."* A sad villain, matching Isolde in Episode II.
* **Defeat:** his soul **refuses** the book. The page fills with thorns, not ink (a locked page for later). Dying words: *"Gone east…
  past the snows…"* (exists).

### EPILOGUE — The Road East
* Back in Willowmere: **Rook and Brannoch reunite** (Thorn brought the prisoners home).
* Willowbark gives Knate a **map** (Canva) and a warning about the snow lands.
* On the castle's east road Knate finds **Elara's second blossom, frozen in ice at the border**. Episode II Scene 1 starts with this image.
* Title card: *Episode II — The Frostveil.*

---

## 6. Pacing

```
Story  ▂ Prologue  Storybook (Parts One to Three)
Run    ▆ Prologue  Basement chase
Fight  ▇ Prologue  Hold the stairs
Quiet  ▁ 1 Clearing
Light  ▂ 2 Falls / 3 Maze
Quiet  ▁ 4 Village / 5 First dinner
Warm   ▂ 52 days together
Shock  ▇ Abduction (one swing, one soul)
Tense  ▄ 6 Thornwood
Fight  ▅ 7 Castle grounds → snare
Fight  ▅ 8 Dungeon escape
Puzzle ▄ 9 Vault (+ Thorn)
Climax █ 10 Draegon
Quiet  ▁ Epilogue
```

---

## 7. Code changes (built 2026-11-30, except where marked *not built*)

| File | Change |
|---|---|
| `src/levels/prologue_basement.gd` | *(Rebuilt December 2026, see `OPENING_STORY.md`.)* 11-page storybook, catchable chase with spoken Part Three, farewell from the owner's text. *Not built:* the King's Grimoire rule line. |
| `src/levels/elara_home.gd` | Abduction: a short playable hit window; breaking the sword triggers the page. First dinner: first flask. |
| Life | 52 days with 13 events, including four playable outings. |
| `src/levels/treefolk_village.gd` | Three Statues offering beat. |
| `src/levels/castle_grounds.gd` | Win the fight, then the thorn-snare cutscene. |
| `src/levels/castle_vault.gd` | Thorn rises through the roots after the guards fall, then leaves to free the prisoners. |
| `src/levels/throne_arena.gd` | Rot reveal at 50%; change "winged silhouette" to the thorn-locked page. |
| `src/levels/thornwood_path.gd` | Blossom trail pickup. |
| `src/actors/player.gd` | Sweet Fresh Water (the existing flask) now also gives +25 Necro once the Grimoire is awake. |
| `src/autoload/game.gd` (built 2026-12-11) | **Flask slots:** the first flask opens 2 slots; Thorn's gift opens a 3rd (max 3). Extra flasks past the cap are not kept. **Refills:** every slot refills at rest points (`home`, `village`, `path`, `vault`, `snow_longhouse`, `snow_rebel_town`, `snow_last_post`) and on respawn after death. Old saves get slots that fit what they carry. *Not built:* +1 slot per recipe (no recipe beat exists yet). |
| `src/main/ending.gd` | Souls bound: 1 (+1 sealed page). Epilogue line about Rook and the blossom trail. |
| New: `scenes/actors/snake_speedy.tscn`, `snake_tank.tscn`, `snake_spitter.tscn` + `src/actors/enemy_spitter.gd` | Placed in Whispering Falls (Tank), Bramble Maze (Speedy, Spitter) and Thornwood (all three). They reuse the snake art with a colour tint and size change. They need their own sprites later. |
| *Not built* | Abduction stays a cutscene (the sword-break is shown, not played). |

---

## 8. Open decisions

1. **Draegon's page:** thorn-locked (pays off in Episode IV) or simply remove it?
2. **Abduction hit window:** playable 10 s, or keep it a pure cutscene with the sword-break shown?
3. **Flasks:** replace heart pickups, or exist alongside them? (The slot cap and refills are built; heart pickups still drop as before.)
4. **Episode II in the game vs the doc:** the README describes an 18-scene Episode II route that is already built
   (workers' colony, Elsin's watch post, castle vault). `docs/EPISODE2_SNOW_REALM.md` is a separate 13-scene redesign. Decide which one is the plan before building more of the snow.
