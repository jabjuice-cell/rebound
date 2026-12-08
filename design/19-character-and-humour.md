# 19 — Character and humour

Goal: a lot of personality, mischievous rather than crude. It's a toy workshop, so the jokes come from toys, rules and rivalries. Nothing branded or copied.

## Tone
- Cheeky, petty and self-important, never gross or sweary.
- Toys take their small lives very seriously.

## Voices (gibberish babble)
- Each character speaks in made-up syllables built from short pitched blips. There is no recorded dialogue.
- Their voice and pitch:
  - Knit: mid pitch, prim, quick clipped bursts.
  - Yeo-Yo: high, bouncy, sing-song.
  - Taw: low, glassy, slow and smug.
- Barks fire on idle, death, win, swap-in, swap-out and when they're robbed of a win.
- A subtitle shows a short line of English text in a speech bubble.
- Blips are deterministic: the same line always plays the same sounds (seeded by the line text), so tests stay repeatable.

## Rivalry and tag swap
- In tag-swap levels, a **swap line** is painted on the ground. It can't be avoided: it is a full-width stripe across the route.
- The line is in the colours of the character you swap **to**. Yeo-Yo's line is red with his trim colour.
- Crossing a line swaps the character immediately, with a short bark from each: the outgoing one complains, the incoming one gloats.
- **Running gag:** the last line before the finish is always Yeo-Yo's colour. Yeo-Yo crosses the finish and takes the win and the celebration, having done the least work.
  - The other two react with grumbles.
  - The gag escalates: Yeo-Yo's line moves closer and closer to the finish, until in one level it's a metre from the goal.
  - Payoff later: one level where the line is "missing", and Yeo-Yo is outraged.
- **Later levels:** there are no lines. The player swaps freely (tag swap button), and any character can finish.

## Idle animations
- After about 6 s with no input:
  - Yeo-Yo practises tricks (walk-the-dog, around-the-world). Sometimes he tangles himself in his cord, falls over and untangles with a huff.
  - Taw gets bored and spins on the spot, faster and faster, then wobbles dizzily.
  - Knit knits a tiny scarf and admires it.
- Each idle ends with a bark.

## Cast: retired, bitter board-game pieces
- **The King** (washed up): a deposed chess-style king who still demands bows. He's a hub NPC and a boss later.
- **The Dice** (gambler): a shifty die who offers bets on runs ("bet you can't do it without dying"). He's an NPC with side challenges and a boss (a pattern of rolled faces).
- **The Rook** (union boss): a tower who blocks shortcuts until the "union" gets its cut. He's an NPC with gates and a boss.
- All are generic pieces with no branded names or looks. They bark in gibberish too.

## Level detail
- Workshop props carry doodles: cheeky cartoon faces, arrows saying "this way (probably)", crossed-out level ideas.
- Coffee-ring decals on surfaces, plus the odd spilled-pencil-shavings pile.
- Sticky notes with designer's notes: "too hard?", "make it harder", "who keeps losing my dice".
- All are placed by the scenery pass, deterministic per level seed, and kept off the route.

## Build order
1. Babble voice system, barks and subtitles.
2. Idle animations.
3. Doodles, coffee rings and sticky notes in the biome scenery.
4. Swap lines and the tag-swap party system, with the Yeo-Yo-wins gag.
5. Cast NPCs, then bosses.
