// autosea utilities: logging, settings, preference save/restore, the adventure wrapper.

// helpers shared with autokol and the other auto scripts (autokol's repo), such as the hoverboard's daily count
import <autokol/autokol_common.ash>
import <autokol/autokol_diet.ash>
import <autokol/autokol_sell.ash>
import <autokol/autokol_upgrade.ash>

// ---------------------------------------------------------------- logging

// messages and settings: autokol_common.ash's, with autosea's name
void as_info(string msg) { autokol_info("autosea", msg); }
void as_warn(string msg) { autokol_warn("autosea", msg); }
void as_debug(string msg) { autokol_debug("autosea", msg); }

// ---------------------------------------------------------------- settings
// All settings are ordinary KoLmafia properties, changed with "set autosea_<name> = <value>".

string as_setting(string name, string fallback) { return autokol_setting("autosea", name, fallback); }

// "autosea N": the turn to stop at (0: no limit). The day's logic runs as usual, a step at a time, and stops there
// without the end-of-day top-up or bedtime, so the rest of the day's adventures stay (user, 2026-11-20).
int as_turnLimit = 0;

boolean as_turnLimitReached()
{
	return as_turnLimit > 0 && my_turncount() >= as_turnLimit;
}

int as_advReserve()
{
	//adventures to leave unspent. None by default: as_haveAdventures already checks what the next one costs
	//(2 without Fishy), and adventures left at rollover carry over anyway.
	return max(0, as_setting("advReserve", "0").to_int());
}

string as_maximizeExtra()
{
	//your own extra maximizer terms (autosea_maximize), as needs for autokol's gear value (autokol_wearFor). Since
	//2026-12-21 survival and damage are priced by the fight model, not fixed weights here.
	//HELD BACK: empty by default. Whatever is saved here is priced and capped like autosea's own hunts when an outfit is
	//chosen (autokol_pricedHints, from autokol_wearFor), so an old setting can't outweigh the rest of the outfit: see
	//NC_HUNT below (user, 2026-12-29: "their historical settings won't use techniques developed later").
	return as_setting("maximize", "");
}

// an item that must sit in the main weapon slot (the skate blade does nothing in the off-hand; a gladiator weapon in training)
item as_mainWeapon = $item[none];

// the Mer-kin Gymnasium's weapons, whose moves counter the Colosseum's gladiators (as_gladiatorTrainee, tasks.ash)
boolean[item] AS_GLADIATOR_WEAPONS = $items[Mer-kin dragnet, Mer-kin switchblade, Mer-kin dodgeball];

void as_wieldMainWeapon()
{
	if(as_mainWeapon != $item[none] && equipped_item($slot[weapon]) != as_mainWeapon && available_amount(as_mainWeapon) > 0)
	{
		if(equipped_item($slot[off-hand]) == as_mainWeapon)
		{
			equip($slot[off-hand], $item[none]);
		}
		equip($slot[weapon], as_mainWeapon);
	}
}

// ---------------------------------------------------------------- preference save/restore
// Like autoscend, take over a few global settings for the run and put them back afterwards.

// items moved to the closet for the run (e.g. so a drop that needs them absent can happen); always put back
int[item] as_parked;

void as_parkInCloset(item it)
{
	int n = item_amount(it);
	if(n > 0)
	{
		put_closet(n, it);
		as_parked[it] += n;
	}
}

void as_restoreProperties()
{
	autokol_restoreOverrides();
	foreach it, n in as_parked
	{
		take_closet(min(n, closet_amount(it)), it);
	}
	clear(as_parked);
}

void as_takeOverSettings()
{
	//a third-party recovery script can loop forever before an adventure; use KoLmafia's built-in recovery.
	if(!get_property("autosea_keepRecoveryScript").to_boolean())
	{
		autokol_override("recoveryScript", "");
	}
	//never stop mid-run for a counter or an unexpected choice
	autokol_override("dontStopForCounters", "true");
	//autosea heals before every fight with the cheapest restorer (as_adv, autokol_recover). KoLmafia's own HP
	//recovery between fights got there first with whatever its list held (2026-12-20 on autogrim: Walrus casts and
	//juice bought at its 50% mark), so it is off while autosea runs and restored afterwards.
	autokol_override("hpAutoRecovery", "-0.05");
	//KoLmafia's recovery may otherwise sleep on the clan sofa or rest at the campground, which cost adventures
	//(one MP top-up cost 7 turns). Free rests are kept.
	foreach prop in $strings[hpAutoRecoveryItems, mpAutoRecoveryItems]
	{
		string kept = "";
		foreach i, option in get_property(prop).split_string(";")
		{
			if(option == "sleep on your clan sofa" || option == "rest at your campground" || option == "")
			{
				continue;
			}
			kept += (kept == "" ? "" : ";") + option;
		}
		if(kept != get_property(prop))
		{
			autokol_override(prop, kept);
		}
	}
	//sea noncombats are decided by autosea's choice script, which can check MP and daily limits.
	//It replaces your own choice script during the run (set autosea_useChoiceScript = false to keep yours).
	if(get_property("choiceAdventureScript") == "" || as_setting("useChoiceScript", "true").to_boolean())
	{
		autokol_override("choiceAdventureScript", "scripts/autosea/choice.ash");
	}
	//fallbacks if the choice script doesn't run: never stop for manual control on these
	foreach choice in $ints[304, 305, 309, 311]
	{
		if(get_property("choiceAdventure" + choice).to_int() == 0)
		{
			autokol_override("choiceAdventure" + choice, "2");
		}
	}
}

// ---------------------------------------------------------------- pending encounters
// If a fight or choice was left open (for example in the relay browser), KoL redirects every action to it,
// so item uses and adventures silently do nothing. Check before starting.

void as_clubInto(string page);

boolean as_clearPendingEncounter()
{
	string page = visit_url("main.php");
	if(current_round() > 0 || page.contains_text("fight.php") || page.contains_text("Combat!"))
	{
		as_warn("A fight was left open; finishing it with your combat settings.");
		run_combat();
		page = visit_url("main.php");
	}
	if(page.contains_text("whichchoice") || page.contains_text("choice.php"))
	{
		page = visit_url("choice.php");
		//sea choices autosea knows how to answer
		int answer = 0;
		switch(last_choice())
		{
			case 403:	//Picking Sides (Skate Park): the ice skates
				answer = 1;
				break;
			case 299:	//Down at the Hatch (the Wreck): open it only to free Big Brother
				answer = get_property("bigBrotherRescued").to_boolean() ? 2 : 1;
				break;
			case 713:	//You Brought Her To Her Kn-kn-kn-kn-knees, Knees: finish Yog-Urt off (the Pantaloons of Hatred)
				answer = 1;
				break;
			case 1589:	//Clubbed 'Em Into...: a roll at one zone monster's drops
				as_info("Finishing the open choice 1589 (Clubbed 'Em Into...).");
				as_clubInto(page);
				return true;
		}
		if(answer > 0)
		{
			as_info("Finishing the open choice " + last_choice() + " with option " + answer + ".");
			run_choice(answer);
			return true;
		}
		matcher title = create_matcher("<b>([^<]+)</b>", page);
		as_warn("KoL is waiting for you to finish a choice adventure" + (title.find() ? ": " + title.group(1) : "") + " (choice " + last_choice() + ").");
		foreach num, text in available_choice_options()
		{
			print("    option " + num + ": " + text);
		}
		as_warn("Finish it in the relay browser (or tell the autosea author which option to take), then run autosea again.");
		return false;
	}
	return true;
}

// ---------------------------------------------------------------- state

boolean as_isFishy()
{
	return have_effect($effect[Fishy]) > 0;
}

boolean as_canBreatheUnderwater()
{
	return boolean_modifier("Adventure Underwater");
}

boolean as_familiarCanBreatheUnderwater()
{
	return my_familiar() == $familiar[none] || boolean_modifier("Underwater Familiar");
}

boolean as_haveAdventures()
{
	//never overdrunk (on 2026-12-17 autogrim at 22/19 bought 900 Meat of MP to heal and then lost turn 2593 as
	//"Gutterbound"), and without Fishy an underwater adventure costs 2 (autokol_haveAdventures)
	return !as_turnLimitReached() && autokol_haveAdventures(as_advReserve(), true);
}

// ---------------------------------------------------------------- defensive buffs
// Your own buff skills that cut the damage you take or add HP or Moxie (Astral Shell, Reptilian Fortitude, the
// Saucespheres...), kept up all the time: a few MP a turn is cheap to restore, saves healing after fights, and
// the survival check counts them. Songs stay free for the farming buffs; skills costing anything but MP are skipped.
boolean as_isDefensiveEffect(effect eff)
{
	foreach m in $strings[Damage Absorption, Damage Reduction, Maximum HP, Moxie, Cold Resistance, Hot Resistance,
		Sleaze Resistance, Spooky Resistance, Stench Resistance]
	{
		if(numeric_modifier(eff, m) > 0)
		{
			return true;
		}
	}
	return false;
}

void as_maintainDefensiveBuffs()
{
	foreach sk in $skills[]
	{
		if(!have_skill(sk) || sk.combat || sk.song || (autokol_failedSkills contains sk))
		{
			continue;
		}
		effect eff = sk.to_effect();
		if(eff == $effect[none] || eff.song || have_effect(eff) > 0 || !as_isDefensiveEffect(eff))
		{
			continue;
		}
		if(adv_cost(sk) > 0 || hp_cost(sk) > 0 || soulsauce_cost(sk) > 0 || (sk.dailylimit > 0 && sk.timescast >= sk.dailylimit)
			|| (sk.expression && autokol_expressionActive()))
		{
			continue;
		}
		if(my_mp() < mp_cost(sk))
		{
			autokol_mpCheapest(mp_cost(sk));
		}
		if(my_mp() >= mp_cost(sk))
		{
			as_debug("defensive buff: " + sk);
			autokol_runBoost("cast 1 " + sk, sk);
		}
	}
}

// ---------------------------------------------------------------- gear and recovery

// The Old Man's old SCUBA tank (back slot): he sells it for 10,000 Meat, once, after the first visit (KoL wiki, An Old
// Man). Bought when nothing owned lets you breathe underwater (user, 2026-12-04: "add scuba buying code"): on autogrim
// autosea stopped at the Octopus's Garden with "Can't breathe underwater". KoLmafia has no command for it, so the form on
// his page that names the tank is sent. True when we have the tank now.
boolean as_buyScubaTank()
{
	item tank = $item[old SCUBA tank];
	if(available_amount(tank) > 0) return true;
	if(get_property("questS01OldGuy") == "unstarted" || my_meat() < 10000) return false;
	string page = visit_url("place.php?whichplace=sea_oldman&action=oldman_oldman");
	matcher form = create_matcher("(?s)<form([^>]*)>(.*?)</form>", page);
	string url = "";
	while(url == "" && form.find())
	{
		if(!form.group(2).to_lower_case().contains_text("tank")) continue;
		matcher act = create_matcher("action=\"?([^\" >]+)", form.group(1));
		url = act.find() ? act.group(1) : "choice.php";
		matcher field = create_matcher("<input[^>]*name=\"?([^\" >]+)\"?[^>]*value=\"?([^\" >]*)\"?", form.group(2));
		while(field.find()) url += (url.contains_text("?") ? "&" : "?") + field.group(1) + "=" + field.group(2);
	}
	if(url == "")
	{
		string text = create_matcher("\\s+", create_matcher("(?s)<script.*?</script>|<[^>]*>", page).replace_all(" ")).replace_all(" ");
		as_warn("The Old Man's page has no form for the SCUBA tank. It says: " + text.substring(0, min(300, length(text))));
		return false;
	}
	as_info("Buying the Old Man's old SCUBA tank (10,000 Meat) to breathe underwater.");
	visit_url(url);
	return available_amount(tank) > 0;
}

// What a task writes in its gear terms to hunt a zone's non-combats or its fights. They read like maximizer needs and
// are never passed on as such: as_equipForSea turns each into the zone's priced, capped gain (autokol_huntGain).
// HELD BACK (user, 2026-12-29: "the root problem might be the -25 combat. that seems unbalanced"): as a bare need,
// "-25combat" had a priority and no price or cap, and the gear value scaled it up to the whole rest of the statement.
// For The Mer-Kin Outpost's stashbox it reached -517 to -14,930 a point against 19.7 for Mysticality: autogrim dropped
// from 637 HP to 379, the Outpost was then too dangerous to enter, and the upgrade check bought a 239,999 Meat shirt for
// its -5. "prioritising one thing will make compramises that break the goal in different ways" (user, 2026-12-15).
string NC_HUNT = "-25combat";		//fewer combats; as_seaAdvOnce casts -combat boosts for it
string COMBAT_HUNT = "25combat";	//more combats; as_seaAdvOnce casts +combat boosts for it

boolean as_equipForSea(string extra)
{
	//a hunt goes on as the zone's priced, capped gain, never as the bare need (see NC_HUNT above); the non-combat one
	//first, since its marker holds the other's text
	extra = extra.replace_string(NC_HUNT, autokol_huntGain(my_location(), false));
	extra = extra.replace_string(COMBAT_HUNT, autokol_huntGain(my_location(), true));
	//a gladiator weapon left from training comes off with a fresh maximize once training no longer wants it
	item w = equipped_item($slot[weapon]);
	//The outfit on is kept only when it was chosen for this zone (autokol_lastGearLoc): a new zone gets its own (user,
	//2026-12-28: "when starting a new zone, maybe that time to choose equipment for the new zone"). Until then a plain
	//step kept whatever was on: at turn 1586 that day the flytrap step in An Octopus's Garden fought in the outfit chosen
	//for The Briniest Deepests (185 max HP), and an octopus gardener's first hit of 203 beat autogrim.
	if(as_canBreatheUnderwater() && as_familiarCanBreatheUnderwater() && extra == "" && autokol_lastGearLoc == my_location()
		&& (as_mainWeapon != $item[none] || !(AS_GLADIATOR_WEAPONS contains w)))
	{
		as_wieldMainWeapon();	//on top of the caller's gear (a farm outfit)
		return true;
	}
	//autokol's gear value (autokol_wearFor): survival and damage priced by the fight model, the caller's terms as hints
	//(user, 2026-12-21: "put this into a shared autokol function and remove the 11-ish specific tunings, replacing them
	//with hints given to the shared function"). Callers set_location the zone first.
	string expr = "sea";
	if(as_maximizeExtra() != "")
	{
		expr += ", " + as_maximizeExtra();
	}
	if(autokol_hoverboardTerm() != "")
	{
		expr += ", " + autokol_hoverboardTerm();	//done its 40 adventures today (autokol_common.ash)
	}
	if(extra != "")
	{
		expr += ", " + extra;
	}
	as_debug("gear hints " + expr);
	autokol_wearFor("autosea", my_location(), $monster[none], expr);
	if(!as_canBreatheUnderwater() && available_amount($item[old SCUBA tank]) == 0 && as_buyScubaTank())
	{
		autokol_wearFor("autosea", my_location(), $monster[none], expr + ", +equip old SCUBA tank");
	}
	as_wieldMainWeapon();
	if(as_canBreatheUnderwater() && !as_familiarCanBreatheUnderwater() && my_familiar() != $familiar[none])
	{
		as_warn("Your " + my_familiar() + " can't breathe underwater; adventuring without a familiar.");
		use_familiar($familiar[none]);
	}
	return as_canBreatheUnderwater() && as_familiarCanBreatheUnderwater();
}

boolean as_recover()
{
	//sea monsters can take most of your HP in one fight, so start every fight close to full (autokol_recover)
	autokol_recover(as_setting("hpThreshold", "0.9").to_float(), my_maxmp() > 60 ? 30 : 0, 100, false);
	return my_hp() > my_maxhp() * 0.5;
}

// Refuse zones where you'd likely be beaten up: each monster's damage per round on average (its hit times the chance it
// lands, with your current gear and buffs) times a typical fight length, against your maximum HP (autokol_zoneSafe).

// the last zone the survival check refused, so the quest loop can farm to get stronger
location as_lastUnsafeZone = $location[none];

// The quest's Meat floor, autosea_questMeatReserve (2,000). Quest purchases never go below it (as_acquire), and the
// quest stops for Meat farming as soon as Meat is under it, checked before every quest adventure, then farms Meat up to
// twice the reserve and carries on (user, 2026-12-16: "checking every 10 turns is too blunt, it ran out of meat instead
// of changing to meat farming"; on 2026-12-16 autogrim healed its way from 2,076 Meat to 3 on quest fights). Quests may
// lose Meat; the 2,000 kept pays for the Fishy and healing the farm needs to start.
boolean as_inQuest = false;		// on while the quest runs (as_questLoop)
boolean as_meatShort = false;	// a quest adventure was refused for Meat: the quest loop farms Meat
int as_meatShortTarget = 0;		// and the Meat a quest purchase needs on top of the reserve, when that was what was short
boolean as_cantHeal = false;	// as_adv found HP too low and couldn't restore it (no MP, no Meat)
// the caller knows the next adventure isn't a fight, so the danger check is skipped: Lucky! in the Mer-Kin Outpost is
// the "A Drawer of Chests" non-combat (user, 2026-12-17: "the danger check should not trigger on a clover turn"; on
// 2026-12-16 autogrim's two Hermit clovers were refused there and Lucky! went on Briniest Deepests fights)
boolean as_noFightTurn = false;
// the caller has planned this fight round by round against the one monster it sends (the Colosseum's spell and weapon
// plans, deepcity.ash), so the generic danger check and its defensive re-gearing stay out of it
boolean as_fightPlanned = false;

int as_questMeatReserve()
{
	return as_setting("questMeatReserve", "2000").to_int();
}

// Meat is critical under the reserve: no paid buffs and no components such as the Hermit's chewing gum (user,
// 2026-12-19: "buying buffs is forbidden when meat is critical ... it should not be buying components like clovers";
// autogrim spent 1,000 of its last 1,017 Meat on a DRINK ME and MP, then stopped on a clover it couldn't buy gum for)
boolean as_meatCritical()
{
	return my_meat() < as_questMeatReserve();
}

// turns the quest must wait (e.g. Deep-Tainted Mind before a dreadscroll re-read); the quest loop farms them
int as_waitTurns = 0;

// the hardest-hitting monster in the zone and its damage per round on average (its hit times the chance it lands against
// your Moxie, autokol_expectedHit), with current gear and buffs
monster as_worstMonster;
int as_worstDamage(location loc)
{
	int worst = autokol_worstHit(loc, true, false);
	as_worstMonster = autokol_worstMonster;
	return worst;
}

// the one monster a zone will send next, when that's known (the Colosseum fights its gladiators in order); none = every
// monster that can appear
monster as_dangerMonster = $monster[none];

// the survival check without any reporting
boolean as_zoneSafeQuiet(location loc)
{
	if(as_setting("ignoreDanger", "false").to_boolean())
	{
		return true;
	}
	return !autokol_tooDangerous(loc, as_dangerMonster, as_setting("dangerRounds", "4").to_int(), 0.9, true, false);
}

// autokol's upgrade check (autokol_upgradeFor: its budget and rules), scoring gear by what autosea wears, with needs on
// top: on 2026-12-20 autogrim had 541,910 Meat and skipped the Mer-kin Library as too dangerous on every try, while
// nothing bought the Moxie, HP or damage reduction the skip asked for. At most once every 10 turns, as autokol's own.
int as_lastUpgradeTurn = -999;
boolean as_firstUpgradeDone = false;	// the run's first check, made when the first outfit is chosen (as_advGo)

void as_upgradeCheck(string needs, string why)
{
	if(my_turncount() - as_lastUpgradeTurn < 10 || as_meatCritical())
	{
		return;
	}
	//Scored by the statement the outfit on now was chosen by (autokol_wearFor's, for this zone, its hints and its attack
	//mode), so what is acquired is what the wear step wears (user, 2026-12-28: "its about the mismatch between what is
	//acquired and what is worn"). Until then the check built a statement of its own, at the start of the run, for the zone
	//left over from the last session and without the caller's terms (pearl gear, farm profile): on 2026-12-28 autogrim
	//got a Staff of the Cozy Fish (35,498 Meat) and a papier-masque (13,321) that way and wore neither in the Briniest
	//Deepests. Before an outfit has been chosen for this zone there is nothing to score by, and nothing is acquired.
	if(autokol_lastGearStmt == "" || autokol_lastGearLoc != my_location())
	{
		return;
	}
	as_lastUpgradeTurn = my_turncount();
	as_info("Running autokol's upgrade check (" + why + ").");
	autokol_upgradeFor(autokol_lastGearStmt, needs);
	clear(autokol_gearChosen);	//the outfit is chosen again, with what the check got
}

boolean as_zoneIsSafe(location loc)
{
	if(as_zoneSafeQuiet(loc))
	{
		return true;
	}
	if(as_lastUnsafeZone != loc) autokol_logStats("autosea", loc + " too dangerous");	//once a zone, not each ladder check
	as_lastUnsafeZone = loc;
	//what the skip below asks for, weighted again on top of the sea statement's own defence
	as_upgradeCheck("moxie, 0.5 hp, 3 dr", loc + " is too dangerous");
	return autokol_zoneSafe("autosea", loc, as_dangerMonster, as_setting("dangerRounds", "4").to_int(), 0.9, true, false,
		"More Moxie, HP or damage reduction will open it up. (set autosea_ignoreDanger = true to go anyway)");
}

// ---------------------------------------------------------------- adventuring

// turn counter, adventures, last encounter and sea quest state: if any of these change, an adventure happened
string as_progressMarker()
{
	return my_turncount() + "|" + my_adventures() + "|" + get_property("lastEncounter") + "|" + get_property("questS01OldGuy")
		+ "|" + get_property("questS02Monkees") + "|" + get_property("momSeaMonkeeProgress") + "|" + get_property("skateParkStatus");
}

// Presses KoL's "Adventure here anyway" on its stat warning. True if that played a whole non-combat: the turn is done and
// adv1 would play another (2026-12-23: 1013 rescued Grandma, 1014 followed unasked). A fight or a choice is only opened,
// and adv1 plays it. KoLmafia doesn't read the zone from this link (whichzone, not snarfblat), so its quest steps can
// miss the page: as_grandma and as_mom check the castle.
boolean as_adventureAnyway(location loc)
{
	string marker = as_progressMarker();
	visit_url("adventure.php?action=ignorewarning&whichzone=" + loc.id);
	return current_round() == 0 && !handling_choice() && as_progressMarker() != marker;
}

// gear that puts survival first: autokol's gear value with no gains (autokol_wearFor's "defensive" flag)
string as_defensiveTerms()
{
	return as_setting("defensiveMaximize", "defensive");
}

// ---------------------------------------------------------------- what a turn earns, per zone
// Calculated now from the zone's drops at our item and Meat drop (as_zoneEstimate), never remembered (user, 2026-12-21:
// "i've vetoed remembered stats as dropping into an outdated hole"; the running average that was kept here dropped the
// Coral Corral from 460 to 243 after 10 turns without its one-in-ten sea lasso, and the farm left it). Paid buffs are
// only worth it while they cost less than this, and farm mode prefers the zone where it's highest.
int as_zoneEstimate(location loc);
int as_turnValue(location loc)
{
	return as_zoneEstimate(loc);
}


int as_dropsEarned;	//mall value of the items farming turns brought in this session, for the farming report

void as_recordTurn(location loc, int value)
{
	set_property("autosea_lastFarmZone", loc.to_string());	// what a turn earns is calculated, not recorded (as_turnValue)
}

// the best a turn is known to earn in the zones you farm: what spending adventures (drinks, food, spleen) and
// collecting instead of farming are measured against. Not the last zone you happened to adventure in.
// autokol_seaTurnValue (autokol_diet.ash): the best known of these zones' values, or autosea_defaultTurnValue; while
// collecting a wanted item, at least that item's share of a turn (autokol_turnValueFloor)
int as_bestTurnValue()
{
	return autokol_seaTurnValue();
}

// ---------------------------------------------------------------- what a zone's drops are worth
// Each sea zone has a pressure penalty on item and meat drops (-25% in the Briny Deeps to -200% in the Trench),
// reduced by "better diver" gear. KoLmafia models both, but only for the zone it thinks you're in, so set the
// location before choosing gear.

// Items you want for themselves, such as skill books and collection pieces: autosea_wantItems, comma-separated,
// plus whatever "autosea collect" is after. They're valued at autosea_wantValue (default 1,000,000) until you
// have one, or know the skill it teaches, so the monster that drops them gets tracked and dolphins that steal
// them get chased.
item as_collectItem;

boolean as_wanted(item it)
{
	if(it == $item[none])
	{
		return false;
	}
	//the Mer-kin darkbook teaches Deep Dark Visions, a sea skill (autosea_wantSeaSkills)
	boolean listed = it == as_collectItem || (it == $item[Mer-kin darkbook] && as_setting("wantSeaSkills", "true").to_boolean());
	int target = 1;
	//entries are "item" or "item:how many to hold", e.g. "Mer-kin knucklebone:5"
	foreach i, entry in get_property("autosea_wantItems").split_string(",")
	{
		matcher m = create_matcher("^\\s*(.*?)\\s*(?::\\s*(\\d+))?\\s*$", entry);
		if(m.find() && m.group(1) != "" && m.group(1).to_item() == it)
		{
			listed = true;
			if(m.group(2) != "")
			{
				target = m.group(2).to_int();
			}
		}
	}
	if(!listed)
	{
		return false;
	}
	skill teaches = string_modifier(it, "Skill").to_skill();
	if(teaches != $skill[none])
	{
		return !have_skill(teaches);
	}
	return it == as_collectItem || available_amount(it) + storage_amount(it) + display_amount(it) < target;
}

// what an item would sell for: mall price, or autosell if it can't be traded
int as_saleValue(item it)
{
	if(it.tradeable)
	{
		int price = mall_price(it);
		if(price > 0)
		{
			return price;
		}
	}
	return max(0, autosell_price(it));
}

int as_dropValue(item it)
{
	return as_wanted(it) ? as_setting("wantValue", "1000000").to_int() : as_saleValue(it);
}

// conditional drops autosea knows how to switch on
boolean as_dropApplies(item it, string type, location loc)
{
	if(type.contains_text("p") || type == "0")
	{
		return false;	//pickpocket only, or unknown rate
	}
	if(!type.contains_text("c"))
	{
		return true;
	}
	switch(it)
	{
		case $item[temporary teardrop tattoo]:
		case $item[shark cartilage]:
		case $item[eel battery]:
			//only while you have Fishbreath
			return have_effect($effect[Fishbreath]) > 0
				|| (loc == $location[The Briniest Deepests] && as_setting("fishbreath", "false").to_boolean()
					&& !get_property("_autosea_fishbreathLost").to_boolean());
		case $item[eel sauce]:
			return get_property("grandpaUnlockedEelSauce").to_boolean();
		case $item[shark jumper]:
			return true;	//turns up in your logs without any special setup
	}
	return false;
}

// how often each monster turns up in the zone (combats only), summing to 1
float[monster] as_zoneMonsters(location loc)
{
	float[monster] weights;
	float total = 0;
	foreach m, rate in appearance_rates(loc)
	{
		if(m != $monster[none] && rate > 0)
		{
			weights[m] = rate;
			total += rate;
		}
	}
	foreach m in weights
	{
		weights[m] = weights[m] / total;
	}
	return weights;
}

// expected mall value of one monster's item drops at a net item drop bonus (in %, after the pressure penalty)
float as_monsterItemValue(monster m, location loc, float itemBonus)
{
	float value = 0;
	foreach i, d in item_drops_array(m)
	{
		if(d.rate <= 0 || !as_dropApplies(d.drop, d.type, loc))
		{
			continue;
		}
		float chance = d.type.contains_text("f") ? d.rate / 100 : min(1.0, d.rate / 100 * max(0.0, 1 + itemBonus / 100));
		value += chance * as_dropValue(d.drop);
	}
	return value;
}

// Choice 1589, "Clubbed 'Em Into...": after Club 'Em Across the Battlefield (legendary seal-clubbing club) you pick a
// monster from the zone and get a roll at its drops at your current item drop. Every monster's button is option 1
// with the monster's id as "victim" (KoLmafia lists only the first of them); "nothing" is option 2. Pick the monster
// on the page whose drops are worth the most (wanted items count at autosea_wantValue); "nothing" if none is worth anything.
void as_clubInto(string page)
{
	monster best = $monster[none];
	float bestValue = 0;
	string text = page.to_lower_case();
	foreach m in appearance_rates(my_location())
	{
		if(m == $monster[none] || !text.contains_text(m.to_string().to_lower_case()))
		{
			continue;
		}
		float value = as_monsterItemValue(m, my_location(), numeric_modifier("Item Drop"));
		if(value > bestValue)
		{
			bestValue = value;
			best = m;
		}
	}
	if(best == $monster[none])
	{
		run_choice(2);
		return;
	}
	as_info("Clubbing it into " + best + " for a roll at its drops.");
	run_choice(1, "victim=" + best.to_int());
}

// the same for a fight in the zone, averaged over its monsters
float as_zoneItemValue(location loc, float itemBonus)
{
	float value = 0;
	foreach m, w in as_zoneMonsters(loc)
	{
		value += w * as_monsterItemValue(m, loc, itemBonus);
	}
	return value;
}

// meat a turn each 1% of item drop is worth here (drops already at 100% don't count)
float as_zoneItemSlope(location loc, float itemBonus)
{
	return as_zoneItemValue(loc, itemBonus + 1) - as_zoneItemValue(loc, itemBonus);
}

// average base meat a fight drops here, before any meat drop bonus
float as_zoneBaseMeat(location loc)
{
	float meat = 0;
	foreach m, w in as_zoneMonsters(loc)
	{
		meat += w * meat_drop(m);
	}
	return meat;
}

// the zone's pressure penalty after your current "better diver" gear (0 or less)
float as_zonePenalty(location loc)
{
	float penalty = numeric_modifier("Loc:" + loc, "Item Drop Penalty");
	//With no Better Diver on at all, KoLmafia reports "Better Diver" as the penalty of the zone you're in (a
	//negative number), which counted the penalty twice. Real Better Diver is never negative.
	return min(0.0, penalty + max(0.0, numeric_modifier("Better Diver")));
}

// Item drop for a drop we're adventuring for, as a priced, capped gain (autokol_dropGain): worth is what a turn of the
// hunt is worth. HELD BACK: this was the bare need "5 item", a priority with no price or cap, which the gear value
// scales up against everything else when it is a statement's only need (see NC_HUNT above; user, 2026-12-21: "they all
// need something to stop runaway breakage, generically, across every weight").
string as_dropHunt(location loc, float worth)
{
	return autokol_dropGain(worth, as_zonePenalty(loc));
}

// what fighting one monster here is worth with the gear you have on now: meat plus drops
float as_monsterValue(monster m, location loc)
{
	float netItem = numeric_modifier("Item Drop") + as_zonePenalty(loc);
	float netMeat = numeric_modifier("Meat Drop") + as_zonePenalty(loc);
	return meat_drop(m) * max(0.0, 1 + netMeat / 100) + as_monsterItemValue(m, loc, netItem);
}

// The monster worth tracking (olfaction and similar) in this zone: the one worth clearly more than an average
// fight here, by autosea_trackMargin (default 1.3 times) and at least 100 meat. $monster[none] if none stands out.
monster as_trackTarget(location loc)
{
	monster best = $monster[none];
	float bestValue = 0;
	float average = 0;
	foreach m, w in as_zoneMonsters(loc)
	{
		float v = as_monsterValue(m, loc);
		average += w * v;
		if(v > bestValue)
		{
			best = m;
			bestValue = v;
		}
	}
	if(best == $monster[none] || bestValue < average * as_setting("trackMargin", "1.3").to_float() || bestValue - average < 100)
	{
		return $monster[none];
	}
	return best;
}

// a rough estimate of a turn's value in a zone you haven't farmed yet, with the gear you have on now
int as_zoneEstimate(location loc)
{
	float netItem = numeric_modifier("Item Drop") + as_zonePenalty(loc);
	float netMeat = numeric_modifier("Meat Drop") + as_zonePenalty(loc);
	return round(as_zoneBaseMeat(loc) * max(0.0, 1 + netMeat / 100) + as_zoneItemValue(loc, netItem));
}

// gain hints for autokol's gear value: what a % of Meat and of item drop is worth a turn in this zone, in Meat, scaled
// by autosea_dropWeight; and Better Diver, each point taking one off the zone's pressure penalty on both (so worth the
// two together, up to the penalty), which the maximizer doesn't count on its own (autogrim's aquamariner's ring stayed
// off in the Coral Corral on 2026-12-18). It was a separate term on every sea maximize until 2026-12-21, counting the
// drops twice (user: "autosea dive gear overlaps the autosea farm gear").
string as_dropTerms(location loc, float scale)
{
	scale *= as_setting("dropWeight", "1").to_float();
	float netItem = numeric_modifier("Item Drop") + as_zonePenalty(loc);
	float meatWeight = as_zoneBaseMeat(loc) / 100 * scale;
	float itemWeight = as_zoneItemSlope(loc, netItem) * scale;
	string terms = "";
	if(meatWeight >= 0.1)
	{
		terms += "gain " + to_string(meatWeight, "%.1f") + " meat";
	}
	if(itemWeight >= 0.1)
	{
		terms += (terms == "" ? "" : ", ") + "gain " + to_string(itemWeight, "%.1f") + " item";
	}
	int penalty = to_int(0 - numeric_modifier("Loc:" + loc, "Item Drop Penalty"));
	if(penalty > 0 && meatWeight + itemWeight >= 0.1)
	{
		terms += (terms == "" ? "" : ", ") + "gain " + to_string(meatWeight + itemWeight, "%.1f") + " better diver " + penalty + "max";
	}
	return terms;
}

// the items a fight here can drop, to count what an adventure brought in
boolean[item] as_zoneDrops(location loc)
{
	boolean[item] drops;
	foreach m in as_zoneMonsters(loc)
	{
		foreach i, d in item_drops_array(m)
		{
			drops[d.drop] = true;
		}
	}
	return drops;
}

boolean[location] as_warningAcknowledged;	//zones whose stat warning was acknowledged after an adventure failed on it
location as_dolphinZone;	//set when a dolphin steals an item, to the zone it was stolen in

// one adventure in a sea zone. Returns false (and says why) if it could not adventure.
// filter: name of a combat filter function, or "" to leave combat entirely to your own combat settings.
// Debuffs come off before a fight, as Fishy is topped up before one (user, 2026-12-16: "preparation steps should remove
// debuffs as well as acquire fishy"; grimwiz went back to the sea Beaten Up from a pufferfish it lost). Every effect
// KoLmafia rates bad that can be removed (not "noremove", like Deep-Tainted Mind); uneffect picks the way (Tongue of the
// Walrus for Beaten Up). Inside try, as in as_recover, so a failure can't spread; one that couldn't be removed isn't
// tried again this session.
boolean[effect] as_debuffStuck;
void as_removeDebuffs()
{
	foreach eff, turns in my_effects()
	{
		if(eff.quality != "bad" || eff.attributes.contains_text("noremove") || (as_debuffStuck contains eff))
		{
			continue;
		}
		int meat = my_meat();
		cli_execute("try; uneffect " + eff);
		if(have_effect(eff) == 0)
		{
			as_info("Removed " + eff + (my_meat() < meat ? " (" + (meat - my_meat()) + " meat)" : "") + ".");
		}
		else
		{
			as_debuffStuck[eff] = true;
			as_warn("Couldn't remove " + eff + " (" + turns + " turns left).");
		}
	}
}

// What an adventure dropped is sold by autokol's rules (autokol_sell.ash: the keep rules, listed in your store at 95% of
// the mall's cheapest, or autosold), unless autosea_sellDrops is false (user, 2026-12-19: "tie autosea into the
// selling/mall code, thats why we're losing money": autogrim held 9 pearls and sold nothing all day). Only what dropped:
// a stock you built yourself is never touched.
void as_sellDrops(int[item] before)
{
	if(!as_setting("sellDrops", "true").to_boolean())
	{
		return;
	}
	int[item] dropped;
	foreach it, n in get_inventory()
	{
		if(n > before[it])
		{
			dropped[it] = n - before[it];
		}
	}
	autokol_sellPrefix = "[autosea] ";
	sellDrops(dropped);
}

item as_gladiatorTrainee();	//tasks.ash
void as_fightReset();	//tasks.ash

// Gladiator training: an underwater fight with no plan of its own (no filter, or only tracking) wields the least-trained
// gladiator weapon and attacks with it (as_gladiatorTrainee, as_trainFilter in tasks.ash)
string as_trainInner = "";
boolean as_advGo(location loc, string extraMaximize, string filter);
int as_zoneWorth(location loc);
int as_committedCost(location loc);

// Potions before the fight, as many as its danger asks for (autokol_dangerDial, user 2026-12-23), on top of the paid buffs
// already running only while they all cost less a turn than the zone earns; none when Meat is critical.
void as_dangerDial(location loc)
{
	if(as_meatCritical() || autokol_dangerShare(loc, $monster[none]) <= AUTOKOL_DANGER_TARGET) return;
	autokol_dangerDial("autosea", loc, $monster[none], min(AUTOKOL_DIAL_TURN_CAP, as_zoneWorth(loc) - as_committedCost(loc)));
}

boolean as_adv(location loc, string extraMaximize, string filter)
{
	item trainee = $item[none];
	if(as_mainWeapon == $item[none] && (filter == "" || filter == "as_trackFilter") && loc.environment == "underwater")
	{
		trainee = as_gladiatorTrainee();
	}
	if(trainee == $item[none])
	{
		return as_advGo(loc, extraMaximize, filter);
	}
	as_mainWeapon = trainee;
	as_trainInner = filter;
	as_fightReset();
	try
	{
		return as_advGo(loc, extraMaximize, "as_trainFilter");
	}
	finally
	{
		as_mainWeapon = $item[none];
		as_trainInner = "";
	}
	return false;
}

boolean as_advGo(location loc, string extraMaximize, string filter)
{
	if(as_inQuest && my_meat() < as_questMeatReserve())
	{
		if(!as_meatShort)
		{
			as_info("Meat is down to " + my_meat() + ", under the " + as_questMeatReserve() + " kept (autosea_questMeatReserve); farming Meat before the quest goes on.");
		}
		as_meatShort = true;
		return false;
	}
	if(!as_haveAdventures())
	{
		as_warn("Not enough adventures left (reserve " + as_advReserve() + ").");
		return false;
	}
	as_removeDebuffs();
	set_location(loc);	//so gear is judged against this zone's pressure penalty
	if(!as_equipForSea(extraMaximize))
	{
		as_warn("Can't breathe underwater (you or your familiar) for " + loc + ". Get a fishbowl, helmet or similar first.");
		return false;
	}
	//the run's first upgrade check, once an outfit has been chosen for a zone (as_upgradeCheck scores by its statement);
	//what it gets goes on before the fight
	if(!as_firstUpgradeDone && autokol_lastGearStmt != "" && autokol_lastGearLoc == loc)
	{
		as_firstUpgradeDone = true;
		as_upgradeCheck("", "the outfit for " + loc);
		as_equipForSea(extraMaximize);
	}
	as_maintainDefensiveBuffs();
	if(!as_fightPlanned && !as_zoneSafeQuiet(loc) && as_equipForSea(extraMaximize + (extraMaximize == "" ? "" : ", ") + as_defensiveTerms()) && as_zoneSafeQuiet(loc))
	{
		as_debug("defensive gear makes " + loc + " safe");
	}
	//the hoverboard comes off after its 40th adventure today, and the maximizer fills the slot (autokol_common.ash)
	if(autokol_hoverboardOff())
	{
		as_equipForSea(extraMaximize + (extraMaximize == "" ? "" : ", ") + autokol_hoverboardTerm());
	}
	if(!as_noFightTurn && !as_fightPlanned)
	{
		as_dangerDial(loc);	//gear first, then potions, then the safety check
	}
	if(!as_noFightTurn && !as_fightPlanned && !as_zoneIsSafe(loc))
	{
		return false;
	}
	if(!as_recover())
	{
		as_warn("Couldn't recover enough HP to adventure safely (" + my_hp() + "/" + my_maxhp() + ").");
		as_cantHeal = true;
		return false;
	}
	if(!can_adventure(loc))
	{
		as_warn("KoLmafia says you can't adventure at " + loc + " yet.");
		return false;
	}
	as_debug("adventuring at " + loc);
	string before = as_progressMarker();
	int meatBefore = my_meat();
	int turnsBefore = my_turncount();
	int[item] itemsBefore;
	foreach it in as_zoneDrops(loc)
	{
		itemsBefore[it] = item_amount(it);
	}
	string dolphinBefore = get_property("dolphinItem");
	int[item] heldBefore = get_inventory();
	//Below a zone's recommended main stat KoL shows a warning instead of the adventure, and KoLmafia stops on it. Its
	//"Adventure here anyway" button starts the fight, which adv1 then plays; whether the zone is safe is autosea's own
	//danger check (user, 2026-12-16: "the kolmafia recommended stat barrier might be pessimistic"; autogrim then won 10
	//of 10 in the Briny Deeps at 299 of the 310 recommended)
	boolean warned = my_buffedstat(my_primestat()) < loc.recommended_stat;
	autokol_hoverboardCount();
	//a fight with no plan of its own gets autokol's spell choice (autokol_spellFilter), not SimpleSmack's cheapest
	if(filter == "") filter = "autokol_spellFilter";
	if(filter == "as_trackFilter") filter = "as_trackSpellFilter";
	//KoLmafia only sets this at a fight's end, so a non-combat would still read the last fight's loss (2026-12-21: a Trench
	//non-combat after a Library loss stopped farming the Trench)
	set_property("_lastCombatLost", "false");
	autokol_logFightState("autosea", loc);	//for the offline check of the hit model (fight_check.py)
	boolean ok;
	autokol_captureStart();	//temporary: the last responses, for as_grandma's fallback (autokol_common.ash)
	try
	{
		ok = (warned && as_adventureAnyway(loc)) || adv1(loc, -1, filter);
		if(!ok && as_progressMarker() == before && !(as_warningAcknowledged contains loc))
		{
			//KoL shows the warning by its own rule: on 2026-12-18 Madness Reef, which has no recommended stat in KoLmafia's
			//data, showed it to autogrim, and the day ended with 4 adventures unspent. Acknowledge it once and try again.
			as_warningAcknowledged[loc] = true;
			ok = as_adventureAnyway(loc) || adv1(loc, -1, filter);
		}
	}
	finally
	{
		autokol_captureEnd();
	}
	if(ok)
	{
		if(my_turncount() > turnsBefore)
		{
			int value = my_meat() - meatBefore;
			foreach it, n in itemsBefore
			{
				value += max(0, item_amount(it) - n) * as_dropValue(it);
				as_dropsEarned += max(0, item_amount(it) - n) * as_saleValue(it);
			}
			as_recordTurn(loc, value / (my_turncount() - turnsBefore));
			as_sellDrops(heldBefore);
		}
		if(get_property("dolphinItem") != "" && get_property("dolphinItem") != dolphinBefore)
		{
			as_dolphinZone = loc;	//a dolphin just stole something here: the caller decides whether to chase it
		}
		return true;
	}
	//KoLmafia stops automation on some quest encounters ("You've Hit Bottom", "Granny, Does Your Dogfish Bite?",
	//Mom's rescue); adv1 then reports failure even though the adventure happened. Count it if anything moved.
	if(as_progressMarker() != before)
	{
		as_debug("adventure happened (" + get_property("lastEncounter") + ") although KoLmafia stopped automation");
		return true;
	}
	as_warn("The adventure at " + loc + " didn't happen. HP " + my_hp() + "/" + my_maxhp() + ", adventures " + my_adventures()
		+ ", Fishy " + have_effect($effect[Fishy]) + ", breathing " + as_canBreatheUnderwater() + "/" + as_familiarCanBreatheUnderwater()
		+ ". KoLmafia's reason is in the CLI just above.");
	return false;
}

boolean as_adv(location loc, string extraMaximize)
{
	return as_adv(loc, extraMaximize, "");
}

boolean as_adv(location loc)
{
	return as_adv(loc, "", "");
}
