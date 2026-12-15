# Mossback roadmap

This is the plan for getting from the first prototype to a game on Steam, one small
step at a time. The [concept doc](https://claude.ai/artifact/EDvyQoaY69Dgjmq3oC6LHa)
says **what** the game is. This file says **what order** we build it in.

## How we work

1. **One milestone at a time.** A milestone is a small group of features with a clear
   finish line. We don't start the next one until the current one is finished.
2. **One feature per pull request.** A pull request (PR) is a proposed change you can
   look at before it goes in. Each one says what changed and how to test it, in plain
   steps.
3. **Jay playtests every milestone.** When a milestone's features are in, Jay plays it
   and answers its playtest questions. Feedback gets fixed before moving on.
4. **The concept doc is the source of truth.** If a feature changes the design, the doc
   is updated first. If the doc and the game disagree, that is a bug in one of them.
5. **New ideas go in the parking lot** at the bottom of this file, not straight into the
   game. We pick from it when planning the next milestone.

### Rules every change follows

- Tuning numbers live in `scripts/balance.gd`, nowhere else.
- Game data lives in `scripts/game_state.gd`. Everything that changes it goes through a
  `Game.request_...()` function that says who is asking. This keeps co-op possible later.
- The game must run with no errors before a PR is opened.
- Old saves must still load, or the PR says clearly that the save resets.
- Each script keeps its plain-English note at the top.

### Rules for designing a new plant

The giant's mood changes how fast plants grow (x0.75 grumpy, x1.5 blissful). That buff
only feels worth chasing if the player can notice it, so every new plant is checked
against it before it goes in:

- **Slow enough to feel the buff.** A new plant takes at least 20 seconds to grow at
  normal speed. On a quick plant like moss (8 seconds) the mood only saves a couple of
  seconds, which nobody notices. On a 40-second plant it is the difference between
  about 53 seconds grumpy and 27 seconds blissful.
- **Better plants are slower.** Each new tier takes longer and is worth more, so the
  mood matters more the further you get.
- **Do the sums in the PR.** Any PR that adds a plant lists its grow time when grumpy,
  normal and blissful, and its growth per minute, next to the plants that already exist.
- **No plant should beat the buff.** If a new plant is so strong that mood stops
  mattering, its numbers are wrong.

### The plant plan

Jay's note after Milestone 1: the game still feels early, and it should end up with
**significantly more plants**, especially once automation is helping. So plants are a
main thing the player collects, and the number grows with every milestone:

| By the end of | Plants | Where the new ones come from |
| --- | --- | --- |
| Milestone 1 (now) | 4 | Moss Puff, Glowcap, Honeybell, Beardberry |
| Milestone 2 | 8 | Four helper crops, built for automation |
| Milestone 4 | 14 | The Belly Wetland's crops and kitchen ingredients |
| Milestone 5 | 20 or more | Rare plants from the Seed Bank |

**Why automation and plants go together.** Helpers take over the easy plants, which
frees your hands for new ones that need more care. Each batch of plants should give the
player a new kind of decision, not just a bigger number. The kinds we plan to use:

- **Slow giants.** Plants that take minutes, not seconds, and are worth a lot. Dull to
  wait on by hand, perfect for beetles to tend.
- **Pick-again bushes.** Plants that stay in the ground and give fruit over and over,
  so a hauling beetle always has something to carry.
- **Thirsty plants.** Plants that only grow while watered, which makes a watering
  beetle or sprinklers worth having.
- **Neighbours.** Plants that help or hinder what grows next to them, so the layout of
  a region matters.
- **Region specials.** Plants that only grow in one region, like the Beardberry.
- **Ingredients.** Plants worth little raw but a lot once cooked.

Every new plant still follows the rules for designing a new plant above.

### What "done" means for a feature

- It works in a real play session, not just in theory.
- Its PR lists test steps Jay can follow in under five minutes.
- The README is updated if controls or how-to-play changed.

## Milestones

Times are rough guesses for part-time work, not promises.

### Milestone 0: First playable (done)

Plant, pick, carry, feed. Three crops, watering, a shop with nine upgrades, beetle
helpers, simple cravings, three growth stages where the giant visibly grows, autosave.

### Milestone 1: A giant with moods (done)

**Goal:** feeding becomes a choice, not just a number, and there is a second place to
garden that feels different from the first.

| # | Feature | What the player sees |
| --- | --- | --- |
| 1.1 | Contentment (built) | A mood meter for the giant. A happy giant makes everything grow faster. It drifts down slowly and a belly rumble warns you. |
| 1.2 | Variety bonus (built) | Feeding several different foods in a row pays more than one food over and over. |
| 1.3 | Deeper cravings (built) | Sleep-talk bubbles you can read from the garden, a timer, and a streak reward for meeting cravings in a row. |
| 1.4 | The Beard Forest (built) | A second region near the chin: humid and shady. It has its own crop that only grows there, and moss grows faster in it. |
| 1.5 | Two sleepy gags (built) | A hiccup shakes ripe plants loose for a bonus harvest. A sneeze launches you across the giant (free fast travel). |
| 1.6 | Storage chest (built) | Buy a chest at the stall, put it down anywhere, and keep crops in it for later. Added from Jay's playtest. |

**Finish line:** in one 45-minute session Jay uses both regions, meets at least three
cravings, and can explain what Contentment does without being told.

**Playtest questions:** Did you change what you planted because of a craving? Was the
second region worth the walk? Did the gags make you smile or get in the way?

### Milestone 2: Helpers (next)

**Goal:** the first region can run itself, so the player's attention moves to the new
one. Automation should feel alive, not like a factory.

| # | Feature | What the player sees |
| --- | --- | --- |
| 2.1 | Beetle jobs | Tell each beetle what to do: pick, haul, or water. See what each one is carrying. |
| 2.2 | Beetle upgrades | Faster beetles, bigger loads, and a beetle nest that shows your whole crew. |
| 2.3 | Seed birds | Birds that replant empty patches with a crop you choose per region. |
| 2.4 | Vine chute | A slide from the back to the mouth. Drop food in at the top and it rolls down. |
| 2.5 | Away progress | The garden keeps growing while the game is closed, up to a sensible limit. |
| 2.6 | Helper crops | Four new plants that are built for automation (see the plant plan above). They are slow or fiddly by hand and shine once beetles and birds look after them. |

**Finish line:** Jay can leave the Spine Meadow alone for ten minutes and come back to
find it has fed the giant by itself, and is growing at least six different plants.

**Playtest questions:** Did automation arrive at the right moment? Is there still
something fun to do with your hands?

### Milestone 3: Look and sound

**Goal:** it looks and sounds like a game you would click on in a store. Done after the
loop is fun, so we are not polishing things that get cut.

| # | Feature | What the player sees |
| --- | --- | --- |
| 3.1 | Real models | Free CC0 packs (Kenney, Quaternius, KayKit) replace the shapes for the gardener, plants, stall and beetles. |
| 3.2 | A better giant | Rocky skin, a more expressive face, moss that spreads where you garden. |
| 3.3 | Music and sound | A gentle music loop, nicer effects, footsteps. |
| 3.4 | Settings menu | Volume sliders, mouse sensitivity, fullscreen. |
| 3.5 | Screen polish | Icons, a tidier shop, a proper title screen. |

**Finish line:** a screenshot and a 20-second clip that Jay would be happy to show a
friend.

### Milestone 4: The first stir, properly

**Goal:** growth stages become big events, and the tinyfolk move in.

| # | Feature | What the player sees |
| --- | --- | --- |
| 4.1 | The roll | At a growth stage the giant rolls over and a new region (the Belly Wetland) is revealed. |
| 4.2 | Tinyfolk village | A small village appears, with a specialist (a baker) and a building. |
| 4.3 | Cooking | A kitchen turns raw crops into meals worth far more growth. |
| 4.4 | More crops | Six more plants, including the Belly Wetland's own and the first that are only worth growing for the kitchen. |

**Finish line:** a new player reaches the roll in about two hours and wants to keep going.

### Milestone 5: Waking up

**Goal:** the game has an ending and a reason to play again.

| # | Feature | What the player sees |
| --- | --- | --- |
| 5.1 | The wake | Fill the final stage and the giant stands up and walks away. |
| 5.2 | Seed Bank | Permanent upgrades you keep between runs. |
| 5.3 | A second valley | A new valley with one changed rule, so the next run plays differently. |
| 5.4 | Late crops | Six or more rare plants unlocked through the Seed Bank, so later runs have new things to grow. |

**Finish line:** Jay finishes a full run (target 8 to 12 hours) and starts a second.

### Milestone 6: Getting ready for Steam

- Check the name "Mossback" is free to use on Steam and as a trademark.
- Have people who are not Jay play it, and watch where they get stuck.
- Build a free demo (Milestone 1 content) and a store page with a trailer.
- Make Windows, Mac and Linux builds. Decide the price.

## Parking lot

Ideas we like but have not scheduled. Add new ones here.

- Online co-op (the code habits above keep this possible)
- The grove of giants: raising several giants at once
- Hybrid plants where two regions meet, and a species catalogue
- Weather made from the giant's breath
- A Roblox spin-off where many players feed one giant (a separate project)
- Controller support
