// autosea tasks. Each task returns true if it took an action (an adventure, a purchase or an NPC visit),
// false if it has nothing to do right now. The engine runs the first task that acts, then starts over.
//
// Quest state comes from KoLmafia's tracked properties:
//   questS01OldGuy:  unstarted, started, step1 (holding the damp old boot), finished
//   questS02Monkees: unstarted, started (pellet used), step1 (Wreck open), step2 (Big Brother freed),
//                    step3 (bubblin' stone), step4 (Grandpa's zone open), step5 (Grandpa found),
//                    step6 (Outpost open), step7 (Grandma's Note), step8 (Grandma's Map),
//                    step9 (Grandma freed), step10, step11, step12 (black glass), finished (Mom freed)

import <autosea/util.ash>
import <autosea/pearls.ash>

// ---------------------------------------------------------------- quest helpers

// "unstarted" = -1, "started" = 0, "stepN" = N, "finished" = 999
int as_questStep(string prop)
{
	string value = get_property(prop);
	if(value == "unstarted" || value == "")
	{
		return -1;
	}
	if(value == "started")
	{
		return 0;
	}
	if(value == "finished")
	{
		return 999;
	}
	return value.substring(4).to_int();
}

int as_monkeeStep()
{
	return as_questStep("questS02Monkees");
}

boolean as_wantSkatePark()
{
	return as_setting("skatePark", "true").to_boolean();
}

boolean as_wantSushiMat()
{
	return as_setting("sushiMat", "true").to_boolean();
}

boolean as_wantHelmet()
{
	return as_setting("helmet", "true").to_boolean();
}

// ---------------------------------------------------------------- buying

// Quest purchases never take Meat below autosea_questMeatReserve (as_questMeatReserve, util.ash): that's kept for
// food, drink, spleen and Fishy, the turns that keep the quest going (user, 2026-12-16: "the problem is of overspending
// on quest items and falling down a hole unable to keep playing ... stopping quest purchases using the last 2k meat").
// On 2026-12-16 autogrim spent down to 26 Meat on the quest and couldn't buy Fishy or food. The diet and Fishy buy with
// as_buyingForTurns on, so they may use the reserve.
boolean as_buyingForTurns = false;

boolean as_buyingAllowed()
{
	return can_interact() && as_setting("buy", "true").to_boolean();
}

int as_maxPriceOverride = 0;	//the Colosseum's fight budget, while it buys boosts within it (deepcity.ash)

int as_maxPrice()
{
	//most autosea will pay for one item from the mall
	return max(as_maxPriceOverride, as_setting("maxPrice", "25000").to_int());
}

// get qty of it into inventory without buying: from the closet, then from Hagnk's and your own mall store (when
// allowed). Stock in your store is already yours: taking it back beats buying someone else's (a sea lasso is
// about 3,900 in the mall, and your store held 67).
boolean as_fetch(int qty, item it)
{
	return autokol_fetch("autosea", qty, it, as_setting("useShop", "true").to_boolean());
}

// ---------------------------------------------------------------- tracking a monster
// Transcendent Olfaction (3 a day, lasts until replaced) and Gallapagosian Mating Call make a monster turn up
// more often. Set as_trackMonster and pass "as_trackFilter" as the combat filter; your own combat settings do
// the rest of the fight.
monster as_trackMonster;

// the biggest hit we took on a fight page, 0 for none
int as_biggestHit(string text)
{
	int biggest = 0;
	matcher m = create_matcher("You lose ([\\d,]+) hit points", text);
	while(m.find())
	{
		biggest = max(biggest, m.group(1).replace_string(",", "").to_int());
	}
	return biggest;
}

// Whether we can spend a round on tracking: HP over two of the monster's biggest hits so far (KoLmafia's estimate until
// it has hit us). On 2026-12-30 grimwiz tracked a giant squid at 179 HP against hits of 130, and lost by that one round.
int as_trackHit;

boolean as_canSpareRound(int round, monster enemy, string text)
{
	as_trackHit = max(round <= 1 ? 0 : as_trackHit, as_biggestHit(text));
	int hit = as_trackHit > 0 ? as_trackHit : autokol_monsterDamage(enemy).to_int();
	return my_hp() > 2 * hit;
}

string as_trackFilter(int round, monster enemy, string text)
{
	if(as_trackMonster == $monster[none] || enemy != as_trackMonster || round > 2 || !as_setting("track", "true").to_boolean()
		|| !as_canSpareRound(round, enemy, text))
	{
		return "";
	}
	if(get_property("olfactedMonster") != enemy.to_string() && have_skill($skill[Transcendent Olfaction])
		&& get_property("_olfactionsUsed").to_int() < 3 && my_mp() >= mp_cost($skill[Transcendent Olfaction]) + 20)
	{
		return "skill Transcendent Olfaction";
	}
	if(get_property("_gallapagosMonster") != enemy.to_string() && have_skill($skill[Gallapagosian Mating Call])
		&& my_mp() >= mp_cost($skill[Gallapagosian Mating Call]) + 20)
	{
		return "skill Gallapagosian Mating Call";
	}
	return "";
}

// tracking, then autokol's spell choice for the rest of the fight (autokol_spellFilter)
string as_trackSpellFilter(int round, monster enemy, string text)
{
	string t = as_trackFilter(round, enemy, text);
	return t != "" ? t : autokol_spellFilter(round, enemy, text);
}

// ---------------------------------------------------------------- make or buy
// Before buying, compare the mall with the in-game ways to get an item: an NPC store, Big Brother (sand dollars,
// themselves make-or-buy), or collecting it from sea monsters. Collecting costs the turns it takes times what
// those turns lose against your best farm zone: the collecting zone's own meat and drops count, so a drop from a
// zone you'd farm anyway costs next to nothing, and collecting is farming. autosea_selfSufficiency above 1
// favours in-game sources (1.5: collect even at up to 1.5 times the mall price).

record as_source
{
	string how;
	location loc;
	monster target;
	float turns;	//turns per item, when collecting
	int cost;	//meat per item
	string gear;	//maximizer terms the zone needs, such as a disguise
};

boolean[location] AS_COLLECT_ZONES = $locations[The Briny Deeps, The Brinier Deepers, The Briniest Deepests,
	An Octopus's Garden, Madness Reef, The Mer-Kin Outpost, The Skate Park, The Coral Corral, Anemone Mine,
	The Dive Bar, The Marinara Trench, Mer-kin Library, Mer-kin Elementary School, Mer-kin Gymnasium];

// what a zone needs you to wear, or "-" if you can't go there
string as_collectGear(location loc)
{
	if(loc == $location[Mer-kin Library])
	{
		return have_outfit("Mer-kin Scholar's Vestments") ? "+outfit Mer-kin Scholar's Vestments" : "-";
	}
	//any Mer-kin disguise lets you in (wiki: Mer-kin Elementary School, Mer-kin Gymnasium); the School is where cheatsheets
	//come from once the mall runs out (the audit, 2026-12-19)
	if(loc == $location[Mer-kin Elementary School] || loc == $location[Mer-kin Gymnasium])
	{
		foreach outfit in $strings[Mer-kin Gladiatorial Gear, Crappy Mer-kin Disguise, Mer-kin Scholar's Vestments]
		{
			if(have_outfit(outfit))
			{
				return "+outfit " + outfit;
			}
		}
		return "-";
	}
	return "";
}

int as_whistleCost();

// Sand dollars a drop brings: the sand dollar itself, and the containers that hold them, at their average (wiki: Sand
// dollar, 2026-12-16). Counted when collecting sand dollars, and opened as they drop (as_openSandDollarContainers).
// User, 2026-12-16: "sand dollars get farmed in various zones ... this should not be a fatal exit".
float as_sandDollarsIn(item it)
{
	switch(it)
	{
		case $item[sand dollar]: return 1;
		case $item[Mer-kin thingpouch]: return 2;	//0-4
		case $item[mermaid's purse]: return 2;		//1-3
		case $item[slimy chest]: return 4;			//3-5
		case $item[rockfish stomach]: return 1;		//0-2
		case $item[damp old wallet]: return 60;		//about 60
	}
	return 0;
}

void as_openSandDollarContainers()
{
	foreach c in $items[Mer-kin thingpouch, mermaid's purse, slimy chest, rockfish stomach, damp old wallet]
	{
		if(item_amount(c) > 0)
		{
			use(item_amount(c), c);
		}
	}
}

as_source as_dropSource(item it)
{
	as_source best;
	best.cost = 999999999;
	int bestTurn = as_bestTurnValue();
	boolean chase = as_setting("chaseDolphins", "true").to_boolean() && as_dropValue(it) > as_whistleCost() + bestTurn;
	foreach loc in AS_COLLECT_ZONES
	{
		if(!can_adventure(loc) || as_collectGear(loc) == "-")
		{
			continue;
		}
		float netItem = numeric_modifier("Item Drop") + as_zonePenalty(loc);
		//a dolphin steals a drop you missed at its base rate times the zone's pressure, whatever your item drop
		float pressure = -numeric_modifier("Loc:" + loc, "Item Drop Penalty") / 100;
		float perFight = 0;
		float recoveries = 0;
		monster target = $monster[none];
		float targetChance = 0;
		foreach m, w in as_zoneMonsters(loc)
		{
			foreach i, d in item_drops_array(m)
			{
				//how many of it the drop brings: sand dollars also come in containers (as_sandDollarsIn)
				float qty = it == $item[sand dollar] ? as_sandDollarsIn(d.drop) : d.drop == it ? 1 : 0;
				if(qty <= 0 || d.rate <= 0 || !as_dropApplies(d.drop, d.type, loc))
				{
					continue;
				}
				float chance = d.type.contains_text("f") ? d.rate / 100 : min(1.0, d.rate / 100 * max(0.0, 1 + netItem / 100));
				//a dolphin whistle chases only the item itself, not a container
				float stolen = chase && d.drop == it && !d.type.contains_text("f") ? (1 - chance) * min(1.0, d.rate / 100 * pressure) : 0;
				perFight += w * (chance + stolen) * qty;
				recoveries += w * stolen;
				if((chance + stolen) * qty > targetChance)
				{
					target = m;
					targetChance = (chance + stolen) * qty;
				}
			}
		}
		if(perFight <= 0)
		{
			continue;
		}
		//what a turn here earns besides this item
		float earns = as_turnValue(loc) - perFight * as_dropValue(it);
		float turns = (1 + recoveries) / perFight;	//each recovery is a whistle fight
		int cost = round(turns * max(0.0, bestTurn - earns) + recoveries / perFight * as_whistleCost());
		if(cost < best.cost)
		{
			best.how = "collect";
			best.loc = loc;
			best.target = target;
			best.turns = turns;
			best.cost = cost;
			best.gear = as_collectGear(loc);
		}
	}
	return best;
}

int as_unitCost(item it);

// the cheapest way to get one without the mall
as_source as_ingameSource(item it)
{
	as_source best = as_dropSource(it);
	if(npc_price(it) > 0 && npc_price(it) < best.cost)
	{
		best.how = "npc";
		best.cost = npc_price(it);
	}
	if(is_coinmaster_item(it) && sell_price($coinmaster[Big Brother], it) > 0)
	{
		int coins = sell_price($coinmaster[Big Brother], it) * as_unitCost($item[sand dollar]);
		if(coins < best.cost)
		{
			best.how = "Big Brother";
			best.cost = coins;
		}
	}
	return best;
}

// what one costs, the cheaper of the mall and the best in-game way
int as_unitCost(item it)
{
	int mall = mall_price(it) > 0 ? mall_price(it) : 999999999;
	if(it == $item[sand dollar])
	{
		return min(mall, as_dropSource(it).cost);	//not sold by Big Brother itself
	}
	return min(mall, as_ingameSource(it).cost);
}

boolean as_seaAdv(location loc, string extraMaximize, string filter);
boolean as_buyFromBigBrother(item it, int cost);
boolean as_collecting;

// collect qty of an item from the sea, tracking the monster that drops it. Gives up after twice the expected
// turns (or autosea_collectMaxTurns), or if the zone isn't safe.
boolean as_dietSpleen();
boolean as_dietTopUp();

boolean as_collect(int qty, item it, as_source src, int limit)
{
	//while collecting, a turn is worth the item's share: spend on adventures accordingly
	int oldFloor = autokol_turnValueFloor;
	autokol_turnValueFloor = max(oldFloor, round(as_dropValue(it) / max(1.0, src.turns)));
	remove_property("_autosea_spleenWhySaid");
	as_dietSpleen();	//adventures first: spleen straight away, food and drink if low
	as_dietTopUp();
	autokol_turnValueFloor = oldFloor;
	if(my_adventures() <= as_advReserve())
	{
		as_warn("No adventures to collect " + it + " with (" + my_adventures() + " left, reserve " + as_advReserve() + ").");
		return false;
	}
	as_info("Collecting " + (qty - item_amount(it)) + " " + it + " in " + src.loc + " (about " + ceil(src.turns) + " turns each"
		+ (as_wanted(it) ? ")." : ", " + src.cost + " meat each in lost farming, against " + mall_price(it) + " in the mall)."));
	as_collecting = true;
	autokol_turnValueFloor = max(oldFloor, round(as_dropValue(it) / max(1.0, src.turns)));
	monster oldTarget = as_trackMonster;
	item oldItem = as_collectItem;
	as_trackMonster = src.target;
	as_collectItem = it;	//so a dolphin that steals it is always chased
	int start = my_turncount();
	//the zone's gear, then item drop as a priced, capped gain (as_dropHunt, which says why it is held back): a turn of
	//collecting is worth the item's share, the same figure the diet is given above
	string gear = src.gear + (src.gear == "" ? "" : ", ") + as_dropHunt(src.loc, as_dropValue(it) / max(1.0, src.turns));
	try
	{
		while(item_amount(it) < qty && my_turncount() - start < limit)
		{
			if(!as_seaAdv(src.loc, gear, "as_trackFilter"))
			{
				break;
			}
			if(it == $item[sand dollar])
			{
				as_openSandDollarContainers();
			}
		}
	}
	finally
	{
		as_collecting = false;
		as_trackMonster = oldTarget;
		as_collectItem = oldItem;
		autokol_turnValueFloor = oldFloor;
	}
	if(item_amount(it) < qty)
	{
		as_info("Collected for " + (my_turncount() - start) + " turns; stopped at "
			+ (my_turncount() - start >= limit ? "the turn limit (" + limit + ")." : my_adventures() <= as_advReserve() ? "your adventure reserve." : "the reason just above."));
	}
	return item_amount(it) >= qty;
}

// collecting instead of buying: only start if there are adventures enough to likely finish
boolean as_collect(int qty, item it, as_source src)
{
	int limit = min(as_setting("collectMaxTurns", "60").to_int(), ceil(src.turns * (qty - item_amount(it)) * 2) + 5);
	if(my_adventures() - as_advReserve() < ceil(src.turns * (qty - item_amount(it))))
	{
		return false;
	}
	return as_collect(qty, it, src, limit);
}

// "autosea collect <item> [turns]": go and get one of an item from the sea, however it compares with the mall
// (for things you want for themselves, like skill books). Learns the skill if it's a skill book.
void as_collectCommand(item it, int turns, int qty)
{
	if(it == $item[none])
	{
		as_warn("Which item? For example: autosea collect Mer-kin darkbook 150, or autosea collect 5 Mer-kin knucklebone");
		return;
	}
	if(qty > 1)
	{
		//a number to hold, counting the closet and Hagnk's
		int held = available_amount(it) + storage_amount(it);
		if(held >= qty)
		{
			as_info("You already hold " + held + " " + it + ".");
			return;
		}
		item oldItem = as_collectItem;
		as_collectItem = it;
		as_source src = as_dropSource(it);
		as_collectItem = oldItem;
		if(src.how != "collect")
		{
			as_warn("autosea doesn't know a sea monster you can reach that drops " + it + ".");
			return;
		}
		as_info(it + ": holding " + held + " of " + qty + "; about " + ceil(src.turns) + " turns each in " + src.loc + ".");
		if(!as_collect(item_amount(it) + qty - held, it, src, turns > 0 ? turns : 9999))
		{
			as_warn("Not all " + qty + " " + it + " yet. Run it again to keep going.");
		}
		return;
	}
	skill teaches = string_modifier(it, "Skill").to_skill();
	if(teaches != $skill[none] && have_skill(teaches))
	{
		as_info("You already know " + teaches + ".");
		return;
	}
	if(!as_fetch(1, it))
	{
		item oldItem = as_collectItem;
		as_collectItem = it;	//value it as wanted, so the cheapest source is the quickest
		as_source src = as_dropSource(it);
		as_collectItem = oldItem;
		if(src.how != "collect")
		{
			as_warn("autosea doesn't know a sea monster you can reach that drops " + it + ".");
			return;
		}
		as_info(it + ": about " + ceil(src.turns) + " turns in " + src.loc + ", tracking the " + src.target
			+ (as_setting("chaseDolphins", "true").to_boolean() ? ", whistling back any a dolphin steals." : "."));
		if(!as_collect(1, it, src, turns > 0 ? turns : 9999))
		{
			as_warn("No " + it + " yet. Run it again to keep going.");
			return;
		}
	}
	if(teaches != $skill[none] && !have_skill(teaches) && as_setting("learnSkills", "true").to_boolean())
	{
		as_info("Learning " + teaches + " from the " + it + ".");
		use(1, it);
		cli_execute("refresh skills");
		if(!have_skill(teaches))
		{
			as_warn("Used the " + it + " but " + teaches + " doesn't show as known. Check your skills; the "
				+ it + (item_amount(it) > 0 ? " is still in your inventory." : " is gone."));
		}
		else
		{
			as_info("Learned " + teaches + ". Perm it at Valhalla (100 Karma) to keep it.");
		}
	}
}

// what it's made from, when you can make it (the tools and skills KoLmafia needs); empty otherwise. Sushi is left
// out: rolling it eats it.
int[item] as_makeParts(item it)
{
	int[item] none;
	if(craft_type(it).to_lower_case().contains_text("sushi"))
	{
		return none;
	}
	return get_ingredients(it);
}

int as_makeDepth = 0;	//making an item can need parts that are made in turn; stop well short of a loop

// make need more of it, getting the parts by any of as_acquire's ways
boolean as_acquire(int qty, item it);

boolean as_make(int qty, item it)
{
	int need = qty - item_amount(it);
	int[item] parts = as_makeParts(it);
	if(need <= 0 || count(parts) == 0 || as_makeDepth >= 3)
	{
		return item_amount(it) >= qty;
	}
	as_makeDepth += 1;
	boolean gotParts = true;
	try
	{
		foreach part, n in parts
		{
			if(!as_acquire(n * need, part))
			{
				gotParts = false;
				break;
			}
		}
	}
	finally
	{
		as_makeDepth -= 1;
	}
	if(gotParts)
	{
		as_info("Making " + need + " " + it + ".");
		create(need, it);
	}
	return item_amount(it) >= qty;
}

// what making need of it costs: parts you hold at what they'd sell for, missing parts at their cheapest
int as_makeCost(int need, item it)
{
	int[item] parts = as_makeParts(it);
	if(count(parts) == 0)
	{
		return 999999999;
	}
	float cost = 0;
	foreach part, n in parts
	{
		int held = min(n * need, item_amount(part));
		cost += held * as_dropValue(part) + (n * need - held) * as_unitCost(part);
	}
	return min(999999999.0, cost).to_int();
}

// when buying isn't possible (buying off, no mall price, over autosea_maxPrice, or the buy failed): any in-game way,
// whatever it costs in turns. A quest step that needs it can't go on without it.
boolean as_acquireAnyway(int qty, item it)
{
	if(is_coinmaster_item(it) && sell_price($coinmaster[Big Brother], it) > 0)
	{
		while(item_amount(it) < qty && as_buyFromBigBrother(it, sell_price($coinmaster[Big Brother], it)))
		{
		}
		if(item_amount(it) >= qty)
		{
			return true;
		}
	}
	if(as_make(qty, it))
	{
		return true;
	}
	//Big Brother's currency: what the mall can't supply is farmed with the turns there are, however long that takes, not
	//given up on (user, 2026-12-16: "sand dollars get farmed in various zones ... this should not be a fatal exit");
	//unfinished, it carries on next time
	if(it == $item[sand dollar] && !as_collecting && as_setting("collect", "true").to_boolean())
	{
		as_openSandDollarContainers();
		as_source src = as_dropSource(it);
		if(item_amount(it) < qty && src.how == "collect")
		{
			as_info("The mall can't supply " + (qty - item_amount(it)) + " sand dollars, so farming them in " + src.loc
				+ " (about " + to_string(1 / max(0.001, src.turns), "%.2f") + " a turn).");
			return as_collect(qty, it, src, 999999);
		}
		return item_amount(it) >= qty;
	}
	if(!as_collecting && as_setting("collect", "true").to_boolean())
	{
		as_source src = as_dropSource(it);
		if(src.how == "collect")
		{
			as_info("Can't buy " + it + ", so collecting it in " + src.loc + " instead (about " + ceil(src.turns) + " turns each).");
			return as_collect(qty, it, src);
		}
	}
	return false;
}

// make sure we hold qty of it: closet, storage and your store first, then the cheapest of making it, the mall and
// the in-game ways; if it can't be bought, any in-game way at all. Returns true if we hold enough.
boolean as_acquire(int qty, item it)
{
	if(as_fetch(qty, it))
	{
		return true;
	}
	int mall = mall_price(it) > 0 ? mall_price(it) : 999999999;
	as_source src = as_ingameSource(it);
	int need = qty - item_amount(it);
	if(as_makeDepth < 3 && as_makeCost(need, it) < min(mall, src.cost).to_float() * need && as_make(qty, it))
	{
		return true;
	}
	if(!as_collecting && as_setting("collect", "true").to_boolean())
	{
		if(src.how == "collect" && src.cost < mall * as_setting("selfSufficiency", "1").to_float()
			&& as_collect(qty, it, src))
		{
			return true;
		}
		if(src.how == "Big Brother" && src.cost < mall)
		{
			while(item_amount(it) < qty && as_buyFromBigBrother(it, sell_price($coinmaster[Big Brother], it)))
			{
			}
			if(item_amount(it) >= qty)
			{
				return true;
			}
		}
		if(src.how == "collect" && mall < 999999999)
		{
			as_debug("Buying " + it + " (~" + mall + "): collecting would cost about " + src.cost + " (" + ceil(src.turns) + " turns in " + src.loc + ").");
		}
	}
	if(!as_buyingAllowed())
	{
		as_warn("Need " + it + " but buying is off" + (can_interact() ? " (autosea_buy)." : " (no mall access yet)."));
		return as_acquireAnyway(qty, it);
	}
	int missing = qty - item_amount(it);
	int price = mall_price(it);
	if(npc_price(it) > 0 && (price <= 0 || npc_price(it) < price))
	{
		price = npc_price(it);	//an NPC store is cheaper, and KoLmafia buys from it first
	}
	if(price <= 0)
	{
		as_warn("Need " + it + " but KoLmafia found no mall price for it.");
		return as_acquireAnyway(qty, it);
	}
	if(price > as_maxPrice())
	{
		as_warn("Need " + it + " but it costs about " + price + ", over autosea_maxPrice (" + as_maxPrice() + ").");
		return as_acquireAnyway(qty, it);
	}
	if(as_inQuest && !as_buyingForTurns && my_meat() - missing * price < as_questMeatReserve())
	{
		as_warn("Need " + missing + " " + it + " (about " + (missing * price) + " Meat) for the quest, but that would leave less than "
			+ as_questMeatReserve() + " Meat for food and Fishy (autosea_questMeatReserve); not buying.");
		return as_acquireAnyway(qty, it);
	}
	//no spleen item bought (nor made from bought parts) that takes Meat under the reserve; Fishy is what the reserve is
	//kept for (user, 2026-12-19: "add spleen barrier when meat critical"; that day autogrim paid 3,000 for a grim fairy
	//tale, going from about 4,100 Meat to 1,017)
	if(it.spleen > 0 && effect_modifier(it, "Effect") != $effect[Fishy] && my_meat() - missing * price < as_questMeatReserve())
	{
		as_info("Not buying " + missing + " " + it + " (about " + (missing * price) + " Meat): that would leave less than "
			+ as_questMeatReserve() + " Meat (autosea_questMeatReserve).");
		return false;
	}
	if(autokol_buyFailed contains it)
	{
		return as_acquireAnyway(qty, it);	//failed earlier this session: said then (autokol_buyFailed)
	}
	as_info("Buying " + missing + " " + it + " (about " + price + " each).");
	int bought = buy(missing, it, as_maxPrice());
	if(item_amount(it) < qty)
	{
		autokol_buyFailed[it] = true;
		as_warn("Couldn't buy " + it + " (bought " + bought + "); not trying again this session. Check the CLI for KoLmafia's reason.");
		return as_acquireAnyway(qty, it);
	}
	return true;
}

// a quest step's prerequisite: get it by any means. Carrying on without it spends turns that can't succeed (lasso
// practice once spent 196 turns with no lasso to throw). Not getting it has three ordinary causes, each handled
// as usual: out of adventures (carry on tomorrow), the collecting zone too dangerous for now (the quest loop farms
// to get stronger and tries again), and bad luck (keep collecting: the usual cap is for deciding whether to buy).
// Anything else means no way to get it is left for now: the quest waits on it (as_questHeldBy) and the turns go to
// farming (pearls, sand dollars for a map, then meat and stats).
string as_stopReason;
string as_questHeldBy = "";	//the item a quest step couldn't get: the quest waits, the turns go to farming

boolean as_needWaits(item it, string why)
{
	if(my_adventures() <= as_advReserve() + 1)
	{
		as_info("Out of adventures before getting " + it + " for " + why + "; that carries on next time.");
		return true;
	}
	if(as_lastUnsafeZone != $location[none])
	{
		as_info(as_lastUnsafeZone + " is too dangerous for now to get " + it + " for " + why + "; getting stronger first.");
		return true;
	}
	if(as_meatShort)
	{
		as_info("Meat is short, so farming Meat before getting " + it + " for " + why + ".");
		return true;
	}
	return false;
}

boolean as_need(int qty, item it, string why)
{
	if(as_acquire(qty, it))
	{
		return true;
	}
	if(as_needWaits(it, why))
	{
		return false;
	}
	as_source src = as_dropSource(it);
	if(src.how == "collect" && !as_collecting)
	{
		//five times the expected turns: running out of luck for that long is under 1%
		int patience = ceil(src.turns * max(1, qty - item_amount(it)) * 5) + 5;
		as_info("Still need " + it + " for " + why + ": collecting in " + src.loc + " until it drops (up to " + patience + " turns).");
		if(as_collect(qty, it, src, patience))
		{
			return true;
		}
		if(as_needWaits(it, why))
		{
			return false;
		}
	}
	//there is always somewhere to go (user, 2026-12-18): the quest waits on it, and the turns go to farming
	as_questHeldBy = qty + " " + it + " (have " + item_amount(it) + ") for " + why;
	as_warn("No way to get " + as_questHeldBy + " now; the messages above say what was tried. The quest waits on it,"
		+ " and the turns go to farming.");
	return false;
}

// Sand dollars by clover (user, 2026-12-01: "using a 4 leaved clover in the merkin camp gives lots of sand dollars"):
// Lucky! in the Mer-Kin Outpost is "A Drawer of Chests", 15-19 sand dollars in grimwiz's logs (about 5,000 Meat at 300
// each) for a turn. The Hermit's clovers first (3 a day, for a worthless item, lost if not taken), then any clovers
// already held (user, 2026-12-19: "use the clovers in inventory to collect dollars"); never the mall's, about 33,000
// each. Needs the Outpost open (Grandpa found).

// one 11-leaf clover from the Hermit, if today's aren't taken and it can be paid for without a crash
boolean as_hermitClover()
{
	item clover = $item[11-leaf clover];
	if(get_property("_cloversPurchased").to_int() >= 3)
	{
		return false;
	}
	//the Hermit takes a worthless item; with none held, KoLmafia buys chewing gum for one
	int worthless = item_amount($item[worthless trinket]) + item_amount($item[worthless gewgaw])
		+ item_amount($item[worthless knick-knack]);
	//and without the Meat for that gum, hermit() aborts the script (user, 2026-12-19: "check for meat before
	//trying the hermit")
	item gum = $item[chewing gum on a string];
	if(worthless == 0 && (as_meatCritical() || my_meat() < max(50, npc_price(gum))))
	{
		return false;
	}
	int held = item_amount(clover);
	return hermit(1, clover) && item_amount(clover) > held;
}

void as_cloverSandDollars(int need)
{
	item clover = $item[11-leaf clover];
	while(item_amount($item[sand dollar]) < need && can_adventure($location[The Mer-Kin Outpost])
		&& my_adventures() > as_advReserve())
	{
		int before = item_amount($item[sand dollar]);
		if(have_effect($effect[Lucky!]) == 0)
		{
			int held = item_amount(clover);
			if(as_hermitClover())
			{
				as_info("Using a Hermit's clover in the Mer-Kin Outpost for its drawer of sand dollars.");
			}
			else if(held > 0)
			{
				as_info("Using one of " + held + " clovers held in the Mer-Kin Outpost for its drawer of sand dollars.");
			}
			else
			{
				return;
			}
			use(1, clover);
		}
		if(have_effect($effect[Lucky!]) == 0)
		{
			return;
		}
		boolean went = false;
		as_noFightTurn = true;
		try
		{
			went = as_seaAdv($location[The Mer-Kin Outpost], "", "");
		}
		finally
		{
			as_noFightTurn = false;
		}
		if(!went || item_amount($item[sand dollar]) <= before)
		{
			return;
		}
	}
}

boolean as_buyFromBigBrother(item it, int cost)
{
	as_cloverSandDollars(cost);
	if(!as_acquire(cost, $item[sand dollar]))
	{
		as_warn("Need " + cost + " sand dollars for " + it + " (have " + item_amount($item[sand dollar]) + ").");
		return false;
	}
	as_info("Buying " + it + " from Big Brother.");
	return buy($coinmaster[Big Brother], 1, it);
}

item as_hatredItem();
item as_violenceItem();
string as_deepcityPath();	//deepcity.ash
boolean as_dadWanted();		//dad.ash

// the Scholar route (Yog-Urt) on autosea_deepcityPath = auto: whenever this class's Hatred piece isn't owned, even
// if it was smithed into its Loathing piece (the Staff of Simmering Hatred is far better than the Stick-Knife for a
// Mysticality class). That takes the temple's one boss, so Dad Sea Monkee waits for a class whose piece you own.
boolean as_wantScholar()
{
	item hatred = as_hatredItem();
	return hatred != $item[none] && autokol_heldAnywhere(hatred) == 0;
}

// the Gladiator route (Shub-Jigguwatt) on autosea_deepcityPath = auto: this class's Violence piece isn't owned and the
// Scholar route isn't wanted (one Temple boss per ascension; Yog-Urt's piece comes first, as it always has). User,
// 2026-12-09: autosea "should fight shub-jigguwatt too if the pieces are missing".
boolean as_wantGladiator()
{
	item violence = as_violenceItem();
	return !as_wantScholar() && violence != $item[none] && autokol_heldAnywhere(violence) == 0;
}

// what the Gymnasium's locker gives (wiki: Ators Gonna Ate): the headguard and thighguard for Grandma's gladiator pieces,
// and the three weapons whose skills counter the Colosseum's special moves
boolean[item] AS_GYM_ITEMS = $items[Mer-kin headguard, Mer-kin thighguard, Mer-kin dragnet, Mer-kin switchblade, Mer-kin dodgeball];

// ---------------------------------------------------------------- gladiator training
// Each gladiator weapon's three moves come with its 5th, 10th and 15th underwater critical hit (wiki: Mer-kin dodgeball),
// and KoLmafia counts the moves learned. User, 2026-12-19: "all classes must train, and use the correct weapon and melee
// attacks". So on the Gladiator route every underwater fight with no plan of its own (pearl farming included) wields the
// least-trained weapon and attacks with it (as_adv, util.ash), and the Colosseum waits until all nine moves are known.
string as_gladiatorMovesProp(item weapon)
{
	switch(weapon)
	{
		case $item[Mer-kin dodgeball]: return "gladiatorBallMovesKnown";
		case $item[Mer-kin dragnet]: return "gladiatorNetMovesKnown";
		case $item[Mer-kin switchblade]: return "gladiatorBladeMovesKnown";
	}
	return "";
}

int as_gladiatorMoves(item weapon)
{
	return get_property(as_gladiatorMovesProp(weapon)).to_int();
}

boolean as_gladiatorTrained()
{
	foreach w in AS_GLADIATOR_WEAPONS
	{
		if(as_gladiatorMoves(w) < 3)
		{
			return false;
		}
	}
	return true;
}

// the weapon to train next: the held one with the fewest moves learned
item as_gladiatorTrainee()
{
	if(as_deepcityPath() != "gladiator" || get_property("isMerkinGladiatorChampion").to_boolean())
	{
		return $item[none];
	}
	item best = $item[none];
	foreach w in AS_GLADIATOR_WEAPONS
	{
		if(as_gladiatorMoves(w) < 3 && available_amount(w) > 0 && can_equip(w)
			&& (best == $item[none] || as_gladiatorMoves(w) < as_gladiatorMoves(best)))
		{
			best = w;
		}
	}
	return best;
}

// a plain attack's power with the wielded weapon, and the chance it lands against Defense `def` (wiki: Weapon Damage, Hit
// Chance: ranged weapons attack with 75% of Moxie, bare hands with a quarter of Muscle; the spread grows with Defense over 200).
// `extra` is attack-stat points not yet worn (boosts being priced, as_boostOffers).
float as_attackPower(float extra)
{
	item w = equipped_item($slot[weapon]);
	if(w == $item[none])
	{
		return floor((my_buffedstat($stat[Muscle]) + extra) * 0.25);
	}
	return weapon_type(w) == $stat[Moxie] ? floor((my_buffedstat($stat[Moxie]) + extra) * 0.75) : my_buffedstat($stat[Muscle]) + extra;
}

float as_attackPower()
{
	return as_attackPower(0);
}

float as_landChanceAt(float power, float def)
{
	float spread = 5 + floor(max(def - 200, 0.0) / 20);
	return min(1.0, max(0.0, (power - def + spread) / (2 * spread + 1)));
}

float as_landChance(float def)
{
	return as_landChanceAt(as_attackPower(), def);
}

// a landed hit's damage with attack `power` against Defense `def` (wiki: Weapon Damage; the damage roll averages 15% of
// the weapon's power), before any monster's own cap
float as_attackDamage(float power, float def)
{
	item w = equipped_item($slot[weapon]);
	float roll = w == $item[none] ? 1 : max(1.0, get_power(w) * 0.15);
	return (max(0.0, power - def) + roll + numeric_modifier("Weapon Damage")) * (1 + numeric_modifier("Weapon Damage Percent") / 100);
}

// ---------------------------------------------------------------- Curse of Weaksauce
// From the round it's cast the monster loses 3% of its starting Attack from both Attack and Defense every round, and
// Defense keeps falling below 0 (wiki: Curse of Weaksauce). User, 2026-12-19: "starting a fight with a debuff curse of
// weaksauce means their stats drop until you can hit reliably - you just need to survive until then and not run out of
// attacks". The fight's starting stats are read on its first filter call; the Defense used is the lower of KoLmafia's and
// the curse's, so a delevel KoLmafia tracks isn't counted twice.
int as_weaksauceRound;
float as_fightAtk0;
float as_fightDef0;
boolean as_trainOff;	// this fight's practice is over: it flipped to damage, and doesn't flip back

void as_fightReset()
{
	as_trainOff = false;
	as_weaksauceRound = 0;
	as_fightAtk0 = -1;
	as_fightDef0 = -1;
}

float as_estDefense(monster enemy, int round)
{
	if(as_fightAtk0 < 0)
	{
		as_fightAtk0 = monster_attack(enemy);
		as_fightDef0 = monster_defense(enemy);
	}
	float def = monster_defense(enemy);
	if(as_weaksauceRound > 0)
	{
		def = min(def, as_fightDef0 - 0.03 * as_fightAtk0 * (round - as_weaksauceRound));
	}
	return def;
}

// cast the curse once, when attacks don't land every time yet and it would make them land by round `byRound`. Once is
// enough: it delevels every round from the cast (wiki: Curse of Weaksauce). Cast already is read from KoL's own record of
// this fight's actions (_lastCombatActions) as well as our round: on 2026-12-22 grimwiz sent it three times in two rounds
// of one Marinara Trench fight, and KoL took only the first ("KoLmafia thinks it is round 3 but KoL thinks it is round 2").
string as_weaksauce(int round, monster enemy, int byRound)
{
	skill ws = $skill[Curse of Weaksauce];
	if(as_weaksauceRound == 0 && contains_text(get_property("_lastCombatActions"), "sk" + ws.to_int() + ";"))
	{
		as_weaksauceRound = max(1, round - 1);
	}
	if(as_weaksauceRound > 0 || !have_skill(ws) || my_mp() < mp_cost(ws))
	{
		return "";
	}
	float def = as_estDefense(enemy, round);
	if(as_landChance(def) >= 1 || as_landChanceAt(as_attackPower(), def - 0.03 * as_fightAtk0 * (byRound - round)) <= 0)
	{
		return "";
	}
	as_weaksauceRound = round;
	return "skill " + ws;
}

// Practice, with a safety net (user, 2026-12-22: "the flip from practicing weapons to doing damage needs to happen with some
// safety net, waiting until the fight is almost lost is too late"). A round is practised only while HP covers the monster's
// biggest hit (autokol_maxHitOn, the safety gates' figure) for this round, for the rounds our damage then needs to kill
// what's left of it on the MP we have (autokol_finishRounds), and for 2 spare rounds. Short of that before round 1, the
// fight isn't practised at all; once it flips to damage it stays there. A monster that can't land a hit is always safe
// to practise on. Until then the flip came at 4 of the zone's average hits: on 2026-12-22 grimwiz practised on a giant
// squid in the Marinara Trench, hits of 90-117, past the point its spells could finish it, and lost (a diving belle before
// it took 12 rounds, the last 6 of them spells).
boolean as_trainSafe(monster enemy)
{
	if(autokol_monsterHitChance(enemy) <= 0) return true;
	return my_hp() > autokol_maxHitOn(enemy) * (autokol_finishRounds(enemy, monster_hp()) + 3);
}

// attack with the training weapon while it's safe (as_trainSafe) and the attack lands or the curse will make it land
// before round 20 (the misses meanwhile are the wait); a round 20 cut leaves the rounds to finish too
string as_trainFilter(int round, monster enemy, string text)
{
	if(as_trainInner != "")
	{
		string inner = call string as_trainInner(round, enemy, text);
		if(inner != "")
		{
			return inner;
		}
	}
	if(as_trainOff || round >= 20 || !as_trainSafe(enemy))
	{
		as_trainOff = true;
		return autokol_spellFilter(round, enemy, text);
	}
	// Furious Wallop is a regular attack that always crits (wiki_cache Furious_Wallop), and the moves unlock on critical hits
	// with the weapon, so a gallon of Fury is a sure point of training (user, 2026-12-22: "furious wollop should quickly
	// train the weapons for gladiator"). A Seal Clubber gains a gallon for each monster beaten and banks 3 to 6
	// (wiki_cache Fury), so that's at least one a fight, where a plain attack crits about 1 time in 11. A critical
	// always lands, so it needs no curse first.
	skill wallop = $skill[Furious Wallop];
	if(have_skill(wallop) && my_fury() >= 1)
	{
		return "skill " + wallop;
	}
	// a Seal Clubber trains on Fury: once it's spent the fight is finished, not dragged out on plain attacks (on
	// 2026-12-22 two Wallops were followed by 16 plain attacks, to round 20); the win brings the next gallon
	if(have_skill(wallop) && my_class() == $class[Seal Clubber])
	{
		as_trainOff = true;
		return autokol_spellFilter(round, enemy, text);
	}
	string curse = as_weaksauce(round, enemy, 19);
	if(curse != "")
	{
		return curse;
	}
	if(as_landChance(as_estDefense(enemy, round)) > 0 || (as_weaksauceRound > 0 && as_landChance(as_estDefense(enemy, 19)) > 0))
	{
		return "attack";
	}
	return autokol_spellFilter(round, enemy, text);
}

// ---------------------------------------------------------------- boosts that close a fight plan's gap
// The maximizer's suggestions for `expr`: skills you know, items you hold, and potions from the mall up to `maxEach`,
// never stomach, liver or spleen. Each costs its mall price when it must be bought, nothing when known or held. Sorted
// cheapest per point first (user, 2026-12-19: "cheapest per point first with a doubling total budget"), so callers buy
// only the cheapest that close their gap.
record as_boost
{
	string command;
	skill sk;
	item it;
	float score;
	int cost;
};

as_boost[int] as_boostOffers(string expr, int maxEach)
{
	as_boost[int] list;
	foreach i, entry in maximize(expr, maxEach, 1, true, false)
	{
		//stomach, liver and spleen also hide behind "acquire 1 x; chew 1 x" (moomy dust on autogrim, 2026-12-19)
		string cmd = " " + entry.command.to_lower_case().replace_string(";", " ");
		if(entry.score <= 0 || entry.command == "" || entry.command.index_of("uneffect") == 0
			|| cmd.contains_text(" eat ") || cmd.contains_text(" drink ") || cmd.contains_text(" chew ")
			|| entry.display.index_of("<font color=gray>") != -1 || !autokol_boostCommandOk(entry.command))
		{
			continue;
		}
		boolean ownSkill = entry.skill != $skill[none] && have_skill(entry.skill) && autokol_skillFitsLimits(entry.skill);
		boolean potion = entry.skill == $skill[none] && entry.item != $item[none] && entry.effect != $effect[none];
		int cost = 0;
		if(potion && item_amount(entry.item) == 0)
		{
			cost = mall_price(entry.item);
			if(cost <= 0 || cost > maxEach)
			{
				continue;
			}
		}
		if(!ownSkill && !potion)
		{
			continue;
		}
		list[count(list)] = new as_boost(entry.command, ownSkill ? entry.skill : $skill[none], potion ? entry.item : $item[none], entry.score, cost);
	}
	sort list by value.cost / value.score;
	return list;
}

// cast, or buy (as_acquire) and use, one boost; false if it couldn't be had
boolean as_boostApply(as_boost b)
{
	if(b.it != $item[none] && item_amount(b.it) == 0 && !as_acquire(1, b.it))
	{
		return false;
	}
	as_debug("boost: " + b.command);
	autokol_runBoost(b.command, b.sk);
	return true;
}

boolean[item] AS_DAD_OUTFIT = $items[Goggles of Loathing, Stick-Knife of Loathing, Scepter of Loathing, Jeans of Loathing,
	Treads of Loathing, Belt of Loathing];

// fullness held back for quest steps that need to eat: the worktea clue (a self-rolled nigiri) is needed on
// every Scholar route, so hold room while the route is planned and the clue can be done today (after Mom, with
// a sushi mat). Fullness comes back at rollover, so holding it on a day the clue can't happen only loses adventures.
int as_fullnessReserve()
{
	if(get_property("dreadScroll7").to_int() != 0 || get_property("isMerkinHighPriest").to_boolean()
		|| get_property("questS02Monkees") != "finished" || !autokol_sushiMatInstalled())
	{
		return 0;
	}
	string route = as_setting("deepcityPath", "auto");
	boolean scholar = route == "scholar" || (route == "auto" && as_wantScholar());
	return scholar ? 2 : 0;
}

// ---------------------------------------------------------------- diet (autokol_diet.ash)
// The diet is shared with the other auto scripts (autokol_diet.ash, moved from here); autosea sets its switches from
// autosea's own state before each call. "autosea diet" (as_landDiet) is for other scripts' land adventures, where Fishy
// is worth nothing.
boolean as_landDiet = false;

void as_dietSwitches()
{
	autokol_dietScript = "autosea";
	autokol_dietPrefs = "autosea";
	autokol_dietFishy = !as_landDiet;
	autokol_dietFullnessReserve = as_fullnessReserve();
	autokol_dietAt = -1;
	autokol_dietTurnLimit = as_turnLimit > 0;
	autokol_dietGetter = "as_acquire";
	//a lustrous oyster egg's +50% Meat: only while farming for Meat, and only if it pays in the zone farmed last
	location zone = get_property("autosea_lastFarmZone").to_location();
	autokol_dietEggOk = as_setting("farmGoal", "both") != "stats" && item_amount($item[lustrous oyster egg]) > 0
		&& have_effect($effect[Lustre After Wealth]) == 0 && as_worthBuff(as_costPerTurn($item[lustrous oyster egg], zone), zone);
}

// each with the diet and Fishy exempt from the quest's Meat reserve (as_questMeatReserve)
boolean as_dietSpleen()
{
	boolean was = as_buyingForTurns;
	as_buyingForTurns = true;
	try
	{
		as_dietSwitches();
		return autokol_dietSpleen();
	}
	finally
	{
		as_buyingForTurns = was;
	}
}

boolean as_dietTopUp()
{
	boolean was = as_buyingForTurns;
	as_buyingForTurns = true;
	try
	{
		as_dietSwitches();
		return autokol_dietTopUp();
	}
	finally
	{
		as_buyingForTurns = was;
	}
}

// fill the organs that are left once adventures run out; true if that gave enough for another sea adventure
boolean as_bedtimeTopUp()
{
	boolean was = as_buyingForTurns;
	as_buyingForTurns = true;
	try
	{
		as_dietSwitches();
		return autokol_bedtimeTopUp();
	}
	finally
	{
		as_buyingForTurns = was;
	}
}

// the diet as a task of its own, first in the list: it has to run even when there are too few adventures
// left to adventure (that's exactly when food and drink are needed)
boolean as_dietTask()
{
	boolean chewed = as_dietSpleen();
	boolean consumed = as_dietTopUp();
	return chewed || consumed;
}

// "autosea diet": the usual food and drink, or else the best you own for the room that's left
void as_dietNow()
{
	if(!as_dietTopUp())
	{
		as_bedtimeTopUp();
	}
}

// a nightcap and rollover gear, once the day's adventures are spent
void as_bedtime()
{
	as_dietSwitches();
	autokol_bedtime();
}

// ---------------------------------------------------------------- Fishy (halves the cost of sea adventures)

void as_ensureFishy(location loc);

// a Fishy potion or spleen item worth using in loc: owned, or for sale at autosea_fishyMaxPrice or less, and costing
// no more per turn than a turn in loc earns (Fishy saves a whole adventure per sea turn)
boolean as_fishyAffordable(item it, location loc)
{
	int price = mall_price(it);
	boolean gettable = available_amount(it) > 0 || (as_buyingAllowed() && price > 0 && price <= as_setting("fishyMaxPrice", "1000").to_int());
	return gettable && as_costPerTurn(it, loc) <= as_zoneWorth(loc);
}

boolean as_fishyGet(item it)
{
	return as_fetch(1, it) || (mall_price(it) <= as_setting("fishyMaxPrice", "1000").to_int() && as_acquire(1, it));
}

void as_ensureFishy()
{
	as_ensureFishy(get_property("autosea_lastFarmZone").to_location());
}

void as_ensureFishyForTurns(location loc)
{
	if(as_isFishy())
	{
		return;
	}
	//free daily sources first
	if(get_property("skateParkStatus") == "ice" && !get_property("_skateBuff1").to_boolean())
	{
		cli_execute("skate lutz");
		if(as_isFishy()) return;
	}
	if(!get_property("_fishyPipeUsed").to_boolean() && as_fetch(1, $item[fishy pipe]))
	{
		use(1, $item[fishy pipe]);
		if(as_isFishy()) return;
		as_warn("Used the fishy pipe but didn't get Fishy.");
	}
	//potions that take no organ (fish juice box, cuppa Gill tea, concentrated fish broth, ...): the cheapest per turn
	item potion = $item[none];
	foreach it in autokol_fishySources("none")
	{
		if(it != $item[fishy pipe] && it.levelreq <= my_level() && is_unrestricted(it) && as_fishyAffordable(it, loc)
			&& (potion == $item[none] || as_costPerTurn(it, loc) < as_costPerTurn(potion, loc)))
		{
			potion = it;
		}
	}
	if(potion != $item[none] && as_fishyGet(potion))
	{
		as_info("Using a " + potion + " for Fishy.");
		use(1, potion);
		if(as_isFishy()) return;
		as_warn("Used a " + potion + " but didn't get Fishy.");
	}
	//sushi: 3 fullness of food you'd eat anyway, 7-12 adventures and 45 Fishy. Ingredients come from the mall
	//(fish meat ~100, seaweed ~140, white rice ~1000), which is far cheaper than farming fish meat underwater.
	//With only 2 fullness left, a beefy nigiri (no seaweed): 4-8 adventures and 20 Fishy. Run 106 stopped for want
	//of Fishy with the spleen full and 2 fullness unused.
	int room = fullness_limit() - my_fullness() - as_fullnessReserve();
	if(as_setting("eatSushi", "true").to_boolean() && autokol_sushiMatInstalled() && room >= 2)
	{
		boolean maki = room >= 3;
		if(as_acquire(1, $item[beefy fish meat]) && as_acquire(1, $item[white rice]) && (!maki || as_acquire(1, $item[seaweed])))
		{
			string sushi = maki ? "beefy maki" : "beefy nigiri";
			as_info("Rolling and eating a " + sushi + " for Fishy.");
			cli_execute("create 1 " + sushi);	//sushi is rolled and eaten in one step
			if(as_isFishy()) return;
			as_warn("Ate sushi but didn't get Fishy.");
		}
	}
	//spleen: the item that gives the most Fishy per spleen (fish sauce 30, sea jelly 10, fishy paste 10 for 4)
	int spleenRoom = spleen_limit() - my_spleen_use();
	if(as_setting("useSpleen", "true").to_boolean() && spleenRoom >= 1)
	{
		item best = $item[none];
		foreach it in autokol_fishySources("spleen")
		{
			if(it.spleen <= spleenRoom && it.levelreq <= my_level() && is_unrestricted(it) && as_fishyAffordable(it, loc)
				&& (best == $item[none] || autokol_fishyTurns(it).to_float() / it.spleen > autokol_fishyTurns(best).to_float() / best.spleen))
			{
				best = it;
			}
		}
		if(best != $item[none] && as_fishyGet(best))
		{
			chew(1, best);
			if(as_isFishy()) return;
			as_warn("Chewed a " + best + " but didn't get Fishy.");
		}
	}
	//liver: a drink that gives Fishy (Haymaker, Herringtini, Centauri fish wine, ...), the one that buys the most
	//sea adventures per drunkenness
	if(as_setting("diet", "true").to_boolean())
	{
		int maxPrice = min(as_setting("dietMaxPrice", "1000").to_int(), as_bestTurnValue() * 6);
		item drink = autokol_bestDrink(inebriety_limit() - my_inebriety(), my_adventures(), 0, true, maxPrice);
		if(drink != $item[none] && as_acquire(1, drink))
		{
			autokol_odeFor(drink.inebriety);
			as_info("Drinking a " + drink + " for Fishy" + (have_effect($effect[Ode to Booze]) > 0 ? ", under The Ode to Booze." : "."));
			drinksilent(1, drink);
			if(as_isFishy()) return;
			as_warn("Drank a " + drink + " but didn't get Fishy.");
		}
		//stomach: a food that gives Fishy (Aldebaran sardines, shoo-fish pie, old chum, ...), the one that buys the
		//most sea adventures per fullness
		item food = autokol_bestFood(fullness_limit() - my_fullness() - as_fullnessReserve(), my_adventures(), 0, true, maxPrice);
		if(food != $item[none] && as_acquire(1, food))
		{
			as_info("Eating a " + food + " for Fishy.");
			eatsilent(1, food);
			if(as_isFishy()) return;
			as_warn("Ate a " + food + " but didn't get Fishy.");
		}
	}
}

// with the diet and Fishy exempt from the quest's Meat reserve (as_questMeatReserve)
void as_ensureFishy(location loc)
{
	boolean was = as_buyingForTurns;
	as_buyingForTurns = true;
	try
	{
		as_ensureFishyForTurns(loc);
	}
	finally
	{
		as_buyingForTurns = was;
	}
}

// ---------------------------------------------------------------- boosts for noncombat hunting

// casts or uses whatever the maximizer suggests for the expression (skills, and items already owned)
void as_applyBoosts(string expr)
{
	foreach i, entry in maximize(expr, 0, 0, true, false)
	{
		if(entry.score <= 0 || entry.command == "" || entry.command.index_of("uneffect") == 0)
		{
			continue;
		}
		//never spend stomach, liver or spleen on a boost (and never risk eating something like Instant Karma)
		if(entry.command.index_of("eat ") == 0 || entry.command.index_of("drink ") == 0 || entry.command.index_of("chew ") == 0)
		{
			continue;
		}
		if(entry.display.index_of("<font color=gray>") != -1)
		{
			continue;	//not available
		}
		if(!autokol_boostCommandOk(entry.command))
		{
			continue;
		}
		boolean ownSkill = entry.skill != $skill[none] && have_skill(entry.skill) && autokol_skillFitsLimits(entry.skill);
		boolean ownItem = entry.item != $item[none] && item_amount(entry.item) > 0;
		if(ownSkill || (ownItem && entry.skill == $skill[none]))
		{
			as_debug("boost: " + entry.command);
			autokol_runBoost(entry.command, entry.skill);
		}
	}
}

// one adventure in a sea zone, with Fishy and the right gear
// ---------------------------------------------------------------- dolphins
// Underwater, a dolphin can snatch a drop you just missed. A dolphin whistle (1 sand dollar from Big Brother)
// summons the thief, an easy fight on the surface that gives the item back, but costs an adventure. Only the
// last stolen item can be recovered, so chase straight away or not at all. Worth it when the item is worth
// more than the whistle plus the turn it takes (what a turn in the zone earns).
boolean as_whistlePricing = false;

int as_whistleCost()
{
	//owned whistles count at mall value (they could be sold); otherwise the cheaper of the mall and Big Brother
	int mall = mall_price($item[dolphin whistle]);
	if(item_amount($item[dolphin whistle]) > 0 || closet_amount($item[dolphin whistle]) > 0)
	{
		return mall > 0 ? mall : 300;
	}
	//pricing a whistle asks whether a dolphin chase is worth it, which asks what a whistle costs: with no whistle
	//held that looped until the stack overflowed. Inside that question, use the mall price.
	if(as_whistlePricing)
	{
		return mall > 0 ? mall : 999999;
	}
	as_whistlePricing = true;
	try
	{
		return as_unitCost($item[dolphin whistle]);
	}
	finally
	{
		as_whistlePricing = false;
	}
	return 0;
}

boolean as_chaseDolphin(location loc)
{
	item stolen = get_property("dolphinItem").to_item();
	if(stolen == $item[none] || !as_setting("chaseDolphins", "true").to_boolean())
	{
		return false;
	}
	int value = as_dropValue(stolen);
	//Sand dollars and their containers are counted in sand dollars: they always have a use (whistles, maps), and a
	//whistle from Big Brother costs one, so chase when more than one is expected back (user, 2026-12-17: "sand dollars
	//are always valuable for buying whistles, so whistling for a pouch loses one - but still usually a profit in
	//dollars"; on 2026-12-16 two Mer-kin thingpouches were left with the dolphins, valued at their 500 mall price)
	float dollars = as_sandDollarsIn(stolen);
	if(dollars > 0 && !as_wanted(stolen))
	{
		if(dollars <= 1)
		{
			as_debug("A dolphin has your " + stolen + " (about " + dollars + " sand dollars): no more than the whistle costs.");
			return false;
		}
	}
	//the whistle fight takes a turn, worth what the best farming turn earns (or this zone, if more, or more while
	//collecting something wanted): a quest zone's own low value let run 101's Octopus's Garden (about 180 a turn)
	//whistle back seven 850-1,000 Meat items in one evening, a turn each
	int cost = as_whistleCost() + max(as_zoneWorth(loc), as_bestTurnValue());
	if(dollars <= 0 && value <= cost)
	{
		as_debug("A dolphin has your " + stolen + " (" + value + " meat): not worth a whistle and a turn (" + cost + ").");
		return false;
	}
	if(my_inebriety() > inebriety_limit() || !as_haveAdventures())
	{
		return false;
	}
	if(!as_acquire(1, $item[dolphin whistle]))
	{
		as_warn("A dolphin stole your " + stolen + " (" + value + " meat), but there's no dolphin whistle to get it back.");
		return false;
	}
	as_recover();
	as_info("A dolphin stole your " + stolen + (dollars > 0 && !as_wanted(stolen) ? " (about " + dollars + " sand dollars)" : " (about " + value + " meat)") + ". Whistling it back.");
	int before = item_amount(stolen);
	int meatBefore = my_meat();
	int[item] heldBefore = get_inventory();
	use(1, $item[dolphin whistle]);
	boolean got = item_amount(stolen) > before;
	as_sellDrops(heldBefore);
	if(got)
	{
		//count the recovery as a turn in the zone it came from
		as_dropsEarned += as_saleValue(stolen);
		as_recordTurn(loc, value - as_whistleCost() + my_meat() - meatBefore);
		return true;
	}
	as_warn("The dolphin fight didn't return the " + stolen + ".");
	return false;
}

// after an adventure: chase a dolphin that stole something there
void as_afterSeaAdv()
{
	if(as_dolphinZone != $location[none])
	{
		location loc = as_dolphinZone;
		as_dolphinZone = $location[none];
		as_chaseDolphin(loc);
	}
}

// ---------------------------------------------------------------- adventuring for a drop
// Each sea zone takes its pressure penalty off your item drop (-150% in the Library), and at a net -100% nothing
// drops at all: on 13 Oct 2026 the Library gave no item in 170 fights. So an adventure that is there for a drop
// dresses for item drop first (the maximizer counts the zone's penalty and Better Diver gear once it knows the
// zone). If drops still come at under autosea_dropFloor percent of their normal rate, it casts your own item
// drop and Better Diver buffs. If that isn't enough either, it leaves the zone alone for this run, so the turns
// go on something else.
boolean as_dropWanted = false;	//set by a task while it adventures for a drop
boolean[location] as_dropBlocked;	//zones where drops come too rarely with all you have, this run
int[location] as_dropCheckedAt;	//turn count when the zone last passed the check

// percent of their normal rate that drops come at in loc, with what you have on now
float as_dropRate(location loc)
{
	return max(0.0, 100 + numeric_modifier("Item Drop") + as_zonePenalty(loc));
}

record as_dropBuff
{
	skill sk;
	string command;
	float drop;	//item drop it adds
	float diver;	//Better Diver it adds (comes off the zone's penalty)
};

// percent of their normal rate that drops would come at, for a given item drop and Better Diver
float as_dropRateWith(location loc, float drop, float diver)
{
	return max(0.0, 100 + drop + min(0.0, numeric_modifier("Loc:" + loc, "Item Drop Penalty") + diver));
}

// Your own skills that add item drop here, or take some of the pressure penalty off. Works out first whether
// they can lift drops to `least` percent of normal with the MP and song slots you have: if they can't, nothing
// is cast, since the MP would be wasted. Otherwise casts the biggest first and only as many as it takes.
boolean as_dropBuffs(location loc, float least)
{
	set_location(loc);
	as_dropBuff[int] plan;
	void consider(skill sk, effect eff, string command)
	{
		if(sk == $skill[none] || eff == $effect[none] || command == "" || !have_skill(sk) || have_effect(eff) > 0)
		{
			return;
		}
		if(!autokol_skillFitsLimits(sk) || !autokol_boostCommandOk(command))
		{
			return;
		}
		foreach i, known in plan
		{
			if(known.sk == sk)
			{
				return;
			}
		}
		as_dropBuff b;
		b.sk = sk;
		b.command = command;
		b.drop = numeric_modifier(eff, "Item Drop");
		b.diver = max(0.0, numeric_modifier(eff, "Better Diver"));
		if(b.drop > 0 || b.diver > 0)
		{
			plan[count(plan)] = b;
		}
	}
	foreach i, entry in maximize("item", 0, 0, true, false)
	{
		if(entry.score > 0 && entry.display.index_of("<font color=gray>") == -1)
		{
			consider(entry.skill, entry.effect, entry.command);
		}
	}
	//Better Diver 20: the maximizer may not list it under item drop
	consider($skill[Donho's Bubbly Ballad], $effect[Donho's Bubbly Ballad], "cast 1 Donho's Bubbly Ballad");
	sort plan by -(value.drop + value.diver);

	float drop = numeric_modifier("Item Drop");
	float diver = max(0.0, numeric_modifier("Better Diver"));
	int mp = my_mp() - 50;
	int songsFree = autokol_songLimit() - autokol_songs();
	boolean[int] chosen;
	foreach i, b in plan
	{
		if(as_dropRateWith(loc, drop, diver) >= least)
		{
			break;
		}
		if(mp_cost(b.sk) > mp || (b.sk.song && songsFree <= 0))
		{
			continue;
		}
		if(as_dropRateWith(loc, drop + b.drop, diver + b.diver) <= as_dropRateWith(loc, drop, diver))
		{
			continue;	//adds nothing here, such as Better Diver beyond the zone's penalty
		}
		chosen[i] = true;
		mp -= mp_cost(b.sk);
		songsFree -= b.sk.song ? 1 : 0;
		drop += b.drop;
		diver += b.diver;
	}
	float predicted = as_dropRateWith(loc, drop, diver);
	if(predicted < least)
	{
		as_debug("own buffs would only bring drops in " + loc + " to " + to_int(predicted) + "% of normal (floor "
			+ to_int(least) + "): not casting any");
		return false;
	}
	foreach i, b in plan
	{
		if(chosen contains i)
		{
			as_debug("drop buff: " + b.command);
			autokol_runBoost(b.command, b.sk);
		}
	}
	return true;
}

// A dolphin steals a missed drop of it here at its base rate times the zone's pressure, whatever the item drop, and the
// item being collected is always whistled back (as_chaseDolphin). So under pressure the dolphins bring it even when
// drops come at 0%: 150 sea lassos were stolen in the Coral Corral in grimwiz's logs, about one in ten turns (user,
// 2026-12-18: "collecting from dolphins matters, they get things that are blocked by diving"; that day autogrim
// stopped the quest for want of a lasso, the Corral refused at 0% drops).
boolean as_dolphinBrings(location loc, item it)
{
	if(it == $item[none] || !as_setting("chaseDolphins", "true").to_boolean()
		|| numeric_modifier("Loc:" + loc, "Item Drop Penalty") >= 0)
	{
		return false;
	}
	foreach m, w in as_zoneMonsters(loc)
	{
		foreach i, d in item_drops_array(m)
		{
			if(d.drop == it && d.rate > 0 && !d.type.contains_text("f") && as_dropApplies(d.drop, d.type, loc))
			{
				return true;
			}
		}
	}
	return false;
}

// Dive gear has to be in place before adventuring for drops under pressure (user, 2026-12-18: "collecting dive gear is
// necessary and needs to be in place for farming items"). Gets the Better Diver equipment you don't have, cheapest
// first, until what you own covers the zone's penalty, through as_acquire (autosea_maxPrice, and the quest's Meat
// reserve). Once a session for each zone. The diving muff is about 700 in the mall.
boolean[location] as_diveGearChecked;

void as_getDiveGear(location loc)
{
	int penalty = to_int(0 - numeric_modifier("Loc:" + loc, "Item Drop Penalty"));
	if(penalty <= 0 || (as_diveGearChecked contains loc))
	{
		return;
	}
	as_diveGearChecked[loc] = true;
	float owned = 0;
	int[item] price;
	foreach it in $items[]
	{
		float diver = numeric_modifier(it, "Better Diver");
		if(diver <= 0 || it.to_slot() == $slot[none] || it.to_slot() == $slot[familiar] || !can_equip(it) || !is_unrestricted(it))
		{
			continue;
		}
		if(available_amount(it) > 0)
		{
			owned += diver;
		}
		else if(is_tradeable(it) && mall_price(it) > 0)
		{
			price[it] = mall_price(it);
		}
	}
	item[int] buy;
	foreach it in price
	{
		buy[count(buy)] = it;
	}
	sort buy by price[value];
	foreach i, it in buy
	{
		if(owned >= penalty)
		{
			break;
		}
		if(as_acquire(1, it))
		{
			as_info("Got a " + it + " (Better Diver " + to_int(numeric_modifier(it, "Better Diver")) + ") for drops under the "
				+ penalty + "% pressure in " + loc + ".");
			owned += numeric_modifier(it, "Better Diver");
		}
	}
}

// Call with the drop gear on. False (said once) if drops come too rarely here even with your buffs.
boolean as_dropReady(location loc)
{
	float least = as_setting("dropFloor", "10").to_float();
	if(as_collecting && as_dropRate(loc) < least && as_dolphinBrings(loc, as_collectItem))
	{
		as_debug("drops in " + loc + " come at " + to_int(as_dropRate(loc)) + "% of normal, but the dolphins bring " + as_collectItem);
		as_dropCheckedAt[loc] = my_turncount();
		return true;
	}
	if(as_dropRate(loc) < least)
	{
		as_dropBuffs(loc, least);
	}
	if(as_dropRate(loc) >= least)
	{
		as_dropCheckedAt[loc] = my_turncount();
		return true;
	}
	as_dropBlocked[loc] = true;
	int pressure = to_int(0 - numeric_modifier("Loc:" + loc, "Item Drop Penalty"));
	as_warn("Not adventuring in " + loc + " for a drop: the pressure there takes " + pressure + "% off item drop, and with +"
		+ to_int(numeric_modifier("Item Drop")) + "% item drop and " + to_int(max(0.0, numeric_modifier("Better Diver")))
		+ " Better Diver, drops come at " + to_int(as_dropRate(loc)) + "% of their normal rate (autosea_dropFloor is "
		+ to_int(least) + "). Your own buffs can't make up the difference, so none were cast. More item drop, or Better"
		+ " Diver gear and buffs, would open it up.");
	return false;
}

boolean as_seaAdvOnce(location loc, string extraMaximize, string filter)
{
	boolean forDrop = as_dropWanted || as_collecting;
	if(forDrop && (as_dropBlocked contains loc))
	{
		return false;
	}
	as_dietSpleen();
	as_dietTopUp();
	as_ensureFishy(loc);
	if(extraMaximize.contains_text(NC_HUNT))
	{
		as_applyBoosts("-combat");
	}
	else if(extraMaximize.contains_text(COMBAT_HUNT))
	{
		as_applyBoosts("combat");	//the Gymnasium's locker comes more often with more combat (wiki: Ators Gonna Ate)
	}
	if(forDrop)
	{
		if(!extraMaximize.contains_text("item"))
		{
			//item drop as a priced, capped gain (as_dropHunt, which says why it is held back), a turn of a quest drop's hunt
			//being worth a turn. Your own autosea_dropMaximize is added to it, not put in its place: an old "5 item" there
			//would have kept the bare need. autokol_pricedHints prices what it adds and drops what is asked for already.
			string own = as_setting("dropMaximize", "");
			extraMaximize += (extraMaximize == "" ? "" : ", ") + as_dropHunt(loc, autokol_turnValue(my_meat())) + (own == "" ? "" : ", " + own);
		}
		as_getDiveGear(loc);
		//checked on arriving and every 10 turns after, as buffs run out
		if(!(as_dropCheckedAt contains loc) || my_turncount() - as_dropCheckedAt[loc] >= 10)
		{
			set_location(loc);
			if(as_equipForSea(extraMaximize) && !as_dropReady(loc))
			{
				return false;
			}
		}
	}
	//pearl zones: push the zone's element resistance towards 18 before fighting
	if(as_pearlAvailable(loc))
	{
		set_location(loc);
		string gear = extraMaximize + (extraMaximize == "" ? "" : ", ") + as_pearlGear(loc);
		if(!as_equipForSea(gear))
		{
			return as_adv(loc, extraMaximize, filter);	//reports the breathing problem
		}
		as_pearlTopUp(loc);
		return as_adv(loc, "", filter);	//gear is on; don't re-maximize it away
	}
	return as_adv(loc, extraMaximize, filter);
}

boolean as_seaAdv(location loc, string extraMaximize, string filter)
{
	boolean ok = as_seaAdvOnce(loc, extraMaximize, filter);
	as_afterSeaAdv();
	return ok;
}

boolean as_seaAdv(location loc, string extraMaximize)
{
	return as_seaAdv(loc, extraMaximize, "");
}

boolean as_seaAdv(location loc)
{
	return as_seaAdv(loc, "", "");
}

// ---------------------------------------------------------------- tasks

boolean as_oldMan()
{
	if(as_questStep("questS01OldGuy") >= 0)
	{
		return false;
	}
	as_info("Talking to the Old Man to open the Sea.");
	visit_url("place.php?whichplace=sea_oldman&action=oldman_oldman");
	return true;
}

boolean as_littleBrother()
{
	int step = as_monkeeStep();
	if(step >= 1 || as_questStep("questS01OldGuy") < 0)
	{
		return false;
	}
	if(step == 0)
	{
		as_info("Visiting Little Brother.");
		visit_url("monkeycastle.php?who=1");
		return true;
	}
	if(item_amount($item[wriggling flytrap pellet]) > 0)
	{
		as_info("Using the wriggling flytrap pellet to find the Sea Monkees' castle.");
		use(1, $item[wriggling flytrap pellet]);
		return true;
	}
	as_info("Looking for a Neptune flytrap in the Octopus's Garden.");
	return as_seaAdv($location[An Octopus's Garden]);
}

boolean as_bigBrother()
{
	int step = as_monkeeStep();
	if(step < 1 || step >= 4)
	{
		return false;
	}
	if(step == 1 && !get_property("bigBrotherRescued").to_boolean())
	{
		set_property("choiceAdventure299", "1");	//open the hatch
		as_info("Looking for Big Brother in the Wreck of the Edgar Fitzsimmons.");
		return as_seaAdv($location[The Wreck of the Edgar Fitzsimmons], NC_HUNT);
	}
	//never reopen the hatch by accident: mine crabs appear and explode for huge damage
	set_property("choiceAdventure299", "2");
	if(step <= 2)
	{
		as_info("Visiting Big Brother.");
		visit_url("monkeycastle.php?who=2");
		return true;
	}
	as_info("Checking in with Little Brother.");
	visit_url("monkeycastle.php?who=1");
	return true;
}

// 0-turn purchases once Big Brother's shop is open
boolean as_fishyPipe()
{
	if(!get_property("bigBrotherRescued").to_boolean() || as_questStep("questS01OldGuy") >= 999)
	{
		return false;
	}
	//the boot is only worth it for the pipe, or das boot if we have no familiar breathing gear
	boolean wantPipe = available_amount($item[fishy pipe]) == 0;
	boolean wantDasBoot = available_amount($item[das boot]) == 0 && available_amount($item[little bitty bathysphere]) == 0;
	if(!wantPipe && !wantDasBoot)
	{
		return false;
	}
	if(item_amount($item[damp old boot]) == 0)
	{
		if(get_property("dampOldBootPurchased").to_boolean() || !as_buyFromBigBrother($item[damp old boot], 50))
		{
			return false;
		}
		return true;
	}
	int reward = wantPipe ? 6314 : 3609;
	as_info("Returning the boot to the Old Man for the " + (wantPipe ? "fishy pipe." : "das boot."));
	visit_url("place.php?whichplace=sea_oldman&action=oldman_oldman");
	visit_url("place.php?whichplace=sea_oldman&action=oldman_oldman&preaction=pickreward&whichreward=" + reward);
	return true;
}


boolean as_sushiMatRefreshed = false;
boolean as_sushiMatFailed = false;

boolean as_sushiMat()
{
	if(!as_wantSushiMat() || as_sushiMatFailed || autokol_sushiMatInstalled())
	{
		return false;
	}
	//KoLmafia only learns the mat is installed from the campground page, which may be stale
	if(!as_sushiMatRefreshed)
	{
		as_sushiMatRefreshed = true;
		visit_url("campground.php");
		if(autokol_sushiMatInstalled())
		{
			as_info("Your sushi-rolling mat is already installed.");
			return false;
		}
	}
	//the Old Man hands back a mat you installed in an earlier ascension, so you may already hold one
	if(!as_fetch(1, $item[sushi-rolling mat]))
	{
		if(!get_property("bigBrotherRescued").to_boolean())
		{
			return false;
		}
		return as_buyFromBigBrother($item[sushi-rolling mat], 50);
	}
	as_info("Installing the sushi-rolling mat.");
	string reply = visit_url("inv_use.php?pwd&whichitem=" + $item[sushi-rolling mat].to_int());
	visit_url("campground.php");
	if(!autokol_sushiMatInstalled())
	{
		as_sushiMatFailed = true;
		matcher m = create_matcher("<td[^>]*>((?:(?!<td).)*?(?:mat|kitchen)(?:(?!<td).)*?)</td>", reply);
		string said = m.find() ? m.group(1).replace_string("<br>", " ").to_string() : reply;
		said = create_matcher("<[^>]*>", said).replace_all("");
		as_warn("Using the sushi-rolling mat didn't install it. KoL said: " + said.substring(0, min(300, length(said))));
		as_warn("Carrying on without the mat; tell the autosea author what KoL said.");
	}
	return true;
}

boolean as_helmetTried = false;

// Another breathing hat makes the aerated diving helmet redundant: the Mer-kin masks have the same stats.
boolean as_haveBreathingHat()
{
	foreach it in $items[Mer-kin gladiator mask, Mer-kin scholar mask, crappy Mer-kin mask]
	{
		if(available_amount(it) > 0)
		{
			return true;
		}
	}
	return false;
}

// Rusty diving helmet: craft it from parts if they're all held, else buy whichever is cheaper,
// the helmet or the missing parts (rusty rivets are the expensive bit).
boolean as_getRustyHelmet()
{
	if(available_amount($item[rusty diving helmet]) > 0)
	{
		return as_fetch(1, $item[rusty diving helmet]);
	}
	int missingRivets = max(0, 8 - available_amount($item[rusty rivet]));
	int partsCost = missingRivets * mall_price($item[rusty rivet])
		+ (available_amount($item[rusty porthole]) > 0 ? 0 : mall_price($item[rusty porthole]))
		+ (available_amount($item[rusty broken diving helmet]) > 0 ? 0 : mall_price($item[rusty broken diving helmet]));
	if(partsCost <= mall_price($item[rusty diving helmet]))
	{
		if(as_acquire(8, $item[rusty rivet]) && as_acquire(1, $item[rusty porthole]) && as_acquire(1, $item[rusty broken diving helmet]))
		{
			as_info("Assembling a rusty diving helmet from parts.");
			create(1, $item[rusty diving helmet]);
		}
		return item_amount($item[rusty diving helmet]) > 0;
	}
	return as_acquire(1, $item[rusty diving helmet]);
}

boolean as_helmet()
{
	if(as_helmetTried || available_amount($item[aerated diving helmet]) > 0)
	{
		return false;
	}
	//"true" (default): only when you have no other breathing hat; "force": always; "false": never
	string want = as_setting("helmet", "true");
	if(want == "false" || (want != "force" && as_haveBreathingHat()))
	{
		return false;
	}
	if(!as_fetch(1, $item[bubblin' stone]))
	{
		return false;	//comes from Big Brother on his first visit
	}
	as_helmetTried = true;	//one attempt per run, so a missing purchase doesn't repeat every turn
	if(!as_getRustyHelmet())
	{
		return false;
	}
	as_info("Making an aerated diving helmet.");
	create(1, $item[aerated diving helmet]);
	return true;
}

// The pearl zones other than the Briniest Deepests and Grandpa's: Big Brother's maps, 50 sand dollars each (about
// 15,000 Meat at the mall's 300 a sand dollar), bought once for good (mapTo...Purchased stays across ascensions). Each
// opens a pearl a day, 11,037 Meat at autosell. grimwiz owns all four; autogrim none (user, 2026-12-01: "autogrim will
// be doing a normal autosea, which i expect needs to buy the maps because they're not already bought"). A map whose
// zone is already open (Grandpa's, by class) isn't bought. In the quest route it comes after Grandpa, once the Outpost
// (and its clover drawer) is open. Tried once a session if the buy fails; short of sand dollars, tried again as they come in.
boolean as_pearlMapsTried = false;
boolean as_pearlMapsWaiting = false;	//said once this session that the sand dollars are short

string[item] AS_PEARL_MAPS = {
	$item[map to Anemone Mine] : "mapToAnemoneMinePurchased",
	$item[map to the Marinara Trench] : "mapToTheMarinaraTrenchPurchased",
	$item[map to the Dive Bar] : "mapToTheDiveBarPurchased",
	$item[map to Madness Reef] : "mapToMadnessReefPurchased"
};
location[item] AS_PEARL_MAP_ZONES = {
	$item[map to Anemone Mine] : $location[Anemone Mine],
	$item[map to the Marinara Trench] : $location[The Marinara Trench],
	$item[map to the Dive Bar] : $location[The Dive Bar],
	$item[map to Madness Reef] : $location[Madness Reef]
};

// the next pearl map to buy: not bought yet and its zone not already open
item as_pendingPearlMap()
{
	foreach map, zone in AS_PEARL_MAP_ZONES
	{
		if(!get_property(AS_PEARL_MAPS[map]).to_boolean() && !can_adventure(zone))
		{
			return map;
		}
	}
	return $item[none];
}

// A pearl map waits on sand dollars from drops (today's clovers spent): farming brings them once today's pearls are
// done (user, 2026-12-18: "after pearls, it should be able to farm dollars"; as_farmLadder).
boolean as_sandDollarsWanted()
{
	return !as_pearlMapsTried && get_property("bigBrotherRescued").to_boolean() && as_setting("farmPearls", "true").to_boolean()
		&& as_pendingPearlMap() != $item[none] && item_amount($item[sand dollar]) < 50;
}

boolean as_pearlMaps()
{
	if(as_pearlMapsTried || !get_property("bigBrotherRescued").to_boolean() || !as_setting("farmPearls", "true").to_boolean())
	{
		return false;
	}
	item map = as_pendingPearlMap();
	if(map == $item[none])
	{
		as_pearlMapsTried = true;
		return false;
	}
	//with the Outpost open, sand dollars come from drops and clovers, the Hermit's then held ones (as_cloverSandDollars): when
	//today's are spent the map waits for drops (farmed after the pearls) rather than buying sand dollars from the mall,
	//and is bought as soon as there are 50
	as_cloverSandDollars(50);
	if(item_amount($item[sand dollar]) < 50 && can_adventure($location[The Mer-Kin Outpost]))
	{
		if(!as_pearlMapsWaiting)
		{
			as_info("Not enough sand dollars for the " + map + " yet (" + item_amount($item[sand dollar]) + " of 50); farming them after today's pearls.");
		}
		as_pearlMapsWaiting = true;
		return false;
	}
	if(as_buyFromBigBrother(map, 50) && get_property(AS_PEARL_MAPS[map]).to_boolean())
	{
		return true;
	}
	as_pearlMapsTried = true;
	return false;
}

// Skate Park, ice route: Lutz gives 30 turns of Fishy a day
boolean as_skateParkChecked = false;

boolean as_skatePark()
{
	if(!as_wantSkatePark() || !get_property("bigBrotherRescued").to_boolean())
	{
		return false;
	}
	if(!get_property("mapToTheSkateParkPurchased").to_boolean())
	{
		return as_buyFromBigBrother($item[map to the Skate Park], 25);
	}
	if(!as_skateParkChecked)
	{
		visit_url("sea_skatepark.php");	//the only way to refresh skateParkStatus
		as_skateParkChecked = true;
	}
	if(get_property("skateParkStatus") != "war")
	{
		return false;	//already decided
	}
	//Picking Sides: side with the ice skates (and take a skate blade). Without this KoLmafia stops at the choice.
	autokol_override("choiceAdventure403", "1");
	if(available_amount($item[skate blade]) == 0)
	{
		as_acquire(1, $item[skate blade]);
	}
	string gear = available_amount($item[skate blade]) > 0 ? "+equip skate blade" : "";
	as_info("Fighting the roller skates out of the Skate Park.");
	//the roller skates' noncombats only happen with the blade in the main weapon slot
	as_mainWeapon = $item[skate blade];
	boolean acted = as_seaAdv($location[The Skate Park], gear + (gear == "" ? "" : ", ") + NC_HUNT);
	as_mainWeapon = $item[none];
	visit_url("sea_skatepark.php");
	return acted;
}

location as_grandpaZone()
{
	switch(my_class())
	{
		case $class[Seal Clubber]:
		case $class[Turtle Tamer]:
			return $location[Anemone Mine];
		case $class[Pastamancer]:
		case $class[Sauceror]:
			return $location[The Marinara Trench];
		case $class[Disco Bandit]:
		case $class[Accordion Thief]:
			return $location[The Dive Bar];
	}
	return $location[none];
}

boolean as_grandpa()
{
	int step = as_monkeeStep();
	if(step != 4 && step != 5)
	{
		return false;
	}
	if(step == 5)
	{
		as_info("Asking Grandpa about Grandma.");
		cli_execute("grandpa grandma");
		return true;
	}
	location zone = as_grandpaZone();
	if(zone == $location[none])
	{
		as_warn("autosea only knows Grandpa's zone for the six standard classes.");
		return false;
	}
	as_info("Looking for Grandpa in " + zone + ".");
	return as_seaAdv(zone, NC_HUNT);
}

boolean as_grandma()
{
	int step = as_monkeeStep();
	if(step < 6 || step > 8)
	{
		return false;
	}
	boolean haveNoteSet = item_amount($item[Grandma's Note]) > 0 && item_amount($item[Grandma's Fuchsia Yarn]) > 0 && item_amount($item[Grandma's Chartreuse Yarn]) > 0;
	if(step < 8 && haveNoteSet)
	{
		as_info("Showing Grandpa the note and yarn.");
		cli_execute("grandpa note");
		return true;
	}
	//KoLmafia marks the rescue by one sentence of its page and has missed it (autogrim 2026-12-17, 11 turns; grimwiz
	//2026-12-23, 17 turns), but it takes the used map off by the encounter's title. Step 8 comes with the map, so step 8
	//with no map means she's rescued, and the castle page, which lists her shop, moves KoLmafia to step 9.
	if(step == 8 && item_amount($item[Grandma's Map]) == 0)
	{
		as_info("Grandma's Map is used up, so she's rescued, but KoLmafia missed it. Checking the Sea Monkee castle.");
		autokol_saveResponses("grandma_rescue", "KoLmafia still has questS02Monkees at step8 with no Grandma's Map held");
		visit_url("monkeycastle.php");
		if(as_monkeeStep() > 8)
		{
			return true;
		}
		as_warn("The castle doesn't show Grandma; going on looking for her.");
	}
	as_info(step < 8 ? "Searching the Mer-Kin Outpost for Grandma's note and yarn." : "Following Grandma's Map in the Mer-Kin Outpost.");
	return as_seaAdv($location[The Mer-Kin Outpost], NC_HUNT);
}

// ---------------------------------------------------------------- the Abyss and the legendary seal-clubbing club
// A school of many is 20 monsters with 20,000 HP between them. The club's skills deal with it:
//   Club 'Em Back in Time:          free kill (no adventure used, no drops), 5 a day
//   Club 'Em Across the Battlefield: insta-kill (uses the turn, keeps drops), 5 a day
// Both count as won fights, so Mom's progress goes up as usual. Club 'Em Into Next Week is never used here:
// it would bring the school back as a wandering monster.

boolean as_haveClub()
{
	return available_amount($item[legendary seal-clubbing club]) > 0;
}

int as_clubKillsLeft()
{
	return max(0, 5 - get_property("_clubEmTimeUsed").to_int()) + max(0, 5 - get_property("_clubEmBattlefieldUsed").to_int());
}

// combat filter for adv1: club the school of many, leave every other fight to your own combat settings
string as_abyssFilter(int round, monster enemy, string text)
{
	if(enemy != $monster[school of many] || !have_equipped($item[legendary seal-clubbing club]))
	{
		return autokol_spellFilter(round, enemy, text);
	}
	if(get_property("_clubEmTimeUsed").to_int() < 5)
	{
		return "skill Club 'Em Back in Time";
	}
	if(get_property("_clubEmBattlefieldUsed").to_int() < 5)
	{
		return "skill Club 'Em Across the Battlefield";
	}
	return autokol_spellFilter(round, enemy, text);
}

// optional Abyss speed-ups: each adds 1 progress per won fight (40 fights without, 10 with all three)
string as_momGear()
{
	string gear = "+equip black glass";
	if(as_haveClub())
	{
		gear += ", +equip legendary seal-clubbing club";
	}
	if(available_amount($item[scale-mail underwear]) > 0 || as_acquire(1, $item[scale-mail underwear]))
	{
		gear += ", +equip scale-mail underwear";
	}
	if(have_skill($skill[Torso Awareness]) && (available_amount($item[shark jumper]) > 0 || as_acquire(1, $item[shark jumper])))
	{
		gear += ", +equip shark jumper";
	}
	return gear;
}

// Mom's daily food, Cereal Killer (+200 stats a fight, 50 turns; behind most big stat days) by default.
void as_farmDailies()
{
	if(as_monkeeStep() >= 999 && !get_property("_momFoodReceived").to_boolean() && as_setting("farmMomFood", "stats") != "none")
	{
		as_equipForSea("");	//Mom is underwater
		cli_execute("try; mom " + as_setting("farmMomFood", "stats"));
	}
}

boolean as_mom()
{
	int step = as_monkeeStep();
	if(step < 9 || step >= 999)
	{
		return false;
	}
	if(step == 9)
	{
		as_info("Telling Little Brother about Grandma.");
		visit_url("monkeycastle.php?who=1");
		return true;
	}
	if(step == 10)
	{
		as_info("Checking on Big Brother.");
		visit_url("monkeycastle.php?who=2");
		return true;
	}
	if(step == 11)
	{
		//costs 13 sand dollars, refunded straight away
		return as_buyFromBigBrother($item[black glass], 13);
	}
	//At 40/40 the rescue ("Yo' Mama So Possessed By Evil . . .") is the next Abyss turn, not done (2026-12-23: grimwiz's
	//quest stopped at 40/40). KoLmafia can miss that page too (2026-12-17, autogrim: 10 more Abyss turns after it), so the
	//castle page, which lists Mom only once she's rescued, is read before each turn there; it marks the quest finished.
	boolean rescueNext = get_property("momSeaMonkeeProgress").to_int() >= 40;
	if(rescueNext)
	{
		visit_url("monkeycastle.php");
		if(as_monkeeStep() >= 999)
		{
			as_info("The castle shows Mom is rescued, but KoLmafia missed it.");
			autokol_saveResponses("mom_rescue", "KoLmafia still had questS02Monkees at step12 with Mom in the castle");
			return true;
		}
	}
	if(have_effect($effect[Jelly Combed]) == 0 && as_acquire(1, $item[comb jelly]))
	{
		use(1, $item[comb jelly]);
	}
	//with the club, pace the Abyss over several days: stop once today's club kills are spent,
	//rather than meet a school of many without them (the rescue itself isn't a fight)
	if(!rescueNext && as_haveClub() && as_setting("abyssPace", "true").to_boolean() && as_clubKillsLeft() == 0)
	{
		as_info("Out of club kills for today. Mom is at " + get_property("momSeaMonkeeProgress") + "/40; run autosea again tomorrow.");
		return false;
	}
	as_info("Fighting through the Caliginous Abyss for Mom (" + get_property("momSeaMonkeeProgress")
		+ "/40). The school of many and Peanut are left out of the danger check: those fights are taken and may be lost.");
	//The school of many and Peanut are accepted losses (autokol_acceptedLosses, autokol_common.ash): Mom's progress comes
	//from the fights won, and the danger check had only ever postponed these two. A lost fight leaves 0 HP, and with
	//KoLmafia's HP recovery off (as_takeOverSettings) it ends the whole run inside adv1 ("Insufficient health to
	//continue", three times on 2026-12-28). So for this turn its recovery is on for that one case: it acts only at 0 HP
	//and only to get off 0, which lets the run go on. The real heal is unchanged: as_recover brings HP to 90% of the
	//maximum before every fight, the next Abyss one included (user, 2026-12-28: "it should heal").
	string hpAuto = get_property("hpAutoRecovery");
	string hpTarget = get_property("hpAutoRecoveryTarget");
	set_property("hpAutoRecovery", "0.0");
	set_property("hpAutoRecoveryTarget", "0.0");
	try
	{
		return as_seaAdv($location[The Caliginous Abyss], as_momGear(), "as_abyssFilter");
	}
	finally
	{
		set_property("hpAutoRecovery", hpAuto);
		set_property("hpAutoRecoveryTarget", hpTarget);
	}
}

// Grandpa's stories unlock monster drops that otherwise never drop. They persist across ascensions,
// so this only asks the ones not yet heard. Trophyfish is left out: it adds a very dangerous boss.
boolean[string] as_grandpaAsked;

boolean as_grandpaTopics()
{
	if(as_monkeeStep() < 5 || !as_setting("grandpaTopics", "true").to_boolean())
	{
		return false;
	}
	string[string] topics = {
		"grandpaUnlockedFishyWand": "wizardfish;avius ticklium",
		"grandpaUnlockedEelSauce": "eel",
		"grandpaUnlockedWaterPoloCap": "neptune flytrap",
		"grandpaUnlockedSeaRadish": "octopus",
		"grandpaUnlockedGlowingSyringe": "diver",
		"grandpaUnlockedJellyfishGel": "reef",
		"grandpaUnlockedWaterPoloMitt": "belle",
		"grandpaUnlockedHalibut": "fisherfish",
		"grandpaUnlockedMarineAquamarine": "mine",
		"grandpaUnlockedMidgetClownfish": "clownfish",
		"grandpaUnlockedHairOfTheFish": "lounge lizardfish",
		"grandpaUnlockedBlankPrescriptionSheet": "nurse shark",
		"grandpaUnlockedHeavilyInvestedInPunFutures": "scales",
		"grandpaUnlockedGroupieSpangles": "groupie"
	};
	foreach prop, words in topics
	{
		if(get_property(prop).to_boolean() || (as_grandpaAsked contains prop))
		{
			continue;
		}
		as_grandpaAsked[prop] = true;
		foreach i, topic in words.split_string(";")
		{
			as_info("Asking Grandpa about " + topic + ".");
			cli_execute("grandpa " + topic);
		}
		return true;
	}
	return false;
}

// the Midget Clownfish (an underwater familiar) only drops at 1% after Grandpa's clownfish story; buying the hatchling is practical
boolean as_clownfishTried = false;

boolean as_clownfish()
{
	if(as_clownfishTried || have_familiar($familiar[Midget Clownfish]) || !as_setting("clownfish", "true").to_boolean())
	{
		return false;
	}
	as_clownfishTried = true;
	if(!as_acquire(1, $item[midget clownfish]))
	{
		return false;
	}
	as_info("Hatching the midget clownfish.");
	use(1, $item[midget clownfish]);
	return true;
}

// ---------------------------------------------------------------- the seahorse
// Chain: Mer-kin lockkey (Outpost burglar/raider/healer drop) -> "Into the Outpost" noncombat -> Mer-kin stashbox
// -> Mer-kin trailmap -> Intense Currents -> "grandpa currents" opens the Coral Corral. Meanwhile throw a sea lasso
// in underwater fights until expert (lassoTrainingCount 20; sea chaps make each throw count double). In the Corral,
// ring 3 sea cowbells at the wild seahorse, then lasso it: taming costs no adventure.

boolean as_wantSeahorse()
{
	return get_property("seahorseName") == "" && as_monkeeStep() >= 999 && as_setting("seahorse", "true").to_boolean();
}

boolean as_lassoExpert()
{
	return get_property("lassoTrainingCount").to_int() >= 20;
}

int as_cowbellsThisFight = 0;
boolean as_lassoThrownThisFight = false;
string as_seahorseFight = "";

// combat filter for the seahorse chain: tame the seahorse, otherwise practise with a lasso once per fight.
// Each item is used singly (", none"): with Ambidextrous Funkslinging KoLmafia otherwise throws two of an item you
// hold two of, and only one lasso throw a fight counts. The filter's round number also isn't a reliable "first
// action" test (run 101's practice threw a pair in round 1 and another pair in round 2), so a new fight is spotted
// by _lastCombatStarted instead.
string as_seahorseFilter(int round, monster enemy, string text)
{
	if(get_property("_lastCombatStarted") != as_seahorseFight)
	{
		as_seahorseFight = get_property("_lastCombatStarted");
		as_cowbellsThisFight = 0;
		as_lassoThrownThisFight = false;
	}
	if(enemy == $monster[wild seahorse])
	{
		if(!as_lassoExpert() || item_amount($item[sea lasso]) == 0)
		{
			return "runaway";	//it's immune to damage; come back once the lasso is expert
		}
		if(as_cowbellsThisFight < 3 && item_amount($item[sea cowbell]) > 0)
		{
			as_cowbellsThisFight += 1;
			return "item sea cowbell, none";
		}
		return "item sea lasso, none";
	}
	if(!as_lassoThrownThisFight && !as_lassoExpert() && item_amount($item[sea lasso]) > 0)
	{
		as_lassoThrownThisFight = true;
		return "item sea lasso, none";
	}
	return "";
}

// breathing that doesn't need the hat slot: an effect that's already running (never bought or used for this),
// or non-hat breathing gear you own
boolean as_breathingWithoutHat()
{
	foreach eff in $effects[Driving Waterproofly, Hyperoxygenated Blood, Mer-kinny Flavor, Oxygenated Blood, Pneumatic, Pumped Stomach, Really Deep Breath]
	{
		if(have_effect(eff) > 0)
		{
			return true;
		}
	}
	foreach it in $items[old SCUBA tank, makeshift SCUBA gear, Elf Guard SCUBA tank]
	{
		if(available_amount(it) > 0 && can_equip(it))
		{
			return true;
		}
	}
	return false;
}

string as_seahorseGear()
{
	if(as_lassoExpert())
	{
		return "";
	}
	//sea chaps and the sea cowboy hat each add a point per lasso throw. The hat takes the breathing hat slot,
	//so it's only worn when breathing is already covered some other way.
	string gear = available_amount($item[sea chaps]) > 0 ? "+equip sea chaps" : "";
	//tempura air (Pumped Stomach: 20 turns of breathing, no organ, untradeable) frees the hat slot for the
	//whole of lasso practice. Only air you already own: batter sells for far more than it saves.
	if(available_amount($item[sea cowboy hat]) > 0 && !as_breathingWithoutHat() && as_setting("useTempuraAir", "true").to_boolean()
		&& as_fetch(1, $item[tempura air]))
	{
		as_info("Using a tempura air so the sea cowboy hat can join lasso practice.");
		use(1, $item[tempura air]);
	}
	if(available_amount($item[sea cowboy hat]) > 0 && as_breathingWithoutHat())
	{
		gear += (gear == "" ? "" : ", ") + "+equip sea cowboy hat";
	}
	return gear;
}

boolean as_seahorse()
{
	if(!as_wantSeahorse())
	{
		return false;
	}
	//Coral Corral open: tame the seahorse once the lasso is expert
	if(get_property("corralUnlocked").to_boolean())
	{
		if(!as_lassoExpert())
		{
			//each practice fight uses up a lasso: without one the fight trains nothing (run 101 fought 196 such turns)
			if(!as_need(1, $item[sea lasso], "lasso practice"))
			{
				return false;
			}
			as_info("Practising with the sea lasso (" + get_property("lassoTrainingCount") + "/20) in the Briny Deeps.");
			return as_seaAdv($location[The Briny Deeps], as_seahorseGear(), "as_seahorseFilter");
		}
		if(!as_need(3, $item[sea cowbell], "taming the seahorse") || !as_need(1, $item[sea lasso], "taming the seahorse"))
		{
			return false;
		}
		as_info("Looking for the wild seahorse in the Coral Corral.");
		return as_seaAdv($location[The Coral Corral], "", "as_seahorseFilter");
	}
	if(get_property("intenseCurrents").to_boolean())
	{
		as_info("Asking Grandpa about the currents to open the Coral Corral.");
		cli_execute("grandpa currents");
		return true;
	}
	if(as_fetch(1, $item[Mer-kin trailmap]))
	{
		as_info("Following the Mer-kin trailmap to the Intense Currents.");
		use(1, $item[Mer-kin trailmap]);
		return true;
	}
	if(as_fetch(1, $item[Mer-kin stashbox]))
	{
		as_info("Opening the Mer-kin stashbox.");
		use(1, $item[Mer-kin stashbox]);
		return true;
	}
	//the Outpost: fight for the lockkey, then hunt the "Into the Outpost" noncombat for the stashbox
	if(item_amount($item[Mer-kin lockkey]) > 0)
	{
		as_info("Looking for the Mer-kin stashbox in the Outpost (lockkey from " + get_property("merkinLockkeyMonster") + ").");
		return as_seaAdv($location[The Mer-Kin Outpost], NC_HUNT + (as_seahorseGear() == "" ? "" : ", " + as_seahorseGear()), "as_seahorseFilter");
	}
	as_info("Fighting in the Mer-Kin Outpost for a Mer-kin lockkey (lasso practice " + get_property("lassoTrainingCount") + "/20).");
	as_dropWanted = true;	//the lockkey is a drop
	try
	{
		return as_seaAdv($location[The Mer-Kin Outpost], as_seahorseGear(), "as_seahorseFilter");
	}
	finally
	{
		as_dropWanted = false;
	}
}

// this class's Temple reward on the Scholar route (Yog-Urt)
// this class's piece from Shub-Jigguwatt (wiki: You Beat Shub to a Stub, Bub)
item as_violenceItem()
{
	switch(my_class())
	{
		case $class[Seal Clubber]: return $item[Ass-Stompers of Violence];
		case $class[Turtle Tamer]: return $item[Brand of Violence];
		case $class[Pastamancer]: return $item[Novelty Belt Buckle of Violence];
		case $class[Sauceror]: return $item[Lens of Violence];
		case $class[Disco Bandit]: return $item[Pigsticker of Violence];
		case $class[Accordion Thief]: return $item[Jodhpurs of Violence];
	}
	return $item[none];
}

item as_hatredItem()
{
	switch(my_class())
	{
		case $class[Seal Clubber]: return $item[Cold Stone of Hatred];
		case $class[Turtle Tamer]: return $item[Girdle of Hatred];
		case $class[Pastamancer]: return $item[Staff of Simmering Hatred];
		case $class[Sauceror]: return $item[Pantaloons of Hatred];
		case $class[Disco Bandit]: return $item[Fuzzy Slippers of Hatred];
		case $class[Accordion Thief]: return $item[Lens of Hatred];
	}
	return $item[none];
}

// ---------------------------------------------------------------- engine hooks

string[int] AS_TASKS;
AS_TASKS[0] = "as_dietTask";
AS_TASKS[1] = "as_oldMan";
AS_TASKS[2] = "as_sushiMat";
AS_TASKS[3] = "as_clownfish";
AS_TASKS[4] = "as_littleBrother";
AS_TASKS[5] = "as_bigBrother";
AS_TASKS[6] = "as_fishyPipe";
AS_TASKS[7] = "as_helmet";
AS_TASKS[8] = "as_skatePark";
AS_TASKS[9] = "as_grandpa";
AS_TASKS[10] = "as_pearlMaps";
AS_TASKS[11] = "as_grandpaTopics";
AS_TASKS[12] = "as_grandma";
AS_TASKS[13] = "as_mom";
AS_TASKS[14] = "as_pearlsAfterMom";	//defined in farm.ash
AS_TASKS[15] = "as_seahorse";
AS_TASKS[16] = "as_schoolGear";		//defined in deepcity.ash
AS_TASKS[17] = "as_merkinVocab";
AS_TASKS[18] = "as_workteaClue";
AS_TASKS[19] = "as_merkinLibrary";
AS_TASKS[20] = "as_readDreadscroll";
AS_TASKS[21] = "as_yogUrt";
AS_TASKS[22] = "as_gladiatorGear";
AS_TASKS[23] = "as_colosseum";
AS_TASKS[24] = "as_shub";
AS_TASKS[25] = "as_dadSeaMonkee";	//defined in dad.ash

string[int] as_taskOrder()
{
	return AS_TASKS;
}

// How far the quest goes (user, 2026-12-12: "sea quest can finish when the boot can be handed in, levelling makes going
// to mom worthwhile, but to continue should only happen when questing for a needed item"; Mom "when using autosea with
// no farm argument"). autosea farm stops at the boot (Big Brother, whose shop also sells the pearl zones' maps), plain
// autosea at Mom. Past the stop a task runs only while the route leads to an item the account doesn't own: this class's
// Hatred piece (Yog-Urt), its Violence piece (Shub-Jigguwatt) or the Pocket Square of Loathing (Dad). Dad's Instant Karma alone isn't worth his turns: run
// 108 took about 170 sea turns from Mom to Dad, 0.06 Karma a turn against about 0.17 for ascending.
// Plain autosea's stop takes in the task after Mom, the day's pearls (as_pearlsAfterMom, farm.ash; user, 2026-12-28: "I'd
// like the default autosea do the pearls after opening the mum and getting the xp buff").
string as_questStop = "as_pearlsAfterMom";

string as_questStopName()
{
	return as_questStop == "as_fishyPipe" ? "the boot" : as_questStop == "as_sushiMat" ? "the Sea's opening" : "Mom";
}

// Whether a pearl zone waits on a map that only Big Brother's shop sells (not bought, its zone not open, and Big Brother
// not freed yet): the one quest step pearl farming itself needs.
boolean as_pearlsNeedBigBrother()
{
	return !get_property("bigBrotherRescued").to_boolean() && as_pendingPearlMap() != $item[none];
}

boolean as_questItemWanted()
{
	return as_wantScholar() || as_wantGladiator() || as_dadWanted();
}

string as_stateSignature()
{
	string sig = my_adventures() + "|" + my_fullness() + "|" + my_inebriety() + "|" + my_spleen_use() + "|";
	foreach prop in $strings[questS01OldGuy, questS02Monkees, bigBrotherRescued, dampOldBootPurchased, hasSushiMat, mapToTheSkateParkPurchased, skateParkStatus, momSeaMonkeeProgress, intenseCurrents, corralUnlocked, seahorseName, lassoTrainingCount, merkinVocabularyMastery, merkinElementaryTeacherUnlock, dreadScroll1, dreadScroll2, dreadScroll3, dreadScroll4, dreadScroll5, dreadScroll6, dreadScroll7, dreadScroll8, merkinCatalogChoices, merkinQuestPath, isMerkinHighPriest, yogUrtDefeated, dreadScrollGuesses, lastColosseumRoundWon, isMerkinGladiatorChampion, shubJigguwattDefeated, gladiatorBallMovesKnown, gladiatorNetMovesKnown, gladiatorBladeMovesKnown]
	{
		sig += get_property(prop) + "|";
	}
	foreach it in $items[sand dollar, wriggling flytrap pellet, bubblin' stone, rusty diving helmet, aerated diving helmet, damp old boot, fishy pipe, das boot, sushi-rolling mat, skate blade, Grandma's Note, Grandma's Fuchsia Yarn, Grandma's Chartreuse Yarn, Grandma's Map, black glass, scale-mail underwear, shark jumper, comb jelly, Mer-kin lockkey, Mer-kin stashbox, Mer-kin trailmap, Mer-kin facecowl, Mer-kin waistrope, Mer-kin cheatsheet, Mer-kin wordquiz, Mer-kin worktea, Mer-kin dreadscroll, Mer-kin healscroll, Mer-kin killscroll, Mer-kin headguard, Mer-kin thighguard, Mer-kin dodgeball, Mer-kin dragnet, Mer-kin switchblade, crappy Mer-kin mask, crappy Mer-kin tailpiece, Mer-kin gladiator mask, Mer-kin gladiator tailpiece]
	{
		sig += available_amount(it) + "|";
	}
	return sig;
}

// ---------------------------------------------------------------- Nash Crosby's Still
// Accordion Thieves and Disco Bandits get 10 uses a day of the still in their guild, each turning an NPC-store
// ingredient into a better one. In aftercore anything it makes can be bought or sold at mall price, so making
// something to use yourself and making it to sell are worth the same: it makes whatever gains most over its
// ingredient and lists it in your store a little under the mall price (autosea_stillSell). Ingredients come from
// NPC stores only (not Ooze-O's sewage schnapps), so little meat is at stake. Run 101 left 30 uses unused in aftercore.
// In a run, where the mall is closed, autoscend's bedtime makes what the run itself uses (tonic water for MP, booze).
boolean[item] AS_STILL_PRODUCTS = $items[bottle of Calcutta Emerald, bottle of Definit, bottle of Domesticated Turkey,
	bottle of Jorge Sinsonte, bottle of Lieutenant Freeman, bottle of Pete's Sake, boxed champagne, cocktail onion, kiwi,
	kumquat, raspberry, tangerine, tonic water];

item as_stillInput(item product)
{
	foreach it in get_ingredients(product)
	{
		return it;
	}
	return $item[none];
}

void as_useStill()
{
	if(stills_available() <= 0 || !guild_store_available() || !($classes[Accordion Thief, Disco Bandit] contains my_class())
		|| !as_buyingAllowed() || !as_setting("useStill", "true").to_boolean())
	{
		return;
	}
	item best = $item[none];
	int bestGain = 0;
	foreach product in AS_STILL_PRODUCTS
	{
		int cost = npc_price(as_stillInput(product));
		int gain = mall_price(product) - cost;
		if(cost > 0 && gain > bestGain)
		{
			best = product;
			bestGain = gain;
		}
	}
	if(best == $item[none])
	{
		as_debug("Nash Crosby's Still: nothing it makes sells for more than its ingredient.");
		return;
	}
	item input = as_stillInput(best);
	int uses = stills_available();
	int before = item_amount(best);
	if(!retrieve_item(uses, input))
	{
		as_warn("Couldn't get " + uses + " " + input + " for Nash Crosby's Still.");
		return;
	}
	create(uses, best);
	int made = item_amount(best) - before;
	as_info("Nash Crosby's Still: made " + made + " " + best + " from " + input + " (about " + bestGain + " meat each over the ingredient).");
	if(made > 0 && as_setting("stillSell", "true").to_boolean())
	{
		int price = max(npc_price(input) + 1, floor(mall_price(best) * 0.97));
		if(put_shop(price, 0, made, best))
		{
			as_info("Listed " + made + " " + best + " in your store at " + price + " each (autosea_stillSell).");
		}
	}
}

// ---------------------------------------------------------------- sea skills
// Every permable skill the sea teaches: one per class from Grandpa's rescue, and Deep Dark Visions from the
// Mer-kin darkbook (a 1% drop from Mer-kin researchers in the Library). A skill learned in one life only
// carries over once permed at Jermery's Permery in Valhalla (100 Karma).
string[skill] AS_SEA_SKILLS = {
	$skill[Harpoon!]: "Seal Clubber",
	$skill[Summon Leviatuga]: "Turtle Tamer",
	$skill[Tempuramancy]: "Pastamancer",
	$skill[Deep Saucery]: "Sauceror",
	$skill[Salacious Cocktailcrafting]: "Disco Bandit",
	$skill[Donho's Bubbly Ballad]: "Accordion Thief",
	$skill[Deep Dark Visions]: "darkbook"
};

// "permed", "hardcore permed", "known" (this life only), or "missing"
string as_skillState(skill sk)
{
	boolean[skill] permed = get_permed_skills();
	if(permed contains sk)
	{
		return permed[sk] ? "hardcore permed" : "permed";
	}
	return have_skill(sk) ? "known" : "missing";
}

void as_printSeaSkills()
{
	print("Sea skills:", "blue");
	foreach sk, how in AS_SEA_SKILLS
	{
		string state = as_skillState(sk);
		string next = "";
		if(state == "known")
		{
			next = " - perm it at Valhalla (100 Karma) or it's lost when you ascend";
		}
		else if(state == "missing" && how == "darkbook")
		{
			next = " - autosea collect Mer-kin darkbook (Mer-kin researchers, Mer-kin Library)";
		}
		else if(state == "missing" && how == my_class().to_string())
		{
			next = " - rescuing Grandpa this ascension teaches it (autosea does)";
		}
		else if(state == "missing")
		{
			next = " - rescue Grandpa as a " + how;
		}
		print("  [" + (state == "missing" ? " " : "x") + "] " + sk + " (" + state + ")" + next, state == "missing" ? "black" : "green");
	}
}

// "autosea collect skills": go after every sea skill this character can get now
void as_collectSeaSkills(int turns)
{
	as_printSeaSkills();
	if(as_skillState($skill[Deep Dark Visions]) == "missing")
	{
		as_collectCommand($item[Mer-kin darkbook], turns, 1);
	}
	foreach sk, how in AS_SEA_SKILLS
	{
		if(how == my_class().to_string() && !have_skill(sk))
		{
			as_info(sk + " comes from rescuing Grandpa as a " + how + ": run autosea (the quest route) to get there.");
		}
	}
}

void as_printStatus()
{
	void line(string name, boolean done)
	{
		print((done ? "  [x] " : "  [ ] ") + name, done ? "green" : "black");
	}
	int step = as_monkeeStep();
	print("autosea progress:", "blue");
	line("Old Man (Sea open)", as_questStep("questS01OldGuy") >= 0);
	line("Little Brother", step >= 1);
	line("Big Brother", get_property("bigBrotherRescued").to_boolean());
	line("Grandpa", step >= 5);
	line("Grandma", step >= 9);
	line("Mom", step >= 999);
	print("Helpers:", "blue");
	line("fishy pipe" + (get_property("_fishyPipeUsed").to_boolean() ? " (used today)" : ""), available_amount($item[fishy pipe]) > 0);
	line("sushi-rolling mat" + (!autokol_sushiMatInstalled() && available_amount($item[sushi-rolling mat]) > 0 ? " (owned, not installed yet)" : ""), autokol_sushiMatInstalled());
	line("aerated diving helmet", available_amount($item[aerated diving helmet]) > 0);
	line("Skate Park (" + get_property("skateParkStatus") + ")", get_property("skateParkStatus") == "ice");
	line("Midget Clownfish", have_familiar($familiar[Midget Clownfish]));
	line("Seahorse" + (get_property("seahorseName") != "" ? " (" + get_property("seahorseName") + ")"
		: " (Corral " + (get_property("corralUnlocked").to_boolean() ? "open" : "closed") + ", lasso " + get_property("lassoTrainingCount") + "/20)"),
		get_property("seahorseName") != "");
	if(get_property("seahorseName") != "")
	{
		print("Deepcity:", "blue");
		print("  Route: " + as_deepcityPath() + " (autosea_deepcityPath " + as_setting("deepcityPath", "auto") + ")", "black");
		line("Scholar's Vestments" + (have_outfit("Mer-kin Scholar's Vestments") ? "" : " (needs the facecowl/waistrope route)"),
			have_outfit("Mer-kin Scholar's Vestments"));
		if(as_deepcityPath() == "gladiator" || get_property("isMerkinGladiatorChampion").to_boolean())
		{
			string missing = "";
			foreach it in AS_GYM_ITEMS
			{
				missing += available_amount(it) > 0 || (it == $item[Mer-kin headguard] && available_amount($item[Mer-kin gladiator mask]) > 0)
					|| (it == $item[Mer-kin thighguard] && available_amount($item[Mer-kin gladiator tailpiece]) > 0) ? "" : (missing == "" ? "" : ", ") + it;
			}
			line("Gymnasium locker" + (missing == "" ? "" : " (missing " + missing + ")"), missing == "");
			line("Gladiatorial Gear", have_outfit("Mer-kin Gladiatorial Gear"));
			string moves = "";
			foreach w in AS_GLADIATOR_WEAPONS
			{
				moves += (moves == "" ? "" : ", ") + w.to_string().replace_string("Mer-kin ", "") + " " + as_gladiatorMoves(w) + "/3";
			}
			line("Gladiator moves (" + moves + ", from underwater critical hits)", as_gladiatorTrained());
			line("Colosseum (" + get_property("lastColosseumRoundWon") + "/15 rounds won)", get_property("isMerkinGladiatorChampion").to_boolean());
			line("Shub-Jigguwatt (" + as_violenceItem() + ")", get_property("shubJigguwattDefeated").to_boolean() || available_amount(as_violenceItem()) > 0);
		}
		line("Vocabulary " + get_property("merkinVocabularyMastery") + "% (cheatsheets " + available_amount($item[Mer-kin cheatsheet]) + ")",
			get_property("merkinVocabularyMastery").to_int() >= 100);
		line("Worktea clue", get_property("dreadScroll7").to_int() != 0);
		//reading the right answer uses the dreadscroll up
		line("Mer-kin dreadscroll", available_amount($item[Mer-kin dreadscroll]) > 0 || get_property("isMerkinHighPriest").to_boolean());
		string clues = "";
		for n from 1 to 8
		{
			clues += get_property("dreadScroll" + n).to_int() != 0 ? " " + n : "";
		}
		print("  Dreadscroll clues known:" + (clues == "" ? " none" : clues) + " (the Library gives 1, 2, 5, 6, 8)", "black");
		line("Mer-kin High Priest", get_property("isMerkinHighPriest").to_boolean());
		line("Yog-Urt (" + as_hatredItem() + ")", get_property("yogUrtDefeated").to_boolean() || available_amount(as_hatredItem()) > 0);
		line("Dad Sea Monkee (Pocket Square of Loathing, Instant Karma)" + (as_dadWanted() ? "" : ": not wanted, the Pocket Square is owned"),
			get_property("autosea_dadAscension").to_int() == my_ascensions() || !as_dadWanted());
	}
	as_printSeaSkills();
	print("Pearls found today:", "blue");
	foreach loc in AS_PEARL_ZONES
	{
		line(loc + " (" + as_pearlElement(loc) + ", resistance " + as_resistance(as_pearlElement(loc)) + ")", !as_pearlAvailable(loc));
	}
	print("Fishy: " + have_effect($effect[Fishy]) + " turns. Adventures: " + my_adventures() + ".", "blue");
	autokol_storeReport();	// pearls are sold through the store (autokol_sell.ash)
}
