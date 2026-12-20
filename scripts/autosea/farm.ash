// autosea farm: meat and stat farming in The Sea, based on what worked in real aftercore farming.
//   autosea farm [turns]
// Picks the best sea zone you can survive (re-checked as you level), keeps Fishy up so every turn costs 1,
// wears breathing + meat gear, and reports meat and stats per turn at the end.

import <autosea/tasks.ash>

// zones in order of preference for each goal, with the level they need
record as_farmZone
{
	location loc;
	int minLevel;
};

// For one farm: a goal instead of autosea_farmGoal, and the stat it's for. Dad Sea Monkee waiting on a base stat sets
// these, so the farm raises that stat rather than the main one.
string as_farmGoalOverride = "";
stat as_farmStat = $stat[none];
stat as_farmUntilStat = $stat[none];	//stop farming once this base stat reaches as_farmUntilBase
int as_farmUntilBase = 0;
int as_farmUntilMeat = 0;	//stop farming once Meat reaches this (the quest's Meat farm, as_farmMeat)

// "meat", "stats" or "both" (default)
string as_farmGoal()
{
	if(as_farmGoalOverride != "")
	{
		return as_farmGoalOverride;
	}
	return as_setting("farmGoal", "both");
}

// the maximizer's experience term at this weight: your main stat's, or the stat this farm is for
string as_expTerm(float weight)
{
	if(as_farmStat == $stat[none])
	{
		return weight + " exp";
	}
	return weight + " " + as_farmStat + " experience, " + weight + " " + as_farmStat + " experience percent";
}

// A farm turn's net worth in a zone: what a turn has brought in there (as_turnValue), or an estimate until farmed, less
// what its fights cost in recovery now (autokol_zoneRecoveryCost: HP at the cheapest heal, spell MP at the cheapest MP).
int as_netTurnValue(location loc)
{
	int earns = as_turnValueKnown(loc) ? as_turnValue(loc) : as_zoneEstimate(loc);
	return earns - round(autokol_zoneRecoveryCost(loc, as_setting("dangerRounds", "4").to_int()));
}

as_farmZone[int] as_farmLadder()
{
	as_farmZone[int] ladder;
	void add(location loc, int minLevel)
	{
		as_farmZone z;
		z.loc = loc;
		z.minLevel = minLevel;
		ladder[count(ladder)] = z;
	}
	//pearls first (about 80,000 meat each, one per zone per day). The zone with most progress goes first,
	//so a started pearl is always finished before another is begun. Up to autosea_pearlsPerDay (default 5, all five
	//zones) a day, then meat (user, 2026-12-01: "goes straight to farming pearls, once 3 acquired then meat farm";
	//2026-12-12: "now we have mall selling, get 5 pearls/day").
	if(as_farmUntilMeat == 0 && as_setting("farmPearls", "true").to_boolean() && as_pearlsFoundToday() < as_setting("pearlsPerDay", "5").to_int())
	{
		location[int] pearls;
		foreach loc in AS_PEARL_ZONES
		{
			if(as_pearlAvailable(loc))
			{
				pearls[count(pearls)] = loc;
			}
		}
		sort pearls by -as_pearlProgress(value);
		foreach i, loc in pearls
		{
			add(loc, 13);
		}
	}
	//then sand dollars for a pearl map waiting on them (user, 2026-12-18: "after pearls, it should be able to farm
	//dollars"). Both accounts' logs: the Outpost about 0.8 a turn (its Intent non-combats, about 10 each), the Wreck
	//about 0.24 (Mer-kin scavengers, about 0.8 a fight), other farm zones about 0. The first safe one is farmed.
	if(as_farmUntilMeat == 0 && as_sandDollarsWanted())
	{
		add($location[The Mer-Kin Outpost], 16);
		add($location[The Wreck of the Edgar Fitzsimmons], 13);
	}
	string goal = as_farmGoal();
	if(goal == "stats")
	{
		//best stats per turn while still earning ~200-280 meat
		add($location[The Coral Corral], 16);
		add($location[The Mer-Kin Outpost], 16);
	}
	else
	{
		//the earners, best first: the Briniest Deepests (meat, and Fishbreath-only drops), the Coral Corral (sea lassos)
		//and the Briny Deeps. Ranked by net earnings (user, 2026-12-20: "when choosing a farming zone the net cost
		//matters"): what a turn has brought in there (or an estimate until farmed) less what its fights cost in recovery,
		//calculated now from the fight model (as_netTurnValue), never recorded, so a zone that costs too much today is
		//back in as we get stronger.
		location[int] earners;
		earners[0] = $location[The Briniest Deepests];
		earners[1] = $location[The Coral Corral];
		earners[2] = $location[The Briny Deeps];
		sort earners by -as_netTurnValue(value);
		foreach i, loc in earners
		{
			add(loc, loc == $location[The Briny Deeps] ? 13 : 16);
		}
		return ladder;
	}
	add($location[The Briny Deeps], 13);
	return ladder;
}

string as_farmGear();

// The pearl zones' maps from Big Brother's shop (no turns): the quest steps before them (the Old Man, Little Brother,
// Big Brother) are the quest route's, which autosea farm runs as far as the boot first (as_questStop).
void as_farmOpenPearlZones()
{
	while(as_pearlMaps())
	{
	}
}

// a saved outfit to farm in instead of maximizing, e.g. "Watery" (breathing, regen, resistances)
string as_farmOutfit()
{
	return get_property("autosea_farmOutfit");
}

// wear the farm outfit (if set) or maximize for the farm gear. Returns true if you can breathe underwater.
boolean as_farmEquip()
{
	string name = as_farmOutfit();
	if(name != "")
	{
		if(!is_wearing_outfit(name) && !outfit(name))
		{
			as_warn("Couldn't put on the outfit \"" + name + "\".");
			return false;
		}
		//the outfit may not cover breathing for your current familiar
		return as_equipForSea("");
	}
	return as_equipForSea(as_farmGear());
}

// never farmed: trophyfish (Brinier Deepers), mine crabs (Wreck), quest zones with poor drops
string as_farmGear()
{
	string gear = as_setting("farmMaximize", "meat, 1.5 mainstat, 0.5 hp, 2 dr");
	if(as_farmGoal() != "meat" && !gear.contains_text("exp"))
	{
		gear += ", " + as_expTerm(2);	//more stats per fight
	}
	//Better Diver and meat drop; the maximizer doesn't value Better Diver on its own
	foreach it in $items[aquamariner's necklace, aquamariner's ring]
	{
		if(available_amount(it) > 0 && can_equip(it))
		{
			gear += ", +equip " + it;
		}
	}
	//Mer-kin begsign: +40% Meat Drop underwater, off-hand, usually ~100 meat in the mall
	if(as_farmGoal() != "stats" && (available_amount($item[Mer-kin begsign]) > 0 || as_acquire(1, $item[Mer-kin begsign]))
		&& can_equip($item[Mer-kin begsign]))
	{
		gear += ", +equip Mer-kin begsign";
	}
	return gear;
}

void as_farmFamiliar()
{
	familiar fam = as_setting("farmFamiliar", "Grouper Groupie").to_familiar();
	if(fam != $familiar[none] && have_familiar(fam) && my_familiar() != fam)
	{
		use_familiar(fam);
	}
}

// Gear profiles from most profitable to most defensive. For each zone the first profile that passes the
// survival check is used, so an easy zone gets meat gear and a hard one gets HP and damage reduction.
// Re-chosen whenever the zone is re-picked (every 10 adventures), so it drifts back to greedy as you grow.
string as_farmProfile(int i, location loc)
{
	set_location(loc);	//the maximizer judges drops against this zone's pressure penalty (and your better diver gear)
	boolean stats = as_farmGoal() == "stats";
	string gear;
	switch(i)
	{
		case 0: gear = as_dropTerms(loc, stats ? 0.25 : 1.0) + ", " + as_expTerm(stats ? 3 : 2); break;
		case 1: gear = as_dropTerms(loc, stats ? 0.15 : 0.5) + ", exp, 1 hp, 3 dr"; break;
		default: gear = as_defensiveTerms() + ", 0.5 exp"; break;
	}
	//the class's damage terms, as autoscend's own statement has them (autokol_classDamageTerms): killing faster shortens
	//each fight, which the danger check counts (autokol_monsterRounds)
	gear += ", " + autokol_classDamageTerms();
	//profiles 3-5: the defensive gear with the pearl's resistance capped lower (15, 12, 9: each 3 points is a sixtieth of
	//a pearl a fight), so the most resistance that still leaves the zone safe is found; resistance gear often has no HP
	//(autogrim, 2026-12-19: 1,208 HP in defensive gear, 243-363 at 18 resistance). Profile 6: the low weight of before.
	int pearlCap = i == 3 ? 15 : i == 4 ? 12 : i == 5 ? 9 : as_pearlTarget();
	boolean lowPearl = i >= 6;
	if(gear.starts_with(", "))
	{
		gear = gear.substring(2);
	}
	//Mer-kin begsign: +40% Meat Drop underwater, worth buying only where meat matters more than items
	float netItem = numeric_modifier("Item Drop") + as_zonePenalty(loc);
	if(i == 0 && !stats && as_zoneBaseMeat(loc) / 100 >= as_zoneItemSlope(loc, netItem)
		&& (available_amount($item[Mer-kin begsign]) > 0 || as_acquire(1, $item[Mer-kin begsign])) && can_equip($item[Mer-kin begsign]))
	{
		gear += ", +equip Mer-kin begsign";
	}
	if(as_pearlAvailable(loc))
	{
		string pearl = as_pearlGear(loc).replace_string(" resistance " + as_pearlTarget() + " max", " resistance " + min(pearlCap, as_pearlTarget()) + " max");
		if(lowPearl)
		{
			pearl = "10 " + as_pearlElement(loc).to_string() + " resistance " + as_pearlTarget() + " max";
		}
		gear += ", " + pearl;
	}
	return gear;
}

string[location] as_farmChosen;	//the profile gear chosen for each zone this pick

// equip for a specific zone: the most profitable safe profile (or the farm outfit), then pearl potions
boolean as_farmEquipFor(location loc)
{
	set_location(loc);
	boolean ok;
	if(as_farmOutfit() != "")
	{
		ok = as_farmEquip();
	}
	else if(as_farmChosen contains loc)
	{
		ok = as_equipForSea(as_farmChosen[loc]);
	}
	else
	{
		ok = false;
		for i from 0 to 6
		{
			string gear = as_farmProfile(i, loc);
			if(!as_equipForSea(gear))
			{
				continue;
			}
			as_pearlTopUp(loc);
			ok = true;
			if(as_zoneSafeQuiet(loc))
			{
				as_farmChosen[loc] = gear;
				as_debug(loc + ": gear profile " + (i + 1) + " is safe");
				break;
			}
		}
	}
	if(ok)
	{
		as_pearlTopUp(loc);
	}
	return ok;
}

// Fill the stomach with sushi before farming: each beefy maki is 3 fullness, 7-12 adventures and 45 turns of Fishy
// (Fishy stacks), so a full stomach keeps a whole day of sea adventures at 1 turn each. Doing this first also
// means Veracity's daily setup finds the stomach full and leaves the food alone.
void as_farmDiet()
{
	if(!as_setting("farmFillStomach", "false").to_boolean() || !as_setting("eatSushi", "true").to_boolean() || !autokol_sushiMatInstalled())
	{
		return;
	}
	while(fullness_limit() - my_fullness() - as_fullnessReserve() >= 2)
	{
		int before = my_fullness();
		boolean maki = fullness_limit() - my_fullness() - as_fullnessReserve() >= 3;
		item fish = $item[beefy fish meat];
		if(!as_acquire(1, fish) || !as_acquire(1, $item[white rice]) || (maki && !as_acquire(1, $item[seaweed])))
		{
			as_warn("Couldn't get sushi ingredients; leaving " + (fullness_limit() - my_fullness()) + " fullness free.");
			return;
		}
		cli_execute("create 1 " + (maki ? "beefy maki" : "beefy nigiri"));
		if(my_fullness() == before)
		{
			as_warn("Sushi didn't get eaten; stopping the diet step.");
			return;
		}
	}
}

// Daily setup from Veracity's meat farm ("nofarm": its daily tasks, buffs and lounge raids, no farming).
// Only with stomach, liver and spleen full: otherwise its diet step tries to buy food and can loop.
void as_farmPrep()
{
	if(as_setting("farmPrep", "none") != "veracity" || get_property("_autosea_vmfPrep").to_boolean())
	{
		return;
	}
	if(my_fullness() < fullness_limit() || my_inebriety() < inebriety_limit() || my_spleen_use() < spleen_limit())
	{
		as_warn("Skipping Veracity's daily setup: your " + (my_fullness() < fullness_limit() ? "stomach" : my_inebriety() < inebriety_limit() ? "liver" : "spleen")
			+ " isn't full, and its diet step would try to fill it (and can loop). Autosea fills the stomach with sushi; fill liver and spleen yourself.");
		return;
	}
	as_info("Running Veracity's daily setup (VeracityMeatFarm nofarm) for its buffs.");
	set_property("_autosea_vmfPrep", "true");
	if(!cli_execute("call scripts/VeracityMeatFarm.ash nofarm"))
	{
		as_warn("Veracity's daily setup didn't complete (is VeracityMeatFarm.ash installed?). Farming without it.");
	}
}

// The Mad Tea Party: one buff a day picked by the length of the hat you wear; 22 letters gives
// Dances with Tweedles (+40% Meat from Monsters). Costs a DRINK ME potion (~2,000 meat), no organ space.
// Only when told to farm Meat (autosea_farmGoal = meat, or autosea_teaPartyHat set): autosea isn't a Meat farming
// script otherwise (user, 2026-12-16, after autogrim bought one for a farm that never started)
void as_farmTeaParty()
{
	int length = as_setting("teaPartyHat", as_farmGoal() == "meat" ? "22" : "0").to_int();
	//not on a Meat top-up before the quest goes on (as_farmMeat): a few farm turns would waste a 30-turn buff
	//(user, 2026-12-19: "we are not in a farm run, so a turn or two farming would waste the buff")
	if(length <= 0 || get_property("_madTeaParty").to_boolean() || as_farmUntilMeat > 0)
	{
		return;
	}
	//the hat buff lasts 30 turns, and the visit itself takes none
	location zone = get_property("autosea_lastFarmZone").to_location();
	int perTurn = as_buffCost(mall_price($item[&quot;DRINK ME&quot; potion]), 0, 30, 0, zone);
	if(item_amount($item[&quot;DRINK ME&quot; potion]) == 0 && have_effect($effect[Down the Rabbit Hole]) == 0 && !as_worthBuff(perTurn, zone))
	{
		as_info("Skipping the Mad Tea Party: about " + perTurn + " meat a turn, more than the buffs are worth here.");
		return;
	}
	if(!as_fetch(1, $item[&quot;DRINK ME&quot; potion]) && have_effect($effect[Down the Rabbit Hole]) == 0
		&& (as_meatCritical() || !as_acquire(1, $item[&quot;DRINK ME&quot; potion])))
	{
		return;
	}
	set_property("_autosea_teaCostPerTurn", perTurn);
	as_info("Visiting the Mad Tea Party for a hat buff (hat length " + length + ").");
	if(!cli_execute("hatter " + length))
	{
		as_warn("No hat with a " + length + "-letter name for the Mad Tea Party (autosea_teaPartyHat).");
	}
}

// Fishbreath (bazookafish bubble gum, 5 turns) makes the Briniest Deepests' best drops possible: the
// temporary teardrop tattoo, shark cartilage and eel battery. But every monster there "flips out" (double attack
// and defence), which autosea's danger check can't see, so it's off unless autosea_fishbreath is true, and it
// stops for the day after a lost fight.
void as_farmFishbreath(location zone)
{
	if(zone != $location[The Briniest Deepests] || !as_setting("fishbreath", "false").to_boolean()
		|| get_property("_autosea_fishbreathLost").to_boolean() || have_effect($effect[Fishbreath]) > 0)
	{
		return;
	}
	item gum = $item[bazookafish bubble gum];
	if(!as_worthBuff(as_costPerTurn(gum, zone), zone))
	{
		return;
	}
	if(as_fetch(1, gum) || (!as_meatCritical() && mall_price(gum) <= as_setting("fishbreathMaxPrice", "500").to_int()
		&& as_acquire(1, gum)))
	{
		use(1, gum);
	}
}

// keep meat and experience buffs from your own skills running (never consumables). The maximizer suggests every
// useful skill independently, so respect the limits it ignores: Accordion Thief songs (3, or 4 with some gear),
// one expression at a time, and never rebind a pasta thrall.
void as_farmBuffs()
{
	string expr = as_farmGoal() == "stats" ? as_expTerm(1) : as_farmGoal() == "both" ? "meat drop, 0.5 exp" : "meat drop";
	autokol_castBuffs("autosea", expr, 50, false, false, "", 0);
}

// In each farm zone, track the monster worth clearly the most (in the Coral Corral, the sea cowboy for sea
// lassos), replacing whatever was tracked before, such as a leftover from your last ascension.

// zones that turned out unsafe once actually geared and buffed this session
boolean[location] as_farmExcluded;

// The first safe zone on the ladder. A pearl zone is never skipped for turns: there is no count of turns left to judge
// it by (user, 2026-12-16: "remove the turn count skip").
location as_pickFarmZone(int turnsLeft)
{
	foreach i, z in as_farmLadder()
	{
		if(my_level() < z.minLevel || !can_adventure(z.loc) || (as_farmExcluded contains z.loc))
		{
			continue;
		}
		as_farmEquipFor(z.loc);
		if(!as_zoneIsSafe(z.loc))
		{
			continue;
		}
		return z.loc;
	}
	return $location[none];
}

int as_totalSubstats()
{
	return my_basestat($stat[SubMuscle]) + my_basestat($stat[SubMysticality]) + my_basestat($stat[SubMoxie]);
}

// turns < 0: farm until adventures run out, eating and drinking for more as autosea's diet allows
// "autosea farm pearls": the after-quest farm stops once today's pearls are found (autosea_pearlsPerDay), or when no
// pearl zone can be farmed, instead of farming meat and stats; no bedtime, so the turns left stay (user, 2026-12-15:
// "works as normal, unlocking zones and farming the pearl zones but then stops after the 5th pearl").
boolean as_farmPearlsOnly = false;

boolean as_farmMoreTurns(int turns, int startTurns)
{
	if(as_turnLimitReached())
	{
		return false;
	}
	if(as_farmPearlsOnly && as_pearlsFoundToday() >= as_setting("pearlsPerDay", "5").to_int())
	{
		as_stopReason = "Today's " + as_pearlsFoundToday() + " pearls are found; stopping with " + my_adventures()
			+ " adventures left (autosea farm pearls).";
		as_info(as_stopReason);
		return false;
	}
	if(as_farmUntilStat != $stat[none] && my_basestat(as_farmUntilStat) >= as_farmUntilBase)
	{
		return false;
	}
	if(as_farmUntilMeat > 0 && my_meat() >= as_farmUntilMeat)
	{
		return false;
	}
	if(turns >= 0)
	{
		return my_turncount() - startTurns < turns;
	}
	if(!as_haveAdventures())
	{
		as_dietSpleen();
		as_dietTopUp();
	}
	return as_haveAdventures();
}

void as_farm(int turns);

// The quest's Meat farm when HP can't be restored (no MP for healing, no Meat to buy it): the hardest land zone that
// the HP on hand survives, no healing, until Meat reaches target (user, 2026-12-16: "the hardest that is safe and
// doesnt need heals", e.g. the pyramid; that day autogrim stopped at 3 Meat and 130/949 HP, unable to heal for
// the Briniest Deepests). Only all-combat zones are listed: their non-combats would need choices set.
void as_farmMeatOnLand(int target)
{
	string hpAuto = get_property("hpAutoRecovery");
	string mpAuto = get_property("mpAutoRecovery");
	int startTurns = my_turncount();
	int startMeat = my_meat();
	//KoLmafia's own between-fight recovery would fail for want of MP and Meat and stop the adventure
	set_property("hpAutoRecovery", "-0.05");
	set_property("mpAutoRecovery", "-0.05");
	try
	{
		while(my_meat() < target && as_haveAdventures() && !as_turnLimitReached())
		{
			string expr = "meat, 0.5 hp, 2 dr";
			if(autokol_hoverboardTerm() != "")
			{
				expr += ", " + autokol_hoverboardTerm();	//done its 40 adventures today (autokol_common.ash)
			}
			maximize(expr, false);
			int rounds = as_setting("dangerRounds", "4").to_int();
			location zone = $location[none];
			int hardest = 0;
			foreach loc in $locations[The Middle Chamber]
			{
				if(!can_adventure(loc))
				{
					continue;
				}
				set_location(loc);
				int dmg = as_worstDamage(loc);
				if(dmg * rounds < my_hp() && (zone == $location[none] || dmg > hardest))
				{
					zone = loc;
					hardest = dmg;
				}
			}
			if(zone == $location[none])
			{
				as_warn("No land zone is safe on " + my_hp() + " HP; stopping the Meat farm.");
				break;
			}
			if(my_turncount() == startTurns)
			{
				as_info("Can't heal; farming Meat in " + zone + " on " + my_hp() + "/" + my_maxhp() + " HP, up to " + target + ".");
			}
			autokol_hoverboardCount();
			if(!adv1(zone, -1, "") || (get_property("_lastCombatLost").to_boolean() && current_round() == 0))
			{
				as_warn("The fight in " + zone + " didn't go through or was lost; stopping the Meat farm.");
				break;
			}
		}
	}
	finally
	{
		set_property("hpAutoRecovery", hpAuto);
		set_property("mpAutoRecovery", mpAuto);
	}
	as_info("Farmed " + (my_turncount() - startTurns) + " turns on land: " + (my_meat() - startMeat) + " Meat.");
}

// The quest's Meat farm (as_questLoop): the meat goal, no pearls, until Meat reaches target or adventures run out.
void as_farmMeat(int target)
{
	string oldGoal = as_farmGoalOverride;
	boolean oldPearls = as_farmPearlsOnly;
	as_farmGoalOverride = "meat";
	as_farmPearlsOnly = false;
	as_farmUntilMeat = target;
	as_cantHeal = false;
	try
	{
		as_farm(-1);
	}
	finally
	{
		as_farmGoalOverride = oldGoal;
		as_farmPearlsOnly = oldPearls;
		as_farmUntilMeat = 0;
	}
	if(as_cantHeal && my_meat() < target)
	{
		as_farmMeatOnLand(target);
	}
}

void as_farm(int turns)
{
	clear(as_farmExcluded);
	int startTurns = my_turncount();
	int startMeat = my_meat();
	int startSubs = as_totalSubstats();
	int startDrops = as_dropsEarned;
	boolean requireFishy = as_setting("farmRequireFishy", "true").to_boolean();

	as_farmDiet();
	as_farmPrep();
	//eat and drink first, so pearl decisions count the adventures the diet is about to add
	as_dietSpleen();
	as_dietTopUp();
	as_farmTeaParty();
	as_farmFamiliar();
	as_farmDailies();
	as_farmOpenPearlZones();
	location zone = $location[none];
	int sincePick = 0;

	while(as_farmMoreTurns(turns, startTurns))
	{
		//re-pick every 10 adventures (as stats rise, deeper zones open up) and as soon as a pearl is found,
		//but never walk away from a pearl in progress
		boolean pearlDone = as_pearlProperty(zone) != "" && !as_pearlAvailable(zone);
		boolean pearlInProgress = as_pearlAvailable(zone) && as_pearlProgress(zone) > 0;
		//sand dollar farming: buy the map at 50 (its zone then joins the pearls) and pick again
		boolean dollarsDone = ($locations[The Mer-Kin Outpost, The Wreck of the Edgar Fitzsimmons] contains zone)
			&& item_amount($item[sand dollar]) >= 50 && !as_pearlMapsTried && as_pendingPearlMap() != $item[none];
		if(zone == $location[none] || pearlDone || dollarsDone || (sincePick >= 10 && !pearlInProgress))
		{
			as_farmOpenPearlZones();
			clear(as_farmChosen);	//re-choose gear profiles too: you may be stronger now
			location next = as_pickFarmZone(turns < 0 ? my_adventures() : turns - (my_turncount() - startTurns));
			if(next == $location[none])
			{
				as_warn("No sea zone is safe to farm with your current gear and stats.");
				break;
			}
			if(as_farmPearlsOnly && as_pearlProperty(next) == "")
			{
				as_stopReason = "No pearl zone can be farmed now (" + as_pearlsFoundToday() + " pearls found today); stopping with "
					+ my_adventures() + " adventures left (autosea farm pearls).";
				as_warn(as_stopReason);
				break;
			}
			monster target = as_trackTarget(next);	//judged with the zone's gear on
			if(next != zone || target != as_trackMonster)
			{
				as_info("Farming " + next + (target == $monster[none] ? "." : ", tracking the " + target + "."));
			}
			zone = next;
			as_trackMonster = target;
			sincePick = 0;
		}
		as_farmBuffs();
		as_dietSpleen();
		as_dietTopUp();
		as_ensureFishy(zone);
		as_farmFishbreath(zone);
		if(requireFishy && !as_isFishy())
		{
			as_warn("Out of affordable Fishy; stopping rather than paying 2 adventures a turn.");
			break;
		}
		if(!as_farmEquipFor(zone))
		{
			break;
		}
		//gear is already on, so pass no extra maximizer terms (that would undo a farm outfit)
		as_lastUnsafeZone = $location[none];
		if(!as_adv(zone, "", "as_trackFilter"))
		{
			if(as_lastUnsafeZone == zone)
			{
				//it passed the check when picked, but not once buffed and geared for real: try the next zone
				as_farmExcluded[zone] = true;
				zone = $location[none];
				continue;
			}
			break;
		}
		sincePick += 1;
		//stop only if this fight was lost: a Beaten Up left over from an earlier quest fight doesn't count
		if(get_property("_lastCombatLost").to_boolean() && get_property("lastEncounter") != "" && current_round() == 0
			&& have_effect($effect[Fishbreath]) > 0)
		{
			//the flipped-out monsters were too much: farm here without Fishbreath for the rest of the day
			as_warn("Lost a fight in " + zone + " with Fishbreath; no more Fishbreath today.");
			set_property("_autosea_fishbreathLost", "true");
			continue;
		}
		as_afterSeaAdv();	//chase a dolphin that stole something worth more than the turn
		if(get_property("_lastCombatLost").to_boolean() && get_property("lastEncounter") != "" && current_round() == 0)
		{
			as_warn("Lost a fight in " + zone + "; stopping farming there. Try a shallower zone or more defensive gear.");
			as_farmExcluded[zone] = true;
			zone = $location[none];
			continue;
		}
	}

	int spent = max(1, my_turncount() - startTurns);
	int meat = my_meat() - startMeat;
	int subs = as_totalSubstats() - startSubs;
	int drops = as_dropsEarned - startDrops;
	as_info("Farmed " + (my_turncount() - startTurns) + " turns: " + meat + " meat and items worth about " + drops
		+ " (" + ((meat + drops) / spent) + "/turn), " + subs + " substats (" + (subs / spent) + "/turn). "
		+ "Meat includes anything bought for Fishy; items are at mall price.");
}
