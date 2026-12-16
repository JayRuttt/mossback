# Mossback (first playable prototype)

A cozy, slightly absurd incremental game. A stone giant is asleep in a valley.
You grow a garden on its back, carry the harvest to its mouth, and feed it until it stirs.

## How to play it (no experience needed)

1. **Install Godot.** Go to https://godotengine.org/download and download **Godot 4.8**
   (the normal version, not the ".NET" one). It is a single program in a zip:
   unzip it and double-click it. There is no installer.
2. **Unzip this project** somewhere easy to find, such as your Documents folder.
3. **Open the project.** In the Godot window that appears, click **Import**, browse to
   the unzipped `mossback` folder, pick the file called `project.godot`, and click
   **Import & Edit**. The first time, and after every update, wait while Godot loads
   the models, sounds and music. A loading bar shows while it works. It can take a
   minute.
4. **Press Play.** Click the play triangle in the top right corner, or press **F5**
   (on a Mac: **Cmd + B**).

To stop the game, press **Esc** and choose "Save and quit", or just close its window.

### If you only see a grey screen

- **In the Godot editor, before you press Play:** that is normal. The world is built
  by code when the game starts, so the editor view is empty. Press **F5**.
- **In the game window, after you press Play:** Godot had not finished loading the
  files. Close the game window, wait for any loading bar to go, then click **Project**
  (top left) and **Reload Current Project**. When Godot has reopened, press **F5**.
- **Still grey?** Click **Output** at the very bottom of the Godot window. Any red text
  there says what went wrong.

## Controls

| Key | What it does |
| --- | --- |
| W A S D | Walk |
| Mouse | Look around |
| Mouse wheel | Zoom the camera in and out |
| Shift (hold) | Run |
| Space | Jump. Tap for a small hop, hold for a full jump |
| E or left click | Plant, water, pick, feed, trade. Hold it to keep going as you walk. You must be standing on a soil patch (it shows a floating E) |
| 1 to 9, 0, - and = | Choose which seed to plant |
| Z and X | Step to the previous or next seed you own (the only way to reach seeds after the twelfth) |
| Q | Put down a storage chest, or pick up an empty one. At the cooking pot: take raw plants back out |
| B or Tab | Open the recipe book (once you own the cooking pot) |
| V | Lay a vine belt: press it at a chest or the cooking pot, then where the belt should go. V at the start of a belt rolls it back up |
| R | Change the job of the beetle you are standing next to. At the cooking pot: stir. At the top of the vine chute: send food to the pot or the mouth |
| Esc | Pause and free the mouse |

## What there is to do

- Plant moss on the brown soil patches on the giant's back. Pick it when it wobbles.
- Carry it to the mouth: past the signpost, then down either arm. Or walk right over
  the top of its head and jump off its nose.
- Feed the giant to fill the growth bar, or sell food at the tinyfolk stall for coins.
- Coins buy a watering can, new crops, bigger baskets and beetle helpers in tiny hats.
- Beetles with nothing to do walk home to their nest behind the garden, where a board
  lists the whole crew. The stall sells Tiny Boots and Beetle Backpacks for them.
- The garden keeps going while the game is closed, for up to two hours. Plants finish
  growing, and Picker beetles keep feeding the giant at half their usual pace.
- The Vine Chute from the stall is a slide from the back to the mouth. Drop food in
  at the top (near the neck) and it rolls down and is eaten. Beetles use it too.
- Seed Birds from the stall replant empty patches. Each region has a perch: press E
  there to choose which crop its bird sows.
- Every beetle has a job. Walk up to one and press R to switch it between Picker
  (picks and replants, filling a chest on the back if there is one), Hauler (carries
  food from chests to the mouth) and Waterer (waters dry plants).
- Each time the growth bar fills, the giant stirs, gets bigger, and opens more soil.
- The giant has a mood. Feeding it cheers it up, and a happy giant makes every plant
  grow faster. Leave it hungry and its belly rumbles and plants slow down a little.
- It likes a varied diet. Feed it two or three different foods within a couple of
  minutes and every meal gives more growth.
- After the first growth the stall sells a Beard Comb. It opens the Beard Forest, a
  second garden on the ground beside the mouth. It is always damp, and Beardberries
  grow nowhere else.
- Four helper crops from the stall are built for automation: the Pipberry Bush fruits
  again and again, Hum Clover makes the patches beside it grow faster, Dewcup only
  grows in wet soil, and the Sunmelon takes minutes but is worth a feast.
- The Cooking Pot from the stall stands beside the giant's mouth. Press E to drop in
  the plants you carry (two or three different kinds), R to stir, and E to take the
  dishes out. A dish is worth far more than its plants were raw. A mix that is not a
  recipe is just mush: nothing is lost, press Q to take the plants back out.
- The recipe book (B) lists the dishes you have found and gives hints for the rest.
  The tinyfolk pay 40 coins for every new recipe.
- Once you own the Cooking Pot, about half of the giant's cravings are for a dish.
  A dish craving lasts three minutes, needs two of the dish, and pays triple. If it
  dreams of a dish you have not found, the recipe book's hints will help.
- Vine Belts from the stall carry food by themselves. A belt starts at a chest or
  the cooking pot and ends at the pot, the mouth, another chest or the top of the
  vine chute. Chests feed the pot raw plants, and the pot sends out finished dishes.
  Once you own the pot, the vine chute can end at the pot instead of the mouth.
- The Tinyfolk Cook from the stall runs the pot for you. Open the recipe book (B)
  and click "Tell the cook to make this" on a dish you have found. The cook is
  slower than you and only lets the plants for that dish into the pot.
- Four kitchen crops (Pepper Pod, Dough Root, Fizzcap and Sugar Reed) are worth
  almost nothing raw, but they are the ingredients of the seven best dishes.
- After the first stir there is one more growth: the giant rolls over in its sleep
  and uncovers the Belly Wetland, twelve patches on the ground beside its right
  side. The wetland is sunny and always wet, so thirsty plants love it.
- A tinyfolk village grows beside the stall as the giant grows. Its notice board
  asks for one thing at a time. Bring it and press E for three times the stall
  price. Filled requests make the villagers bring new things to the stall.
- Three specialist cooks can open kitchens in the village after the first stir.
  The baker makes cakes, pies, bread, tarts and pizza and adds one free to every
  batch. The stew-maker makes soups, stews and drinks eight at a time. The pickler
  turns three of any one plant into a Pickle Jar, which answers any craving. Give
  them plants with E or by vine belt, and press R to change what they make.
- The Feast Table in the village lays dishes out together as a feast worth far
  more than its parts. Press R at it to choose the feast, then bring the dishes by
  hand or run a vine belt from each kitchen to the table.
- Garden Snails tend the gardens on the ground (the Beard Forest and the Belly
  Wetland), which beetles ignore. They are slow but carry 12, and fill a chest on
  the ground nearby or feed the giant. Press R next to one to move it.
- Lantern Moths fly finished dishes from the cooking pot and the village kitchens
  to the mouth, unless a vine belt already carries them.
- The Belly Wetland has two plants of its own, Bog Lily and Mud Bean, and there
  are two more kitchen crops, Frost Mint and Cocoa Burr. That makes 16 plants, 20
  dishes and 5 feasts.
- After the roll there is one last, very long growth bar. Fill it and the giant wakes
  up, stands, and walks off down the valley with your garden on its back. An ending
  screen shows your numbers. You can keep the garden (the giant comes back for a nap)
  or start a new one.
- Waking the giant pays golden seeds: 10, plus one for every recipe you found and one
  for every five tinyfolk requests. Spend them in the Seed Bank (a button on the ending
  screen and, after your first wake, on the title screen) on things you keep in every
  garden: starting coins, faster plants, more growth per bite, bigger pockets, a beetle
  from the start, and a cookbook that remembers your recipes.
- After your first wake you can start a new garden in a second valley, the Rainy
  Hollow. It always rains there: soil never dries out, but nowhere is sunny or dry, so
  every patch counts as shady and damp. Plants that love shade and damp thrive and sun
  lovers sulk. You pick the valley on the ending screen or the title screen.
- The Seed Bank also sells the seeds of four rare plants, 12 golden seeds each, and
  once bought they are yours in every garden: Golden Root (four minutes to grow, worth
  the most), Rain Bloom (loves shade and damp), Giggle Gourd (cheers the giant up five
  times as much) and Twin Pea (one extra per picking). That makes 20 plants.
- The pause menu (Esc) has settings: volume, music, birds and weather, how loud the
  snoring is, mouse speed, flipping the mouse up and down, and fullscreen. They are
  remembered, and "Start over" does not reset them.
- The giant's face shows how it feels: a frown when it is grumpy, a smile and rosy
  cheeks when it is blissful. Keep gardening a patch and moss, grass and flowers spread
  out round it.
- Two gentle songs take turns while you garden, with a quiet gap between them. Birds
  and a breeze play in the background, and rain in the Rainy Hollow.
- Every plant has a place it likes. The Spine Meadow on the back is sunny and dry, the
  Beard Forest is shady and damp, and the Heart Plains are warm. Moss and Glowcaps grow
  about twice as fast in the forest. Honeybells love the warm Heart Plains and sulk in
  the shade. Glowcaps wilt in the warmth. Stand on a patch to see how the seed in your
  hand feels about it.
- Every couple of minutes the giant hiccups. Every ripe plant is shaken loose and
  hops about for 25 seconds. Pick one while it is hopping to get an extra.
- A long nose hair dangles to the ground beside the mouth. Tug it with E and the
  giant sneezes you all the way up to the garden. A free ride back after feeding.
- The stall sells storage chests. Press Q to put one down anywhere, then E to put
  food in or take it out. Handy for saving food until the giant craves it.
- Sometimes it dreams of a food, shown in a thought bubble above its head. That food
  pays double. Feed it three before the dream ends to meet the craving. Each craving
  met in a row makes the next one pay even more.
- The prototype ends at the third growth ("the first stir"), about 30 to 45 minutes in.
  You can keep gardening after that.

The game saves by itself. "Start over" in the pause menu wipes the save.

## Changing things

The people, the plants, the trees and the buildings are real 3D models in the `assets`
folder. The giant is made in code: its body is a shape worked out with maths and its head
is built from boulders. The helpers (beetles, birds, snails, moths) are still made in code
from simple shapes.
All the files are in the `scripts` folder, and each one starts with a plain-English note.

- **`balance.gd`** is the one to play with first. The snore volume is in there too.
   Every number in the game is there:
  how fast plants grow, what things cost, how much growth each stage needs.
  Change a number, press Play, and see how it feels.
- `game_state.gd` holds the game's data and rules (coins, growth, soil, saving).
- `giant_shape.gd` is the shape of the giant's body. `giant.gd` builds it and makes it
  breathe, chew and snore, and bends its face to show its mood. `rocks.gd` makes the
  boulders the head is built from.
- `player.gd` is the gardener and the camera. `beetles.gd` is the helpers.
- `characters.gd` loads the character models and plays their animations.
- `effects.gd` makes the little puffs of dust, soil and leaves.
- `models.gd` loads the scenery models (trees, buildings, kitchen bits).
- `music.gd` plays the songs and the background sounds. `sfx.gd` plays the short sounds.
- `garden.gd` and `plant_visuals.gd` draw the soil and plants. `hud.gd` is the screen text
  and the shop. `main.gd` builds the world and runs the growth cutscene.
- Too dark or too pale? The brightness of the sun and the shade are four numbers at the
  top of `main.gd` (`SUN_LIGHT`, `SHADE_LIGHT` and their colours).

## Changing the music

The songs and background sounds are the `.ogg` files in `audio/music`. They are not
recordings: a script, `tools/make_music.py`, writes them from the notes typed inside it.
There are two ways to change the music:

- **Use your own.** Replace `garden.ogg` or `lullaby.ogg` with any `.ogg` song you are
  allowed to use, keeping the file name. To add a third song, drop it in the folder and
  add its name to `SONGS` at the top of `scripts/music.gd`.
- **Edit ours.** Open `tools/make_music.py`, change the notes or the speed, and run
  `python3 tools/make_music.py`. It needs Python with numpy, and ffmpeg.

## Credits

The code, the giant, the music and the sound effects were made for this project. The 3D models are
free CC0 assets by Kay Lousberg (KayKit) and Quaternius. The full list is in
[CREDITS.md](CREDITS.md).
