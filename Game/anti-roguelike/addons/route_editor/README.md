# Route Editor (Godot editor plugin)

Draw the hand-made movement routes for NPCs and enemies straight onto the map, step by step.
The world is identical every loop, so a route is simply the cell a character stands on at each step of the day.

## Setup

The plugin is enabled in `project.godot`. If it ever isn't: **Project → Project Settings → Plugins → Route Editor → Enable**.

1. Select a character node (any `Node2D`, e.g. a `Sprite2D`).
2. Add a child node of type **RouteFollower**.
3. Optional: set its **Tile Map** to the area's `TileMapLayer`, so routes snap to that grid. Without one it uses **Cell Size** (default 64×64), with cell (0, 0) at the world origin.

Try it on `res://scenes/route_demo.tscn`, which has a test NPC already set up.

## Drawing a route

Select the character (or its RouteFollower). The **Route Editor** dock is on the right.

| Action | How |
|---|---|
| Start a route | **New route**, or turn on **Draw** and click. A route file is created in `res://data/routes/`. |
| Walk somewhere | With **Draw** on, left-click a cell. The path walks there one cell per step. |
| Wait one step | Click the last cell again. |
| Wait several steps | **Add wait** with the number of steps. |
| Undo the last step | Right-click, **Remove last**, or Ctrl+Z. |
| Stop drawing | Esc, or toggle **Draw** off. |
| Turn to face a way | Scrub to the step and press **Turn: ↑ ↓ ← →** (**None** removes it). While drawing, the arrow keys turn at the last step. The character keeps facing that way until its next move. |
| Label a step | Scrub to the step, type a note ("opens the shop") and press **Set**. |
| After the end | *Stay put*, *Repeat (patrol)* or *Walk back and forth*. |
| Preview | Drag the **Preview** slider, or press **Play**. A green box shows where the character is. |
| Share with the wiki | **Copy summary for wiki**, then paste it into a raw note or the character's wiki page. |

On the map: the blue line is the path, small white dots are steps, orange dots are waits (labelled `from-to`), pink arrows are turns, the arrow in the green preview box is which way the character faces, yellow squares are notes, and red segments are jumps of more than one cell (the dock lists them).

Every change is saved to the route's `.tres` file immediately and can be undone.

## In the game

```gdscript
# Once per world turn, for every RouteFollower:
follower.apply_step(current_step)
```

`RouteData.cell_at_step(step)` gives the cell without moving anything, for example to show known walking paths on later loops.

### When they're here (moving between areas)

A route file is one person in one area (`<area>__<npc>.tres`). Three fields, under **When they're here** in the Inspector, say when it applies:

- `here_from_step`: they arrive at this world step, on the route's first cell (route step 0 is this step).
- `here_until_step`: they leave after this step (-1 = they stay until the end of the day).
- `here_requires`: they're only here while this is true, written like a dialogue requirement (`flag bandits-gone`, `quest lost-dog-quest done`, `loop >= 2`). The Design Editor's export turns it into data the game reads, so after typing it here, run `python tools/dialogue_editor/export_dialogue.py` (the editor does it on every save).

So someone who walks from Stillbrook to the cave has a route in each, with the steps they're in each one. Outside those steps they're hidden: no turns, no talking, no blocking. The Design Editor's Locations tab edits these too.

## Files

| File | What it is |
|---|---|
| `route_data.gd` | `RouteData` resource: cells per step, loop mode, notes. |
| `route_follower.gd` | `RouteFollower` node: moves its parent along a route. |
| `plugin.gd`, `route_dock.gd` | The editor plugin and its dock. |
| `tests/test_route_data.gd` | Logic tests: `godot --headless --path . -s res://addons/route_editor/tests/test_route_data.gd` |

## Not yet

- Walls are ignored: paths go in straight lines. Pathing around obstacles could come later.
- Walking along the world map between areas isn't shown: someone leaves one area and arrives in the other at the steps their route files say.
- Enemies leaving their route to chase the player is game logic, not part of the route.
