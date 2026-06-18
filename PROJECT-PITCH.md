# PROJECT-PITCH — BreakerClone

The single long-arc design narrative: why this project exists, the shape it's taking, and a running decisions table. Supersede entries via the table rather than rewriting history.

## What it is

BreakerClone is an **incremental breaker game**. The core loop is:

1. **Spawn** — resource nodes appear in a play area.
2. **Break** — a player-controlled paddle damages anything inside its area; nodes that take enough damage break and drop resources.
3. **Collect** — the player gathers dropped resources.
4. **Upgrade** — resources are spent on upgrades that make the next round break more, faster, or more valuably.
5. Repeat — each loop is a little stronger than the last.

This is a widely-reused incremental pattern (compare *A Game About Feeding a Black Hole* and *Tiny Biomes*), where the distinctive flavor comes from what the "paddle" is and how the upgrade tree is shaped. Here the swatter is literally a paddle and the breakables are resource nodes.

## The shape it's taking

The **first milestone is deliberately bare**: prove the loop with the simplest possible pieces.

- **Play area:** a bounded rectangle.
- **Nodes:** plain circles that spawn at random positions. **Static** — no physics-engine bodies; they just sit, take damage, and break.
- **Paddle:** an abstract square that damages anything in its area. **The player only moves it** (it follows the cursor); it **auto-smashes on a cooldown** rather than on a click. Rendered as a `DrawRect` *outline* square plus a second filled square that grows from 0 → full size as the smash cooldown charges; at full it fires (AoE damage) and resets to 0. No physics-engine bat.
- **Breaking:** a broken node dissolves into **particles that animate their way to the scoreboard** — the "collect" beat is the bits flying into your resource counter. No physics simulation; pure tweened animation.
- **Round:** a time limit; break as much as you can before it runs out.

First-pass upgrades — the six knobs that make the loop a game:

| Upgrade | What it scales |
|---------|----------------|
| Paddle damage | how much each smash hurts a node |
| Paddle size | how much area the paddle covers |
| Rate of fire | how fast the smash cooldown recharges (auto-fire cadence) |
| Circle count | how many nodes are on screen / spawn rate |
| Circle value | resources dropped per broken node |
| Play time limit | how long each round lasts |

Once the bare loop is fun to poke at, the paddle behavior and the upgrade tree are the two surfaces we iterate on to find the game's identity.

## Open questions (to resolve through play, not up front)

- Are resources one currency or several? (Starting one.)
- Is "play time limit" a soft pacing knob or the central tension? (TBD by feel.)
- Does the round reset the field, or is it continuous with a timer overlay? (TBD.)

## Decisions table

| Decision | Date | Why | Supersedes |
|----------|------|-----|------------|
| Build in Godot | 2026-06-17 | Project seeded as a Godot repo; good 2D + lightweight for an incremental prototype. | — |
| First milestone = bare loop (random circles, square AoE paddle, time-limited round) | 2026-06-17 | Prove the swat-break-collect-upgrade loop with the least code before investing in identity. | — |
| Paddle is an area-of-effect damage zone (not a physics bat) | 2026-06-17 | Simplest thing that exercises "damage anything in an area"; revisit once the loop is fun. | — |
| Paddle auto-fires on a cooldown; player only moves it | 2026-06-17 | Keeps input to one verb (positioning) and makes "rate of fire" a meaningful upgrade axis. | — |
| Rate of fire is the sixth upgrade | 2026-06-17 | Auto-fire makes smash cadence a core dial, not an afterthought. | "five knobs" framing |
| No physics-engine simulation anywhere | 2026-06-17 | Nodes are static; breaking is tweened particles flying to the scoreboard. Cheaper, more controllable juice than rigid bodies. | — |
| Paddle is rendered abstractly: DrawRect outline + a fill square growing 0→full on cooldown | 2026-06-17 | The paddle *is* its own cooldown gauge; no separate UI needed, reads at a glance. | — |
| Web build target via Godot HTML5 export, served locally for preview | 2026-06-17 | User wants the launch/preview to open the game embedded in a website. | — |
