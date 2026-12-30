# autosea

An autoscend-style KoLmafia script for The Sea. Before every adventure it re-reads your progress and does the next useful thing, so you can stop it and restart it at any point.

**Status:** in development. Version 1 targets the Sea Monkee rescues up to Mom, plus the side quests that make the trip cheaper: the Skate Park, the sushi-rolling mat and the aerated diving helmet.

## 11,037 Leagues Under the Sea

Autosea is for the Sea in aftercore. In the 11,037 Leagues Under the Sea challenge path, the Council's quests are different: both Elder Gods, five unblemished pearls, then the Nautical Seaceress. So autosea detects the path and won't run its quest route there. Use [UnderTheSea](https://github.com/tottington/UnderTheSea/tree/lowIOTM) (`git checkout https://github.com/tottington/UnderTheSea lowIOTM`), the Ascension Speed Society's script for the path. `autosea farm` still works in the path, and there it only farms.

## Install

In KoLmafia's command line:

```
git checkout https://github.com/grimwiz/autosea.git
```

Update later with `git update`.

autosea imports helpers it shares with [autokol](https://github.com/grimwiz/autokol) from `scripts/autokol/` (such as keeping the hoverboard to 40 adventures a day, short of the 50 that blow it up). autokol is listed in `dependencies.txt`, so KoLmafia installs it with autosea.

## Use

```
autosea          do the Sea Monkee quest as far as Mom today, then stop (like autoscend)
autosea 20       the same, for at most 20 turns and one step at a time; no bedtime, so the rest of the day stays
autosea status   show progress without adventuring
autosea farm     the quest as far as the boot, then farm pearls, meat and stats in the best safe sea zone with the turns left (autosea farm 50: at most 50 turns in all)
autosea farm pearls [N]  no quest steps beyond opening the Sea (the Old Man and the sushi-rolling mat, no turns), or as far as the boot while a pearl zone's map still has to come from Big Brother's shop; never on for a wanted item; then pearls; stop once today's pearls are found (autosea_pearlsPerDay), after N turns if given, or when no pearl zone can be farmed; no bedtime, the turns left stay
autosea diet     eat and drink for more adventures, then stop (the diet is autokol's autokol_diet.ash, which the other auto scripts import)
autosea bedtime  once the day's adventures are spent: a nightcap and rollover gear
```

When a quest step can't get what it needs (no Meat for it, and no zone where it drops or a dolphin brings it), the quest waits on it and the remaining adventures are farmed as with `autosea farm`: pearls, sand dollars for a pearl map still to buy, then meat and stats. The same goes for any other hold-up short of the quest's end. There is always somewhere to go.

How far the quest goes: `autosea farm` stops at the boot (Big Brother rescued; his shop sells the pearl zones' maps), and plain `autosea` at Mom, whose rescue is worth it for the levelling. Past that it carries on only for an item you don't own: your class's "of Hatred" piece (Yog-Urt), its "of Violence" piece (Shub-Jigguwatt) or the Pocket Square of Loathing (Dad Sea Monkee). Dad's Instant Karma alone isn't worth his turns: about 170 sea turns from Mom to Dad, about 0.06 Karma a turn against about 0.17 for ascending.

You need to be level 11 (the Old Man won't talk to you before then), and the deeper zones expect a strong level-13+ character. Autosea equips underwater breathing for you and your familiar using KoLmafia's maximizer (`maximize sea`), so you need at least one way to breathe underwater (for example a fishbowl or a diving helmet).

## Settings

Change these with `set autosea_<name> = <value>`.

| Setting | Default | Meaning |
| --- | --- | --- |
| `autosea_advReserve` | 0 | Adventures to leave unspent. Autosea already checks what the next adventure costs (2 without Fishy), and unspent adventures carry over at rollover |
| `autosea_maximize` | *(empty)* | Extra gear terms added after `sea`. Each is priced and capped like autosea's own (all of them together are worth one turn at most). Stats, HP, damage and regen are left out, since the fight model prices those already |
| `autosea_hpThreshold` | 0.9 | Heal to full before a fight when HP is below this fraction of maximum |
| `autosea_keepRecoveryScript` | `false` | Keep your own `recoveryScript` during the run. By default autosea switches it off and uses KoLmafia's built-in recovery, then restores it when it finishes |
| `autosea_sellDrops` | `true` | Sell what each adventure drops by autokol's rules (`autokol_sell.ash`): it keeps what a script uses (3 of anything named, more where a quest needs it) and lists the rest in your store at 95% of the mall's cheapest, or autosells it. Containers worth more opened than sold (briefcases, thingpouches, canopic jars and others in `autokol_openables.txt`) are opened first, and what they give is sold the same way. Only what dropped is sold, never a stock you built |
| `autosea_buy` | `true` | Buy from the mall what saves turns: sand dollars for Big Brother's shop, the rusty diving helmet, a skate blade, sea jelly for Fishy, and the Mom speed-up gear |
| `autosea_maxPrice` | 25000 | Most autosea will pay for any single item |
| `autosea_questMeatReserve` | 2000 | Quest purchases never take Meat below this (food, drink, spleen and Fishy may use it); under it, before any quest adventure, the quest stops to farm Meat up to twice this, then carries on. Under it no paid buff is bought, and no Hermit clover is taken that needs chewing gum bought. No spleen item is bought that would take Meat under it, Fishy ones aside |
| `autosea_fishyMaxPrice` | 1000 | Most it will pay for a Fishy potion (fish juice box, cuppa Gill tea, ...) or spleen item (fish sauce, sea jelly, fishy paste) |
| `autosea_eatSushi` | `true` | With the sushi-rolling mat installed and 3 fullness free, buy fish meat, white rice and seaweed (about 1,250 meat) and eat a beefy maki: 7–12 adventures and 45 turns of Fishy. With only 2 fullness free, a beefy nigiri instead (no seaweed): 4–8 adventures and 20 turns |
| `autosea_buffbotOde` | `true` | Without The Ode to Booze, ask a buffbot for it before drinking (only out of Ronin and Hardcore, when KoL lets other players buff you). If none answers, it drinks without Ode for the rest of the day |
| `autosea_useSpleen` | `true` | Chew a spleen item for Fishy (fish sauce, sea jelly, fishy paste) |
| `autosea_jellySpleen` | `true` | Keep spleen free for the sea jelly the day's sea adventures need. The other auto scripts run the shared diet with Fishy off, so they keep none |
| `autosea_dangerRounds` | 4 | Skip a zone when its hardest monster's damage per round on average (its hit times the chance it lands against your Moxie, KoL's hit formula), times this many rounds, would take 90% of your maximum HP |
| `autosea_ignoreDanger` | `false` | Enter zones even when that check says you'd likely be beaten up |
| `autosea_skatePark` / `autosea_sushiMat` | `true` | Do these optional steps |
| `autosea_helmet` | `true` | Make an aerated diving helmet only if you have no other breathing hat (a Mer-kin mask is just as good). It crafts the rusty diving helmet if you hold all the parts, otherwise buys the cheaper of the helmet or the missing parts. `force` makes one anyway (for example to trade it to Grandma); `false` never does |
| `autosea_dad` | `true` | Fight Dad Sea Monkee once you're ready (see below). `dryrun` checks and stops before entering; `false` never does |
| `autosea_shub` | `true` | Fight Shub-Jigguwatt once you're ready (see the Gladiator route). `dryrun` checks and stops before entering; `false` never does |
| `autosea_deepcityPath` | `auto` | `scholar`, `gladiator` or `none`. `auto` takes the Scholar route when your class's "of Hatred" piece is missing, else the Gladiator route when its "of Violence" piece is missing |
| `autosea_abyssPace` | `true` | With the legendary seal-clubbing club, stop the Abyss for the day once its 10 daily kills are spent (see below) |
| `autosea_debug` | `false` | Print every decision |

## The seahorse

After Mom, autosea tames the seahorse you need to reach the Mer-kin Deepcity (`autosea_seahorse`, default on):

1. Fights in the Mer-Kin Outpost until a Mer-kin lockkey drops (from a burglar, raider or healer).
2. Hunts the "Into the Outpost" noncombat with less-combat gear. It picks the tent that matches the lockkey, then tries the first three options in turn until the Mer-kin stashbox turns up.
3. Opens the stashbox, uses the Mer-kin trailmap (Intense Currents), and asks Grandpa about the currents to open the Coral Corral.
4. Throughout, throws a sea lasso once per underwater fight until you're an expert (20 points). Sea chaps add a point per throw. The sea cowboy hat adds another, but it takes the breathing hat slot, so autosea only wears it when breathing is already covered by an active effect or non-hat breathing gear. It never buys or uses anything just for that.
5. In the Coral Corral, rings 3 sea cowbells at the wild seahorse, then lassos it. Taming costs no adventure. If the lasso isn't expert yet, it runs from the seahorse, which damage can't touch.

## Dreadscroll clues you can look up

Before guessing at the Mer-kin dreadscroll, autosea fills in the clues it can look up instead:
- **Clue 4 from a Mer-kin knucklebone.** It's used up. `autosea_keepKnucklebones` keeps that many back, for example 1 for an 11,037 Leagues Under the Sea run.
- **Clue 3 from Deep Dark Visions,** if you know the skill. The phrase comes even if its damage beats you up.

With Deep Dark Visions permed and a knucklebone for each run, plus the worktea clue, a dreadscroll needs no guesses at all.

## The Mer-kin Deepcity (stage 1)

Once the seahorse is tamed, autosea starts on the Deepcity. One Temple boss is allowed per ascension, and its reward depends on your class. So `autosea_deepcityPath = auto` (the default) takes the Scholar route to Yog-Urt when you don't yet own your class's "of Hatred" piece, even if you smithed it into its Clothing of Loathing piece (a Mysticality class wants the Staff of Simmering Hatred, not the Stick-Knife). Stage 1 covers:

- **Mer-kin Elementary School**, only if the Scholar route needs a Scholar's Vestments piece you don't have. The facecowl and waistrope are ingredients: Grandma makes the scholar mask from a crappy Mer-kin mask plus a facecowl, and the tailpiece from a crappy tailpiece plus a waistrope. Autosea unlocks the teacher's lounge and takes them from "Raising Cane", wearing another Mer-kin disguise (without the Gladiatorial Gear it gets the Crappy Mer-kin Disguise from Grandma: the mask for an aerated diving helmet and 3 pristine fish scales, the tailpiece for sea chaps, teflon swim fins and 3 more), and olfacts the Mer-kin monitor (the only cheatsheet carrier) while it's there (`autosea_schoolGear`, `autosea_olfactMonitor`).
- **Vocabulary:** uses a wordquiz with each cheatsheet for +10% each, up to `autosea_vocabTarget` (100). It uses any cheatsheets you already hold, and buys the rest. The School is the only other source, and they rarely drop there.
- **Worktea clue:** eats a nigiri you rolled yourself with a Mer-kin worktea in inventory, for dreadscroll clue 7. It needs 2 free fullness.

**Stage 2, the Mer-kin Library** (wearing the Scholar's Vestments, once vocabulary is done):

- adventures until the 6th encounter gives the Mer-kin dreadscroll;
- with the dreadscroll in hand, uses a Mer-kin healscroll in a fight for clue 2, and a Mer-kin killscroll for clue 5. If you hold neither, it gets one the cheapest way (a few hundred meat in the mall) instead of adventuring until one drops;
- answers the Catalog Card (choice 704) by reading an unread book. At 100% vocabulary only the three clue books remain, for clues 1, 6 and 8.

It stops once the dreadscroll and clues 1, 2, 5, 6 and 8 are known. Clues 3 and 4 need a darkbook skill and a rare knucklebone, so they aren't farmed. `autosea status` lists the known clues.

**Stage 3, the High Priest and Yog-Urt:**

- **Reading the dreadscroll:** once the worktea clue (7) is known, autosea fills in the known clues and guesses the rest. Each wrong read is followed by Deep-Tainted Mind, and its length shows how many phrases were wrong. Every new guess must agree with all the earlier results, so the answer is found in a few reads. Autosea farms through each Deep-Tainted Mind wait. Set `autosea_readWithoutWorktea = true` to guess clue 7 as well.
- **Yog-Urt:** for the first rounds she casts More Like a Suckrament (5 rounds with 3 prayerbeads). During it your skills are disabled, you lose 80–90% of your HP every round, and **any damage to her kills you**. So before entering, autosea:
  - removes your familiar and every damage-dealing effect;
  - refuses to start if any gear has a damage aura or thorns;
  - wears the Scholar's Vestments and 3 prayerbeads, or, if you have the Mer-kin gutgirdle (`autosea_yogGutgirdle`,
    on by default), the girdle and 2 prayerbeads. The girdle's -300 max HP brings your HP in the Suckrament down to
    about 33, so any healer covers a round. If gear that adds max HP (such as sea salt scrubs) would leave more HP than
    your healers can cover, it leaves that gear off;
  - makes sure it has a different healing item for every Suckrament round (each combat item works only once in the fight);
  - buys the cheapest kinds of combat MP restorer until it holds three (within `autosea_maxPrice`), for after the Suckrament;
  - tops up MP.

  In the fight it heals each Suckrament round (healscroll, band-aid, red pixel potion, poultice and so on, never anything that deals damage), then kills her with your best spell. `autosea_yogUrt = dryrun` checks everything and stops before entering; `false` skips her. After a loss it won't try again that run.

## The Gladiator route and Shub-Jigguwatt

When you own your class's "of Hatred" piece but not its "of Violence" piece, `auto` takes the Gladiator route instead:

- **The Colosseum door:** once an ascension autosea asks to be let in without the Gladiatorial Gear. Being turned away (no turn) is what lets the Gymnasium's locker appear.
- **Mer-kin Gymnasium**, in any Mer-kin disguise (the Crappy Mer-kin Disguise from Grandma if you have no other), with +combat, which brings its locker ("Ators Gonna Ate") more often. The locker gives one item you don't hold: the headguard, thighguard, dragnet, switchblade or dodgeball. Autosea takes them all.
- **Grandma** then makes the gladiator mask from the crappy mask and the headguard, and the tailpiece from the crappy tailpiece and the thighguard. These trades wait until the weapons are in, because the locker would hand out the headguard or thighguard again once you no longer hold them.
- **Training**, every class. Each weapon's three skills unlock with its 5th, 10th and 15th underwater critical hit. Once a weapon is in, every underwater fight with no plan of its own (pearl farming included) wields the least-trained weapon and attacks with it. A Seal Clubber trains on Fury instead: Furious Wallop always crits, so each gallon is a sure point of training; once the Fury is spent the fight is finished at once, and each fight won brings another gallon. If you know Curse of Weaksauce and the attack doesn't land every time, it casts the curse first: the monster loses 3% of its starting Attack from Attack and Defense every round, so the attacks start landing. It casts the curse once per fight. It hands the fight over to damage (autokol's shared fight filter, which picks the best spell or weapon skill each round) when the attack can't land against that monster (even with the curse by round 20), at round 20, or as soon as HP no longer covers the monster's biggest hit for that round, for the rounds your spells then need to kill it on the MP you have, and for 2 spare rounds. If that isn't covered at the start, the fight isn't practised at all, and once it has switched to damage it stays there. A monster that can't hit you is always safe to practise on. `autosea status` shows the moves learned (KoLmafia counts them).
- **Mer-kin Colosseum**, in the Gladiatorial Gear: 15 fights in order (balldodger, netdragger and bladeswitcher four times over, then their three champions). Each fight takes one of two routes:
  - **Weapon**, once all nine skills are learned. Autosea wields the weapon whose skills answer the next gladiator (the dragnet against balldodgers, the switchblade against netdraggers, the dodgeball against bladeswitchers), values that weapon's attack stat, and plans the fight round by round from KoL's hit and damage formulas: Curse of Weaksauce if you know it, on the first round with no debuff move to block (round 1 in the early fights, planned for round 2 or 3 later on; against a champion it goes in round 1 when initiative gear and cheap potions make acting first certain, else on Johnringo's "sling" or Ringogeorge's "bust"), its hits at the top of their roll every round. It fights only when the plan kills the gladiator before your HP runs out, within 25 rounds. In the fight it uses the matching skill when the gladiator announces a special move in bold (each one also lowers its Attack and Defense and stuns it), heals while a bladeswitcher reflects your damage, and otherwise attacks.
  - **Spell**: a spell you already have that kills the gladiator in one cast, before it acts. That means Saucegeyser, Weapon of the Pastalord, Fearful Fettucini, or Shrap with a warbear whosit. The Hobopolis spells hit only once on their first cast, so they don't count. A champion also needs KoL's jump chance at 100%. Before training is done, the spell route runs only if it covers every fight still to come. After that it covers any fight the weapon plan can't win. No spell is ever bought.
  - Either route may cast your buff skills, use items you hold and buy potions before the fight, cheapest per point first, from a total budget of `autosea_maxPrice` for the fight. It takes only as many as the plan needs to say it wins, and none at all if the budget can't close the gap. While neither route is ready, the Colosseum waits, says why, and plans again every 10 turns while farming goes on.
  - **Doubling down:** if a fight is lost after potions or a whosit were spent on it, autosea goes again straight away, while the potions still run. Each such loss doubles the fight's budget (`autosea_maxPrice` × 2, × 4, …, never more than a tenth of the Meat on hand, and the quest's Meat reserve still holds), and it buys the cheapest per point until that budget is spent, all before the fight. No deleveling items are used in the Colosseum: each takes a round, and a round not spent blocking lets a special move land. A loss with nothing spent waits 10 turns instead. So does a level that would add nothing (no bigger budget, or nothing new on offer), and then the escalation starts again from the bottom.
- **Shub-Jigguwatt** (10,000 HP, Attack and Defense 4,000). Any damage except a plain attack brings a lightning bolt, so autosea removes your familiar and every damage effect, refuses gear with a damage aura or thorns, and attacks with Muscle (or with a ranged weapon when three quarters of your Moxie is higher). It uses up to three delevelers that do no damage first (crayon shavings, electronics kits, rattler rattles; a dark porquoise ring doubles them), bought within `autosea_maxPrice` when you hold none, and gremlin juice and hand chalk. Before entering it works out from KoL's damage formulas how hard your attacks hit after his soft cap, how often they land, and whether your HP lasts the fight against his hits. If not, it says what's short and doesn't go in that run.

## Dad Sea Monkee

The Temple's third boss drops the Pocket Square of Loathing and an Instant Karma. He's fought only for the Pocket Square: once you own one (inventory, closet, Hagnk's or display case), autosea never goes to him. He takes the Temple's one boss for the ascension, so autosea only fights him when neither temple route is wanted (you own your class's "of Hatred" and "of Violence" pieces), once the seahorse has opened the Deepcity. You need:

- all six Hobopolis spells, one per element: Awesome Balls of Fire (or Volcanometeor Showeruption), Snowclone, Eggsplosion, Raise Backup Dancer, Grease Lightning, Toynado (or Shrap);
- six pieces of the Clothing of Loathing (Goggles, Stick-Knife, Scepter, Jeans, Treads, Belt), which need **150 of each base stat**. Each is smithed from a Hatred and a Violence piece. KoLmafia won't make them itself, so autosea smiths them on the crafting page (autokol's `smithManual`). It only does this when the pieces you hold complete all six, because smithing uses up both parts;
- a way to breathe. The breathing only has to last through the Temple door, so autosea uses a water-breathing potion just before going in (one already running, or the cheapest of tempura air, ballast turtle, hyperinflated seal lung and pressurized potion of pneumaticity), which leaves every slot free for MP gear. Without one it wears makeshift SCUBA gear or an old SCUBA tank (buying the cheaper), or, with the Pocket Square, the aerated diving helmet in place of the Goggles;
- enough maximum MP for 10 spells (1,200, less with Mana Cost reductions) **without buffs**, because his fight removes every buff. The Jeans give 500; autosea estimates the rest from what you're wearing. When it's short, autosea buys flat max MP gear for the slots the outfit leaves free, best MP per Meat first. It only buys when the whole set closes the gap within `autosea_maxPrice`.

When only a base stat holds him back, autosea farms for it with the day's spare adventures. It stops farming once the stat is there and goes back to the quest.

The fight runs without a familiar, and no items can be used in it. Dad's opening text says which element he's weak to in each of rounds 1–10; KoLmafia decodes it (the `dad` command), and autosea casts that element's spell each round. If KoLmafia can't decode the clues, autosea stops in the fight for you. `autosea_dad = dryrun` checks everything and stops before entering; `false` skips him. After a loss it won't try again that run. While something is missing, `autosea status` and the run's messages say what.

## Unblemished pearls

Five sea zones each give one unblemished pearl a day. They sell for far more in the mall than they autosell for. Each won fight adds progress depending on your resistance to the zone's element:

| Zone | Element |
| --- | --- |
| The Briniest Deepests | cold |
| The Marinara Trench | hot |
| Anemone Mine | spooky |
| Madness Reef | stench |
| The Dive Bar | sleaze |

At 18 resistance a pearl takes 10 fights instead of 30–60. Whenever autosea adventures in one of these zones and today's pearl isn't found yet, it:

1. adds that element's resistance (capped at 18) to the gear it picks;
2. tops up with potions that use no stomach, liver or spleen: pec oil and programmable turtle if you own them, then scrolls of minor invulnerability and Ancient Protector Soda from the mall, up to `autosea_pearlBuffMaxPrice` (1,000) each.

`autosea farm` visits the pearl zones first (`autosea_farmPearls`, default on), then farms as normal. Progress is lost at rollover, so a half-finished pearl is worth nothing, and the fights already put into it make each remaining fight worth more. So it:

- works on one pearl at a time, starting with the zone with the most progress, and never walks away from a pearl in progress;
- only starts a pearl zone if the fights it needs, at your resistance after gear and potions, fit in the turns you have left;
- in a pearl zone, takes an item noncombat (batter, seaode) only if the item is worth more than the next fight's share of the pearl: the pearl's value (`autosea_pearlValue`, default the mall price) divided by the fights still needed. `autosea status` shows which pearls you've found today.

## Grandpa and the Midget Clownfish

Once Grandpa is found, autosea asks any of his stories you haven't heard yet (`autosea_grandpaTopics`). These unlock monster drops that otherwise never drop, and they stay unlocked across ascensions. It never asks about the trophyfish, which adds a very dangerous boss. It also buys and hatches a Midget Clownfish, an underwater familiar, if you don't have one (`autosea_clownfish`). The 1% drop isn't worth farming.

## Farming

`autosea farm` is for aftercore. Underwater, with the same buffs, monsters drop about as much meat as the Hidden Office Building and give 2–4 times the stats, provided Fishy keeps every adventure at 1 turn.

- **Zone:** the best sea zone that passes the survival check, re-checked every 10 adventures so it moves deeper as you level. Pearls come first. After that, for `both` (the default) and `meat`:
  - the Briniest Deepests and the Coral Corral (from level 16) are ranked by what a turn has actually brought in there, meat plus the mall value of the drops;
  - until a zone has a record, an estimate from its monsters' meat and drop tables is used instead;
  - with the Corral's sea lassos counted, it often comes out on top.

  `stats` uses the Coral Corral or the Mer-Kin Outpost. The Briny Deeps is the fallback for all three. The Brinier Deepers (trophyfish) and the Wreck (mine crabs) are never farmed.
- **Fishy:** kept up before every adventure. By default it stops rather than pay 2 adventures a turn.
- **Gear, balanced against danger:** autokol's shared gear value prices every term in Meat a turn from the fight model: survival and damage by what they change in a fight, the zone's drops by what they're worth there, and no one term more than its share of the score. There is no experience term: experience is never wanted for its own sake. If the zone isn't safe in that gear, a survival-only set is tried before the zone is skipped.

  The drop weights come from the zone's monsters: their base meat, and what each extra 1% of item drop adds in drop value at mall prices. Every sea zone has a pressure penalty on meat and item drop (−75% in the Briniest Deepests, −100% in the Corral). Autosea tells KoLmafia which zone it's dressing for, so the maximizer counts that penalty and the "better diver" gear that offsets it (such as the aquamariner's necklace and ring). Pearl zones add the zone's resistance (up to 18) to every profile. The choice is made again every 10 adventures, so it moves back to greedy gear as you get stronger.
- **Familiar:** `autosea_farmFamiliar` (default Grouper Groupie, if you have it).
- **Organs left open:** farm mode doesn't fill your stomach, liver or spleen up front, so later quest steps still have room. Sushi is eaten only when Fishy runs out, and 2 fullness is held back while the worktea clue is pending. `autosea_farmFillStomach = true` fills the stomach with sushi first. `autosea_farmPrep = veracity` runs Veracity's daily setup, but only once all organs are full.
- **Mad Tea Party:** once a day, buys a DRINK ME potion (about 2,000 meat) and takes the hat buff for `autosea_teaPartyHat` (default 22 with `autosea_farmGoal` = meat, else 0; 22 is Dances with Tweedles: +40% Meat from Monsters). It uses no organ space. Not on the quest's short Meat top-up, where a few farm turns would waste the 30-turn buff.
- **Buffs:** after dressing for each farm adventure, casts your own buff skills that help on the same weights the gear was chosen on (autokol's shared gear value: survival, damage and the zone's drops). It never uses consumables for this.
- **Defensive buffs (every sea adventure, quest or farm):** your own buff skills that add damage absorption, damage reduction, HP, Moxie or resistance (Astral Shell, Reptilian Fortitude, the Saucespheres and the like) are kept up all the time, restoring MP to cast them if needed. They cost a few MP a turn, save healing after fights, and the survival check counts them. Songs are left for the farming buffs, and skills that cost anything but MP are skipped.
- **Mom's food:** as soon as Mom is rescued (during the rest of the quest too, not only when farming), it takes her daily food (`autosea_farmMomFood`, default `stats`, which gives Cereal Killer: +200 Experience for 50 turns).
- **Combat:** autokol's shared fight filter: each round it picks the spell or weapon skill its fight model rates best on the gear, MP and Fury you have (the cheapest that kills a monster that can hit you, else the hardest hit). Your own combat settings aren't used for these fights.
- **Tracking the valuable monster:** in each farm zone, autosea works out what each monster is worth with your gear on (meat plus drops at mall prices). When one is worth clearly more than an average fight there (`autosea_trackMargin`, 1.3 times, and at least 100 meat more), it tracks that monster. It uses Transcendent Olfaction (3 a day; the trail lasts until replaced, so a leftover from your last ascension gets replaced) and Gallapagosian Mating Call if you have it. In the Coral Corral that's the sea cowboy, for sea lassos. `autosea_track = false` turns this off.
- **Dolphins:** underwater, a dolphin can snatch a drop you just missed. Only the last stolen item can be recovered. Whenever the stolen item is worth more than a dolphin whistle plus a turn in that zone (a sea lasso is; a Mer-kin thingpouch isn't), autosea uses a whistle at once and fights the thief, an easy fight on the surface. It uses whistles you own, or gets one the cheapest way (see Make or buy). Owned whistles count at their mall price (about 320). `autosea_chaseDolphins = false` turns this off.
- **Fishbreath (off by default):** the Briniest Deepests' best drops (temporary teardrop tattoo, shark cartilage, eel battery) only drop while you have Fishbreath, from bazookafish bubble gum (about 100 meat for 5 turns). It also makes every monster there flip out, with double attack and defence, which the survival check can't see. `autosea_fishbreath = true` keeps it up in the Briniest Deepests while it pays for itself. It stops for the day after a fight lost with Fishbreath.
- **Stops:** at the turn count, your adventure reserve, being Beaten Up, or running out of Fishy. It then reports meat and stats per turn.

| Setting | Default | Meaning |
| --- | --- | --- |
| `autosea_farmGoal` | `both` | `both`, `meat` or `stats` |
| `autosea_dropWeight` | 1 | Scales the meat and item drop weights (one maximizer point is about one meat a turn) |
| `autosea_track` | `true` | Olfact (and Mating Call) the farm zone's most valuable monster |
| `autosea_trackMargin` | 1.3 | How much more than an average fight a monster must be worth to track it |
| `autosea_chaseDolphins` | `true` | Whistle back stolen items worth more than a whistle and a turn |
| `autosea_fishbreath` | `false` | Keep Fishbreath up in the Briniest Deepests for its extra drops (riskier fights) |
| `autosea_fishbreathMaxPrice` | 500 | Most to pay for a bazookafish bubble gum |
| `autosea_farmPrep` | `none` | `veracity` runs Veracity's daily setup first, but only once stomach, liver and spleen are full |
| `autosea_teaPartyHat` | 22 with farmGoal meat, else 0 | Mad Tea Party hat length (22 = +40% Meat from Monsters; 0 to skip) |
| `autosea_farmFamiliar` | Grouper Groupie | Familiar to farm with |
| `autosea_farmRequireFishy` | `true` | Stop rather than adventure without Fishy |
| `autosea_farmMomFood` | `stats` | Mom's daily food (`none` to skip) |

## Make or buy

Before buying anything, autosea compares the mall price with the in-game ways to get it:
- **NPC stores**, when one sells it to you.
- **Big Brother**, for sand dollars. Sand dollars are themselves valued make-or-buy. With the Mer-Kin Outpost open, a clover there gives its drawer of 15-19 sand dollars for a turn: the Hermit's 3 a day first, then any clovers you hold.
- **Collecting it from sea monsters.** That costs the turns it takes (from drop rates and your item drop after the pressure penalty), times what those turns lose against your best farm zone.

The collecting zone's own meat and drops count, so **farming and collecting happen together**:
- A drop from a zone you'd farm anyway, like sea cowbells in the Corral, costs next to nothing.
- Collecting is itself a short farm session in that zone.
- Drops you already hold are used before anything is bought.

When collecting is cheaper, autosea goes and gets the item, tracking the monster that drops it. It gives up after twice the expected turns (or `autosea_collectMaxTurns`, 60) and buys instead. At typical farm earnings most cheap items are quicker to buy. Sand dollars, for example, are about 20 turns each in An Octopus's Garden, against about 300 in the mall.

| Setting | Default | Meaning |
| --- | --- | --- |
| `autosea_collect` | `true` | Collect items in-game when that's cheaper than the mall |
| `autosea_selfSufficiency` | 1 | Above 1 favours in-game sources (1.5: collect even at up to 1.5 times the mall price) |
| `autosea_useShop` | true | Take items back from your own mall store before buying or collecting them |
| `autosea_collectMaxTurns` | 60 | Most turns spent collecting one batch |
| `autosea_useStill` | true | As an Accordion Thief or Disco Bandit, use the day's Nash Crosby's Still uses on whatever gains most over its NPC-store ingredient |
| `autosea_stillSell` | true | List what the still makes in your store, a little under the mall price |

### Collecting things you want for themselves

`autosea collect <item> [turns]` goes and gets an item from the sea, however it compares with the mall. Use it for skill books and collection pieces. For example, `autosea collect Mer-kin darkbook 150` gets the book that teaches Deep Dark Visions.

What it does:
- Picks the zone and monster with the best chance, and tracks that monster.
- Dresses for item drop. Where a zone needs it, the right disguise goes on first (the Scholar's Vestments for the Mer-kin Library, any Mer-kin disguise for the Elementary School and the Gymnasium). The School is how cheatsheets are collected once the mall has none.
- Whistles back every copy a dolphin steals.
- Stops at the turn limit, or when you run out of adventures.
- Once it has a skill book, it learns the skill (`autosea_learnSkills = false` to keep the book instead).

Dolphins matter more than item drop for rare drops in deep zones. A dolphin steals a missed drop at its base rate times the zone's pressure (1.5 times in the Library), whatever your item drop is. So chasing them roughly doubles your chances there.

**No turns where nothing can drop.** Each sea zone takes its pressure penalty off your item drop: 100% in the Outpost, 150% in the Library, 200% in the Trench. At a net −100% nothing drops at all. So whenever autosea adventures for a drop (collecting, the Mer-kin lockkey, or a Library scroll it couldn't buy), it first:

1. gets Better Diver gear you don't own (cheapest first, within `autosea_maxPrice` and the quest's Meat reserve; a diving muff is about 700) until what you own covers the zone's penalty, then dresses for item drop (priced at what a turn of the hunt is worth, up to the item drop your gear reaches; terms in `autosea_dropMaximize` are added to that and priced the same way). Better Diver is scored in every sea zone's gear choice, worth as much as the item and meat terms it offsets, up to the zone's penalty: KoLmafia's maximizer doesn't count it on its own;
2. if drops still come at under `autosea_dropFloor` (10) percent of their normal rate, works out what your own item drop buffs and Donho's Bubbly Ballad (Better Diver 20) would add, with the MP and song slots you have. If they would reach the floor, it casts the biggest first and only as many as it takes;
3. if they wouldn't, it casts nothing, says so once and leaves that zone alone for the rest of the run, so neither MP nor turns are wasted. The exception is collecting an item a dolphin can steal there: dolphins take missed drops at their base rate times the pressure, whatever your item drop, and the item is always whistled back, so the zone still brings it (sea lassos in the Coral Corral, about one in ten turns).

`autosea collect 5 Mer-kin knucklebone` collects until you hold that many, counting your closet and Hagnk's.

`autosea_wantItems` (comma-separated item names, each optionally with `:how many`, e.g. `Mer-kin knucklebone:5`) keeps items wanted during normal farming and questing too. They count as worth `autosea_wantValue` (1,000,000) until you have one, or know the skill it teaches. That means their dropper gets tracked where it's worth it, and any a dolphin steals get chased.

### Sea skills

The sea teaches seven permable skills:
- **Six class skills, one per class,** for rescuing Grandpa: Harpoon! (Seal Clubber), Summon Leviatuga (Turtle Tamer), Tempuramancy (Pastamancer), Deep Saucery (Sauceror), Salacious Cocktailcrafting (Disco Bandit) and Donho's Bubbly Ballad (Accordion Thief).
- **Deep Dark Visions,** for any class, from the Mer-kin darkbook.

`autosea status` lists each one with its state:
- **permed:** kept across ascensions;
- **known:** you have it this life only, so perm it at Valhalla for 100 Karma or lose it when you ascend;
- **missing:** with how to get it.

`autosea collect skills [turns]` goes after the ones this character can get now: it collects the darkbook in the Library, and points you to the quest route if your class's Grandpa skill is missing. The darkbook also stays wanted while you farm, so a dolphin that steals one is always chased (`autosea_wantSeaSkills = false` to turn that off).

## Paying for buffs

Autosea pays for a buff only while **all the paid buffs running, added together, cost less per turn than a turn earns in the zone you're about to adventure in**.

- **What a turn earns:** autosea records what each adventure brings in, per zone, as a running average (`autosea_zoneValue_<zone id>`): meat plus the mall value of the items dropped, including any recovered from a dolphin (less the whistle). While a pearl is in progress, the pearl's value divided by the fights still needed is added on top. A zone with no record yet counts as `autosea_defaultTurnValue` (400).
- **What a buff costs per turn:** (meat price + turns spent getting it × what a turn earns) ÷ the turns it actually helps. Items you already own count at their mall price, since you could sell them instead.
- **The turns a buff actually helps** can be fewer than its duration:
  - Without Fishy, each sea adventure uses 2 turns, so a buff lasts half as many adventures.
  - It's capped at the adventures you have left today.
  - A pearl resistance potion only helps until the pearl drops, so it's capped at the fights still needed.
  - Any turns spent getting the buff come off its useful turns.
- **The Mad Tea Party** takes no turn, and its buff lasts 30.
- **Covered:** the lustrous oyster egg, the Tea Party, the pearl resistance potions and bazookafish bubble gum.
- **Fishy:** sea jelly counts towards the total, but it's judged against a whole turn, since Fishy saves one on every sea adventure.
- **Spending adventures:** food, drink and spleen items are bought or used only if they cost less per adventure than your last farm zone earns a turn. That's why voodoo snuff (about 2,600 a turn at mall price) stays in your inventory.

## Diet

- **Spleen right away**, since nothing waits on it, but **keeping enough for sea jelly**. Without Fishy every sea adventure costs 2 turns, so 1 spleen of jelly (10 Fishy turns) is worth more than any spleen item's adventures. Autosea keeps 1 spleen per 10 of today's adventures that the other Fishy sources (Fishy already running, the Skate Park lutz, the fishy pipe, sushi while there's stomach room) won't cover. Autosea chews spleen items you own that give adventures, best adventures per spleen first. When farming for meat it adds a lustrous oyster egg (+50% Meat Drop). When nothing you own qualifies, it buys the cheapest 4-spleen paste or similar (ectoplasmic paste, grim fairy tale, powdered gold and so on), but only if its cost per adventure is below what your last farm zone earns a turn (`autosea_buySpleen = false` to stop that). It never chews Instant Karma, and never anything worth more than `autosea_spleenMaxValue` (5,000) in the mall.
- **Food and drink only when adventures run low** (at your reserve plus `autosea_dietAt`, default 6), so your stomach and liver stay open for quest steps:
  - **Drinks first, in a batch:** up to `autosea_boozeBatch` (5) drinks, with The Ode to Booze first: cast if you know it, otherwise asked of a buffbot once you're out of Ronin (Buffy, then Testudinata for 1 Meat, then Noblesse Oblige for 15 Meat, 2 minutes each; `autosea_buffbotOde = false` to stop). A song is shrugged if all slots are full. Each is `autosea_booze` (elemental caipiroska) or a drink that gives Fishy (Haymaker, Herringtini, Centauri fish wine and so on), whichever buys the most sea adventures per drunkenness. A Fishy drink's Fishy only counts while the Fishy to come (running, the daily sources, sushi room and the spleen kept for sea jelly) is short of the adventures. `autosea diet`, and the other scripts' land adventures, judge drinks on adventures alone.
  - **Then food:** up to 5, each `autosea_food` (autumn-spice donut) or a food that gives Fishy (Aldebaran sardines, shoo-fish pie, old chum and so on; fish meat is kept for sushi while the mat is installed), whichever buys the most sea adventures per fullness, keeping 2 fullness free while the worktea clue can be done that day (after Mom, with a sushi mat).
  - Items come from your inventory, closet or Hagnk's first, then the mall up to `autosea_dietMaxPrice` (1,000) each.
- **At the end of the day**, when there's not enough left for another sea adventure, nothing needs holding back: stomach, liver and spleen all come back at rollover. Autosea fills what's left with sushi first (its Fishy lasts into tomorrow), then the food and drink you own that give the most adventures per stomach or liver (never anything worth more in the mall than the adventures it gives). If that's enough for another adventure, it carries on.
- **Bedtime:** once the adventures are spent, it drinks the best nightcap you own under The Ode to Booze and puts on gear for extra adventures at rollover (`maximize Adventures`). Run autosea again tomorrow and it switches back to sea gear.
- `autosea_diet = false` turns all of this off (the rollover gear still goes on).

## Fishy

Every sea adventure costs 2 turns unless you have the Fishy effect. Before each adventure autosea tries, in order: Lutz at the Skate Park (30 turns a day, once the roller skates are driven out), the fishy pipe (10 turns a day), the cheapest potion that gives Fishy without an organ (fish juice box, cuppa Gill tea, concentrated fish broth and so on), sushi, the spleen item with the most Fishy per spleen (fish sauce 30, sea jelly 10, fishy paste 10 for 4 spleen), then a drink that gives Fishy and last a food that gives Fishy (each the one that buys the most sea adventures per organ point, up to `autosea_dietMaxPrice`). Potions and spleen items must cost no more per turn than the zone earns, and no more than `autosea_fishyMaxPrice` each unless you own them. Fish meat is cheaper to buy (about 100 meat) than to farm underwater. Buying the sand dollars it needs (about 125, roughly 37,000 meat at current prices) avoids hours of farming.

## The Abyss and the legendary seal-clubbing club

The Caliginous Abyss sometimes throws a school of many at you: 20 monsters with 20,000 HP between them. If you own the legendary seal-clubbing club, autosea wields it in the Abyss and kills each school with the club's skills: first Club 'Em Back in Time (a free kill, 5 a day), then Club 'Em Across the Battlefield (an insta-kill, 5 a day). Both count towards Mom. Every other fight uses your own combat settings.

Once both skills are used up, autosea stops for the day instead of risking a school without them, so Mom takes a few days. Set `autosea_abyssPace = false` to keep going anyway.

## Sea noncombats

While it runs, autosea answers sea noncombats with its own choice script (the original choice script is put back afterwards). It takes the item when the item is worth more than the turn:

| Noncombat | Zone | What autosea does |
| --- | --- | --- |
| A Vent Horizon | Marinara Trench | Takes bubbling tempura batter (~6,000 meat) if you have 200 MP, up to 3 a day |
| Barback | Dive Bar | Takes a seaode (~4,000 meat), up to 3 a day |
| There is Sauce at the Bottom of the Ocean | Marinara Trench | Takes a globe of Deep Sauce only if you already hold a Mer-kin pressureglobe |
| Heavily Invested in Pun Futures | Madness Reef | Skips: the fish-scale trades lose value at mall prices |
| Down at the Hatch | The Wreck | Opens it only to free Big Brother |
| Picking Sides | Skate Park | Sides with the ice skates |

Set `autosea_takeSeaItems = false` to always skip, or `autosea_useChoiceScript = false` to keep your own choice script.

## Safety

Before entering a zone autosea asks KoLmafia how hard each monster there would hit you with your current gear and buffs. If a typical fight could beat you up, it skips the zone and tells you why.

Before giving up on a quest zone, it retries with defensive gear. If that still isn't enough, it farms for `autosea_farmBlockTurns` (20) turns to get stronger (pearls, then meat and stats, with Mom's Cereal Killer once she's rescued), then tries the quest again. It repeats until the zone opens up or your adventures run low. Set `autosea_farmWhenBlocked = false` to stop instead.

The same goes for steps that must wait for something to wear off or roll over (Deep-Tainted Mind before a dreadscroll re-read, or free fullness for the worktea clue): autosea says what it's waiting for and farms the turns meanwhile (`autosea_farmWhileWaiting`).


If a task claims to act three times in a row but neither your turn count nor your quest progress changes, autosea stops with a message instead of looping.

## License

[CC BY-NC-SA 4.0](LICENSE), the same as autoscend.
