script "autosea.ash";
since r29000;

// autosea: automates The Sea, autoscend-style.
// Before every adventure it re-reads the game state and runs the first task that has something to do.
//
// Usage (KoLmafia command line):
//   autosea          the quest as far as Mom, then today's pearls, further only for an item not owned (this class's Hatred piece, the
//                    Pocket Square of Loathing); stops when adventures run low or something is missing
//   autosea status   show progress without adventuring
//   autosea farm [N] the quest as far as the boot (Big Brother, who sells the pearl zones' maps), further only for an
//                    item not owned, then farm pearls, meat and stats in the best safe sea zone (at most N turns in all)
//   autosea diet     eat and drink for more adventures (autokol_diet.ash, shared with the other auto scripts)

import <autosea/util.ash>
import <autosea/tasks.ash>
import <autosea/farm.ash>
import <autosea/deepcity.ash>
import <autosea/dad.ash>

string as_currentTask;

// "autosea farm pearls": the quest only as far as its stop (the Sea's opening, or the boot while a pearl map still waits on
// Big Brother's shop), never on past it
// for a wanted item (user, 2026-12-16: grimwiz went on to Grandpa, Mom and Yog-Urt, "it should not have done more
// than pearls")
boolean as_questToStopOnly = false;

// runs the first task with something to do, up to the quest's stop (as_questStop) and past it only for an item still
// wanted. Returns false when no task acted.
boolean as_runOneTask()
{
	boolean past = false;
	boolean wanted = as_questItemWanted() && !as_questToStopOnly;
	foreach i, name in as_taskOrder()
	{
		if(past && !wanted)
		{
			break;
		}
		past = past || name == as_questStop;
		as_currentTask = name;
		if(call boolean name())
		{
			as_debug("task " + name + " acted");
			return true;
		}
		if(as_stopReason != "" || as_questHeldBy != "")
		{
			return false;	//a quest step can't get what it needs: stop rather than carry on around it
		}
	}
	as_currentTask = "";
	return false;
}

void as_run()
{
	int stuck = 0;
	while(true)
	{
		string before = as_stateSignature();
		int turnsBefore = my_turncount();
		//Mom's food as soon as she's rescued, not only once farming starts: the temple quest that follows is where
		//the stats count (Dad needs 150 base of each), and run 106 went through the Outpost and Library without it
		as_farmDailies();

		if(!as_runOneTask() || as_meatShort)
		{
			break;
		}

		// a task claimed to act but nothing changed: guard against spinning forever
		if(my_turncount() == turnsBefore && as_stateSignature() == before)
		{
			stuck += 1;
			if(stuck >= 3)
			{
				as_warn("Task " + as_currentTask + " made no progress 3 times in a row. Stopping so it doesn't spin.");
				as_warn("Run \"set autosea_debug = true\" and try again for details.");
				return;
			}
		}
		else
		{
			stuck = 0;
		}
	}
	as_printStatus();
}

// why the quest stopped where it did, for the line that says what happens next
string as_questEndText(string dadNeeds)
{
	if(as_questHeldBy != "")
	{
		return "The quest is waiting on " + as_questHeldBy;
	}
	if(dadNeeds != "")
	{
		return "Dad Sea Monkee is next but needs " + dadNeeds;
	}
	if(as_dadBlocked && !as_dadDone())
	{
		return "Dad Sea Monkee isn't ready (the reason is above)";
	}
	if(as_lastUnsafeZone != $location[none])
	{
		return "The quest is held up: " + as_lastUnsafeZone + " is still too dangerous";
	}
	if(as_questItemWanted() && !as_questToStopOnly)
	{
		return "The quest has nothing it can do for now";
	}
	if(as_monkeeStep() >= 999)
	{
		return "The Sea Monkee quest is done";
	}
	return "The quest is as far as " + as_questStopName() + ", and nothing past it is needed (the Hatred piece and the Pocket Square of Loathing are owned)";
}

// the quest stopped short of where it goes (as_questEndText's held-up cases), not done or at its stop
boolean as_questHeld(string dadNeeds)
{
	return as_questHeldBy != "" || dadNeeds != "" || (as_dadBlocked && !as_dadDone()) || as_lastUnsafeZone != $location[none]
		|| (as_questItemWanted() && !as_questToStopOnly);
}

// "string..." so KoLmafia doesn't prompt for arguments when run from the Scripts menu
// Run the quest; if it stops because the next zone is too dangerous, farm for a while (stats grow,
// especially with Mom's Cereal Killer) and try again, until adventures run low or farming can't progress.
void as_questLoop()
{
	while(true)
	{
		as_lastUnsafeZone = $location[none];
		as_questHeldBy = "";
		as_waitTurns = 0;
		as_meatShort = false;
		as_inQuest = true;
		try
		{
			as_run();
		}
		finally
		{
			as_inQuest = false;
		}
		if(as_stopReason != "")
		{
			return;
		}
		if(as_meatShort)
		{
			//under the Meat reserve: farm Meat up to twice it, then back to the quest (as_inQuest, util.ash)
			if(my_adventures() <= as_advReserve() + 2)
			{
				as_info("Meat is short and adventures are low; stopping for today.");
				return;
			}
			int target = max(2 * as_questMeatReserve(), as_meatShortTarget);
			as_meatShortTarget = 0;
			as_info("Farming Meat from " + my_meat() + " up to " + target + ", then back to the quest.");
			int farmed = my_turncount();
			as_farmMeat(target);
			if(my_turncount() == farmed)
			{
				as_warn("Meat farming couldn't play a turn; stopping.");
				return;
			}
			continue;
		}
		location blocked = as_lastUnsafeZone;
		if(as_waitTurns > 0 && my_adventures() > as_advReserve() + 2 && as_setting("farmWhileWaiting", "true").to_boolean())
		{
			//something has to wear off (or roll over) before the quest can continue: farm in the meantime
			as_info("Farming " + as_waitTurns + " turns while waiting (autosea_farmWhileWaiting).");
			int waited = my_turncount();
			as_farm(as_waitTurns);
			if(my_turncount() == waited)
			{
				return;
			}
			continue;
		}
		if(blocked == $location[none] || !as_setting("farmWhenBlocked", "true").to_boolean())
		{
			return;
		}
		if(my_adventures() <= as_advReserve() + 2)
		{
			as_info(blocked + " is still too dangerous and adventures are low; stopping for today.");
			return;
		}
		int turns = as_setting("farmBlockTurns", "20").to_int();
		as_info(blocked + " is too dangerous for now; farming " + turns + " turns to get stronger, then trying again.");
		int before = my_turncount();
		as_farm(turns);
		clear(autokol_dangerSaid);
		if(my_turncount() == before)
		{
			as_warn("Farming couldn't make progress either; stopping.");
			return;
		}
	}
}

// Out of Ronin everything in Hagnk's is free to use, so it's emptied on startup if this ascension hasn't had that yet,
// and its Meat taken (user, 2026-12-06: "Autosea should empty it on startup too if it hasn't been done"). On 2026-12-06
// grimwiz freed the King with Hagnk's still full, and autosea stopped for want of a 2,100 Meat cheatsheet with 1,989 on
// hand. No turn. KoLmafia records the emptying in lastEmptiedStorage.
void as_emptyStorage()
{
	autokol_emptyStorage("autosea");
}

void main(string... args)
{
	autokol_spellFilterOn = true;	//its fights use autokol_spellFilter, so the danger check counts that spell's rounds
	//The diet's turn value: the sea zones' values calculated now, not remembered. A zone's worth (as_zoneWorth, pearls.ash)
	//counts the pearl still to find there, at its autosell over the fights left, on top of the drops. Drops alone priced
	//a turn at 193 Meat on 2026-12-28, so 15 spleen stayed empty for 400 Meat an adventure with the Madness Reef pearl 4
	//fights away (user: "the loss of a pearl is s guaranteed loss of 11k, against 400 meat., your control is bad").
	autokol_seaZoneValueFn = "as_zoneWorth";
	//KoLmafia may pass "farm 50" as one argument or several; split it ourselves
	string joined = "";
	foreach i, a in args
	{
		joined += " " + a;
	}
	string[int] words;
	matcher m = create_matcher("\\S+", joined.to_lower_case());
	while(m.find())
	{
		words[count(words)] = m.group(0);
	}
	string command = count(words) > 0 ? words[0] : "";
	//"autosea N": the usual day for at most N turns, one step at a time
	if(command != "" && command.to_int() > 0 && command == command.to_int().to_string())
	{
		as_turnLimit = my_turncount() + command.to_int();
		command = "";
	}
	//"autosea farm [N]": the quest first, then farm the turns that are left (at most N turns in all). Plain autosea is
	//like autoscend: finish the quest and stop (user, 2026-11-20)
	boolean farmAfterQuest = command == "farm";
	if(farmAfterQuest && count(words) > 1 && words[1].to_int() > 0)
	{
		as_turnLimit = my_turncount() + words[1].to_int();
	}
	//"autosea farm pearls [N]": the same, but the farm after the quest stops after today's pearls (as_farmPearlsOnly),
	//or after N turns
	boolean pearlsOnly = farmAfterQuest && count(words) > 1 && words[1] == "pearls";
	if(pearlsOnly && count(words) > 2 && words[2].to_int() > 0)
	{
		as_turnLimit = my_turncount() + words[2].to_int();
	}
	as_questToStopOnly = pearlsOnly;
	if(farmAfterQuest)
	{
		as_questStop = "as_fishyPipe";
	}
	// "autosea farm pearls" does no quest step for a quest nobody queued (user, 2026-12-22: "That route should not be doing
	// quest pre-requisites for quests that aren't queued"; that day grimwiz spent 7 turns on the flytrap and Big Brother
	// with all four pearl maps bought long ago): only the Sea's opening (the Old Man, and the sushi-rolling mat for Fishy,
	// no turns), and on to the boot only while a pearl zone waits on a map from Big Brother's shop (as_pearlsNeedBigBrother)
	if(pearlsOnly && !as_pearlsNeedBigBrother())
	{
		as_questStop = "as_sushiMat";
	}
	if(my_level() < 11)
	{
		as_warn("The Old Man only talks to you from level 11.");
		return;
	}
	if(command == "status")
	{
		as_printStatus();
		return;
	}
	as_emptyStorage();
	//"autosea diet": eat and drink for more adventures and stop there (the shared diet, autokol_diet.ash, which the
	//other auto scripts now import)
	if(command == "diet")
	{
		as_landDiet = true;	//for land adventures: Fishy is worth nothing there
		as_dietSwitches();
		autokol_diet();
		return;
	}
	//"autosea bedtime": a nightcap and rollover gear, only once the day's adventures are spent (autokol_diet.ash)
	if(command == "bedtime")
	{
		as_bedtime();
		return;
	}
	//In 11,037 Leagues Under the Sea the Council's quests differ (both Elder Gods, five pearls, then the Nautical
	//Seaceress), so autosea's aftercore quest route would make the wrong choices. Farming is still fine.
	if(my_path() == $path[11,037 Leagues Under the Sea] && command != "farm" && command != "collect")
	{
		as_warn("You're in 11,037 Leagues Under the Sea. autosea's quest route is for aftercore and doesn't fit this path. "
			+ "Use UnderTheSea (git checkout https://github.com/tottington/UnderTheSea lowIOTM) for the run; "
			+ "\"autosea farm\" still works.");
		return;
	}
	//the Slime Tube's debuff hits at the start of every fight, anywhere, for a share of max HP that grows as it
	//runs down (290% with 3 turns left): sea fights would be lost to it and the zones wrongly marked as too
	//dangerous. Shrugging can't remove it; a chamois from the clan's bucket by the tube can (autokol_wipeSlime, which
	//leaves autoslime_bucketReserve for the clan).
	if(!autokol_wipeSlime("autosea"))
	{
		as_warn("You're Coated in Slime and it couldn't be wiped off. It hits you at the start of every fight, harder each turn, for "
			+ have_effect($effect[Coated in Slime]) + " more turns. Spend those without fighting (rest, or noncombats), then run autosea.");
		return;
	}

	if(!as_clearPendingEncounter())
	{
		return;
	}
	as_takeOverSettings();
	try
	{
		as_useStill();	//a daily chore with no turns: done first so a stop later on doesn't skip it
		autokol_logStats("autosea", "start");
		autokol_dailyDungeon("autosea", as_turnLimit > 0 ? as_turnLimit - my_turncount() : -1);	//with auto_forceFatLootToken
		while(true)
		{
			boolean questAgain = false;		//a farm reached what the quest was waiting for: quest before farming more
			if(command == "farm" && my_path() == $path[11,037 Leagues Under the Sea])
			{
				as_farmPearlsOnly = pearlsOnly;
				as_farm(-1);	//no quest route in the path: farm only (until adventures or "autosea farm N" run out)
				as_farmPearlsOnly = false;
			}
			else if(command == "collect")
			{
				//"collect [how many] <item name> [turns]"
				int turns = 0;
				int qty = 1;
				int first = 1;
				int last = count(words) - 1;
				if(last >= 2 && words[1].to_int() > 0 && words[1] == words[1].to_int().to_string())
				{
					qty = words[1].to_int();
					first = 2;
				}
				if(last > first && words[last].to_int() > 0 && words[last] == words[last].to_int().to_string())
				{
					turns = words[last].to_int();
					last -= 1;
				}
				string name = "";
				for i from first to last
				{
					name += (name == "" ? "" : " ") + words[i];
				}
				if(name == "skills")
				{
					as_collectSeaSkills(turns);
				}
				else
				{
					as_collectCommand(name.to_item(), turns, qty);
				}
			}
			else
			{
				as_questLoop();
				if(as_stopReason != "")
				{
					//no farming on top: the reason stays the last thing in the log, and the turns stay for after
					as_warn(as_stopReason + " Not farming the remaining " + my_adventures() + " adventures.");
				}
				//the quest has gone as far as it goes for now (its stop, or Dad held back)
				else if(my_adventures() > as_advReserve())
				{
					//Dad Sea Monkee held back only by a base stat (the Clothing of Loathing needs 150 of each): raising
					//it is the next step of the quest, so farm for it with or without "farm" (user, 2026-11-19:
					//grimwiz stopped at base Muscle 116/150 saying the quest was done)
					string dadNeeds = as_dadBlocked && !as_dadDone() ? as_dadProblem() : "";
					if(dadNeeds.starts_with("base "))
					{
						if(as_haveAdventures())
						{
							//questing comes first: the farm stops once the stat is there, and the day goes back to
							//the quest for Dad (user, 2026-11-20: grimwiz reached 150 Muscle and farmed 100 more turns)
							as_farmStat = dadNeeds.substring(5, dadNeeds.index_of(" ", 5)).to_stat();
							matcher need = create_matcher("/(\\d+)", dadNeeds);
							as_farmUntilStat = as_farmStat;
							as_farmUntilBase = need.find() ? need.group(1).to_int() : 150;
							as_farmGoalOverride = "stats";
							as_info("Dad Sea Monkee is next and needs " + dadNeeds + "; farming " + as_farmStat
								+ " until it's there.");
							as_farm(-1);
							questAgain = my_basestat(as_farmUntilStat) >= as_farmUntilBase && as_haveAdventures();
							as_farmUntilStat = $stat[none];
							as_farmUntilBase = 0;
							as_farmGoalOverride = "";
							as_farmStat = $stat[none];
						}
					}
					//Dad out of reach for now, or the quest done: stop, like autoscend, unless "autosea farm" was given;
					//then the turns left after questing go to farming (user, 2026-11-20)
					//held up short of the quest's end: there is always somewhere to go (user, 2026-12-18), so the turns go
					//to farming as with "autosea farm": pearls, sand dollars for a map, then meat and stats
					else if(farmAfterQuest || as_questHeld(dadNeeds))
					{
						as_info(as_questEndText(dadNeeds) + (pearlsOnly ? "; farming today's pearls (autosea farm pearls)."
							: farmAfterQuest ? "; farming pearls, meat and stats with the remaining adventures (autosea farm)."
							: "; farming the remaining adventures meanwhile (pearls, sand dollars for a map, then meat and stats)."));
						as_farmPearlsOnly = pearlsOnly;
						as_farm(-1);
						as_farmPearlsOnly = false;
					}
					else
					{
						as_info(as_questEndText(dadNeeds) + "; stopping with " + my_adventures()
							+ " adventures left (\"autosea farm\" farms them after the quest).");
					}
				}
			}
			if(questAgain && as_stopReason == "")
			{
				as_info("That's what the quest was waiting for; back to the quest with " + my_adventures() + " adventures.");
				continue;
			}
			//out of adventures: fill what's left of stomach, liver and spleen, and carry on if that gave enough
			if(as_stopReason != "" || !as_bedtimeTopUp())
			{
				break;
			}
			as_info("The leftover stomach, liver and spleen gave enough for more; carrying on with " + my_adventures() + " adventures.");
		}
		if(as_turnLimit > 0)
		{
			as_info("Stopped at turn " + my_turncount() + " (autosea with a turn limit), level " + my_level() + ", with "
				+ my_adventures() + " adventures left.");
		}
		autokol_logStats("autosea", "stop");
		if(as_stopReason == "")
		{
			as_bedtime();	//a nightcap and rollover gear once the day's adventures are spent
		}
	}
	finally
	{
		as_restoreProperties();
	}
}
