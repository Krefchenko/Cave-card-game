# Cave Card Game

A tiny roguelike deckbuilder made in **Godot 4**: a man walks into a cave to
fight a dragon. He loses. He grows stronger. He walks back in. Again and
again — until the dragon falls.

There is exactly one fight (the dragon), no map, no other enemies. The loop is:

```
Camp  ──►  Enter the cave  ──►  Card battle vs the dragon
 ▲                                      │
 └── spend embers on upgrades ◄── die (or win) and earn embers
```

- Every attempt earns **embers** (10 + all damage you dealt, +50 on a win).
- At camp you spend embers on **permanent upgrades**: max HP, energy,
  cards drawn per turn, learning new cards, and forgetting weak ones.
- Combat is Slay-the-Spire-style: energy, a hand of cards, block, statuses
  (Strength / Weak / Vulnerable / Burn), and a telegraphed dragon intent.
- Beating the dragon starts a meaner one (more HP, starts with Strength).
- Progress auto-saves to `user://save.json`.

## Running it

1. Install [Godot 4.3+](https://godotengine.org/download) (the standard build,
   no C# needed).
2. Open Godot → **Import** → pick this folder's `project.godot`.
3. Press **F5** (Run Project). That's it — it is playable immediately.

## Project layout

| Path | What it is |
|---|---|
| `scenes/Camp.tscn` + `scripts/Camp.gd` | The between-runs upgrade screen (main scene) |
| `scenes/Battle.tscn` + `scripts/Battle.gd` | The fight: turn flow, dragon AI, win/lose |
| `scenes/CardUI.tscn` + `scripts/CardUI.gd` | The visual for one card (hand, shop, deck list) |
| `scripts/Game.gd` | Autoload singleton: meta-progression, save/load, costs |
| `scripts/Combatant.gd` | Pure state for one fighter (HP, block, statuses) — no UI |
| `scripts/CardData.gd` | The card resource definition |
| `scripts/CardEffects.gd` | Turns card effect dictionaries into gameplay |
| `cards/*.tres` | One file per card — data only, edit in the Inspector |
| `art/*.svg` | Temporary placeholder art |

## How to expand it

### Add a new card
1. Duplicate any `.tres` in `cards/` (right-click → Duplicate in the editor),
   e.g. `cards/my_card.tres`.
2. Select it and edit `id` (must match the filename), `title`, `cost`,
   `description`, `art`, and `effects` in the Inspector.
3. Add `"my_card"` to `CARD_POOL` in `scripts/Game.gd` so it shows up in the
   camp shop (or to `STARTING_DECK` to start with it).

`effects` is a list of dictionaries run in order, e.g.
`[{ "type": "damage", "amount": 6 }, { "type": "weak", "amount": 1 }]`.
Available types: `damage` (with optional `times`), `block`, `draw`, `energy`,
`heal`, `strength`, `vulnerable`, `weak`, `burn`.

### Add a new card effect
Open `scripts/CardEffects.gd` and add a branch to the `match` statement —
each branch has access to the whole battle (both fighters, the piles, energy).
That's the single place all card behavior is resolved.

### Change the dragon
The dragon's move rotation is `DRAGON_MOVES` at the top of
`scripts/Battle.gd` — edit numbers, reorder, or add moves. Its HP/scaling
constants are right below it.

### Tune the economy
All upgrade costs and caps are constants at the top of `scripts/Game.gd`.

### Replace the art
Drop your images (PNG/SVG/JPG) into `art/` and:
- for cards: set the `art` property in the card's `.tres`;
- for the fighters: swap the texture on `PlayerArt` / `DragonArt` in
  `scenes/Battle.tscn`.

### 2D or 3D?
You don't have to decide yet — that's deliberate. All game *rules* live in
plain scripts (`Combatant.gd`, `CardEffects.gd`, the logic half of
`Battle.gd`) and never touch rendering. The current visuals are ordinary
Control/UI nodes:

- **Going 2D**: replace the `Arena` row in `Battle.tscn` with `Sprite2D`s /
  `AnimatedSprite2D`s (add a `SubViewportContainer` or just a `Node2D` layer
  under the UI).
- **Going 3D**: put a `SubViewportContainer` + `SubViewport` with a 3D scene
  (camera, knight and dragon models) where the `Arena` row is now.

Either way the hand, energy, intents, and all card logic keep working
unchanged — only the "stage" in the middle of the battle scene swaps out.
