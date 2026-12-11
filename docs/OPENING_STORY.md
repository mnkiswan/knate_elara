# Opening — The Boy Who Didn't Want to Be King

*Redesign of the game's first ten minutes, from the owner's opening story (`basement.md`, December 2026),
refined with the owner's earlier "Knate Gameplay Storyboards" doc (basement battle and forest arrival).
It replaces the old prologue ("traitors chase Knate and his father into the basement library").
Everything here is built in `src/levels/prologue_basement.gd` and `src/levels/heartwood_clearing.gd`.
Lines marked **(guess)** are not in the owner's text and are open for review.*

> **Core theme:** a prince who never wanted to be king must learn what it means to protect people.

---

## 1. Shape

```
Story   ▂ Storybook, Parts One to Three (11 illustrated pages, player turns them)
Run     ▆ The basement escape: playable chase, soldiers can catch Knate
Quiet   ▃ The ancient stone: "A portal." "To where?" "Another world."
Fight   ▇ Hold the stairs while the portal opens (~55 s)
Shock   █ The farewell: "Being a king isn't about wearing a crown." Knate goes through alone
Quiet   ▁ Part Five: storm circle in the sky, slow fall, birdsong. Knate calls for Grandpa and collapses
Warm    ▂ Elara finds him; a nightmare; he wakes to her face; she hands back the sword and book. "Come with me."
```

New Game goes straight to the storybook. There is no cold open any more: the story starts at
*"Once upon a time"*, as the owner asked.

## 2. Cast changes

| Who | Before | Now |
|---|---|---|
| **Knate** | 16, "stubborn, gloomy, brave" | A carefree prince who never wanted the throne. Kind, polite, helps anyone, treats everyone as equal. **Weakness: he trusts people too easily.** |
| **King Aldric** | Knate's father | Knate's **grandfather**, the old king. Calls Knate **"Monkey"**. Stays behind in the basement and promises to come back. (The name Aldric is kept from the old docs.) |
| **The relative** | "Traitor Captain" | A member of Knate's own family. Offers to "take care of" the treasury, the soldiers and the other kingdoms, and Knate says "Okay" each time. **No name yet (open).** He is never seen in the opening, only his soldiers. |
| **The palace soldiers** | Traitor knights | Knate's *own* guards, who protected him his whole life. They now take the relative's orders. |
| **Elara** | Finds Knate unconscious | Finds Knate **awake and alone**, and asks *"Are you okay?"* She doesn't know or care that he is a prince. |

The spelling is **Knate** everywhere (the owner's text also has "Kante").

## 3. Beat by beat

### 3.1 Storybook (Parts One to Three) · not playable
Full-screen illustrated pages with a caption, a part heading and Back / Next. Space, Enter or a tap turns
the page. The six panels of `assets/ui/palace_storyboard.png` are reused, so several pages share one picture.

| Page | Panel | Words (condensed from the owner's text) |
|---|---|---|
| 1 | Tree | Once upon a time… He had everything a prince could want. |
| 2 | Tree | He didn't want gold, power or the throne. He wanted to climb trees, swim, eat fruit, watch the sunset. |
| 3 | Tree | "What will you do when you become king?" "I don't know." And then he would run away. |
| 4 | Market | Knate was kind… To Knate, everyone was equal. |
| 5 | Market | One big weakness: he trusted people too easily. |
| 6 | Keys | Someone in his own family was watching. "I'll take care of the treasury." "Okay." |
| 7 | Keys | "The soldiers." "Okay." "The other kingdoms." "Okay." Because he was family. |
| 8 | Keys | The soldiers, advisors and nobles listened to him. Knate didn't notice. Until one night… |
| 9 | Night alarm | BOOM! "Monkey! Get up! We have to go. Now!" |
| 10 | Hall chase | Through the palace, down the stairs, through the halls. His own soldiers. |
| 11 | Stairs | Deep beneath the palace lay the basement. The soldiers were right behind them. **[Run!]** |

From the night page on, the palace fight is heard behind the pages: distant blasts, clashing armour and
slams (from the storyboard doc's "battle art cinematic with battle sounds"). It keeps playing, quieter and
quieter, as the chase goes deeper into the basement.

Headings: *Part One / The Boy Who Didn't Want to Be King* (1–5), *Part Two / The Betrayal* (6–8),
*Part Three / The Night of the Escape* (9–11).

### 3.2 The basement escape · playable, intense
Knate runs up the long stairwell after Grandpa. The level teaches steering (rubble on the right, then the left),
dash, and one swing (break a crate to open a lane).

* **The soldiers can catch him.** They keep a gap that grows when Knate runs flat out. If he stops for more
  than about a second (about 2½ s at the crates), the lead soldier closes in and grabs his cloak. The screen
  flashes red and the run restarts from the last checkpoint (stairwell foot, past the rubble, past the crates).
  There is no health loss and no game over. *(Tuning is a guess.)*
* **Part Three is spoken while running**, as subtitles, so the chase never stops:
  * Soldiers: "Find them!" "Don't let them escape!" Knate: "Grandpa… those are our soldiers!" Grandpa: "Keep running, Monkey!"
  * Past the rubble: "But they're OUR soldiers!" "They are not ours anymore."
  * Past the crates: "Grandpa, what did I do?" "You did nothing." "Then why are they chasing us?" "Because someone wants your crown."
* **Knights and a squire.** One of the three pursuers is a squire: the knight art, smaller and lighter,
  quicker on his feet. *(Placeholder art until the squire has its own sprite.)*
* Heartbeat, footsteps and a camera pull-back grow as the soldiers get closer (already built, kept).

### 3.3 The ancient stone · cutscene
"Knate finally understood. His own family had betrayed him. And now they wanted him dead."
Grandpa can barely run. He stops at the stone and touches it, and it glows.
"A portal." "A portal to where?" "Another world." "You're coming with me, right?" Grandpa doesn't answer.
A soldier shouts from the stairs **(guess)**; Grandpa says the portal needs time; Knate: "Then I'll hold them off."

### 3.4 Hold the stairs · playable fight
Kept from the old prologue: protect Grandpa while the portal charges (~55 s). Soldiers come from three
sides and pick Knate or Grandpa as their target. If Grandpa falls, the fight restarts. Knights and squires come
one by one from the entrance, alternating (storyboard doc). Squires have half a knight's health but lunge harder.
**New:** in the last
20% the waves get one extra soldier (the "final push"). *(The fight itself is not in the owner's text: it is how
"the soldiers were getting closer" becomes play. Guess.)*

### 3.5 The farewell · cutscene
Word for word from Part Four: "You are not ready to be king." "But I am a king." "Being a king isn't about wearing
a crown." "One day, you will understand." "Understand what?" "What it means to protect people."
"Grandpa, wait!" "You must go." "No!" "I'll come back for you." "Promise?" "I promise."
**Guess:** Grandpa also gives Knate the Grimoire ("It has already chosen its keeper"), because Episode I needs the book.
Soldiers burst in, Grandpa shouts "GO!", the portal swallows Knate in **a giant blast** (white-out, two shock rings, a long rumble).
"The soldiers entered the basement. But Knate was gone. Only his grandfather remained."

### 3.6 Part Five · the Heartwood (`heartwood_clearing`)
Merged from the owner's text and the storyboard doc (owner's choice, 11 Dec 2026).
* "Knate fell from the sky." **A giant circle opens in the sky with storm winds.** Knate **drifts down slowly**,
  swaying, and only drops the last stretch. THUD.
* **Calm:** the music stops; birds and insects. Trees, flowers, strange animals, a beautiful sky.
* He stands and calls "Grandpa?" … "Grandpa!" Nothing. "For the first time in his life, Knate was completely
  alone." Then he sinks down and passes out.
* Chapter card. The player takes **Elara, who comes in from the left** and finds the boy, a sword and a purple book.
  Quest: pick up the sword and the book, then wake him. (If she hasn't, she gathers them as she kneels.)
* "Hey… are you okay?" → **nightmare**: the screen darkens; "Find them!", "Keep running, Monkey!",
  "I'll come back for you. I promise." "Grandpa!" White flash.
* **He wakes to her cheerful face.** She asks who he is, where he came from, who Grandpa is. **He can't answer.**
  "That's okay. You don't have to answer." **She hands him the sword and the book.** Names. **"Come with me!"**
  He follows her to the Whispering Falls (the existing Chapter I continues).

## 4. Open questions

1. **The relative's name and relation** (uncle? cousin?). The opening never shows him; Episode IV could.
2. **Should the relative appear** at the basement door in the farewell, instead of a soldier captain?
3. **Grimoire hand-off** at the portal: keep (Episode I needs the book), or have it fall through the portal by itself?
4. **Stand at the stone:** the storyboard doc says 2.5 minutes; the game has 55 s. Proposed ~90 s in three
   rising waves (not built yet).
5. **Catch tuning:** how long Knate may stop before the soldiers grab him (now about 1.3 s, 2.6 s at the crates).
6. **New art:** a squire sprite (now a smaller, lighter knight). The storybook reuses six panels. Pages for "swim / sunset", "the relative takes the soldiers"
   and the portal would make the book complete.
