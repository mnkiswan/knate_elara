# Episode II — The Frostveil (Snow Realm) · Redesign

*Rework of the 13-scene Snow Region guide. It keeps your scenes, characters, castle,
town-square finale and puzzles, and fixes the story logic, the pacing and the gameplay.
Names marked **(proposed)** are placeholders. Change them freely.*

---

## 0. Build status (2026-11-30)

The game already had an **18-scene Episode II route** (`src/levels/snow_campaign.gd`) with its own names:
Captain Elsin, Nessa, the writ, the detained scout. That route was kept, and the story fixes from this doc
were written into it, not rebuilt as 13 new scenes:

| Built | Where in the 18-scene route |
|---|---|
| Elara's blossom frozen in ice + hanging-clothes custom | Arrival Valley (replaces the ribbon) |
| The Queen's Fruit: workers feel no pain and are always hungry | Colony + Longhouse (Nessa) |
| Mercy choice: help Nessa's son, and her workers defend the town | Longhouse (optional) → Assembly Square fight |
| Writ lists every cook sent to Mortis, Elara last (this is "the Ledger") | Ruins |
| Icetusk's father Bram, a cook, on the same convoy | Rebel town |
| Frostia distrusts the Grimoire; she is a cook who can cure the workers | Assembly |
| **Dead Archer earned in a duel** (Elsin's spirit tests Knate) | Last Post |
| Isolde's motive (pays Mortis in cooks, crown keeps the winter) | Assembly Square |
| Crown breaks, first thaw, Isolde spared, Icetusk wants to come along | Assembly Square ending |
| **Dead Shieldmaiden (Captain Runa)**: frozen in the Service Hall, duel to earn her, key **3** to pick her. She blocks enemy projectiles, bashes, and halves damage while Knate stands close (`src/actors/snow_shieldmaiden.gd`, `scenes/actors/dead_shieldmaiden.tscn`). Frostia's sister beats in Assembly and the ending | Service Hall → Basement frost traps → Assembly Square |

Runa uses the castle-guard art (sheet 04) with a ghost tint until she gets her own sprite.

**Also built:** the **sled escape** (`src/ui/sled_run.gd`). After loading the carts in the Supply Vault, Isolde
brings down an avalanche, and you ride a supply sled down the ice chute: three lanes, boulders, ice gates that
Elsin shoots open with Attack, supply barrels to grab, and an avalanche gap meter. If you get caught the run
restarts, and it gets easier after two catches. It takes about 45 seconds.

**Also built:** the **night raid** (`src/actors/snow_granary.gd`, `src/actors/snow_tower_archer.gd`). After meeting
Icetusk, Knate sleeps at his house, and the bell rings: the Collectors raid the granary at night. There are 3 waves,
with 2 rebel archers on platforms. The granary has its own health bar, and if it falls the raid restarts. Winning
earns Frostia's trust.

**Also built:** the **warmth meter** (`src/world/warmth.gd`). It appears only in the Frozen Flats crossing and in
Isolde's second phase, when the rebels light two braziers in the square. It drains in about 35 s outside and
refills near braziers. When it's empty, Knate moves at 60% speed and loses 1 health every 4 s, but never his
last heart. Frost creeps in from the screen edges as it gets low.

**Also built (first version, 2026-12-11):** the **throne-room confrontation** (`snow_throne_room`, a 19th scene
after the Supply Vault). Frostia's carts leave by road while Knate climbs the vault stair to draw Isolde off. She
appears on the dais, freezes the hall and pins Knate down with frost volleys. The Grimoire opens at Runa's page;
once Runa's shield has turned three volleys, Isolde recognises her ("You... you dug her up?"), loses her nerve and
brings the roof snow down. Knate escapes by the ice chute, so the **sled run moved here from the vault**. No boss
fight, as the doc asks. Guesses still open: the room reuses the `boss.png` room base (also used by the Last Post)
with props from the castle atlas; the Library and Ledger beat is left out because the writ already plays that role
in the Ruins; the Map Flow board preview image for the new scene was not generated.

**Not built:** the 13-scene structure (the 18-scene route was kept, now 19 with the throne room).

---

## 1. What was wrong with the old version

| # | Problem | Why it hurts | Fix in this version |
|---|---|---|---|
| 1 | **Knate drops the rescue of Elara** to help strangers get food. | The hero stops wanting the one thing the whole game is about. Players feel the episode is filler. | **Elara's trail goes through the Snow Castle.** The Queen supplies Mortis. Knate joins the raid to get the **Ledger**, which says where the stolen cooks were taken. Food is the rebels' goal. The Ledger is Knate's. |
| 2 | The **Dead Archer appears** before Knate has beaten any archer. | It breaks the Grimoire's one rule: *defeated champions become pages.* | Knate **defeats a champion**, the Queen's Frost Ranger, and binds its soul. |
| 3 | The **Dead Female Soldier is unlocked by a puzzle**. | Same rule broken, and she has no name, story or job. | **Captain Runa (proposed)**, Frostia's sister. The Queen froze her for refusing Mortis. She tests Knate in a duel, then joins as the **Dead Shieldmaiden**, a new *defensive* soul. |
| 4 | You **fight starving families** in their own home, then (Scene 5) learn *why* they are starving. | Wrong order. The player feels like the villain and only gets the reason afterwards. | Barren Fields moves **before** the Long House. The Long House becomes a **mercy choice** that pays off in the finale. |
| 5 | **Isolde has no motive** beyond "takes food". | A flat boss makes a flat finale. | Her crown came from **Mortis's pact**. She keeps the winter, hoards the harvest so her people depend on her, and pays Mortis in **cooks**. Breaking the crown **ends the winter**. |
| 6 | Scenes 6, 7 and 8 are **three no-gameplay scenes in a row**. | The pacing stops dead in the middle of the episode. | The night in Icetusk's house becomes a **watchtower defence**. The stage scene opens **prep errands**. |
| 7 | The **castle** has 5 unused rooms and no dungeon shape. | It plays as a corridor, not a Zelda dungeon. | Main Hall hub, locked wings, a mid-dungeon "item" (the Shieldmaiden) that opens the second half, a confrontation with Isolde, and an **escape run**. |
| 8 | The boss's Phase 3 needs a "combined attack with **both allies**". | Commanding several souls at once is the Episode IV feature. | Phases are built around **swapping souls**, one at a time. |
| 9 | The snow realm has **no mechanic of its own**. | It feels like the forest with a white palette. | **Warmth** (light, only in blizzards), **ice sliding** puzzles, and **snow people culture** (the hanging clothes, the frozen dead) that ties the story to the gameplay. |

---

## 2. The story in one paragraph

Knate follows Mortis's convoy into the Frostveil and finds a land that has been frozen
for eleven years. **Isolde, the Snow Queen**, made a pact with Mortis: a crown that holds
back the spring, in exchange for every cook in her realm. *(Why cooks: as with Elara's recipes in
Episode I, a true cook's **magical food gives the dead their strength**. Mortis is feeding his army.)*
She stores the harvest in her castle and rations it so the people cannot rise against her.
To the hungriest she gave the **Queen's Fruit**: whoever eats it feels no pain, never dies of hunger,
and never stops being hungry. Those people became the half-wild **colonists** (your original notes).
Others built **Ember Hollow (proposed)**, the rebels' town.
Knate cares about one thing: the dead convoy that took Elara stopped at the Snow Castle,
and Isolde keeps a **Ledger** of every cook she handed over and where they went. The
rebels need the food. Knate needs the Ledger. They go in together.

**Theme: what we owe the dead.** The snow people honour their dead by hanging their clothes
on the trees. Knate's power *uses* the dead. Frostia hates the Grimoire, and the episode
is about Knate earning the right to carry a snow people hero into battle.

---

## 3. Cast

| Character | Role | What changes |
|---|---|---|
| **Knate** | Protagonist | Has a personal reason to be here (the Ledger). Ends the episode a little less alone. |
| **Isolde, the Snow Queen** | Boss | Not evil for fun. She was a scared young queen who bought power from Mortis and now can't stop. She **raids the town for the Ledger**, not for food: if Mortis learns it was stolen, he will collect *her*. |
| **Frostia** | Rebel leader, Icetusk's mother | Distrusts Knate and calls the Grimoire "grave robbing". She trusts him by the end, and has to decide about her sister's soul. She is a **magical cook** like Elara: the one person who can cure the colonists. |
| **Icetusk** (15) | Guide, friend | His father **Bram (proposed)**, the town cook, was taken to Mortis. He knows the castle's **drain tunnel** (the back door). He wants to leave with Knate, and his mother says no. That is Episode III's hook. |
| **Captain Runa** (proposed) | New soul: Dead Shieldmaiden | Isolde's former shield captain. She refused to hand over the cooks and was frozen in the prison. |
| **The Frost Ranger** (proposed) | Champion: becomes the Dead Archer | The Queen's hunter, who shoots colonists for sport. He shows the player the Queen's cruelty in Scene 2. |
| **Old Harrow** (proposed) | Colonist chief | Leads the Long House. Whether he joins the town defence depends on the player's choice. |
| **Dead Swordsman** | Soul from Episode I | Breaks ice. Makes jokes about the cold. |

---

## 4. Souls (Grimoire) in Episode II

**One soul out at a time, as in Episode I.** New: a quick **soul swap** (hold the
summon button for a 3-slot wheel). The swap costs a little Necro meter, so it is a choice, not spam.

| Soul | Combat | Puzzle use |
|---|---|---|
| **Dead Swordsman** (Ep I) | Melee damage, staggers | Breaks ice walls and frozen chains on the ground |
| **Dead Archer** (Scene 2) | Ranged, hits flyers and wall archers | Shoots switches, ropes, icicles, chains up high, lights braziers with fire arrows |
| **Dead Shieldmaiden** (Scene 12) | Raises a tower shield: blocks projectiles and frost breath, draws enemy aggro | Blocks frost jets and wind, holds pressure plates, reflects the light beam |

The Dead Spearman stays in Episode III, as planned in the roadmap.

---

## 5. New mechanics for the region

* **Warmth meter.** It shows up *only* in blizzard areas (Barren Fields, boss Phase 2).
  It drains while you are outside and refills at fires, braziers and wreck hearths.
  When empty, you move slower and lose health slowly, but you never die instantly. Keep it light: it is about tension, not survival chores.
* **Ice floors.** Classic Zelda sliding: you slide until you hit something. Used in
  puzzles and in fights, where you knock enemies across the ice into walls.
* **Hearths = checkpoints.** Lighting a hearth in a wreck saves the game and refills warmth and health.
  This uses your "wrecked houses are safe spots" idea and gives it a purpose.
* **Hanging-cloth memorials.** Inspecting them gives short lore lines. Collect all
  12 for a reward in the epilogue (Frostia's thanks, plus a max Necro upgrade).
* **Mercy vs force.** The Queen's Fruit means colonists **can't die**. At low health they collapse
  and *yield* (kneel). Finishing one only knocks it out for a while; sparing it is tracked and changes the finale.
  This turns your "they can't die" note into a mechanic and a moral choice.
* **Magical cooking (from Episode I).** Frostia is a cook like Elara. With the castle's seeds she
  can cook food that **breaks the Fruit's curse**. That is why the raid matters, not just hunger.

---

## 6. Scene by scene (13 scenes, 4 acts)

### ACT I — The Frozen Border *(about 25 min)*

#### Scene 1 · The Hanging Trees (Valley arrival)
* **Story:** Knate crosses the border. Frozen bodies, black trees hung with clothes. An
  inspect prompt explains the custom: *"We hang what they wore so the wind still knows their names."*
  He finds **another of Elara's blossoms frozen in clear ice** (she has left a trail since Thornhold, see the Episode I doc), still in flower, next to
  convoy tracks that never melt. *She came this way.* Hook set in the first two minutes.
* **Gameplay:** Exploration, the first ice floor (a free slide, no danger), 3 memorials.
  No combat. The quiet moment that opens the episode.
* **Exit:** The tracks lead up into the pass.

#### Scene 2 · The Pass Ambush (Dead Archer)
* **Story:** Colonists attack Knate. Mid-fight, arrows kill one of them from far away.
  It's the **Frost Ranger**, hunting colonists. He turns on Knate too.
* **Gameplay:** Three beats.
  1. Fight the walkers (combat warm-up).
  2. Move up cover to cover while the Ranger snipes. The arrow's red line is the telegraph.
  3. Reach his perch and fight a **mini-champion duel** (he jumps between ledges and drops ice traps).
* **Reward:** The Ranger falls, and the Grimoire takes his page: **Dead Archer**. Tutorial right away:
  shoot the icicles over the remaining walkers.
* **Outcome:** Bow-ready. The player has *seen* the Queen's men kill her own people.

#### Scene 3 · Wreck Row (meet Icetusk)
* **Story:** A bigger colonist group fights around broken houses. Knate is about to be
  overwhelmed when Icetusk drops a snow shelf on them from above. He was watching and says he's impressed.
  He asks Knate to help the rebels. **Knate refuses:** *"I'm here for someone."* Icetusk:
  *"The dead men's carts? They went into the Snow Castle. Nobody gets in there, except us."*
  Now Knate has a reason to follow him.
* **Gameplay:** Open combat across 3 wrecks. Each wreck has a hearth (checkpoint). First
  **yield** moment: a colonist kneels, and the player chooses to spare or finish.
* **Dialogue choice** (tone only): be cold or be warm to Icetusk. It shapes how he talks later.

#### Scene 4 · The Barren Fields *(moved before the Long House)*
* **Story:** Icetusk leads the way across dead farmland. Frozen scarecrows, empty grain sheds
  stamped with the Queen's seal. He explains: the winter started the day she got her crown,
  and her collectors take what little grows. *This is why the colonists attack travellers.*
* **Gameplay:** **Blizzard traversal + warmth**. Move between fire barrels, slide across frozen
  irrigation canals (puzzle), use the Archer to shoot down hanging grain sacks (food pickups
  you can later give away). One fight with the **Queen's Collectors** (sled soldiers) robbing a
  farmer. They are snow soldiers, introduced early so Scene 9 isn't their debut.

#### Scene 5 · The Long House (mercy choice)
* **Story:** The only way over the ridge goes through the colonists' Long House. Inside: families, children, and **decorated pine trees**.
  They still celebrate the old midwinter feast, with nothing to eat. Old Harrow blocks the door.
* **Gameplay:** Choose your approach.
  * **Force:** Interior combat (guards yield, no deaths). Fast route.
  * **Quiet:** Stealth. The Archer shoots out lanterns, and you slip through the dark side rooms.
  * **Either way**, you reach Harrow. **Choice:** give him the grain you collected in Scene 4
    (or your healing items), or keep it.
* **Payoff flag:** `colonists_spared` (enough mercy + gift) means Harrow's colonists defend the town in Scene 13.
* **Tone:** The player leaves feeling these people are victims, not monsters, which is the point.

### ACT II — Ember Hollow *(the hub, about 20 min)*

#### Scene 6 · The Rebel Town
* **Story:** Watchtowers, a log fence, a gate. The rebels see the Grimoire and draw weapons:
  *to them, he digs up their dead.* Frostia arrives, sends him away, and lets him stay only because
  Icetusk vouches for him. One night, under watch.
* **Gameplay:** Safe hub. The buildings from your sketch: **Frostia's house, Icetusk's house, Barn
  House** (supplies), **Diner** (empty pots, buy food), **Gathering Stage, Memorial wall**.
  Townsfolk dialogue sets up the castle, Bram's capture and the Lantern mural hint.

#### Scene 7 · Icetusk's Home + the Night Raid
* **Story:** A small meal. Icetusk's family is only a little better off. He talks about his father Bram, the
  cook, taken in the convoy. *Same convoy as Elara.* Knate and Icetusk now want the same thing.
  Knate sleeps and wakes to the alarm bell.
* **Gameplay:** **Watchtower defence** (about 3 min). Queen's Collectors raid the granary. Knate
  climbs a tower and uses the Archer on sled riders while rebels hold the gate. Then a short ground
  fight. This is your "wakes to noise outside" note, turned into gameplay.
* **Outcome:** Frostia sees him fight *for* the town. Her opinion shifts a little.

#### Scene 8 · The Gathering Stage
* **Story:** Frostia's speech. The last raid got some food. Without the rest, the town dies before spring.
  She asks Knate for help, and he makes the deal out loud: **"I go in with you. I take the Ledger."**
  She also mentions her sister **Runa**, the captain who defied the Queen and was never seen again.
* **Gameplay:** Cutscene + choice, then **prep errands** (optional, rewarded):
  * Archery range with Icetusk: a Dead Archer combo-targets tutorial, rewards an Archer upgrade.
  * Ice fishing (reuses the Episode I fishing minigame): food for the town.
  * Repair the east watchtower: makes the Scene 13 defence easier.
  * Read the rebels' notes: the brazier order for the Lantern puzzle.
* **Rest/save.** Night falls. The raid begins.

### ACT III — The Snow Castle *(the dungeon, about 40 min)*

**Dungeon shape:** Bridge, Gate, **Main Hall (hub)** with three locked wings: Kitchen,
Storage/Basement and the Prison. The Prison gives the **Shieldmaiden**, which opens
the Library and Throne Room. Isolde shows up, followed by the **escape**.

#### Scene 9 · The Bridge at Night
* **Story:** Frostia's rebels make noise at the main gate (a feint). Knate and Icetusk cross the
  long bridge under the walls.
* **Gameplay:** Archers on the walls (their shots are lit by torchlight, so you can see them). Use the Dead
  Archer to snipe them, hide behind snowdrifts, and cut **chained ice blocks** that swing across the bridge.
  It ends at the gatehouse.

#### Scene 10 · Castle Front, Entry Hall & Kitchen
* **Frozen Portcullis** (your puzzle, now co-op): Icetusk slips through the drain to the
  winch. Knate's Archer shoots the high frozen chain while guards rush in. Defeating them refills mana
  (keep your mana idea).
* **Main Hall hub:** a frozen fountain, three doors, a map.
* **Kitchen wing (new, story room):** rows of empty aprons on hooks, cooks' names chalked
  on the wall, **Bram's knife**, and **another of Elara's blossoms**. Icetusk breaks down. Quiet
  moment inside the dungeon. You get the **Kitchen key** to the basement.

#### Scene 11 · Basement Storage
* **Story:** The food: sacks of grain, seeds, preserved fruit. The rebels arrive through the drain and
  start packing. *"Hold the corridor."*
* **Gameplay:**
  1. **Ice Wall** (yours): the Swordsman needs 3 strikes. Mana must refill first.
  2. **Lantern Sequence** (yours): 3 braziers in the frost mural's order. The Archer's fire
     arrows light the far ones, and the rebels' note is the hint.
  3. **Hold the corridor:** 3 short waves of guards while the rebels' loading bar fills. Swap souls
     to deal with each wave type.
* **Reward:** Food secured. **Prison key** (found on a guard captain).

#### Scene 12 · The Prison, the Ledger & the Escape *(the three-part scene you wanted, now meaningful)*
* **Part 1 · The Cell Block:** the Archer shoots the **cell key** from the warden's hook (yours), then an
  **ice-slide lever puzzle** in the cell corridor.
* **Part 2 · Runa's Trial:** Runa is frozen standing up, shield raised. Her spirit wakes
  and **duels Knate** to see if he deserves her shield (champion rule kept). She blocks from the front,
  so the player has to circle around or use the Archer to make her turn. When she loses, she joins: **Dead Shieldmaiden.**
  Her line: *"Tell my sister I never knelt."*
* **Part 3 · The Library & Throne Room:** the Shieldmaiden blocks the **frost-jet hall** and holds a
  pressure plate while you cross. In the Library you take the **Ledger**: *the cooks were taken
  to the Bone Harbour and loaded onto Mortis's ships* (the setup for Episode III's sea).
  **Isolde appears** in the throne room. No fight: she freezes the hall, sees Runa's soul and is
  shaken (*"You... you dug her up?"*), then calls the whole castle down on you.
* **Escape:** an ice-chute **sled run** out of the castle while an avalanche follows. About 60 seconds,
  pure adrenaline, with dodge lanes and Archer shots at ice gates. This uses the **Boss Room**:
  the throne room is now the confrontation, not the fight.

### ACT IV — The Thaw *(about 15 min)*

#### Scene 13 · Siege of Ember Hollow (final boss) + Epilogue
* **Why she comes:** Not for grain. She wants the **Ledger** back, because if Mortis learns it was taken,
  he collects her. That makes her desperate, and desperate makes her dangerous.
* **Siege prep (about 2 min):** place rebels on the watchtowers. If `colonists_spared`, Harrow's people arrive
  and hold the west gate. If the watchtower was repaired, the east tower has more archers.
* **Boss: Isolde** (town square arena), health split 40 / 35 / 25.
  * **Phase 1 · Frost Court:** ice-shard lines + frost wave (jump it). She raises **3 ice
    pylons** that shield her: **Archer** shoots them down. Two Castle Knights join. She is vulnerable after each pylon falls.
  * **Phase 2 · Blizzard:** the square goes white and the **warmth meter** comes on. She lobs frost
    orbs and breathes a frost cone. The **Shieldmaiden** blocks the cone and wind while you move between the
    braziers the rebels light. Frostia's archers volley when she is exposed (yours).
  * **Phase 3 · Frozen Crown:** the ground freezes into **ice floor** except safe tiles. She charges a
    beam. Runa's shield **reflects it back** and stuns her, then you **swap to the Swordsman** to break her
    crystal armour. The swap timing is the final test: one soul at a time, used well.
* **Defeat:** The crown cracks. **The first thaw:** snow slides off the roofs, and water runs under the ice.
  Isolde is not killed. She is left kneeling and powerless, and the town decides her fate.
  (Mercy theme again; it also lets her come back later.)
* **Epilogue:**
  * At the Memorial, Frostia speaks to Runa's soul. Runa chooses to **stay in the Grimoire**: *"Someone
    has to bring the cooks home."* Frostia hangs Runa's cloak on the tree and accepts Knate.
  * Icetusk begs to come along. Frostia says no. He is seen following anyway at the very end, or not.
    Leave it open for Episode III.
  * The victory feast: Frostia cooks with the castle seeds, and the first colonists who eat it
    **feel pain and hunger again**. They are human again (your notes: "aggressive people started getting better").
  * Knate reads the Ledger: **Bone Harbour**. The snow people give him **a boat and food** for the
    crossing, which matches the Episode III opening where that boat sinks. Title card: *Episode III — The Shattered Sea.*

---

## 7. Castle room map (all 9 rooms used)

| Room | Scene | Use |
|---|---|---|
| Entry Hall | 10 | Portcullis puzzle, first guard fight |
| Main Hall | 10–12 | Hub, map, frozen fountain |
| Kitchen | 10 | Story room: aprons, Bram's knife, Elara's blossom, basement key |
| Dining Room | 10 | Frozen courtiers: Isolde froze her own court. Lore + a light ice-slide puzzle; optional memorial |
| Storage Room | 11 | Food, Ice Wall, Lantern sequence, corridor defence |
| Basement Prison | 12 | Cell key, lever slide, Runa's trial |
| Laboratory | 12 | The crown's frost engine: lore on the Mortis pact; frost-jet hall |
| Library | 12 | The **Ledger** |
| Boss Room / Throne | 12 | Isolde confrontation, start of the escape chute |

---

## 8. Puzzles

| Puzzle | Scene | Soul | Solution |
|---|---|---|---|
| Canal slides | 4 | – | Slide on ice, use rocks as stoppers to reach the fire barrels |
| Lantern stealth | 5 | Archer | Shoot out lanterns to make dark paths |
| Frozen Portcullis | 10 | Archer | Shoot the high chain while Icetusk works the winch; guards refill mana |
| Dining room slide | 10 | – | Push frozen chairs onto the ice to make stoppers |
| Ice Wall | 11 | Swordsman | 3 strikes; refill mana first |
| Lantern Sequence | 11 | Archer | Light the braziers in the mural's order (fire arrows for the far ones) |
| Cell key + lever slide | 12 | Archer | Shoot the key down, then slide to the levers in order |
| Frost-jet hall | 12 | Shieldmaiden | Block the jets / hold the plate |
| Reflect beam | 12 / boss | Shieldmaiden | Angle the shield to bounce light onto the crystal |

---

## 9. Battles

| Scene | Enemies | New idea | Outcome |
|---|---|---|---|
| 2 | Walkers, **Frost Ranger** (champion) | Cover-to-cover, sniper telegraph | Dead Archer bound |
| 3 | Colonists (melee + archers) | Yield/mercy, hearth checkpoints | Icetusk joins |
| 4 | Queen's Collectors (sleds) | Fights in blizzard + warmth | Snow soldiers introduced |
| 5 | Long House guards (optional) | Force or stealth | Mercy flag |
| 7 | Collectors raid | Watchtower defence | Frostia's trust |
| 9 | Wall archers | Counter-sniping on the bridge | Gatehouse reached |
| 10–11 | Castle Guards, Knights | Corridor waves, soul swap | Food secured |
| 12 | **Runa** (champion) | Shield duel | Dead Shieldmaiden bound |
| 13 | **Isolde** + Knights | 3 phases, one per soul | The thaw |

---

## 10. Pacing at a glance

```
Quiet  ▁ Scene 1  Hanging Trees
Fight  ▅ Scene 2  Ambush / Archer
Fight  ▆ Scene 3  Wreck Row
Tense  ▄ Scene 4  Blizzard fields
Choice ▃ Scene 5  Long House
Quiet  ▁ Scene 6  Town
Fight  ▅ Scene 7  Night raid
Quiet  ▂ Scene 8  Stage + errands
Fight  ▆ Scene 9  Bridge
Quiet+ ▃ Scene 10 Gate / Kitchen
Fight  ▆ Scene 11 Basement
Peak   ▇ Scene 12 Runa / Isolde / Escape
Climax █ Scene 13 Siege boss → thaw
```
Every act has a quiet moment and a loud one (Pillar 1 from GAME_DESIGN.md).

---

## 11. Decisions still open (for you)

1. **Names:** Runa, Bram, Old Harrow, Frost Ranger, Ember Hollow. Keep them or replace them.
2. **Isolde's fate:** spared (as written) or killed. Sparing her gives a possible return later.
3. **Icetusk in Episode III:** does he come or not?
4. **Warmth meter:** keep it, or drop it to save scope (Scene 4 and boss Phase 2 still work as blizzard set pieces without it).
5. **Monastery photos:** still out until the rights are checked (unchanged).
6. **Route fork:** your Canva notes let the player choose *Barren Land* or *Colony House* after the
   pass. This doc runs them in a fixed order so the "why" comes before the Long House. A fork is possible
   if the Long House scene gets a short "why" intro of its own.
7. **Soul canon conflict (Episode I):** one Canva doc unlocks **Swordsman, Spearman and Archer all
   in the Forest Castle** (3-circle rotate puzzle). The other doc and GAME_DESIGN.md give one soul per
   episode. This doc assumes one per episode (Archer here). Pick one version.
