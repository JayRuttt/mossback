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
| Milestone 3 | 12 | Four kitchen crops, grown to be cooked |
| Milestone 4 | 16 | The Belly Wetland's crops and more ingredients |
| Milestone 6 | 20 | Rare plants from the Seed Bank |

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

**Every plant has a place it likes.** Jay's rule: there should be competition over what
gets planted where, and why. So good soil is always scarcer than the plants that want it:

- **Regions have a character.** Each region is some mix of sunny or shady, damp or dry,
  warm or cool. The Spine Meadow is sunny and dry. The Beard Forest is shady and damp.
- **Plants have a favourite.** A plant grows about half as fast again where it is happy,
  normally where it is not fussed, and slowly where it hates it. Moss in the Beard
  Forest is the first example.
- **The best spots are few.** Each region has a handful of special patches, such as the
  warm patch over the heart or the damp patches by the mouth. Several plants want them.
- **Neighbours matter.** Some plants help the patches next to them and some sulk beside
  the wrong neighbour, so even inside a region the layout is a choice.
- **Dishes pull the other way.** A recipe may need two plants that like opposite
  places, so you cannot simply grow everything in its favourite spot.
- **The game tells you.** Standing on a patch shows what it is like and how the selected
  seed feels about it, in plain words, before you plant.

Every new plant's PR says where it likes to grow and which plants it competes with.

**Plants become ingredients.** From Milestone 3 the kitchen turns plants into dishes, so
every new plant also adds new recipes. For comparison: the games that inspired Mossback
have one resource and many tools and machines, and Rusty's Retirement, which mixes many
crops with automation, has 42 crops. We aim for about 20 plants, because
dishes multiply them: 20 ingredients are enough for dozens of recipes. The rest of the
depth comes from a ladder of helpers, cooks and conveyors.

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
| 2.1 | Beetle jobs (built) | Tell each beetle what to do: pick, haul, or water. See what each one is carrying. |
| 2.2 | Beetle upgrades (built) | Faster beetles, bigger loads, and a beetle nest that shows your whole crew. |
| 2.3 | Seed birds (built) | Birds that replant empty patches with a crop you choose per region. |
| 2.4 | Vine chute (built) | A slide from the back to the mouth. Drop food in at the top and it rolls down. The first piece of what becomes the conveyor system. |
| 2.5 | Away progress (built) | The garden keeps growing while the game is closed, up to a sensible limit. |
| 2.6 | Favourite places (built) | Regions get a character (sunny or shady, damp or dry) and each plant gets a place it likes. A few special patches are worth fighting over. The patch prompt tells you how the seed in your hand feels about the spot. |
| 2.7 | Helper crops (built) | Four new plants that are built for automation (see the plant plan above). They are slow or fiddly by hand and shine once beetles and birds look after them. |

**Finish line:** Jay can leave the Spine Meadow alone for ten minutes and come back to
find it has fed the giant by itself, and is growing at least six different plants.

**Playtest questions:** Did automation arrive at the right moment? Is there still
something fun to do with your hands?

### Milestone 3: The kitchen

**Goal:** plants stop being the meal and become ingredients. Jay's idea: cook plants
together into dishes the giant wants, by hand first, then with conveyors and helpers.

| # | Feature | What the player sees |
| --- | --- | --- |
| 3.1 | The cooking pot (built) | A kitchen spot near the mouth. Drop in two or three different plants and get a dish worth far more than the plants were raw. About six recipes to start. |
| 3.2 | Recipe book (built) | A page that shows dishes you have found and hints at ones you have not. Trying new mixes is how you discover them. |
| 3.3 | Dish cravings (built) | The giant starts dreaming of dishes, not just raw plants. Meeting a dish craving is worth much more. |
| 3.4 | Conveyors (built) | Vine belts you lay yourself, from chests and patches to the pot and from the pot to the mouth. |
| 3.5 | The first cook (built) | A tinyfolk cook moves in and runs the pot for you, making the dish you choose for as long as ingredients arrive. |
| 3.6 | Kitchen crops (built) | Four plants that are worth little raw but make the best dishes. |

Recipes stay simple: two or three ingredients, no fiddly amounts.

**Finish line:** Jay has a line running where beetles pick, a belt carries, a cook cooks,
and dishes reach the mouth without Jay touching them, and Jay has found most recipes.

**Playtest questions:** Was finding recipes fun or a chore? Did you enjoy laying out
the line? Is there still a reason to cook by hand?

### Milestone 4: The village and the first stir

**Goal:** growth stages become big events, the tinyfolk move in properly, and the
kitchen grows into several kitchens run by different cooks.

| # | Feature | What the player sees |
| --- | --- | --- |
| 4.1 | The roll (built) | At a growth stage the giant rolls over and a new region (the Belly Wetland) is revealed. |
| 4.2 | Tinyfolk village (built) | A small village appears and grows as the giant does. Villagers ask for things and bring new shop items. |
| 4.3 | Cook types (built) | Different cooks with their own dishes: a baker for dry crops, a stew-maker for wet ones, a pickler whose food keeps for later cravings. |
| 4.4 | Feasts (built) | Big dishes made from other dishes, so one kitchen feeds another. |
| 4.5 | More helpers (built) | Two more kinds of helper, so there is a ladder to climb: for example snails that carry heavy loads and moths that work at night. |
| 4.6 | More crops (built) | Four more plants, including the Belly Wetland's own. |

**Finish line:** a new player reaches the roll in about two hours and wants to keep going.

### Milestone 5: Look and sound

**Goal:** it looks and sounds like a game you would click on in a store. Done after the
loop is fun, so we are not polishing things that get cut.

| # | Feature | What the player sees |
| --- | --- | --- |
| 5.1 | Real characters (built) | The gardener, the trader, the cooks and the villagers are real animated models from a free CC0 pack (KayKit). The gardener walks, runs, jumps and uses its arms when it plants, picks, waters and feeds. |
| 5.1b | Real plants (built) | All 20 plants are real models (Quaternius, CC0) repainted in our colours. Each has four growth stages, from a sprout to ripe, and the food you carry is a real model too. |
| 5.1c | Real scenery (built) | Free CC0 models replace the shapes for the trees, rocks, clouds and wildflowers, the stall, the village buildings, the kitchens, the cooking pot, the chest and the dish bowls. The giant and the helpers (beetles, birds, snails, moths) are still shapes. |
| 5.1d | Richer light and colour (built) | Part of Jay's "less cheap" ask (2026-12-15). The sun was so bright that grey stone looked white and every colour looked pale. Now the sun is warm, the shade is cool and blue, colours are a little stronger, glowing things have a soft glow, and the far hills are a deeper green. The numbers are at the top of `main.gd`. |
| 5.2 | A better giant (built) | **Rocky skin:** the stone has grain, cracks, sandy bands and craggy cliffs, and grass, flowers, bushes and mossy rocks grow on the body (more with every growth). **A proper face:** the head is a craggy boulder with a heavy brow, a big nose, buck teeth, a tongue, mossy eyebrows and beard, and plants growing in its hair. The mouth and eyes bend with its mood (frown, sleepy, smile), its cheeks puff when it chews, an ear flicks now and then, and a bubble swells from its nose with each snore. It has ten stone toes. **Moss spreads where you garden:** every two harvests the moss round a patch creeps further and more grass and flowers come up, until well-used patches join into a meadow. |
| 5.3 | Music and background sound (built) | Jay asked for music (2026-12-15). Two gentle songs take turns with a quiet gap between them: a sunny thumb-piano tune and a slow lullaby. Birds and a breeze play behind them, and rain in the Rainy Hollow. The settings menu has a slider for the music and one for the birds and weather. The music is written by a script (`tools/make_music.py`), not recorded, and has not been listened to by a person yet: Jay's ears decide whether it stays or is swapped for recorded music. Footsteps came with 5.6. Still open: nicer sound effects. |
| 5.4 | Settings menu (built) | Volume sliders, mouse sensitivity, fullscreen. |
| 5.5 | Screen polish | Icons, a tidier shop, a proper title screen. |
| 5.6 | Smoother controls and camera (built) | Jay asked for this (2026-12-15): the game should not feel cheap to move around in. Speeding up and slowing down smoothly, a forgiving jump (tap for a hop, hold for a full jump), a camera that follows softly, smooth motion on fast screens, and small touches: dust and a squash when you land, footsteps, soil and leaves flying when you plant and pick. |

**Finish line:** a screenshot and a 20-second clip that Jay would be happy to show a
friend.

### Milestone 6: Waking up

**Goal:** the game has an ending and a reason to play again.

| # | Feature | What the player sees |
| --- | --- | --- |
| 6.1 | The wake (built) | Fill the final stage and the giant stands up and walks away. |
| 6.2 | Seed Bank (built) | Permanent upgrades you keep between runs. |
| 6.3 | A second valley (built) | A new valley with one changed rule, so the next run plays differently. |
| 6.4 | Late crops (built) | Four rare plants unlocked through the Seed Bank, so later runs have new things to grow. |

**Finish line:** Jay finishes a full run (target 8 to 12 hours) and starts a second.

### Milestone 7: Getting ready for Steam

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
