# Dialogue tags: reference

> Every word you can use in a dialogue pitch (`dialogue-pitch.md`), in one place. Keep this open while writing.
> **The Dialogue Editor** (`tools/dialogue_editor/`) offers all of these as buttons and menus. When a tag is added here, add it to `tools/dialogue_editor/tags.py` too.
> Not a template: don't copy it into `raw/`. Nothing here is built in the game yet; this is the writing format Claude turns into game data later.
> **Missing a tag?** Describe what you want in plain words in your pitch. Claude adds a tag for it here and asks you to confirm it.
> Tags marked **(new)** were added after the first version of the pitch template. They're suggestions until you've used them and are happy with them.

## Contents
1. [How a conversation is written](#1-how-a-conversation-is-written)
2. [Requirements: when something is available](#2-requirements-when-something-is-available)
3. [Combining requirements](#3-combining-requirements)
4. [Effects: what something changes](#4-effects-what-something-changes)
5. [Line and choice options](#5-line-and-choice-options)
6. [Variety: keeping conversations fresh](#6-variety-keeping-conversations-fresh)
7. [Who starts it, and interruptions](#7-who-starts-it-and-interruptions)
8. [Steps](#8-steps)
9. [Names for things](#9-names-for-things)
10. [A full example](#10-a-full-example)

---

## 1. How a conversation is written

```
### line-id                                  ← a short id for this line (lowercase, dashes)
**Trina:** "Have you seen my dog?"           ← who says it, and what
- "I'll look for him." -> will-help          ← a choice, and the line it leads to
  - **requires:** ...                        ← when the choice is available
  - **effects:** ...                         ← what picking it changes
  - **shown when locked:** yes               ← show it greyed out while locked
- "Something else..." -> back                ← "-> back" returns to the line before, still talking
- "Not now." -> end                          ← "-> end" closes the conversation
```

- **Where a choice leads:** a line id, `back` or `end`.
  - `-> back` goes back to the line before this one and shows its choices again, so the conversation carries on (e.g. "Never mind." after asking about a dream). It costs no step, and the earlier line's effects don't happen twice. In the Dialogue Editor it's **↩ back (keep talking)** in the arrow menu.
  - `-> start` goes all the way back to the first line (its words are said again).
  - `-> end` closes the conversation.

- A **line** can have its own `**requires:**` (it's only said when that's true) and `**effects:**` (it changes something just by being said).
- Point at a line in another file with `[[file-name#line-id]]`, e.g. `[[veronica-morning-dialogue#town-news]]`.
- Several speakers in one line are fine: write each on its own row (`**Trina:**`, `**Trina's mother:**`).
- `**Seth:**` rows are what Seth says when the player picks a choice, if it differs from the choice text.

---

## 2. Requirements: when something is available

Use after `**requires:**`, on a line, a choice, or the whole conversation ("Requirements to start it").

### Knowledge and history

| Write                                | Meaning                                                                 | Example                                                    |
| ------------------------------------ | ----------------------------------------------------------------------- | ---------------------------------------------------------- |
| `heard [[file#line]]`                | Heard that line in **any loop**. It's knowledge, so it carries over.    | `heard [[veronica-morning-dialogue#town-news]]`            |
| `heard this loop [[file#line]]`      | Heard it **today**. Earlier loops don't count.                          | `heard this loop [[veronica-morning-dialogue#town-news]]`  |
| `chose [[file#line]] "words"`        | Picked that choice in any loop. Add `this loop` for today only.         | `chose [[trina-lost-dog-dialogue#start]] "I'll find him."` |
| `knows <fact>`                       | Learned a fact by any means: told, seen, read or inspected.             | `knows dog-in-first-cave`                                  |
| `met [[npc]]`                        | Has talked to them before, in any loop. Add `this loop` for today only. | `met [[veronica]] this loop`                               |
| `seen [[npc-or-place]]` **(new)**    | Has seen them or been there, in any loop.                               | `seen [[first-cave]]`                                      |
| `talked <N> times [[npc]]` **(new)** | Number of conversations with them today.                                | `talked 3 times [[veronica]]`                              |

### Loops and time

| Write                       | Meaning                                             | Example             |
| --------------------------- | --------------------------------------------------- | ------------------- |
| `loop >= N`                 | From the Nth loop on. Also `loop = N`, `loop <= N`. | `loop >= 2`         |
| `step <from>–<to>`          | Only during these steps of the day.                 | `step 0–40`         |
| `before event [[x]]` **(new)** | Only until a world event (`wiki/events/`) happens. Follows the event when it moves. | `before event [[bandit-raid]]` |
| `after event [[x]]` **(new)** | Only once a world event has happened. | `after event [[bandit-raid]]` |
| `steps left <= N` **(new)** | Close to the catastrophe.                           | `steps left <= 10`  |
| `after catastrophe`         | Once the demons are out.                            | `after catastrophe` |

### Character stats

| Write                             | Meaning                                                                                               | Example                       |
| --------------------------------- | ----------------------------------------------------------------------------------------------------- | ----------------------------- |
| `stat <name> >= N`                | Seth's stat right now, **including** temporary buffs from potions or items. Also `>`, `<`, `<=`, `=`. | `stat strength >= 10`         |
| `base stat <name> >= N` **(new)** | The stat **without** buffs. Use it when a potion shouldn't be enough.                                 | `base stat intelligence >= 4` |
| `hp >= N` / `hp <= N` **(new)**   | Seth's current hit points. Also `hp full` and `hp below half`.                                        | `hp below half`               |

Stat names: `strength`, `agility`, `intelligence`, `luck` (see [[combat]]).

### Items

| Write | Meaning | Example |
|---|---|---|
| `has <item>` | Carrying it. Add a number for more than one. | `has 3 gold-coin` |
| `wearing <item>` | Has it equipped. | `wearing iron-helmet` |
| `holding <item>` **(new)** | It's in Seth's hand right now (weapon or torch). | `holding torch` |

### Quests

| Write | Meaning | Example |
|---|---|---|
| `quest [[quest]] <state>` | The quest's state **today**. States: `not started`, `started`, `stage <name>`, `done`, `failed`. | `quest [[lost-dog-quest]] started` |
| `quest [[quest]] done ever` **(new)** | Finished it in **any loop**. | `quest [[lost-dog-quest]] done ever` |

### The NPC and the world

| Write | Meaning | Example |
|---|---|---|
| `npc at <place>` **(new)** | The speaker is at that spot on their route (a route note, or a place name). | `npc at well` |
| `npc hurt` **(new)** | Seth has hit the speaker today. | `not npc hurt` |
| `npc mood <mood>` **(new)** | The speaker's mood today, set by an effect (section 4). | `npc mood angry` |
| `[[npc]] dead` **(new)** | That NPC or enemy was killed today. | `[[skeleton]] dead` |
| `[[npc]] nearby` **(new)** | That NPC is within a few cells, e.g. so Trina's mother can join in. | `[[trina]] nearby` |
| `flag <name>` **(new)** | A named switch set by an effect, for anything the other tags don't cover. Lasts the day unless set with `forever`. | `flag well-rope-cut` |

---

## 3. Combining requirements

- **And:** `stat strength >= 10 and has rope`
- **Or:** `has trinas-dog or knows dog-is-safe`
- **Not:** `not met [[veronica]]`, `not has torch`
- **Brackets** when you mix "and" with "or": `loop >= 2 and (heard [[veronica-morning-dialogue#town-news]] or seen [[first-cave]])`
- **Several `**requires:**` rows** on one choice all have to be true (the same as "and").

---

## 4. Effects: what something changes

Use after `**effects:**`, on a line (happens when it's said) or a choice (happens when it's picked). Several effects: separate with commas, or one per row.

| Write | Does | Example |
|---|---|---|
| `starts quest [[quest]]` | Starts a quest. | `starts quest [[lost-dog-quest]]` |
| `quest [[quest]] stage <name>` **(new)** | Moves a quest to a stage. | `quest [[lost-dog-quest]] stage told-mother` |
| `ends quest [[quest]] done` / `failed` | Finishes a quest. | `ends quest [[lost-dog-quest]] done` |
| `gives <item>` / `takes <item>` | Seth gets or hands over an item. Add a number for more than one. | `gives 5 gold-coin` |
| `player learns <fact>` | Seth knows a fact from now on, **in every loop**. Pair with `knows <fact>`. | `player learns dog-in-first-cave` |
| `player learns [[creature]] is weak to <type>` **(new)** | Seth knows that weakness from now on, as if he'd tried it; it goes in the codex. Types: bludgeoning, slashing, piercing, fire, ice, lightning, acid. | `player learns [[skeleton]] is weak to bludgeoning` |
| `player learns [[creature]] is immune to <type>` **(new)** | The same, for an immunity. | `player learns [[cinder-demon]] is immune to fire` |
| `player learns the stats of [[creature]]` **(new)** | Seth knows its HP, defence, attack, dodge, crit and stats, as if he'd beaten one (not its weaknesses). | `player learns the stats of [[magma-brute]]` |
| `player learns the path of [[character]]` **(new)** | Their walking path shows from now on, as if he'd seen them in an earlier loop. | `player learns the path of [[veronica]]` |
| `player learns about [[place]]` **(new)** | Opens the place's codex page without going there. | `player learns about [[the-maw]]` |
| `codex note <fact> "<words>"` **(new)** | Seth learns the fact, and the codex's Notes keep the words. | `codex note bram-owes-seth "Bram owes Seth a favour."` |
| `sets flag <name>` **(new)** | Turns a switch on for today. `sets flag <name> forever` keeps it every loop. `clears flag <name>` turns it off. | `sets flag promised-trina` |
| `npc mood <mood>` **(new)** | Changes the speaker's mood for today. | `npc mood upset` |
| `npc walks to <place>` **(new)** | The speaker leaves their route and goes somewhere. Say what happens after: `then stays` or `then back to route`. | `npc walks to House 1 then stays` |
| `npc follows seth` **(new)** | The speaker follows Seth (an escort, or the dog). | `npc follows seth` |
| `npc leaves` **(new)** | The speaker walks off and the conversation ends. | `npc leaves` |
| `npc turns hostile` **(new)** | The speaker attacks Seth. | `npc turns hostile` |
| `opens [[file#line]]` **(new)** | Unlocks another conversation or line, when a plain requirement would be awkward. | `opens [[trina-mother-thanks-dialogue#start]]` |
| `stat <name> +N` **(new)** | Raises or lowers a stat. Add `for N steps` if it's temporary. | `stat strength +1 for 20 steps` |
| `heal N` / `hurt N` **(new)** | Changes Seth's hit points. | `heal 5` |
| `costs N steps` **(new)** | This choice takes extra steps (e.g. "help me carry this"). | `costs 5 steps` |

---

## 5. Line and choice options

Write these as an extra row under a line or a choice (`- **once:** yes`).

| Write | Meaning |
|---|---|
| `**shown when locked:** yes` | Show the choice greyed out while it's locked, so the player knows it exists. Without this, a locked choice is hidden. |
| `**locked text:** "..."` **(new)** | What the greyed-out choice shows instead of its words, e.g. `"[Strength 10] Lift the cart"` or `"???"`. |
| `**once:** yes` **(new)** | Only available once per loop. Add `ever` for once across all loops. |
| `**repeatable:** yes` **(new)** | Can be picked again and again in the same loop (e.g. "Tell me again"). |
| `**priority:** N` **(new)** | When several lines could be said, the highest number wins. Use it so a special line beats the everyday one. |
| `**check:** <stat> N` **(new)** | A stat check that can **fail**: Seth tries, and the choice goes to its normal `-> line` on a pass, or to `fail -> line` on a fail. Different from `requires`, which hides or locks the choice. Example below. |
| `**mood:** <mood>` **(new)** | How it's said: `happy`, `sad`, `angry`, `scared`, `nervous`, `crying`, `whisper`, `shout`. For the dialogue box and portraits later. |
| `**does:** <action>` **(new)** | A small action during the line: `npc looks away`, `npc points north`, `npc hugs seth`, `npc kneels`. |
| `**note:**` | A note to yourself or Claude. Not shown in the game. |

**Requires vs check:**
```
- "[Strength 10] I'll lift the cart off him." -> lifted
  - **requires:** stat strength >= 10
  - **shown when locked:** yes
  - **locked text:** "[Strength 10] Lift the cart"
```
The choice is locked until Seth has 10 strength; then it always works.

```
- "Let me try to lift it." -> lifted
  - **check:** strength 10, fail -> too-heavy
```
Always available; it works if Seth's strength is 10 or more, and goes to `too-heavy` if not. **The world is the same every loop, so a check never rolls dice:** the same stats always give the same result.

---

## 6. Variety: keeping conversations fresh

The world is identical every loop, so variety must come from **what the player did or knows**, never from randomness. These tags make conversations change without breaking that.

| Write | Meaning | Example |
|---|---|---|
| `**first time:**` / `**again:**` **(new)** | Different words the first time a line is said this loop and on later visits the same day. | `**again:** "You're back! Any luck?"` |
| `**by loop:**` **(new)** | A list of versions, one per loop; the last one repeats. Good for small talk that feels alive. | see below |
| `**by step:**` **(new)** | Different words depending on the time of day. | `step 0–20: "Morning!"`, `step 21–80: "Busy day."` |
| `**bark:**` **(new)** | A short line the NPC says out loud as Seth walks past, without opening a conversation (a speech bubble). Free, no steps. Can have `requires` like anything else. | `**bark:** "Biscuit! Biscuit!" requires step 0–30` |
| `**reacts to:**` **(new)** | A one-off line when something happens near them. Events: `seth hits someone`, `seth wears <item>`, `seth holding <item>`, `catastrophe`, `seth blocks path`. | `**reacts to:** seth holding torch — "Bit early for a torch, isn't it?"` |

**By loop:**
```
### small-talk
**Veronica:**
- **by loop:**
  - 1: "Did you sleep well?"
  - 2: "You look tired. Bad dream?"
  - 3+: "Strange. I feel like we've had this morning before."
```

---

## 7. Who starts it, and interruptions

Write these in the pitch's "How it starts" section, or on a line.

| Write | Meaning |
|---|---|
| `starts: player` | The player walks up and talks. The default. |
| `starts: npc calls out` **(new)** | The NPC calls Seth over when he's within a few cells. He can ignore it. |
| `starts: npc forces` **(new)** | The NPC starts it, and the player can't walk away first. The GDD's "force conversation if they are blocked" case. |
| `starts: when blocked` **(new)** | Starts when Seth stands in the NPC's path. |
| `starts: when seth reaches <place>` **(new)** | Starts when Seth steps onto a spot: a door, an area exit, a cell. Seth is stopped on that spot until it's over, so he can't walk out mid-sentence. Combine with `npc forces` to make it unskippable, e.g. `starts: npc forces, when seth reaches front door of Seth's house`. |
| `interrupt: [[npc]] <line>` **(new)** | Another NPC cuts in partway (e.g. Trina's mother calls her home). Needs `[[npc]] nearby` or a step. |
| `ends if: <requirement>` **(new)** | The conversation stops early when this becomes true, e.g. `ends if npc at store` when her route moves on, or `ends if after catastrophe`. |

---

## 8. Steps

From the GDD: **talking costs steps only for dialogue the player hasn't seen before.** Rereading old lines is free.

| Write | Meaning |
|---|---|
| (nothing) | The default: each new line costs 1 step, and lines already heard are free. |
| `**steps:** N` **(new)** | This line or choice costs N steps instead (a long story, a task done together). |
| `**steps:** free` **(new)** | Costs nothing, even the first time (e.g. a quick "Hi!"). |

How many steps a whole conversation costs is still an open question. Say what you want in the pitch's "Steps" section.

---

## 9. Names for things

Write names the same way everywhere so Claude can match them.

- **Characters, quests, places:** their wiki page link, `[[trina]]`, `[[lost-dog-quest]]`, `[[first-cave]]`.
- **Items:** lowercase with dashes, `trinas-dog`, `iron-helmet`, `gold-coin`.
- **Facts** (`knows`, `player learns`): lowercase with dashes, short and specific, `dog-in-first-cave`, `veronica-hates-rain`.
- **Flags** and **moods:** lowercase with dashes, `promised-trina`, `upset`.
- **Places on an NPC's route:** a route note from the Route Editor (`opens the shop`) or a plain place name (`well`, `House 1`).

---

## 10. A full example

```
### cart
**Old man:** "My cart's stuck in the mud. My back's not what it was."
**mood:** tired
- "[Strength 10] I'll lift it out." -> thanks
  - **requires:** stat strength >= 10
  - **shown when locked:** yes
  - **locked text:** "[Strength 10] Lift the cart"
  - **steps:** 3
  - **effects:** gives 5 gold-coin, player learns old-man-owes-seth
- "Want me to fetch help?" -> fetch
  - **requires:** met [[veronica]] and not quest [[cart-quest]] done
  - **effects:** starts quest [[cart-quest]]
- "Didn't you say that yesterday?" -> remembers
  - **requires:** heard [[old-man-cart-dialogue#cart]] and loop >= 2
  - **once:** ever
- "Good luck." -> end
  - **again:** "Still stuck?"
```

See also the two filled-in pitches in `templates/pitches/examples/`.
