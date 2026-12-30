// Unblemished pearls: five sea zones each give one pearl a day. Each won fight there adds
// clamp(floor(resistance / 3), 1, 6) sixtieths of progress, where resistance is your level in the zone's element,
// so 18 resistance means 10 fights per pearl instead of 30-60. Pearls sell for far more in the mall than autosell.

import <autosea/util.ash>

// the five pearl zones, in the order status lists them
boolean[location] AS_PEARL_ZONES = $locations[The Briniest Deepests, The Marinara Trench, Anemone Mine, Madness Reef, The Dive Bar];

element as_pearlElement(location loc)
{
	switch(loc)
	{
		case $location[The Briniest Deepests]: return $element[cold];
		case $location[The Marinara Trench]: return $element[hot];
		case $location[Anemone Mine]: return $element[spooky];
		case $location[Madness Reef]: return $element[stench];
		case $location[The Dive Bar]: return $element[sleaze];
	}
	return $element[none];
}

// KoLmafia's "found today" flag for the zone
string as_pearlProperty(location loc)
{
	switch(loc)
	{
		case $location[The Briniest Deepests]: return "_unblemishedPearlTheBriniestDeepests";
		case $location[The Marinara Trench]: return "_unblemishedPearlMarinaraTrench";
		case $location[Anemone Mine]: return "_unblemishedPearlAnemoneMine";
		case $location[Madness Reef]: return "_unblemishedPearlMadnessReef";
		case $location[The Dive Bar]: return "_unblemishedPearlDiveBar";
	}
	return "";
}

boolean as_pearlAvailable(location loc)
{
	string prop = as_pearlProperty(loc);
	return prop != "" && !get_property(prop).to_boolean();
}

// pearls found today, from KoLmafia's per-zone flags
int as_pearlsFoundToday()
{
	int found = 0;
	foreach loc in AS_PEARL_ZONES
	{
		if(!as_pearlAvailable(loc))
		{
			found += 1;
		}
	}
	return found;
}

int as_pearlTarget()
{
	//18 is where progress stops improving
	return as_setting("pearlResistance", "18").to_int();
}

int as_resistance(element el)
{
	return numeric_modifier(el.to_string() + " Resistance").to_int();
}

// progress per won fight, in sixtieths of a pearl
int as_pearlUnitsPerFight(location loc)
{
	return max(1, min(6, as_resistance(as_pearlElement(loc)) / 3));
}

// KoLmafia's running total of the progress shown after each fight (sums of rounded percentages, so approximate)
float as_pearlProgress(location loc)
{
	return get_property(as_pearlProperty(loc) + "Progress").to_float();
}

// won fights still needed for today's pearl at your current resistance
int as_pearlFightsLeft(location loc)
{
	if(!as_pearlAvailable(loc))
	{
		return 0;
	}
	float perFight = as_pearlUnitsPerFight(loc) * 100.0 / 60.0;
	return max(1, ceil((100.0 - as_pearlProgress(loc)) / perFight));
}

int as_pearlValue()
{
	//its autosell (11,037), not the mall's price (user, 2026-12-21: "pearls are mostly used to sell during an
	//ascention", "it sells mostly on autosell. price it as such")
	int value = as_setting("pearlValue", "0").to_int();
	return value > 0 ? value : autosell_price($item[unblemished pearl]);
}

// what the next fight in this zone is worth towards today's pearl. Grows as progress builds,
// because progress is lost at rollover: a half-finished pearl is worth nothing.
int as_pearlTurnValue(location loc)
{
	if(!as_pearlAvailable(loc))
	{
		return 0;
	}
	return as_pearlValue() / as_pearlFightsLeft(loc);
}

// ---------------------------------------------------------------- buff economics
// Every paid buff has a cost per turn: price / effect duration (owned items count at their mall price,
// since they could be sold). The total of all paid buffs running must stay below what a turn in the zone
// earns: its recorded meat per turn, plus the pearl's value per remaining fight while a pearl is in progress.

int as_zoneWorth(location loc)
{
	return as_turnValue(loc) + (as_pearlAvailable(loc) ? as_pearlTurnValue(loc) : 0);
}

// The turns a buff actually helps: its duration in adventures (a sea adventure without Fishy uses 2 turns),
// cut to the adventures left today and to `cap` when the benefit ends sooner (a resistance potion stops
// helping once the pearl drops), less any turns spent getting it.
int as_usefulTurns(int duration, int turnsToGet, int cap)
{
	int adventures = have_effect($effect[Fishy]) > 0 ? duration : duration / 2;
	int useful = min(adventures, my_adventures() - turnsToGet);
	if(cap > 0)
	{
		useful = min(useful, cap);
	}
	return max(0, useful);
}

// meat per useful turn: the price plus the turns spent getting it (each worth a turn in loc), over the turns it helps
int as_buffCost(int price, int turnsToGet, int duration, int cap, location loc)
{
	int useful = as_usefulTurns(duration, turnsToGet, cap);
	int total = price + turnsToGet * as_turnValue(loc);
	return useful > 0 ? total / useful : 999999;
}

// for a potion: owned items count at mall price (they could be sold); using one takes no turns
int as_costPerTurn(item it, location loc, int cap)
{
	int price = it.tradeable ? max(0, mall_price(it)) : 0;
	int duration = numeric_modifier(it, "Effect Duration").to_int();
	if(effect_modifier(it, "Effect") == $effect[Fishy] && have_effect($effect[Fishy]) == 0)
	{
		duration *= 2;	//Fishy itself makes every sea adventure a single turn
	}
	return as_buffCost(price, 0, duration, cap, loc);
}

int as_costPerTurn(item it, location loc)
{
	return as_costPerTurn(it, loc, 0);
}

// paid buffs autosea uses, and what their running effects cost per turn
item[int] AS_PAID_SOURCES;
AS_PAID_SOURCES[0] = $item[sea jelly];
AS_PAID_SOURCES[1] = $item[lustrous oyster egg];
AS_PAID_SOURCES[2] = $item[scroll of minor invulnerability];
AS_PAID_SOURCES[3] = $item[Ancient Protector Soda];
AS_PAID_SOURCES[4] = $item[pec oil];
AS_PAID_SOURCES[5] = $item[programmable turtle];
AS_PAID_SOURCES[6] = $item[Polysniff Perfume];
AS_PAID_SOURCES[7] = $item[bazookafish bubble gum];

int as_committedCost(location loc)
{
	int total = 0;
	foreach i, it in AS_PAID_SOURCES
	{
		effect eff = effect_modifier(it, "Effect");
		if(eff != $effect[none] && have_effect(eff) > 0)
		{
			total += as_costPerTurn(it, loc);
		}
	}
	if(have_effect($effect[Dances with Tweedles]) > 0)
	{
		total += get_property("_autosea_teaCostPerTurn").to_int();
	}
	return total;
}

// is one more paid buff (costing costPerTurn) worth it for adventuring in loc?
boolean as_worthBuff(int costPerTurn, location loc)
{
	int committed = as_committedCost(loc);
	int worth = as_zoneWorth(loc);
	if(committed + costPerTurn < worth)
	{
		return true;
	}
	as_debug("buff not worth it in " + loc + ": " + committed + " + " + costPerTurn + " per turn vs " + worth + " earned");
	return false;
}

// the gain hint for the zone's element resistance up to the useful cap: each 3 points add a sixtieth of a pearl to every
// won fight (clamp(floor(resistance / 3), 1, 6)), so a point is worth pearl value / 180 Meat a fight. autokol's gear
// value (autokol_gearStatement) counts it only on a won fight and at most 20 a point (user, 2026-12-21: "no resist
// weighting above 20"): at 383 a point it put a +2 hot resistance gun on autogrim over a +200% spell damage staff, and
// it lost the Marinara Trench fight. User, 2026-12-19: "the farming gear getting pearls should value resist".
string as_pearlGear(location loc)
{
	if(!as_pearlAvailable(loc))
	{
		return "";
	}
	float weight = as_pearlValue() / 180.0;
	// "3step": the gear value counts the resistance in whole steps of 3, as the pearl does (2026-12-29: priced a point
	// at a time, an outfit at 17 looked better than one at 15 and earned the same)
	return "gain " + to_string(weight, "%.1f") + " " + as_pearlElement(loc).to_string() + " resistance " + as_pearlTarget() + "max 3step";
}

// top up resistance with potions that use no stomach, liver or spleen: owned ones first, then cheap mall ones
void as_pearlTopUp(location loc)
{
	if(!as_pearlAvailable(loc))
	{
		return;
	}
	element el = as_pearlElement(loc);
	int maxPrice = as_setting("pearlBuffMaxPrice", "1000").to_int();

	boolean tryPotion(item it, effect eff, boolean mayBuy)
	{
		if(as_resistance(el) >= as_pearlTarget() || have_effect(eff) > 0)
		{
			return false;
		}
		//worth it only while all paid buffs together cost less than a fight here earns
		if(!as_worthBuff(as_costPerTurn(it, loc, as_pearlFightsLeft(loc)), loc))
		{
			return false;
		}
		if(item_amount(it) == 0)
		{
			if(!mayBuy || as_meatCritical() || !can_interact() || !as_setting("buy", "true").to_boolean() || mall_price(it) > maxPrice)
			{
				return false;
			}
			buy(1, it, maxPrice);
		}
		if(item_amount(it) == 0)
		{
			return false;
		}
		use(1, it);
		return have_effect(eff) > 0;
	}

	tryPotion($item[pec oil], $effect[Oiled-Up], false);
	tryPotion($item[programmable turtle], $effect[Spiro Gyro], false);
	if(el == $element[stench])
	{
		tryPotion($item[Polysniff Perfume], $effect[Neutered Nostrils], false);
	}
	tryPotion($item[scroll of minor invulnerability], $effect[Minor Invulnerability], true);
	tryPotion($item[Ancient Protector Soda], $effect[Ancient Protected], true);

	if(as_resistance(el) < as_pearlTarget())
	{
		as_debug(el + " resistance is " + as_resistance(el) + " (target " + as_pearlTarget() + ") for the " + loc + " pearl");
	}
}
