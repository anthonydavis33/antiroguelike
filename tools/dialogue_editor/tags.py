"""The dialogue tag catalog: every requirement, effect and option the editor offers.

Mirrors Wiki/AntiRoguelike/templates/pitches/dialogue-tags.md. To add a tag, add an
entry here (and a row in that page). A pattern is plain words plus fields written
{name:type}. Field types:

  lineref   a link to a line in a dialogue file, [[file#line]]
  choice    the words of a choice, in quotes (picked from the linked line)
  npc       a character page link, [[id]]
  quest     a quest page link, [[id]]
  link      any page link, [[id]] (character, place, quest)
  event     a world event page link, [[id]] (wiki/events, or a pitch in raw/event-pitches)
  place     plain words for a spot (route note, place name)
  item      an item name, lowercase-with-dashes
  fact      a fact name (knows / player learns)
  flag      a flag name
  mood      a mood word
  stat      strength, agility, intelligence, luck
  damage    a damage type: bludgeoning, slashing, piercing, fire, ice, lightning, acid
  cmp       >=, <=, >, <, =
  number    a whole number
  signed    a number with + or -
  text      any words
  target    a line id in this conversation, or end
"""

import re

STATS = ["strength", "agility", "intelligence", "luck"]
MOODS = ["happy", "sad", "angry", "scared", "nervous", "crying", "whisper", "shout",
         "playful", "upset", "tired"]
CMPS = [">=", "<=", ">", "<", "="]
DAMAGE = ["bludgeoning", "slashing", "piercing", "fire", "ice", "lightning", "acid"]

# kind: "req" (requirements), "effect", "start" (how a conversation starts)
TAGS = [
    # --- Requirements: knowledge and history
    {"id": "heard_this_loop", "kind": "req", "group": "Knowledge and history", "label": "Heard a line today",
     "pattern": "heard this loop {ref:lineref}", "help": "Heard that line today. Earlier loops don't count."},
    {"id": "heard", "kind": "req", "group": "Knowledge and history", "label": "Heard a line (any loop)",
     "pattern": "heard {ref:lineref}", "help": "Heard that line in any loop. It's knowledge, so it carries over."},
    {"id": "chose_this_loop", "kind": "req", "group": "Knowledge and history", "label": "Picked a choice today",
     "pattern": "chose {ref:lineref} {words:choice} this loop", "help": "Picked that choice today."},
    {"id": "chose", "kind": "req", "group": "Knowledge and history", "label": "Picked a choice (any loop)",
     "pattern": "chose {ref:lineref} {words:choice}", "help": "Picked that choice in any loop."},
    {"id": "knows", "kind": "req", "group": "Knowledge and history", "label": "Knows a fact",
     "pattern": "knows {fact:fact}", "help": "Learned a fact by any means: told, seen, read or inspected."},
    {"id": "met_this_loop", "kind": "req", "group": "Knowledge and history", "label": "Met someone today",
     "pattern": "met {npc:npc} this loop", "help": "Has talked to them today."},
    {"id": "met", "kind": "req", "group": "Knowledge and history", "label": "Met someone (any loop)",
     "pattern": "met {npc:npc}", "help": "Has talked to them before, in any loop."},
    {"id": "seen", "kind": "req", "group": "Knowledge and history", "label": "Has seen someone or somewhere",
     "pattern": "seen {what:link}", "help": "Has seen them or been there, in any loop."},
    {"id": "talked", "kind": "req", "group": "Knowledge and history", "label": "Talked to someone N times today",
     "pattern": "talked {n:number} times {npc:npc}", "help": "Number of conversations with them today."},
    # --- Loops and time
    {"id": "loop", "kind": "req", "group": "Loops and time", "label": "Loop number",
     "pattern": "loop {cmp:cmp} {n:number}", "help": "e.g. loop >= 2: from the second loop on."},
    {"id": "step", "kind": "req", "group": "Loops and time", "label": "Steps of the day",
     "pattern": "step {from:number}–{to:number}", "help": "Only during these steps of the day."},
    {"id": "before_event", "kind": "req", "group": "Loops and time", "label": "Before a world event",
     "pattern": "before event {event:event}", "help": "Only until a world event happens (bandits take the town at its step). Follows the event if it moves."},
    {"id": "after_event", "kind": "req", "group": "Loops and time", "label": "After a world event",
     "pattern": "after event {event:event}", "help": "Only once a world event has happened."},
    {"id": "steps_left", "kind": "req", "group": "Loops and time", "label": "Steps left before the catastrophe",
     "pattern": "steps left {cmp:cmp} {n:number}", "help": "Close to the catastrophe."},
    {"id": "after_catastrophe", "kind": "req", "group": "Loops and time", "label": "After the catastrophe",
     "pattern": "after catastrophe", "help": "Once the demons are out."},
    # --- Stats
    {"id": "base_stat", "kind": "req", "group": "Character stats", "label": "Stat without buffs",
     "pattern": "base stat {stat:stat} {cmp:cmp} {n:number}", "help": "The stat without potion or item buffs."},
    {"id": "stat", "kind": "req", "group": "Character stats", "label": "Stat (with buffs)",
     "pattern": "stat {stat:stat} {cmp:cmp} {n:number}", "help": "Seth's stat right now, including temporary buffs."},
    {"id": "hp_full", "kind": "req", "group": "Character stats", "label": "HP full",
     "pattern": "hp full", "help": "Seth is at full hit points."},
    {"id": "hp_half", "kind": "req", "group": "Character stats", "label": "HP below half",
     "pattern": "hp below half", "help": "Seth is below half his hit points."},
    {"id": "hp", "kind": "req", "group": "Character stats", "label": "HP compared to a number",
     "pattern": "hp {cmp:cmp} {n:number}", "help": "Seth's current hit points."},
    # --- Items
    {"id": "has_n", "kind": "req", "group": "Items", "label": "Carrying several of an item",
     "pattern": "has {n:number} {item:item}", "help": "Carrying at least that many."},
    {"id": "has", "kind": "req", "group": "Items", "label": "Carrying an item",
     "pattern": "has {item:item}", "help": "Carrying it."},
    {"id": "wearing", "kind": "req", "group": "Items", "label": "Wearing an item",
     "pattern": "wearing {item:item}", "help": "Has it equipped."},
    {"id": "holding", "kind": "req", "group": "Items", "label": "Holding an item",
     "pattern": "holding {item:item}", "help": "It's in Seth's hand right now (weapon or torch)."},
    # --- Quests
    {"id": "quest_done_ever", "kind": "req", "group": "Quests", "label": "Quest done in any loop",
     "pattern": "quest {quest:quest} done ever", "help": "Finished it in any loop."},
    {"id": "quest_stage", "kind": "req", "group": "Quests", "label": "Quest at a stage",
     "pattern": "quest {quest:quest} stage {stage:text}", "help": "The quest is at that stage today."},
    {"id": "quest_state", "kind": "req", "group": "Quests", "label": "Quest state today",
     "pattern": "quest {quest:quest} {state:queststate}", "help": "not started, started, done or failed (today)."},
    # --- The NPC and the world
    {"id": "npc_at", "kind": "req", "group": "The NPC and the world", "label": "Speaker is at a place",
     "pattern": "npc at {place:place}", "help": "The speaker is at that spot on their route."},
    {"id": "npc_hurt", "kind": "req", "group": "The NPC and the world", "label": "Seth hurt the speaker today",
     "pattern": "npc hurt", "help": "Seth has hit the speaker today."},
    {"id": "npc_mood", "kind": "req", "group": "The NPC and the world", "label": "Speaker's mood",
     "pattern": "npc mood {mood:mood}", "help": "The speaker's mood today, set by an effect."},
    {"id": "dead", "kind": "req", "group": "The NPC and the world", "label": "Someone is dead today",
     "pattern": "{npc:npc} dead", "help": "That NPC or enemy was killed today."},
    {"id": "nearby", "kind": "req", "group": "The NPC and the world", "label": "Someone is nearby",
     "pattern": "{npc:npc} nearby", "help": "That NPC is within a few cells."},
    {"id": "flag", "kind": "req", "group": "The NPC and the world", "label": "A flag is on",
     "pattern": "flag {flag:flag}", "help": "A named switch set by an effect."},

    # --- Effects
    {"id": "starts_quest", "kind": "effect", "group": "Quests", "label": "Start a quest",
     "pattern": "starts quest {quest:quest}", "help": "Starts a quest."},
    {"id": "quest_to_stage", "kind": "effect", "group": "Quests", "label": "Move a quest to a stage",
     "pattern": "quest {quest:quest} stage {stage:text}", "help": "Moves a quest to a stage."},
    {"id": "ends_quest", "kind": "effect", "group": "Quests", "label": "End a quest",
     "pattern": "ends quest {quest:quest} {how:questend}", "help": "Finishes a quest, done or failed."},
    {"id": "gives_n", "kind": "effect", "group": "Items", "label": "Give Seth several of an item",
     "pattern": "gives {n:number} {item:item}", "help": "Seth gets that many."},
    {"id": "gives", "kind": "effect", "group": "Items", "label": "Give Seth an item",
     "pattern": "gives {item:item}", "help": "Seth gets an item."},
    {"id": "takes_n", "kind": "effect", "group": "Items", "label": "Take several of an item",
     "pattern": "takes {n:number} {item:item}", "help": "Seth hands over that many."},
    {"id": "takes", "kind": "effect", "group": "Items", "label": "Take an item from Seth",
     "pattern": "takes {item:item}", "help": "Seth hands it over."},
    # Codex knowledge (wiki: knowledge-progression). Before "learns": its pattern would
    # swallow these. Kept forever, like knowledge from fighting.
    {"id": "teaches_weakness", "kind": "effect", "group": "Knowledge", "label": "Seth learns a weakness",
     "pattern": "player learns {npc:npc} is weak to {type:damage}", "help": "Goes in the codex, as if he'd tried it. Every loop from now on."},
    {"id": "teaches_immunity", "kind": "effect", "group": "Knowledge", "label": "Seth learns an immunity",
     "pattern": "player learns {npc:npc} is immune to {type:damage}", "help": "Goes in the codex, as if he'd tried it. Every loop from now on."},
    {"id": "teaches_stats", "kind": "effect", "group": "Knowledge", "label": "Seth learns a creature's numbers",
     "pattern": "player learns the stats of {npc:npc}", "help": "HP, defence, attack, dodge, crit and stats, as if he'd beaten one (not weaknesses)."},
    {"id": "teaches_path", "kind": "effect", "group": "Knowledge", "label": "Seth learns where someone walks",
     "pattern": "player learns the path of {npc:npc}", "help": "Their path shows from now on, as if he'd seen them in an earlier loop."},
    {"id": "teaches_place", "kind": "effect", "group": "Knowledge", "label": "Seth learns about a place",
     "pattern": "player learns about {place:link}", "help": "Opens the place's codex page without going there."},
    {"id": "codex_note", "kind": "effect", "group": "Knowledge", "label": "Write a note in the codex",
     "pattern": "codex note {fact:fact} \"{text:text}\"", "help": "Seth learns the fact and the codex's Notes keep the words. Every loop from now on."},
    {"id": "learns", "kind": "effect", "group": "Knowledge", "label": "Seth learns a fact",
     "pattern": "player learns {fact:fact}", "help": "Seth knows it from now on, in every loop."},
    {"id": "opens", "kind": "effect", "group": "Knowledge", "label": "Open another line",
     "pattern": "opens {ref:lineref}", "help": "Unlocks another conversation or line."},
    {"id": "set_flag_forever", "kind": "effect", "group": "Flags and mood", "label": "Set a flag forever",
     "pattern": "sets flag {flag:flag} forever", "help": "Turns a switch on in every loop from now on."},
    {"id": "set_flag", "kind": "effect", "group": "Flags and mood", "label": "Set a flag (today)",
     "pattern": "sets flag {flag:flag}", "help": "Turns a switch on for today."},
    {"id": "clear_flag", "kind": "effect", "group": "Flags and mood", "label": "Clear a flag",
     "pattern": "clears flag {flag:flag}", "help": "Turns a switch off."},
    {"id": "set_mood", "kind": "effect", "group": "Flags and mood", "label": "Change the speaker's mood",
     "pattern": "npc mood {mood:mood}", "help": "Changes the speaker's mood for today."},
    {"id": "walks_to", "kind": "effect", "group": "The NPC", "label": "Speaker walks somewhere",
     "pattern": "npc walks to {place:place} then {after:walkafter}", "help": "Leaves their route and goes somewhere."},
    {"id": "follows", "kind": "effect", "group": "The NPC", "label": "Speaker follows Seth",
     "pattern": "npc follows seth", "help": "An escort, or the dog."},
    {"id": "leaves", "kind": "effect", "group": "The NPC", "label": "Speaker leaves",
     "pattern": "npc leaves", "help": "Walks off and the conversation ends."},
    {"id": "hostile", "kind": "effect", "group": "The NPC", "label": "Speaker turns hostile",
     "pattern": "npc turns hostile", "help": "The speaker attacks Seth."},
    {"id": "stat_buff_for", "kind": "effect", "group": "Seth", "label": "Change a stat for some steps",
     "pattern": "stat {stat:stat} {amount:signed} for {n:number} steps", "help": "A temporary buff or penalty."},
    {"id": "stat_buff", "kind": "effect", "group": "Seth", "label": "Change a stat",
     "pattern": "stat {stat:stat} {amount:signed}", "help": "Raises or lowers a stat."},
    {"id": "heal", "kind": "effect", "group": "Seth", "label": "Heal Seth",
     "pattern": "heal {n:number}", "help": "Gives back hit points."},
    {"id": "hurt", "kind": "effect", "group": "Seth", "label": "Hurt Seth",
     "pattern": "hurt {n:number}", "help": "Takes hit points."},
    {"id": "costs_steps", "kind": "effect", "group": "Seth", "label": "Costs extra steps",
     "pattern": "costs {n:number} steps", "help": "This choice takes extra steps."},

    # --- How a conversation starts
    {"id": "start_player", "kind": "start", "group": "Who starts it", "label": "The player talks to them",
     "pattern": "player", "help": "The player walks up and talks. The default."},
    {"id": "start_calls", "kind": "start", "group": "Who starts it", "label": "The NPC calls Seth over",
     "pattern": "npc calls out", "help": "The NPC calls Seth over when he's close. He can ignore it."},
    {"id": "start_forces", "kind": "start", "group": "Who starts it", "label": "The NPC forces it",
     "pattern": "npc forces", "help": "The player can't walk away first."},
    {"id": "start_blocked", "kind": "start", "group": "Who starts it", "label": "When Seth blocks their path",
     "pattern": "when blocked", "help": "Starts when Seth stands in the NPC's path."},
    {"id": "start_reaches", "kind": "start", "group": "Who starts it", "label": "When Seth reaches a spot",
     "pattern": "when seth reaches {place:place}", "help": "Starts when Seth steps onto a spot (a door, an exit). He's held there until it's over."},
]

ENUMS = {
    "stat": STATS,
    "damage": DAMAGE,
    "cmp": CMPS,
    "mood": MOODS,
    "queststate": ["not started", "started", "done", "failed"],
    "questend": ["done", "failed"],
    "walkafter": ["stays", "back to route"],
}

# Options written as **key:** value rows. "where" says where they make sense.
# type: yes (a checkbox), yesever, number, steps, text, mood, req (a requirement
# expression), check (stat check), variants (by loop / by step list), starts.
OPTIONS = [
    {"key": "requires", "type": "req", "where": ["line", "choice", "convo"], "help": "When this is available. Several rows must all be true."},
    {"key": "effects", "type": "effects", "where": ["line", "choice"], "help": "What saying or picking it changes."},
    {"key": "shown when locked", "type": "yes", "where": ["choice"], "help": "Show it greyed out while it's locked. Otherwise it's hidden."},
    {"key": "locked text", "type": "text", "where": ["choice"], "help": "What the greyed-out choice shows, e.g. [Strength 10] Lift the cart."},
    {"key": "check", "type": "check", "where": ["choice"], "help": "A stat check that can fail: pass goes to the choice's line, fail to another."},
    {"key": "once", "type": "yesever", "where": ["line", "choice", "convo"], "help": "Only once per loop (yes), or once across all loops (ever)."},
    {"key": "repeatable", "type": "yes", "where": ["choice"], "help": "Can be picked again and again in the same loop."},
    {"key": "priority", "type": "number", "where": ["line"], "help": "When several lines could be said, the highest number wins."},
    {"key": "mood", "type": "mood", "where": ["line", "choice"], "help": "How it's said."},
    {"key": "does", "type": "text", "where": ["line", "choice"], "help": "A small action, e.g. npc points north."},
    {"key": "steps", "type": "steps", "where": ["line", "choice"], "help": "Steps this costs instead of the default (a number, or free)."},
    {"key": "first time", "type": "text", "where": ["line"], "help": "Words the first time it's said this loop."},
    {"key": "again", "type": "text", "where": ["line", "choice"], "help": "Words on later visits the same day."},
    {"key": "by loop", "type": "variants", "where": ["line"], "help": "A version per loop (1, 2, 3+...). The last one repeats."},
    {"key": "by step", "type": "variants", "where": ["line"], "help": "A version per time of day (0–20, 21–80...)."},
    {"key": "bark", "type": "text", "where": ["line"], "help": "Said out loud as Seth walks past, without a conversation."},
    {"key": "reacts to", "type": "text", "where": ["line"], "help": "A one-off line when something happens near them."},
    {"key": "interrupt", "type": "text", "where": ["line", "convo"], "help": "Another NPC cuts in, e.g. [[trina]] go-home."},
    {"key": "ends if", "type": "req", "where": ["line", "convo"], "help": "The conversation stops early when this becomes true."},
    {"key": "starts", "type": "starts", "where": ["convo"], "help": "Who starts it."},
    {"key": "note", "type": "text", "where": ["line", "choice"], "help": "A note to yourselves or Claude. Not shown in the game."},
]
OPTION_KEYS = {o["key"] for o in OPTIONS}


# --- Pattern matching ---------------------------------------------------------

FIELD_RE = {
    "lineref": r"\[\[[^\]]+\]\]",
    "npc": r"\[\[[^\]]+\]\]",
    "quest": r"\[\[[^\]]+\]\]",
    "link": r"\[\[[^\]]+\]\]",
    "event": r"\[\[[^\]]+\]\]",
    "choice": r'"[^"]*"',
    "number": r"-?\d+",
    "signed": r"[+-]\d+",
    "cmp": r">=|<=|>|<|=",
    "stat": "|".join(STATS),
    "damage": "|".join(DAMAGE),
    "queststate": r"not started|started|done|failed",
    "questend": r"done|failed",
    "walkafter": r"stays|back to route",
    # Free words; matched lazily so trailing literals still match.
    "item": r".+?", "fact": r".+?", "flag": r".+?", "mood": r".+?",
    "place": r".+?", "text": r".+?", "target": r".+?",
}

_TOKEN = re.compile(r"\{(\w+):(\w+)\}")


def parts(pattern):
    """Split a pattern into literal strings and (name, type) fields."""
    out, pos = [], 0
    for m in _TOKEN.finditer(pattern):
        if m.start() > pos:
            out.append(pattern[pos:m.start()])
        out.append((m.group(1), m.group(2)))
        pos = m.end()
    if pos < len(pattern):
        out.append(pattern[pos:])
    return out


def _regex(pattern):
    rx = ""
    for p in parts(pattern):
        if isinstance(p, tuple):
            rx += "(?P<%s>%s)" % (p[0], FIELD_RE[p[1]])
        else:
            rx += re.escape(p).replace("–", "[–-]")
    return re.compile("^" + rx + "$")


for _t in TAGS:
    _t["_rx"] = _regex(_t["pattern"])


def match(text, kind):
    """Find the tag of `kind` that `text` is written in. Returns (tag id, values) or (None, None)."""
    text = text.strip()
    for t in TAGS:
        if t["kind"] != kind:
            continue
        m = t["_rx"].match(text)
        if m:
            return t["id"], {k: v.strip() for k, v in m.groupdict().items()}
    return None, None


def render(tag_id, values):
    """Write a tag back as text."""
    t = TAG_BY_ID[tag_id]
    out = ""
    for p in parts(t["pattern"]):
        if isinstance(p, tuple):
            v = str(values.get(p[0], "")).strip()
            if p[1] == "choice" and v and not v.startswith('"'):
                v = '"%s"' % v
            if p[1] in ("npc", "quest", "link", "event", "lineref") and v and not v.startswith("[["):
                v = "[[%s]]" % v
            out += v
        else:
            out += p
    return out


TAG_BY_ID = {t["id"]: t for t in TAGS}


def catalog():
    """The catalog as plain data for the editor page."""
    tags = []
    for t in TAGS:
        tags.append({
            "id": t["id"], "kind": t["kind"], "group": t["group"], "label": t["label"],
            "help": t["help"], "pattern": t["pattern"],
            "parts": [{"field": p[0], "type": p[1]} if isinstance(p, tuple) else {"lit": p}
                      for p in parts(t["pattern"])],
        })
    return {"tags": tags, "enums": ENUMS, "options": OPTIONS}

# {tag id: {field name: field type}}
FIELD_TYPES = {t["id"]: {p[0]: p[1] for p in parts(t["pattern"]) if isinstance(p, tuple)} for t in TAGS}
