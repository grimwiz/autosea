// autosea Deepcity: the Mer-kin Elementary School (facecowl, waistrope, cheatsheets), vocabulary, the worktea clue, the
// Library, the dreadscroll and Yog-Urt (the Scholar route); the Gymnasium, Grandma's gladiator pieces, the Colosseum and
// Shub-Jigguwatt (the Gladiator route). Needs a tamed seahorse.
//
// One Temple boss per ascension, and its reward depends on class. The Scholar route (Yog-Urt) gives the class's "of
// Hatred" piece, the Gladiator route (Shub-Jigguwatt) its "of Violence" piece; autosea picks the one whose piece you
// don't have yet, Scholar first.

import <autosea/tasks.ash>

boolean as_libraryCluesDone();	//defined with the Library stage below

boolean as_deepcityOpen()
{
	return get_property("seahorseName") != "" && get_property("merkinQuestPath") != "done";
}


// "scholar", "gladiator" or "none". auto: scholar when this class's Hatred piece is missing, else gladiator when its
// Violence piece is missing.
string as_deepcityPath()
{
	string route = as_setting("deepcityPath", "auto");
	if(route != "auto")
	{
		return route;
	}
	return as_wantScholar() ? "scholar" : as_wantGladiator() ? "gladiator" : "none";
}

// ---------------------------------------------------------------- the School

// The facecowl and waistrope are only ingredients: Grandma makes the scholar mask from a crappy Mer-kin mask
// plus a facecowl, and the scholar tailpiece from a crappy tailpiece plus a waistrope. So they're only
// farmed when the Scholar route needs a Scholar's Vestments piece you don't have.
boolean as_needFacecowl()
{
	return available_amount($item[Mer-kin scholar mask]) == 0 && available_amount($item[Mer-kin facecowl]) == 0;
}

boolean as_needWaistrope()
{
	return available_amount($item[Mer-kin scholar tailpiece]) == 0 && available_amount($item[Mer-kin waistrope]) == 0;
}

boolean as_wantSchoolGear()
{
	return as_setting("schoolGear", "true").to_boolean() && as_deepcityPath() == "scholar" && (as_needFacecowl() || as_needWaistrope());
}

// olfact the Mer-kin monitor (the only cheatsheet source) so it turns up more often
string as_schoolFilter(int round, monster enemy, string text)
{
	if(round <= 1 && enemy == $monster[Mer-kin monitor] && get_property("olfactedMonster") != "Mer-kin monitor"
		&& as_setting("olfactMonitor", "true").to_boolean() && have_skill($skill[Transcendent Olfaction])
		&& get_property("_olfactionsUsed").to_int() < 3 && my_mp() >= mp_cost($skill[Transcendent Olfaction]) + 20
		&& as_canSpareRound(round, enemy, text))
	{
		return "skill Transcendent Olfaction";
	}
	return autokol_spellFilter(round, enemy, text);
}

// The Crappy Mer-kin Disguise, the School's disguise when there's no Gladiatorial Gear, from Grandma once she's freed
// (KoLmafia's coinmasters, and the wiki's crappy Mer-kin mask page): the mask for an aerated diving helmet and 3 pristine
// fish scales, the tailpiece for sea chaps, teflon swim fins and 3 pristine fish scales. The mask breathes underwater as
// the helmet does; the fins' Better Diver is found again by the dive gear check (as_getDiveGear). User, 2026-12-19: "what
// about the quest items, mask and trousers", after the School step had waited all day on "a Mer-kin disguise".
boolean as_getCrappyDisguise()
{
	if(have_outfit("Crappy Mer-kin Disguise"))
	{
		return true;
	}
	if(as_monkeeStep() < 9 && get_property("questS02Monkees") != "finished")
	{
		return false;	//Grandma's shop opens when she's freed
	}
	coinmaster grandma = $coinmaster[Grandma Sea Monkey];
	item mask = $item[crappy Mer-kin mask];
	item tail = $item[crappy Mer-kin tailpiece];
	item scale = $item[pristine fish scale];
	int scales = (available_amount(mask) > 0 ? 0 : 3) + (available_amount(tail) > 0 ? 0 : 3);
	if(!as_need(scales, scale, "the Crappy Mer-kin Disguise"))
	{
		return false;
	}
	if(available_amount(mask) == 0)
	{
		if(!as_need(1, $item[aerated diving helmet], "the crappy Mer-kin mask"))
		{
			return false;
		}
		as_info("Trading an aerated diving helmet and 3 pristine fish scales with Grandma for a crappy Mer-kin mask.");
		retrieve_item(1, $item[aerated diving helmet]);	//it may be worn
		buy(grandma, 1, mask);
	}
	if(available_amount(tail) == 0)
	{
		if(!as_need(1, $item[sea chaps], "the crappy Mer-kin tailpiece") || !as_need(1, $item[teflon swim fins], "the crappy Mer-kin tailpiece"))
		{
			return false;
		}
		as_info("Trading sea chaps, teflon swim fins and 3 pristine fish scales with Grandma for a crappy Mer-kin tailpiece.");
		retrieve_item(1, $item[sea chaps]);
		retrieve_item(1, $item[teflon swim fins]);
		buy(grandma, 1, tail);
	}
	if(!have_outfit("Crappy Mer-kin Disguise"))
	{
		as_warn("Grandma's trades didn't give the Crappy Mer-kin Disguise (mask " + available_amount(mask) + ", tailpiece " + available_amount(tail) + ").");
		return false;
	}
	return true;
}

// A Mer-kin outfit piece from Grandma: its crappy piece plus a part (KoLmafia's coinmasters: the scholar mask from the
// crappy mask and a facecowl, the tailpiece from the crappy tailpiece and a waistrope; the gladiator pieces from a
// headguard and a thighguard). The crappy piece comes from as_getCrappyDisguise.
boolean as_grandmaPiece(item piece, item crappy, item part)
{
	if(available_amount(piece) > 0)
	{
		return true;
	}
	if(available_amount(part) == 0 || (available_amount(crappy) == 0 && !as_getCrappyDisguise()))
	{
		return false;
	}
	retrieve_item(1, crappy);	//either may be worn
	retrieve_item(1, part);
	as_info("Trading a " + crappy + " and a " + part + " with Grandma for a " + piece + ".");
	buy($coinmaster[Grandma Sea Monkey], 1, piece);
	return available_amount(piece) > 0;
}

// The Scholar's Vestments, once the School has given the facecowl and waistrope (user, 2026-12-19: "it seems like you had
// missed part of the sea chain"; autogrim held both and its Library step stopped on "needs the Mer-kin Scholar's
// Vestments").
boolean as_getScholarVestments()
{
	if(have_outfit("Mer-kin Scholar's Vestments"))
	{
		return true;
	}
	as_grandmaPiece($item[Mer-kin scholar mask], $item[crappy Mer-kin mask], $item[Mer-kin facecowl]);
	as_grandmaPiece($item[Mer-kin scholar tailpiece], $item[crappy Mer-kin tailpiece], $item[Mer-kin waistrope]);
	return have_outfit("Mer-kin Scholar's Vestments");
}

// Raising Cane (teacher's lounge) gives the facecowl, then the waistrope. They only drop while the matching
// Scholar's Vestments piece isn't in inventory, which is always true here: we only come for a missing piece.
boolean as_schoolGear()
{
	if(!as_deepcityOpen() || !as_wantSchoolGear())
	{
		return false;
	}
	string disguise = "+outfit Mer-kin Gladiatorial Gear";
	if(!have_outfit("Mer-kin Gladiatorial Gear"))
	{
		disguise = as_getCrappyDisguise() ? "+outfit Crappy Mer-kin Disguise" : "";
	}
	if(disguise == "")
	{
		as_warn("The School needs a Mer-kin disguise other than the Scholar's Vestments for the facecowl and waistrope.");
		return false;
	}
	as_info("Mer-kin Elementary School: teacher's lounge for the " + (as_needFacecowl() ? "facecowl" : "waistrope")
		+ " (needed for the Scholar's Vestments; monitors may drop cheatsheets).");
	return as_seaAdv($location[Mer-kin Elementary School], disguise + ", " + NC_HUNT, "as_schoolFilter");
}

// ---------------------------------------------------------------- vocabulary

// each wordquiz used with a cheatsheet in inventory adds 10% (10 uses to 100%)
boolean as_merkinVocab()
{
	if(!as_deepcityOpen() || as_deepcityPath() != "scholar")
	{
		return false;
	}
	int target = as_setting("vocabTarget", "100").to_int();
	if(get_property("merkinVocabularyMastery").to_int() >= target)
	{
		return false;
	}
	//use cheatsheets found in the School while it's being visited anyway; otherwise buy (it's the only source)
	if(!as_fetch(1, $item[Mer-kin cheatsheet]))
	{
		if(as_wantSchoolGear())
		{
			return false;
		}
		if(!as_need(1, $item[Mer-kin cheatsheet], "Mer-kin vocabulary"))
		{
			return false;
		}
	}
	if(!as_need(1, $item[Mer-kin wordquiz], "Mer-kin vocabulary"))
	{
		return false;
	}
	as_info("Studying a Mer-kin wordquiz (vocabulary " + get_property("merkinVocabularyMastery") + "%).");
	use(1, $item[Mer-kin wordquiz]);
	return true;
}

// ---------------------------------------------------------------- dreadscroll clue 7: the worktea

// eating sushi you rolled yourself with a Mer-kin worktea in inventory reveals one dreadscroll clue
boolean as_workteaTried = false;

boolean as_workteaClue()
{
	//doesn't need the Deepcity or the dreadscroll: do it as soon as the Scholar route is planned and there's room
	if(as_workteaTried || as_deepcityPath() != "scholar" || get_property("dreadScroll7").to_int() != 0
		|| get_property("isMerkinHighPriest").to_boolean() || get_property("questS02Monkees") != "finished")
	{
		return false;
	}
	if(!autokol_sushiMatInstalled())
	{
		return false;
	}
	if(fullness_limit() - my_fullness() < 2)
	{
		//needs room for a nigiri. Fullness comes back at rollover, so put today's turns to use meanwhile;
		//tomorrow this runs before farm mode's sushi diet fills the stomach.
		if(as_libraryCluesDone() && as_setting("farmWhileWaiting", "true").to_boolean())
		{
			as_info("Waiting for the worktea clue: it needs 2 free fullness, which comes back at rollover. Run autosea again tomorrow before eating.");
			as_waitTurns = max(0, my_adventures() - as_advReserve());
		}
		return false;
	}
	as_workteaTried = true;
	if(!as_need(1, $item[Mer-kin worktea], "the worktea clue") || !as_need(1, $item[beefy fish meat], "the worktea clue")
		|| !as_need(1, $item[white rice], "the worktea clue"))
	{
		return false;
	}
	as_info("Eating sushi with a Mer-kin worktea for a dreadscroll clue.");
	cli_execute("create 1 beefy nigiri");
	return true;
}

// ---------------------------------------------------------------- the Library: dreadscroll and clues
// In Scholar's Vestments. The 6th Library encounter gives the Mer-kin dreadscroll. With it in hand:
//   clue 2: use a Mer-kin healscroll in a fight (reveal chance rises with vocabulary)
//   clue 5: use a Mer-kin killscroll in a fight
//   clues 1, 6, 8: Catalog Card books (choice 704, answered in choice.ash)
// Clues 3 (Deep Dark Visions) and 4 (Mer-kin knucklebone) aren't farmed; stage 3 guesses them.

boolean as_clueKnown(int n)
{
	return get_property("dreadScroll" + n).to_int() != 0;
}

// clues the Library can give
boolean as_libraryCluesDone()
{
	return as_clueKnown(1) && as_clueKnown(2) && as_clueKnown(5) && as_clueKnown(6) && as_clueKnown(8);
}

string as_libraryFilter(int round, monster enemy, string text)
{
	if(item_amount($item[Mer-kin dreadscroll]) == 0 || round > 1)
	{
		return autokol_spellFilter(round, enemy, text);
	}
	//the healscroll heals the monster, so it goes first; the killscroll finishes most Mer-kin outright
	if(!as_clueKnown(2) && item_amount($item[Mer-kin healscroll]) > 0)
	{
		return "item Mer-kin healscroll";
	}
	if(!as_clueKnown(5) && item_amount($item[Mer-kin killscroll]) > 0)
	{
		return "item Mer-kin killscroll";
	}
	//the rest of the fight is autokol's spell choice: handed back, SimpleSmack melee'd a researcher for 1 a round and lost
	//(autogrim, 2026-12-21, turns 3480-3481)
	return autokol_spellFilter(round, enemy, text);
}

// The scrolls for clues 2 and 5 are a 10% drop from one Library monster, and a combat script may have used up
// the ones you held before the dreadscroll turned up. So get the missing one (a few hundred meat in the mall)
// rather than adventure until one drops. A scroll that can't be got isn't asked for again this run.
boolean[item] as_scrollUnavailable;

void as_libraryScrolls()
{
	if(item_amount($item[Mer-kin dreadscroll]) == 0)
	{
		return;
	}
	void want(int clue, item scroll)
	{
		if(as_clueKnown(clue) || item_amount(scroll) > 0 || (as_scrollUnavailable contains scroll))
		{
			return;
		}
		if(!as_acquire(1, scroll))
		{
			as_scrollUnavailable[scroll] = true;
		}
	}
	want(2, $item[Mer-kin healscroll]);
	want(5, $item[Mer-kin killscroll]);
}

boolean as_merkinLibrary()
{
	if(!as_deepcityOpen() || as_deepcityPath() != "scholar" || get_property("isMerkinHighPriest").to_boolean())
	{
		return false;
	}
	//vocabulary first: it trims the Catalog Card to the clue books and raises the scroll reveal chances
	if(get_property("merkinVocabularyMastery").to_int() < as_setting("vocabTarget", "100").to_int())
	{
		return false;
	}
	if(item_amount($item[Mer-kin dreadscroll]) > 0 && as_libraryCluesDone())
	{
		return false;
	}
	if(!as_getScholarVestments())
	{
		as_warn("The Mer-kin Library needs the Mer-kin Scholar's Vestments.");
		return false;
	}
	as_libraryScrolls();
	string goal = item_amount($item[Mer-kin dreadscroll]) == 0 ? "the dreadscroll" : "dreadscroll clues";
	//with the dreadscroll and the Catalog Card clues done, all that's left is a scroll: if it couldn't be bought,
	//the Library is only worth the turns while a scroll can actually drop there
	boolean scrollOnly = item_amount($item[Mer-kin dreadscroll]) > 0 && as_clueKnown(1) && as_clueKnown(6) && as_clueKnown(8)
		&& (as_clueKnown(2) || item_amount($item[Mer-kin healscroll]) == 0)
		&& (as_clueKnown(5) || item_amount($item[Mer-kin killscroll]) == 0);
	if(scrollOnly)
	{
		goal = "a Mer-kin " + (as_clueKnown(5) ? "healscroll" : "killscroll") + " to drop";
	}
	as_info("Mer-kin Library: looking for " + goal + ".");
	as_dropWanted = scrollOnly;
	try
	{
		return as_seaAdv($location[Mer-kin Library], "+outfit Mer-kin Scholar's Vestments", "as_libraryFilter");
	}
	finally
	{
		as_dropWanted = false;
	}
}

// ---------------------------------------------------------------- stage 3a: reading the dreadscroll
// Fill in every known clue and guess the rest. Each wrong read costs a turn plus Deep-Tainted Mind
// (about 3 turns per wrong phrase) before you can read again. The effect's length tells how many phrases
// were wrong, so each new guess is chosen to agree with every earlier result (like Mastermind).
// KoLmafia records each read in dreadScrollGuesses as "12341234:wrong,..." and clears it on ascension. (autosea
// used to keep its own copy, which outlived the ascension: run 101 found no answer fitting its clues plus run
// 100's reads.)

int as_deepTaintedTurns()
{
	return have_effect($effect[Deep-Tainted Mind]);
}

int[int] as_dreadDigits(string s)
{
	int[int] d;
	for i from 0 to 7
	{
		d[i + 1] = s.char_at(i).to_int();
	}
	return d;
}

// the first full answer consistent with known clues and every earlier wrong read
string as_nextDreadGuess()
{
	int[int] known;
	int[int] unknown;
	for n from 1 to 8
	{
		known[n] = get_property("dreadScroll" + n).to_int();
		if(known[n] == 0)
		{
			unknown[count(unknown)] = n;
		}
	}
	string[int] history = get_property("dreadScrollGuesses").split_string(",");
	int k = count(unknown);
	int combos = 1;
	for i from 1 to k
	{
		combos *= 4;
	}
	for c from 0 to combos - 1
	{
		int[int] answer;
		foreach n, v in known
		{
			answer[n] = v;
		}
		int rest = c;
		foreach i, n in unknown
		{
			answer[n] = rest % 4 + 1;
			rest = rest / 4;
		}
		boolean consistent = true;
		foreach i, entry in history
		{
			string[int] parts = entry.split_string(":");
			if(count(parts) < 2 || length(parts[0]) != 8)
			{
				continue;
			}
			int[int] g = as_dreadDigits(parts[0]);
			int differ = 0;
			for n from 1 to 8
			{
				if(g[n] != answer[n])
				{
					differ += 1;
				}
			}
			if(differ != parts[1].to_int())
			{
				consistent = false;
				break;
			}
		}
		if(consistent)
		{
			string s = "";
			for n from 1 to 8
			{
				s += answer[n];
			}
			return s;
		}
	}
	return "";
}

// set when autosea must wait (e.g. Deep-Tainted Mind) and the quest loop should farm meanwhile
boolean as_readDreadscroll()
{
	if(!as_deepcityOpen() || as_deepcityPath() != "scholar" || get_property("isMerkinHighPriest").to_boolean())
	{
		return false;
	}
	if(item_amount($item[Mer-kin dreadscroll]) == 0 || !as_libraryCluesDone())
	{
		return false;
	}
	//clues you can simply look up: a Mer-kin knucklebone gives clue 4 (it's used up; autosea_keepKnucklebones
	//holds some back, e.g. for an 11,037 Leagues run), and Deep Dark Visions sometimes gives clue 3, even if
	//its damage beats you up (not every cast shows the phrase; a wrong guess only costs farmed turns)
	item bone = $item[Mer-kin knucklebone];
	if(!as_clueKnown(4) && available_amount(bone) > as_setting("keepKnucklebones", "0").to_int() && as_fetch(1, bone))
	{
		as_info("Using a Mer-kin knucklebone for dreadscroll clue 4.");
		use(1, bone);
	}
	//Deep Dark Visions only works with at least 500 max HP
	if(!as_clueKnown(3) && have_skill($skill[Deep Dark Visions]) && my_maxhp() >= 500 && my_mp() >= mp_cost($skill[Deep Dark Visions]))
	{
		as_info("Casting Deep Dark Visions for dreadscroll clue 3.");
		as_recover();
		use_skill(1, $skill[Deep Dark Visions]);
		as_recover();
	}
	//the worktea clue cuts 64 combinations to 16; wait for it unless told not to
	if(!as_clueKnown(7) && !as_setting("readWithoutWorktea", "false").to_boolean())
	{
		return false;
	}
	if(as_deepTaintedTurns() > 0)
	{
		as_waitTurns = as_deepTaintedTurns();
		as_info("Deep-Tainted Mind for " + as_waitTurns + " more turns before the dreadscroll can be read again.");
		return false;
	}
	if(my_adventures() < 3)
	{
		return false;
	}
	string guess = as_nextDreadGuess();
	if(guess == "")
	{
		as_stopReason = "No dreadscroll answer fits the known clues (dreadScroll1-8) and earlier reads (dreadScrollGuesses)."
			+ " That shouldn't happen: it's an autosea bug or a state it doesn't understand, so stopping.";
		as_warn(as_stopReason);
		return false;
	}
	as_ensureFishy();	//a wrong read costs 2 turns without Fishy
	as_info("Reading the Mer-kin dreadscroll: " + guess + ".");
	visit_url("inv_use.php?pwd&which=3&whichitem=" + $item[Mer-kin dreadscroll].to_int());
	string url = "choice.php?pwd&whichchoice=703&option=1";
	for n from 1 to 8
	{
		url += "&pro" + n + "=" + guess.char_at(n - 1);
	}
	visit_url(url);
	if(get_property("isMerkinHighPriest").to_boolean())
	{
		as_info("You're the Mer-kin High Priest now.");
		return true;
	}
	int taint = as_deepTaintedTurns();
	int wrong = taint > 0 ? (taint + 1) / 3 : 0;
	if(wrong == 0)
	{
		as_stopReason = "The dreadscroll read didn't give a result autosea recognises, so stopping.";
		as_warn(as_stopReason);
		set_property("autosea_readWithoutWorktea", "false");
		return false;
	}
	as_info(wrong + " phrase" + (wrong == 1 ? " was" : "s were") + " wrong; next guess after Deep-Tainted Mind wears off.");
	return true;
}

// ---------------------------------------------------------------- stage 3b: Yog-Urt
// Yog-Urt: 750 HP, physical-immune, stun-immune. Her More Like a Suckrament lasts 8 rounds minus one per
// equipped Mer-kin prayerbeads (5 with 3 beads). While it lasts: skills are disabled, base stats are capped at
// 30, you lose 80-90% of your HP each round, and ANY damage to her (yours or your familiar's) kills you.
// So: no familiar, no damage-dealing effects or gear, a different healing item each round (each combat item
// can only be used once in the fight), then spells once the Suckrament ends.

effect[int] AS_DAMAGE_EFFECTS;
AS_DAMAGE_EFFECTS[0] = $effect[Scarysauce];
AS_DAMAGE_EFFECTS[1] = $effect[Jalape&ntilde;o Saucesphere];
AS_DAMAGE_EFFECTS[2] = $effect[Spiky Shell];
AS_DAMAGE_EFFECTS[3] = $effect[Psalm of Pointiness];
AS_DAMAGE_EFFECTS[4] = $effect[Mayeaugh];
AS_DAMAGE_EFFECTS[5] = $effect[Feeling Nervous];

// items already used this fight: each works only once
boolean[item] as_yogUsed;
boolean as_yogFree = false;	// the Suckrament is over in this fight: from the next round on, what we lose is her hits
int as_yogHit = 0;			// her biggest hit so far
boolean as_yogLost = false;

// Healing items with the least each restores (99999 = full HP). Each item works only once per fight.
int[item] AS_YOG_HEALERS = {
	$item[Mer-kin healscroll]: 99999, $item[soggy used band-aid]: 99999, $item[scented massage oil]: 99999,
	$item[New Age healing crystal]: 500, $item[sew-on bandage]: 300, $item[extra-strength red potion]: 200,
	$item[plaid bandage]: 120, $item[red pixel potion]: 100, $item[red potion]: 100, $item[filthy poultice]: 80,
	$item[gauze garter]: 80, $item[cartoon heart]: 40, $item[green pixel potion]: 40, $item[palm-frond fan]: 35,
	$item[red plastic oyster egg]: 35, $item[Doc Galaktik's Ailment Ointment]: 35, $item[Doc Galaktik's Homeopathic Elixir]: 18,
	$item[cast]: 15
};

// The healers to buy when the ones you own can't cover the Suckrament (or leave too little for the kill): every kind
// in AS_YOG_HEALERS, cheapest first, within autosea_maxPrice. A short fixed list left autogrim at 2 of 5 rounds covered for
// days (2026-12-21: only two of its six restored the 483 a round needed without the gutgirdle).
item[int] as_yogBuyList()
{
	item[int] list;
	foreach it in AS_YOG_HEALERS
	{
		int cost = as_unitCost(it);
		if(cost > 0 && cost <= as_maxPrice()) list[count(list)] = it;
	}
	sort list by as_unitCost(value);
	return list;
}

// delevelers to throw alongside each Suckrament heal (Funkslinging): they lower her attack, and so her hits in the
// kill, without damaging her. The lasso's cut is a percentage, so it goes first; the mouthsoap's is flat.
item[int] AS_YOG_DELEVEL = {$item[sea lasso], $item[Mer-kin mouthsoap]};

// an unused deleveler to pair with a healer, or $item[none]
item as_yogDeleveler()
{
	if(!have_skill($skill[Ambidextrous Funkslinging]))
	{
		return $item[none];
	}
	foreach i, it in AS_YOG_DELEVEL
	{
		if(!(as_yogUsed contains it) && item_amount(it) > 0)
		{
			return it;
		}
	}
	return $item[none];
}

// combat MP restorers for after the Suckrament (it caps Mysticality at 30, cutting your MP), largest first
item[int] AS_YOG_MP = {
	$item[high-pressure seltzer bottle], $item[fancy blue potion], $item[unrefined Mountain Stream syrup],
	$item[blue pixel potion], $item[bottle of Monsieur Bubble], $item[Mountain Stream soda], $item[magical mystery juice],
	$item[Knob Goblin superseltzer], $item[blue potion], $item[gold star]
};


int as_beadsWorn()
{
	int n = 0;
	foreach s in $slots[acc1, acc2, acc3]
	{
		if(equipped_item(s) == $item[Mer-kin prayerbeads])
		{
			n += 1;
		}
	}
	return n;
}

// Max HP while the Suckrament is on: it caps base stats at 30, so it's about 33 plus what gear and effects add
// (never below your capped base Muscle, which is what the Mer-kin gutgirdle's -300 brings it down to).
int as_yogFightHP()
{
	return max(33, 33 + numeric_modifier("Maximum HP").to_int());
}

// the unused healer that restores at least `need`, as small as possible (keeping the big ones), or $item[none]
item as_yogSmallestHealer(int need, boolean[item] used)
{
	item best = $item[none];
	int bestRestore = 9999999;
	foreach it, minRestore in AS_YOG_HEALERS
	{
		if(!(used contains it) && item_amount(it) > 0 && minRestore >= need && minRestore < bestRestore)
		{
			best = it;
			bestRestore = minRestore;
		}
	}
	return best;
}

// the unused healer that restores the most, or $item[none]
item as_yogBiggestHealer(boolean[item] used)
{
	item best = $item[none];
	int bestRestore = -1;
	foreach it, minRestore in AS_YOG_HEALERS
	{
		if(!(used contains it) && item_amount(it) > 0 && minRestore > bestRestore)
		{
			best = it;
			bestRestore = minRestore;
		}
	}
	return best;
}

// how many Suckrament rounds the healers you hold can cover, a different one each round; `plan` gets the ones used
int as_yogPlan(boolean[item] plan)
{
	int loss = ceil(0.9 * as_yogFightHP());
	int covered = 0;
	for r from 1 to 8 - as_beadsWorn()
	{
		item it = as_yogSmallestHealer(loss, plan);
		if(it == $item[none])
		{
			break;
		}
		plan[it] = true;
		covered += 1;
	}
	return covered;
}

string as_yogFilter(int round, monster enemy, string text)
{
	if(have_effect($effect[More Like a Suckrament]) > 0)
	{
		//heal what's missing with the smallest healer that covers it, keeping the big ones for later; no damage at all
		item it = as_yogSmallestHealer(my_maxhp() - my_hp(), as_yogUsed);
		if(it != $item[none])
		{
			as_yogUsed[it] = true;
			//with Funkslinging, throw a deleveler with it; otherwise ", none": exactly one item. Left alone, KoLmafia
			//would add a second copy (each item only works once this fight) or a damage item such as a seal tooth,
			//which kills you during the Suckrament.
			item delevel = as_yogDeleveler();
			if(delevel != $item[none])
			{
				as_yogUsed[delevel] = true;
				return "item " + it + ", " + delevel;
			}
			return "item " + it + ", none";
		}
		//no single healer covers it: with Funkslinging, two of the biggest together
		it = as_yogBiggestHealer(as_yogUsed);
		if(it == $item[none])
		{
			return "abort";	//nothing safe left to do
		}
		as_yogUsed[it] = true;
		item second = have_skill($skill[Ambidextrous Funkslinging]) ? as_yogBiggestHealer(as_yogUsed) : $item[none];
		if(second == $item[none])
		{
			return "item " + it + ", none";
		}
		as_yogUsed[second] = true;
		return "item " + it + ", " + second;
	}
	//the kill: she hits about every round (Attack 400). While you can take her biggest hit so far, cast; otherwise one heal,
	//and look again (user, 2026-12-05 and 2026-12-30: "if it can take a hit then hit, otherwise heal to full"). Healing
	//below two hits lost on 2026-12-30: at 213 max HP and hits of 82, a full heal was back under two hits after the next
	//one, so it healed eight rounds in a row until the healers ran out. Until her first hit, KoLmafia's estimate stands in.
	if(as_yogFree)
	{
		as_yogHit = max(as_yogHit, as_biggestHit(text));
	}
	as_yogFree = true;
	int hit = as_yogHit > 0 ? as_yogHit : max(45, autokol_monsterDamage(enemy));
	skill strongest = autokol_strongestSpell(enemy, false);
	if(my_hp() <= hit)
	{
		item it = as_yogBiggestHealer(as_yogUsed);
		if(it != $item[none])
		{
			as_yogUsed[it] = true;
			//with Funkslinging, restore MP in the same round if the spell is short of it
			if(have_skill($skill[Ambidextrous Funkslinging]) && strongest != $skill[none] && my_mp() < mp_cost(strongest))
			{
				foreach i, mpItem in AS_YOG_MP
				{
					if(!(as_yogUsed contains mpItem) && item_amount(mpItem) > 0)
					{
						as_yogUsed[mpItem] = true;
						return "item " + it + ", " + mpItem;
					}
				}
			}
			item delevel = as_yogDeleveler();
			if(delevel != $item[none])
			{
				as_yogUsed[delevel] = true;
				return "item " + it + ", " + delevel;
			}
			return "item " + it + ", none";
		}
	}
	//she's immune to physical damage and soft-caps a hit at about 100: the strongest spell kills fastest, and every
	//round costs HP, so cast it while MP lasts, restoring MP before falling back to cheaper spells
	if(strongest != $skill[none] && my_mp() >= mp_cost(strongest))
	{
		return "skill " + strongest;
	}
	foreach i, it in AS_YOG_MP
	{
		if(!(as_yogUsed contains it) && item_amount(it) > 0)
		{
			as_yogUsed[it] = true;
			return "item " + it + ", none";
		}
	}
	skill cheaper = autokol_strongestSpell(enemy, true);
	if(cheaper != $skill[none])
	{
		return "skill " + cheaper;
	}
	return "abort";	//no MP and nothing left to restore it: attacking does nothing to her
}

// everything checked before entering; returns a reason it isn't safe, or ""
string as_yogProblem()
{
	if(my_familiar() != $familiar[none])
	{
		return "a familiar is out";
	}
	foreach i, eff in AS_DAMAGE_EFFECTS
	{
		if(have_effect(eff) > 0)
		{
			return eff + " is active";
		}
	}
	foreach mod in $strings[Damage Aura, Sporadic Damage Aura, Thorns]
	{
		if(numeric_modifier(mod) != 0)
		{
			return "your gear or effects have " + mod;
		}
	}
	if(as_beadsWorn() < 3 && !(as_beadsWorn() == 2 && have_equipped($item[Mer-kin gutgirdle])))
	{
		return "fewer than 3 Mer-kin prayerbeads (or 2 with the Mer-kin gutgirdle) are worn";
	}
	if(!have_outfit("Mer-kin Scholar's Vestments") || !is_wearing_outfit("Mer-kin Scholar's Vestments"))
	{
		return "the Mer-kin Scholar's Vestments aren't worn";
	}
	if(autokol_strongestSpell($monster[Yog-Urt, Elder Goddess of Hatred], false) == $skill[none])
	{
		return "no damage spell to kill her with afterwards (she's immune to physical damage)";
	}
	int mpItems = 0;
	foreach i, it in AS_YOG_MP
	{
		if(item_amount(it) > 0)
		{
			mpItems += 1;
		}
	}
	if(mpItems < 3)
	{
		return "only " + mpItems + " kinds of combat MP restorer in inventory (the Suckrament cuts your MP; want 3 or more)";
	}
	//each Suckrament round costs 80-90% of max HP, and needs a different healer that covers it
	boolean[item] plan;
	int rounds = 8 - as_beadsWorn();
	int covered = as_yogPlan(plan);
	if(covered < rounds)
	{
		return "max HP in the Suckrament would be about " + as_yogFightHP() + " (a loss of up to " + ceil(0.9 * as_yogFightHP())
			+ " a round), and only " + covered + " of its " + rounds + " rounds have a different healer that restores that much";
	}
	//the kill takes about 7 rounds of her hits: enough HP for that, or spare healers to top up
	int hit = max(45, autokol_monsterDamage($monster[Yog-Urt, Elder Goddess of Hatred]));
	int spare = 0;
	foreach it in AS_YOG_HEALERS
	{
		if(!(plan contains it) && item_amount(it) > 0)
		{
			spare += 1;
		}
	}
	if(my_maxhp() + spare * 80 < 7 * hit)
	{
		return "the kill would take about 7 of her hits (" + hit + " each) and you'd have " + my_maxhp() + " HP plus " + spare
			+ " spare healers; get more healers";
	}
	return "";
}

// Yog-Urt's gear: the maximizer statement, then prayerbeads in the accessory slots the gutgirdle leaves
void as_yogWear(string gear, boolean useGirdle)
{
	autokol_maximize(gear, false);		// takes off what -equip names first
	int beads = useGirdle ? 2 : 3;
	foreach s in $slots[acc1, acc2, acc3]
	{
		if(beads > 0 && equipped_item(s) != $item[Mer-kin gutgirdle])
		{
			equip(s, $item[Mer-kin prayerbeads]);
			beads -= 1;
		}
	}
}

// One of an item for Yog-Urt when none is held anywhere (as_acquire takes our closet, Hagnk's and store first, so it
// fills the gap and buys no extras). When it's Meat that's short, the quest loop farms Meat to cover it, and the next
// try buys it (user, 2026-12-21: "farm if there's insufficient meat").
boolean as_yogGet(item it)
{
	if(as_acquire(1, it))
	{
		return true;
	}
	int price = as_unitCost(it);
	if(price > 0 && price <= as_maxPrice() && my_meat() - price < as_questMeatReserve())
	{
		as_info("Short of Meat for " + it + " (about " + price + ") for Yog-Urt; farming Meat first.");
		as_meatShort = true;
		as_meatShortTarget = max(as_meatShortTarget, as_questMeatReserve() + price);
	}
	return false;
}

boolean as_yogUrt()
{
	if(as_yogLost || !as_deepcityOpen() || !get_property("isMerkinHighPriest").to_boolean() || get_property("yogUrtDefeated").to_boolean())
	{
		return false;
	}
	string mode = as_setting("yogUrt", "true");
	if(mode == "false")
	{
		return false;
	}
	//prepare: no familiar, no damage sources, Scholar's Vestments plus 3 prayerbeads, healers in hand
	use_familiar($familiar[none]);
	foreach i, eff in AS_DAMAGE_EFFECTS
	{
		if(have_effect(eff) > 0)
		{
			cli_execute("uneffect " + eff);
		}
	}
	as_fetch(1, $item[soggy used band-aid]);
	if(item_amount($item[soggy used band-aid]) == 0 && shop_amount($item[soggy used band-aid]) > 0)
	{
		take_shop(1, $item[soggy used band-aid]);
	}
	as_acquire(3, $item[Mer-kin prayerbeads]);
	//three kinds of combat MP restorer for after the Suckrament (as_yogProblem wants 3): the cheapest kinds not held, within
	//autosea_maxPrice (the audit, 2026-12-19: the fight was refused for want of them, and nothing got them)
	item[int] mpKinds;
	int heldKinds = 0;
	foreach i, it in AS_YOG_MP
	{
		if(item_amount(it) > 0 || as_fetch(1, it))
		{
			heldKinds += 1;
		}
		else
		{
			mpKinds[count(mpKinds)] = it;
		}
	}
	sort mpKinds by as_unitCost(value);
	foreach i, it in mpKinds
	{
		if(heldKinds >= 3)
		{
			break;
		}
		if(as_unitCost(it) <= as_maxPrice() && as_acquire(1, it))
		{
			heldKinds += 1;
		}
	}
	if(have_skill($skill[Ambidextrous Funkslinging]))
	{
		as_acquire(1, $item[Mer-kin mouthsoap]);	//a deleveler to pair with a heal (about 110)
	}
	//fight gear: spell power, and damage reduction against her hits; nothing that caps or cuts your stats or adds
	//Monster Level. Max HP stays normal: the big healers cover the Suckrament, and HP carries you through the kill.
	//The Mer-kin gutgirdle (-300 max HP, no stat penalty) is the best answer to the Suckrament: with base stats capped
	//at 30, it drops max HP to its floor (about 30), so each round costs ~27 and any healer covers it. Once the
	//Suckrament ends your stats come back and so does most of your HP, for the kill. It takes an accessory slot, so
	//two prayerbeads: six Suckrament rounds instead of five.
	item girdle = $item[Mer-kin gutgirdle];
	//bought when none is held (it was only ever fetched, so an account without one never used the plan: autogrim, 2026-12)
	boolean useGirdle = as_setting("yogGutgirdle", "true").to_boolean() && can_equip(girdle) && as_yogGet(girdle);
	if(!useGirdle && as_meatShort)
	{
		//the girdle is coming once Meat is farmed: no big healers for the plan without it meanwhile
		as_warn("Not fighting Yog-Urt yet: farming Meat for the Mer-kin gutgirdle first.");
		return false;
	}
	string gear = "sea, mysticality, 0.5 spell damage, 3 dr, 0.3 hp, 0.3 mp, -1 ml, +outfit Mer-kin Scholar's Vestments, -familiar, "
		+ "-equip Drip harness, -equip PARTY HARD T-shirt, -equip red shirt" + (useGirdle ? ", +equip Mer-kin gutgirdle" : "");
	as_yogWear(gear, useGirdle);
	//gear that adds flat max HP undoes the girdle (sea salt scrubs' +400 left 212 HP in the Suckrament, more than the
	//healers held could cover): while they can't cover every round, leave off the worn piece that adds the most, and redo
	for pass from 1 to 3
	{
		boolean[item] plan;
		if(!useGirdle || as_yogPlan(plan) >= 8 - as_beadsWorn())
		{
			break;
		}
		item worst = $item[none];
		float most = 0;
		foreach s in $slots[hat, back, shirt, weapon, off-hand, pants, acc1, acc2, acc3]
		{
			item it = equipped_item(s);
			float hp = numeric_modifier(it, "Maximum HP");
			if(hp > most && !it.to_string().contains_text(","))	//a comma would split the maximizer statement
			{
				worst = it;
				most = hp;
			}
		}
		if(worst == $item[none])
		{
			break;
		}
		as_info("Leaving off the " + worst + " (+" + most.to_int() + " max HP): it would undo the Mer-kin gutgirdle.");
		//autokol_maximize (in as_yogWear) takes it off first: the maximizer's -equip alone left the sea salt scrubs on
		//through three passes on 2026-12-21, and the Suckrament cost 213 a round instead of about 30
		gear += ", -equip " + worst;
		as_yogWear(gear, useGirdle);
	}
	if(useGirdle)
	{
		as_info("Wearing the Mer-kin gutgirdle and two prayerbeads: the Suckrament will cost about "
			+ ceil(0.9 * as_yogFightHP()) + " HP a round for " + (8 - as_beadsWorn()) + " rounds.");
	}
	//buy the cheapest big healers still needed to cover every Suckrament round (within autosea_maxPrice)
	int loss = ceil(0.9 * as_yogFightHP());
	item[int] buyList = as_yogBuyList();
	foreach i, it in buyList
	{
		boolean[item] plan;
		if(as_yogPlan(plan) >= 8 - as_beadsWorn())
		{
			break;
		}
		if(item_amount(it) == 0 && AS_YOG_HEALERS[it] >= loss)
		{
			as_yogGet(it);
		}
	}
	//and a reserve for the kill when what's left after the Suckrament plan falls short
	foreach i, it in buyList
	{
		if(!as_yogProblem().contains_text("the kill"))
		{
			break;
		}
		if(item_amount(it) == 0)
		{
			as_yogGet(it);
		}
	}
	autokol_mpCheapest(min(my_maxmp(), 200));
	restore_hp(my_maxhp());
	string problem = as_yogProblem();
	if(problem != "")
	{
		as_warn("Not fighting Yog-Urt yet: " + problem + ".");
		return false;
	}
	if(mode == "dryrun")
	{
		boolean[item] plan;
		as_yogPlan(plan);
		string healers = "";
		foreach it in plan
		{
			healers += (healers == "" ? "" : ", ") + it;
		}
		as_info("Yog-Urt dry run: ready. " + (8 - as_beadsWorn()) + " Suckrament rounds losing up to " + ceil(0.9 * as_yogFightHP())
			+ " HP each, covered by " + healers + ". Then spells, with " + my_maxhp() + " HP against her hits of about "
			+ max(45, autokol_monsterDamage($monster[Yog-Urt, Elder Goddess of Hatred])) + ". Set autosea_yogUrt = true to fight.");
		return false;
	}
	as_ensureFishy();
	as_info("Entering the Mer-kin Temple to face Yog-Urt.");
	//take the Temple choices here, so the fight is always run with as_yogFilter, never handed to a CCS
	string choiceScript = get_property("choiceAdventureScript");
	set_property("choiceAdventureScript", "");
	clear(as_yogUsed);	//each healing item works once per fight
	as_yogFree = false;
	as_yogHit = 0;
	visit_url("sea_merkin.php?action=temple");
	//Temple choices 710 (Enter), 711 (Drink), 712 (IÄ YOG-URT!) lead into the fight; 713 after it
	for i from 1 to 4
	{
		if(handling_choice() && $ints[710, 711, 712] contains last_choice())
		{
			//false: don't let KoLmafia fight the combat these lead into with your normal combat settings (an attack
			//during the Suckrament kills you); the fight is run below with as_yogFilter
			run_choice(1, false);
		}
	}
	if(current_round() > 0)
	{
		run_combat("as_yogFilter");
	}
	//after the win the game offers "Finish her off" (choice 713), which gives the Pantaloons of Hatred. KoLmafia only
	//sees it once the choice page is loaded.
	if(!handling_choice())
	{
		visit_url("choice.php");
	}
	if(handling_choice() && last_choice() == 713)
	{
		as_info("Finishing Yog-Urt off.");
		run_choice(1);
	}
	set_property("choiceAdventureScript", choiceScript);
	if(get_property("yogUrtDefeated").to_boolean() || available_amount(as_hatredItem()) > 0)
	{
		as_info("Yog-Urt is defeated.");
		return true;
	}
	as_yogLost = true;
	as_warn("The Yog-Urt fight didn't end in a win. Not trying again this run; check the CLI and session log.");
	return true;
}

// ---------------------------------------------------------------- the Gladiator route: Gymnasium, Grandma, Colosseum
// (wiki: Mer-kin Gymnasium, Ators Gonna Ate, Mer-kin Colosseum, Mer-kin Gladiatorial Gear; KoLmafia's coinmasters.)
// The Gymnasium, in any Mer-kin disguise, has a noncombat locker (choice 701) that gives one of the headguard, thighguard,
// dragnet, switchblade and dodgeball you don't hold yet. It only turns up once the Colosseum has turned you away this
// ascension, and more often with more combat. Grandma makes the gladiator mask from a crappy Mer-kin mask and the
// headguard, the tailpiece from a crappy tailpiece and the thighguard. In the Gladiatorial Gear the Colosseum's 15
// fights follow in order (balldodger, netdragger, bladeswitcher, four times, then their three champions), and each
// gladiator's special moves are answered by a skill from one of the weapons: the dragnet's against balldodgers, the
// switchblade's against netdraggers, the dodgeball's against bladeswitchers. A High Priest (the dreadscroll read) isn't
// let in.

boolean as_gladiatorOpen()
{
	return as_deepcityOpen() && as_deepcityPath() == "gladiator" && !get_property("isMerkinGladiatorChampion").to_boolean()
		&& !get_property("isMerkinHighPriest").to_boolean();
}

// still wanted from the locker: the headguard and thighguard until Grandma has made them into the outfit
boolean as_gymItemNeeded(item it)
{
	if(it == $item[Mer-kin headguard] && available_amount($item[Mer-kin gladiator mask]) > 0)
	{
		return false;
	}
	if(it == $item[Mer-kin thighguard] && available_amount($item[Mer-kin gladiator tailpiece]) > 0)
	{
		return false;
	}
	return available_amount(it) == 0;
}

boolean as_gymItemsNeeded()
{
	foreach it in AS_GYM_ITEMS
	{
		if(as_gymItemNeeded(it))
		{
			return true;
		}
	}
	return false;
}

// Once an ascension, ask at the Colosseum door without the Gladiatorial Gear: being turned away is what lets the locker
// appear. Takes no turn.
void as_colosseumDoor()
{
	if(get_property("autosea_colosseumDenied").to_int() == my_ascensions() || have_outfit("Mer-kin Gladiatorial Gear"))
	{
		return;
	}
	if(is_wearing_outfit("Mer-kin Gladiatorial Gear"))
	{
		return;	//would walk in and start a fight
	}
	string page = visit_url("adventure.php?snarfblat=" + $location[Mer-kin Colosseum].id);
	if(page.contains_text("only letting in Mer-kin gladiators") || page.contains_text("gladiator disguise"))
	{
		as_info("Turned away at the Mer-kin Colosseum, as planned: the Gymnasium's locker can turn up now.");
		set_property("autosea_colosseumDenied", my_ascensions());
	}
	else
	{
		as_warn("The Mer-kin Colosseum door didn't give the expected refusal; the Gymnasium's locker may not turn up.");
		set_property("autosea_colosseumDenied", my_ascensions());	//not asked again: the page is in the session log
	}
}

// the Gladiatorial Gear and the three weapons. The headguard and thighguard are only traded once the weapons are in: the
// locker gives only what you don't hold, so holding them keeps it from giving them again.
boolean as_gladiatorGear()
{
	if(!as_gladiatorOpen())
	{
		return false;
	}
	if(!as_gymItemsNeeded())
	{
		if(have_outfit("Mer-kin Gladiatorial Gear"))
		{
			return false;
		}
		boolean mask = as_grandmaPiece($item[Mer-kin gladiator mask], $item[crappy Mer-kin mask], $item[Mer-kin headguard]);
		boolean tail = as_grandmaPiece($item[Mer-kin gladiator tailpiece], $item[crappy Mer-kin tailpiece], $item[Mer-kin thighguard]);
		if(mask && tail && have_outfit("Mer-kin Gladiatorial Gear"))
		{
			as_info("The Mer-kin Gladiatorial Gear is complete.");
			return true;
		}
		as_warn("Grandma's trades didn't give the Mer-kin Gladiatorial Gear (mask " + available_amount($item[Mer-kin gladiator mask])
			+ ", tailpiece " + available_amount($item[Mer-kin gladiator tailpiece]) + ").");
		return false;
	}
	string disguise = "";
	foreach outfit in $strings[Mer-kin Gladiatorial Gear, Crappy Mer-kin Disguise, Mer-kin Scholar's Vestments]
	{
		if(disguise == "" && have_outfit(outfit))
		{
			disguise = "+outfit " + outfit;
		}
	}
	if(disguise == "" && as_getCrappyDisguise())
	{
		disguise = "+outfit Crappy Mer-kin Disguise";
	}
	if(disguise == "")
	{
		as_warn("The Mer-kin Gymnasium needs a Mer-kin disguise (the Crappy Mer-kin Disguise comes from Grandma once she's freed).");
		return false;
	}
	as_colosseumDoor();
	string missing = "";
	foreach it in AS_GYM_ITEMS
	{
		missing += as_gymItemNeeded(it) ? (missing == "" ? "" : ", ") + it : "";
	}
	as_info("Mer-kin Gymnasium: looking for its locker (still to get: " + missing + ").");
	return as_seaAdv($location[Mer-kin Gymnasium], disguise + ", " + COMBAT_HUNT);
}

// delevelers that do no damage, and what each use takes off a monster's Attack and Defense; a dark porquoise ring doubles
// them (Shub-Jigguwatt; the Colosseum uses none, as each takes a round in which a special move lands)
// (wiki: Deleveling, Percentage Deleveling; the jam band bootleg is the record the user meant, 2026-12-19)
float[item] AS_DELEVELERS = {$item[jam band bootleg]: 0.50, $item[crayon shavings]: 0.30, $item[electronics kit]: 0.25,
	$item[rattler rattle]: 0.25};

float as_delevelMult()
{
	return have_equipped($item[dark porquoise ring]) ? 2 : 1;
}

// the delevelers you hold, strongest first, up to `uses`
item[int] as_delevelPlan(int uses)
{
	item[int] plan;
	item[int] kinds;
	foreach it in AS_DELEVELERS
	{
		kinds[count(kinds)] = it;
	}
	sort kinds by -AS_DELEVELERS[value];
	foreach i, it in kinds
	{
		for n from 1 to item_amount(it)
		{
			if(count(plan) < uses)
			{
				plan[count(plan)] = it;
			}
		}
	}
	return plan;
}

// what's left of a monster's Attack and Defense after the plan
float as_delevelFactor(item[int] plan)
{
	float f = 1;
	foreach i, it in plan
	{
		f *= max(0.0, 1 - AS_DELEVELERS[it] * as_delevelMult());
	}
	return f;
}

int as_shubDamage(float atk);	//a hit's damage to you from Attack `atk`, below

// the gladiator the Colosseum sends after `won` rounds won, and the weapon whose skills answer its moves
monster as_colosseumMonster(int won)
{
	switch(won)
	{
		case 12: return $monster[Georgepaul, the Balldodger];
		case 13: return $monster[Johnringo, the Netdragger];
		case 14: return $monster[Ringogeorge, the Bladeswitcher];
	}
	switch(won % 3)
	{
		case 0: return $monster[Mer-kin balldodger];
		case 1: return $monster[Mer-kin netdragger];
	}
	return $monster[Mer-kin bladeswitcher];
}

item as_colosseumWeapon(int won)
{
	switch(won % 3)
	{
		case 0: return $item[Mer-kin dragnet];
		case 1: return $item[Mer-kin switchblade];
	}
	return $item[Mer-kin dodgeball];
}

// each special move is announced by a bold word, and one weapon skill answers it (wiki: Mer-kin Colosseum). The skills
// unlock with underwater critical hits wielding that weapon (5, 10 and 15; as_gladiatorTrainee, tasks.ash).
string[string] AS_COLOSSEUM_COUNTERS = {
	"gain": "Net Gain", "loss": "Net Loss", "neutrality": "Net Neutrality",
	"sling": "Blade Sling", "rolls": "Blade Roller", "runner": "Blade Runner",
	"bust": "Ball Bust", "sweat": "Ball Sweat", "sack": "Ball Sack"
};

int AS_COLOSSEUM_ROUNDS = 25;	//fights are planned within 25 rounds; KoL ends a fight at 30
int as_colosseumReflectUntil = 0;	//a bladeswitcher's "bust" sends your damage back at you for 10 rounds
skill as_colosseumSpell = $skill[none];	//the spell route's one cast (as_colosseum); none = the weapon route
boolean as_colosseumNeutral = false;	//an uncountered "neutrality": everything you do deals 1 for the rest of the fight

string as_colosseumFilter(int round, monster enemy, string text)
{
	if(round <= 1)
	{
		as_colosseumReflectUntil = 0;
	}
	//Curse of Weaksauce makes the fight winnable while attacks can't land yet, but it has to go in before a debuff does
	//(user, 2026-12-23), so never on a round whose move is one: it goes in on the first round with no move to block (below).
	//Cast first thing regardless, as until 2026-12-23, it let the netdragger's "rolls" land in rounds 8 and 11 (Nettled,
	//Moxie -300%: hits of 57-62 became 96-107, and round 11 was lost). Itchy Curse Finger only makes
	//a curse quick to cast, before the enemy can act (user, 2026-12-23), and not here: a hit followed all 7 of that day's
	//opening curses, against 23 of 904 in other zones that month.
	string page = text.to_lower_case();
	foreach word, name in AS_COLOSSEUM_COUNTERS
	{
		if(!page.contains_text("<b>" + word + "</b>"))
		{
			continue;
		}
		//skills 7085-7093 run dodgeball, dragnet, switchblade, three each in the order they're learned
		skill sk = name.to_skill();
		int n = sk.to_int() - 7085;
		item w = n < 3 ? $item[Mer-kin dodgeball] : (n < 6 ? $item[Mer-kin dragnet] : $item[Mer-kin switchblade]);
		//"sling" is only a heal, with nothing to heal while attacks can't land: the curse can go in on it
		if(word == "sling" && as_colosseumSpell == $skill[none])
		{
			string early = as_weaksauce(round, enemy, AS_COLOSSEUM_ROUNDS);
			if(early != "")
			{
				return early;
			}
		}
		//a boss that acted first announces a move every round (wiki: Mer-kin Colosseum; 31 of 31 on 2026-12-23), so there may
		//be no free round for the curse. "bust" sends our damage back for 10 rounds: while attacks can't land there's next to
		//none to send, so the curse goes in on that (user, 2026-12-23: "casting on bust and then using non-damaging attacks
		//whilst debuffed may also work"); until it passes, his other moves are blocked and the free rounds heal (below)
		if(word == "bust" && enemy.boss && as_colosseumSpell == $skill[none] && as_landChance(as_estDefense(enemy, round)) <= 0)
		{
			string early = as_weaksauce(round, enemy, AS_COLOSSEUM_ROUNDS);
			if(early != "")
			{
				as_colosseumReflectUntil = round + 10;
				return early;
			}
		}
		if(have_equipped(w) && as_gladiatorMoves(w) > n % 3)
		{
			return "skill " + sk;
		}
		if(word == "bust")
		{
			as_colosseumReflectUntil = round + 10;
		}
		if(word == "neutrality")
		{
			as_colosseumNeutral = true;
		}
	}
	//while your damage comes back at you, heal instead of hitting (wiki: "use low-damage items or skills, or heal yourself,
	//until it passes")
	if(round < as_colosseumReflectUntil)
	{
		foreach sk in $skills[Cannelloni Cocoon, Tongue of the Walrus, Lasagna Bandages]
		{
			if(have_skill(sk) && my_mp() >= mp_cost(sk))
			{
				return "skill " + sk;
			}
		}
	}
	//the spell route: the planned cast, again if the first didn't finish it, while it can still do damage
	skill sp = as_colosseumSpell;
	if(sp != $skill[none] && !as_colosseumNeutral && my_mp() >= mp_cost(sp) && (sp != $skill[Shrap] || item_amount($item[warbear whosit]) > 0))
	{
		return "skill " + sp;
	}
	//the weapon route: the curse (on a round with no move to block) while attacks can't land every time, then attack
	//(the ordinary gladiators just get hit, with the weapon that counters them, user 2026-12-19). No deleveling items: each
	//takes a round, and a round not spent blocking lets a special move land (user, 2026-12-19)
	string curse = as_weaksauce(round, enemy, AS_COLOSSEUM_ROUNDS);
	if(curse != "")
	{
		return curse;
	}
	return "attack";
}

// ---------------------------------------------------------------- the Colosseum's two routes
// User, 2026-12-19: "it's worth keeping both strategies in mind" - training the weapons is slow but reliable, a spell
// that kills in one cast is quick, and each run must pay its own way (no spell bought for one run). So:
//  - the spell route: a spell you already have that kills the gladiator in one cast, before it acts (the ordinary ones
//    have Init -10000; a boss needs KoL's jump chance at 100). It runs before training ends only when it covers every
//    fight still to come.
//  - the weapon route, once all nine moves are learned: the round-by-round plan below must kill it before your HP runs
//    out, with the curse and the counter skills.
// Each route may buy boosts (skills, held items, mall potions up to autosea_maxPrice) only when their priced gain closes
// the gap.

// the gladiator after `won` rounds won, and its HP (the ordinary ones grow 50 a round won)
int as_colosseumHp(int won)
{
	monster m = as_colosseumMonster(won);
	return won >= 12 ? monster_hp(m) : 750 + 50 * won;
}

// the Colosseum's one-cast spells, rows of the shared table (autokol_spells). The Hobopolis spells hit only once on
// their first cast (wiki: Awesome Balls of Fire), and Stuffed Mortar Shell lands a round late, so neither kills in one.
autokol_spell[int] as_oneCastSpells()
{
	autokol_spell[int] list;
	foreach sk in $skills[Saucegeyser, Weapon of the Pastalord, Fearful Fettucini, Shrap]
	{
		list[count(list)] = autokol_spellOf(sk);
	}
	return list;
}

boolean as_spellUsable(skill sk)
{
	if(!have_skill(sk) || mp_cost(sk) > my_maxmp())
	{
		return false;
	}
	int whosit = mall_price($item[warbear whosit]);
	return sk != $skill[Shrap] || item_amount($item[warbear whosit]) > 0 || (whosit > 0 && whosit <= as_maxPrice());
}

float as_spellLeast(autokol_spell sp, monster m)
{
	return autokol_spellDamageLow(sp, m);
}

// the cheapest usable one-cast spell that kills every gladiator from `first` to `last` rounds won with `extra`
// Mysticality-equivalent points of boosts; whosits for Shrap cost Meat, so MP spells come first
skill as_colosseumSpellFor(int first, int last, float extra)
{
	foreach i, sp in as_oneCastSpells()
	{
		if(!as_spellUsable(sp.sk))
		{
			continue;
		}
		float perMyst = sp.coef * (1 + numeric_modifier("Spell Damage Percent") / 100) * sp.hits;
		boolean all = true;
		for r from first to last
		{
			monster m = as_colosseumMonster(r);
			if(as_spellLeast(sp, m) + extra * perMyst < as_colosseumHp(r) || (r >= 12 && jump_chance(m) < 100))
			{
				all = false;
				break;
			}
		}
		if(all)
		{
			return sp.sk;
		}
	}
	return $skill[none];
}

// maximizer weights for the first usable one-cast spell's damage, per point of Mysticality: Mysticality itself, Spell
// Damage Percent (the whole pre-multiplier damage per 100%) and flat Spell Damage
string as_spellTerms()
{
	foreach i, sp in as_oneCastSpells()
	{
		if(!as_spellUsable(sp.sk))
		{
			continue;
		}
		float pct = 1 + numeric_modifier("Spell Damage Percent") / 100;
		float raw = sp.low + sp.coef * my_buffedstat($stat[Mysticality]) + numeric_modifier("Spell Damage");
		return "mysticality, " + to_string(raw / 100 / (sp.coef * pct), "%.2f") + " spell damage percent, "
			+ to_string(1 / sp.coef, "%.2f") + " spell damage";
	}
	return "mysticality, spell damage percent";
}

// The round the curse goes in, 0 for never: the first with no move to block. On 2026-12-23 a move came in about 1 round in
// 4 with one move known (won 3-5), 1 in 2 with two and 2 in 3 with all three. A boss has one every round once he acts, so
// it's round 1 if we act first (as_colosseumFirst), else on the move that lets it in, 1 in 3: Johnringo's "sling",
// Ringogeorge's "bust". All of Georgepaul's do harm.
boolean as_colosseumAssumeFirst = false;	//plan as if we act first, before paying for it
int as_colosseumCurseRound(int won)
{
	if(won >= 12)
	{
		if(as_colosseumAssumeFirst || autokol_jumpChance(as_colosseumMonster(won)) >= 1)
		{
			return 1;
		}
		return won == 12 ? 0 : 3;
	}
	return won < 6 ? 1 : (won < 9 ? 2 : 3);
}

// the weapon fight, round by round: the curse (as_colosseumCurseRound) when you know it, the hit chance and damage of each attack as
// Attack and Defense fall, and the gladiator's hit every round (the top of its roll, as if it always lands; the
// curse costs a round even with Itchy Curse Finger, whose quick cast doesn't work on the Colosseum's monsters, wiki:
// Mer-kin Colosseum). Blocking a move is an attack like any other (Georgepaul's 1,400 HP went in 5 blocks and Johnringo's
// 1,500 in 7 on 2026-12-23), so a boss's fight counts every round, but none for the 10 after a curse cast on "bust".
// `extra` is attack-stat points from boosts not yet used. Returns "" when it dies first, or why not.
float as_colosseumLoss;	//the share of max HP a winning plan expects to lose
string as_colosseumPlan(int won, float extra)
{
	monster m = as_colosseumMonster(won);
	float atk0 = monster_attack(m);
	float def0 = monster_defense(m);
	float hp = as_colosseumHp(won);
	skill ws = $skill[Curse of Weaksauce];
	int cast = have_skill(ws) && my_maxmp() >= mp_cost(ws) ? as_colosseumCurseRound(won) : 0;
	boolean curse = cast > 0;
	float fall = curse ? 0.03 * atk0 : 0;
	int reflected = won == 14 && cast > 1 ? cast + 10 : 0;	//Ringogeorge's "bust"
	float power = as_attackPower(extra);
	float dealt = 0;
	float taken = 0;
	for r from 1 to AS_COLOSSEUM_ROUNDS
	{
		float k = curse ? max(0, r - cast) : 0;
		float def = def0 - fall * k;
		if(r != cast && (r < cast || r > reflected))
		{
			dealt += as_landChanceAt(power, def) * as_attackDamage(power, def);
		}
		if(dealt >= hp)
		{
			as_colosseumLoss = taken / max(1, my_maxhp());
			return "";
		}
		taken += as_shubDamage(max(0.0, atk0 - fall * k));
		if(taken >= my_maxhp() * 0.9)
		{
			return "its hits would take " + round(taken) + " of " + my_maxhp() + " HP by round " + r + ", with " + round(hp - dealt)
				+ " of its " + round(hp) + " HP left (attack " + round(power) + " against Defense " + round(def0) + ")";
		}
	}
	return "it would still have " + round(hp - dealt) + " of its " + round(hp) + " HP after " + AS_COLOSSEUM_ROUNDS
		+ " rounds (attack " + round(power) + " against Defense " + round(def0) + ")";
}

string as_colosseumWaitSaid = "";
int as_colosseumWaitAt = -100;	//planning re-gears and prices mall potions, so a waiting Colosseum is planned again every 10 turns

boolean as_colosseumWait(string why)
{
	as_colosseumWaitAt = my_turncount();
	if(why != as_colosseumWaitSaid)
	{
		as_info("Mer-kin Colosseum waits: " + why + ".");
		as_colosseumWaitSaid = why;
	}
	return false;
}

// Boosts and doubling down (user, 2026-12-19: "if you've invested in the fight and there's a loss, maybe add an extra
// potion and try again, and more, and more... basically doubling down"; "potions however can be drunk before the fight";
// "cheapest per point first with a doubling total budget"). Each fight has a total budget for potions: autosea_maxPrice
// at first, doubling with each level, never over a tenth of the Meat on hand (the quest's Meat reserve still holds).
// At level 0 the cheapest boosts per point are bought only as far as the plan then says it wins, and none at all when the
// budget can't close the gap. A fight lost after potions (or a whosit) were spent on it raises this round's level and goes
// again at once, while the potions still run, now buying the cheapest per point until the doubled budget is spent. A
// loss with nothing spent waits, as nothing would be wasted; so does a level that would add nothing (its budget no higher,
// or nothing new on offer within it), and the level starts again.
// Kept as "ascension:round:level" in autosea_colosseumPush.
int as_colosseumLevel(int won)
{
	string[int] parts = split_string(get_property("autosea_colosseumPush"), ":");
	if(count(parts) == 3 && parts[0].to_int() == my_ascensions() && parts[1].to_int() == won)
	{
		return parts[2].to_int();
	}
	return 0;
}

void as_colosseumSetLevel(int won, int level)
{
	set_property("autosea_colosseumPush", my_ascensions() + ":" + won + ":" + level);
}

// the fight's total potion budget at `level`
int as_colosseumCap(int level)
{
	float cap = as_setting("maxPrice", "25000").to_float() * (2.0 ** min(level, 20));
	return round(min(cap, max(as_setting("maxPrice", "25000").to_float(), my_meat() / 10.0)));
}

// whether a route wins round `won` (the spell route: every round to `last`) with `extra` points of boosts
boolean as_colosseumWins(string route, int won, int last, float extra)
{
	if(route == "weapon")
	{
		return as_colosseumPlan(won, extra) == "";
	}
	return as_colosseumSpellFor(won, last, extra) != $skill[none];
}

// whether a win would cost over half of max HP: worth turning the dial further, on cheap boosts only (user, 2026-12-23: "the
// level of buffing the dial to turn for danger"). Round 11 was planned as a win that day, bought nothing, and was lost.
boolean as_colosseumRisky(string route, int won, float extra)
{
	return route == "weapon" && as_colosseumPlan(won, extra) == "" && as_colosseumLoss > AUTOKOL_DANGER_TARGET;
}

float as_boostPerTurn(as_boost b)
{
	return b.cost <= 0 ? 0.0 : b.cost / max(1.0, numeric_modifier(b.it, "Effect Duration"));
}

// the boosts to use before a fight, cheapest per point first within `budget` (see Boosts and doubling down above): as far
// as the plan needs to win, then cheap ones (AUTOKOL_DIAL_TURN_CAP Meat a turn together) while the win is a risky one
as_boost[int] as_colosseumPick(string expr, int budget, int level, string route, int won, int last)
{
	as_boost[int] picked;
	boolean wins = as_colosseumWins(route, won, last, 0);
	if(level == 0 && wins && !as_colosseumRisky(route, won, 0))
	{
		return picked;
	}
	float extra = 0;
	int spent = 0;
	float cheap = AUTOKOL_DIAL_TURN_CAP - autokol_dialRunning();
	foreach i, b in as_boostOffers(expr, budget)
	{
		if(spent + b.cost > budget || (level == 0 && wins && as_boostPerTurn(b) > cheap))
		{
			continue;
		}
		if(level == 0 && wins)
		{
			cheap -= as_boostPerTurn(b);
		}
		picked[count(picked)] = b;
		extra += b.score;
		spent += b.cost;
		wins = as_colosseumWins(route, won, last, extra);
		if(level == 0 && wins && !as_colosseumRisky(route, won, extra))
		{
			return picked;
		}
	}
	if(level == 0 && !wins)
	{
		as_boost[int] none;
		return none;	//the budget can't close the gap: buy nothing
	}
	return picked;
}

// uses the picked boosts; true when any of them was an item (bought or held), so a loss doubles down
boolean as_colosseumBoost(as_boost[int] picked)
{
	boolean items = false;
	int spent = 0;
	foreach i, b in picked
	{
		if(as_boostApply(b))
		{
			items = items || b.it != $item[none];
			spent += b.cost;
			if(b.it != $item[none] && b.cost > 0)
			{
				autokol_dialNote(effect_modifier(b.it, "Effect"), as_boostPerTurn(b));
			}
		}
	}
	if(count(picked) > 0)
	{
		as_info("Mer-kin Colosseum boosts: " + count(picked) + " used, about " + spent + " Meat spent.");
	}
	return items;
}

// Acting first against a boss (user, 2026-12-23: "maybe a lack of initiative"): his first move isn't out yet, so the curse
// goes in free. Their initiative is 100, and grimwiz lost the roll in all 54 boss fights of 2026. Only when the plan needs
// it: gear with initiative wanted up to a sure first move, then cheap initiative potions (AUTOKOL_DIAL_TURN_CAP), bought
// only if they get there and the fight is then won in that gear. Returns the gear hints now worn that do it; "" puts the
// usual gear back on.
string as_colosseumFirst(monster boss, int won, string gear, string statTerm, int budget)
{
	skill ws = $skill[Curse of Weaksauce];
	if(won < 12 || !have_skill(ws) || my_maxmp() < mp_cost(ws) || (as_colosseumPlan(won, 0) == "" && as_colosseumLoss <= AUTOKOL_DANGER_TARGET))
	{
		return "";
	}
	if(autokol_jumpChance(boss) >= 1)
	{
		return gear;
	}
	int need = max(autokol_sureJumpInit(boss), monster_initiative(boss));
	//initiative up to a sure first move, as a priced, capped gain: the first move is worth a turn, each point its share
	//(autokol_needGain). HELD BACK: it was the bare need "1 initiative <need>max", which the gear value scales up
	//against everything else in the outfit (see NC_HUNT in util.ash; user, 2026-12-15: "prioritising one thing will make
	//compramises that break the goal in different ways").
	string quick = gear + ", " + autokol_needGain("initiative", autokol_turnValue(my_meat()) / max(1, need), need);
	boolean ready = false;
	if(as_equipForSea(quick))
	{
		float gap = need - numeric_modifier("Initiative");
		as_boost[int] take;
		if(autokol_jumpChance(boss) < 1)
		{
			float cheap = AUTOKOL_DIAL_TURN_CAP - autokol_dialRunning();
			foreach i, b in as_boostOffers("initiative", budget)
			{
				if(gap <= 0)
				{
					break;
				}
				if(as_boostPerTurn(b) > cheap)
				{
					continue;
				}
				take[count(take)] = b;
				cheap -= as_boostPerTurn(b);
				gap -= b.score;
			}
		}
		if(gap <= 0 || autokol_jumpChance(boss) >= 1)
		{
			as_colosseumAssumeFirst = true;
			ready = as_colosseumPlan(won, 0) == "" || count(as_colosseumPick(statTerm, budget, 0, "weapon", won, won)) > 0;
			as_colosseumAssumeFirst = false;
			if(ready && count(take) > 0)
			{
				as_colosseumBoost(take);
			}
			ready = ready && autokol_jumpChance(boss) >= 1;
		}
	}
	if(ready)
	{
		as_info("Acting first against " + boss + ": initiative " + round(numeric_modifier("Initiative")) + " of the " + need + " wanted, so the curse goes in before his first move.");
		return quick;
	}
	as_info("Can't be sure to act first against " + boss + " and win (initiative " + round(numeric_modifier("Initiative")) + " of " + need + " in gear for it); the curse waits for a move that lets it in.");
	as_equipForSea(gear);
	return "";
}

boolean as_colosseumFight(string gear, monster next, boolean invested)
{
	as_dangerMonster = next;
	as_fightPlanned = true;
	as_colosseumNeutral = false;
	as_fightReset();
	int won = get_property("lastColosseumRoundWon").to_int();
	int turnsBefore = my_turncount();
	try
	{
		boolean went = as_seaAdv($location[Mer-kin Colosseum], gear, "as_colosseumFilter");
		//only a turn spent is a lost round: the first visit is "Your Big Entrance", a free non-combat (2026-12-23: read as a
		//lost round 1, it sent 34 turns to farming)
		if(went && my_turncount() > turnsBefore && get_property("lastColosseumRoundWon").to_int() == won)
		{
			if(invested)
			{
				int level = as_colosseumLevel(won) + 1;
				as_colosseumSetLevel(won, level);
				as_info("Lost round " + (won + 1) + " (" + next + ") with potions spent on it: doubling down (level " + level
					+ ", a budget of " + as_colosseumCap(level) + " Meat).");
			}
			else
			{
				as_colosseumWait("round " + (won + 1) + " (" + next + ") was lost although the plan said it would be won");
			}
		}
		return went;
	}
	finally
	{
		as_dangerMonster = $monster[none];
		as_fightPlanned = false;
		as_colosseumSpell = $skill[none];
	}
	return false;
}

boolean as_colosseum()
{
	if(!as_gladiatorOpen() || !have_outfit("Mer-kin Gladiatorial Gear"))
	{
		return false;
	}
	if(my_turncount() - as_colosseumWaitAt < 10)
	{
		return false;
	}
	int won = get_property("lastColosseumRoundWon").to_int();
	monster next = as_colosseumMonster(won);
	item weapon = as_colosseumWeapon(won);
	boolean trained = as_gladiatorTrained();
	int level = as_colosseumLevel(won);
	if(level > 1 && as_colosseumCap(level) <= as_colosseumCap(level - 1))
	{
		as_colosseumSetLevel(won, 0);
		return as_colosseumWait("round " + (won + 1) + " (" + next + ") was lost at the most autosea will spend on it (a budget of "
			+ as_colosseumCap(level) + " Meat); planning again from the start");
	}
	set_location($location[Mer-kin Colosseum]);
	int budget = as_colosseumCap(level);
	as_maxPriceOverride = budget;
	try
	{
		//the weapon route, once training is done
		string why = "";
		if(trained)
		{
			//this route fights with the gladiator weapon, so its gear is valued on weapon damage alone (user, 2026-12-23: "weapon
			//only if using the quest weapons, if burning down with huge spells then not"): that day 5 of 7 outfits chosen here,
			//Ringogeorge's too, were spell gear. The spell route below has its own hints.
			string gear = "weapononly, +outfit Mer-kin Gladiatorial Gear";
			boolean wield = available_amount(weapon) > 0 && can_equip(weapon);
			string statTerm = wield && weapon_type(weapon) == $stat[Moxie] ? "moxie" : "muscle";	//its attack stat
			if(wield)
			{
				gear += ", +equip " + weapon + ", " + statTerm;
			}
			if(as_equipForSea(gear))
			{
				string first = as_colosseumFirst(next, won, gear, statTerm, budget);
				if(first != "")
				{
					gear = first;
				}
				as_boost[int] picked = as_colosseumPick(statTerm, budget, level, "weapon", won, won);
				if(level > 0 && count(picked) == 0)
				{
					as_colosseumSetLevel(won, 0);
					return as_colosseumWait("round " + (won + 1) + " (" + next + ") was lost, and nothing more is on offer within a budget of "
						+ budget + " Meat; planning again from the start");
				}
				boolean invested = as_colosseumBoost(picked);
				why = as_colosseumPlan(won, 0);
				if(why == "")
				{
					as_info("Mer-kin Colosseum: round " + (won + 1) + " of 15, against a " + next + (wield ? ", wielding the " + weapon : "") + ".");
					return as_colosseumFight(gear, next, invested);
				}
			}
		}

		//the spell route: this fight once trained, every fight left before that
		int last = trained ? won : 14;
		boolean anySpell = false;
		foreach i, sp in as_oneCastSpells()
		{
			anySpell = anySpell || as_spellUsable(sp.sk);
		}
		if(anySpell)
		{
			string gear = "+outfit Mer-kin Gladiatorial Gear, " + as_spellTerms();
			if(as_equipForSea(gear))
			{
				string boostExpr = as_spellTerms();
				as_boost[int] picked = as_colosseumPick(boostExpr, budget, level, "spell", won, last);
				if(level > 0 && count(picked) == 0)
				{
					as_colosseumSetLevel(won, 0);
					return as_colosseumWait("round " + (won + 1) + " (" + next + ") was lost, and nothing more is on offer within a budget of "
						+ budget + " Meat; planning again from the start");
				}
				boolean invested = as_colosseumBoost(picked);
				skill sp = as_colosseumSpellFor(won, last, 0);
				if(sp != $skill[none])
				{
					if(sp == $skill[Shrap] && item_amount($item[warbear whosit]) == 0 && !as_acquire(1, $item[warbear whosit]))
					{
						return as_colosseumWait("no warbear whosit for Shrap");
					}
					if(my_mp() < mp_cost(sp))
					{
						restore_mp(mp_cost(sp));
					}
					if(my_mp() < mp_cost(sp))
					{
						return as_colosseumWait("not enough MP for " + sp);
					}
					as_info("Mer-kin Colosseum: round " + (won + 1) + " of 15, against a " + next + ", one cast of " + sp + ".");
					as_colosseumSpell = sp;
					return as_colosseumFight(gear, next, invested || sp == $skill[Shrap]);
				}
			}
		}

		if(why == "")
		{
			why = "the Gladiatorial Gear couldn't go on with a way to breathe";
		}
		if(!trained)
		{
			return as_colosseumWait("training the gladiator weapons (Status shows the moves learned), and no spell you have kills every gladiator left in one cast");
		}
		return as_colosseumWait("round " + (won + 1) + " (" + next + "): " + why + "; no spell you have kills it in one cast either");
	}
	finally
	{
		as_maxPriceOverride = 0;
	}
	return false;
}

// ---------------------------------------------------------------- Shub-Jigguwatt
// 10,000 HP, Attack and Defense 4,000, stun-immune, 95% elemental resistance (wiki: Shub-Jigguwatt, Elder God of Violence).
// Any damage but a plain attack (a spell, a familiar, retaliation gear or effects, a damaging item) brings a bolt for 20% of
// max HP, doubling each time. A hit over 500 is cut to 500 + (Z - 500)^0.6. As he wakes you lose all your MP, and HP equal
// to half of it. So: no familiar and no damage sources, plain attacks with Muscle (or Moxie, ranged) well over his
// Defense, damage reduction, and delevelers that do no damage to cut his Attack and Defense first.

int AS_SHUB_DELEVEL_USES = 3;	//each one is a round of his hits at full strength
boolean as_shubLost = false;
boolean as_shubBlocked = false;	//not ready, and said so: not prepared again this run
int as_shubDelevelsUsed;
item[int] as_shubFightPlan;	//the delevelers planned as the fight starts (the held amounts drop as they're used)

// a plain attack's damage against Defense `def` (as_attackDamage), cut by his soft cap, and the chance it lands
float as_shubLands;

int as_shubHit(float def)
{
	as_shubLands = as_landChance(def);
	float z = as_attackDamage(as_attackPower(), def);
	if(z > 500)
	{
		z = 500 + floor((z - 500) ** 0.6);
	}
	return floor(z);
}

// his hit with Attack `atk` (wiki: Weapon Damage, monster damage: the top of his 20-25% roll)
int as_shubDamage(float atk)
{
	float absorb = autokol_absorbShare();	//Damage Absorption as measured (autokol_common.ash)
	float raw = max(0.0, atk - my_buffedstat($stat[Moxie])) + 0.25 * atk - numeric_modifier("Damage Reduction");
	return ceil(max(0.0, raw) * (1 - absorb));
}

// everything checked before entering, with the gear on; returns a reason it isn't safe, or ""
string as_shubProblem()
{
	if(my_familiar() != $familiar[none])
	{
		return "a familiar is out (its attacks would anger him)";
	}
	foreach i, eff in AS_DAMAGE_EFFECTS
	{
		if(have_effect(eff) > 0)
		{
			return eff + " is active";
		}
	}
	foreach mod in $strings[Damage Aura, Sporadic Damage Aura, Thorns, Sporadic Thorns]
	{
		if(numeric_modifier(mod) != 0)
		{
			return "your gear or effects have " + mod;
		}
	}
	if(!is_wearing_outfit("Mer-kin Gladiatorial Gear"))
	{
		return "the Mer-kin Gladiatorial Gear isn't worn";
	}
	item[int] plan = as_delevelPlan(AS_SHUB_DELEVEL_USES);
	float factor = as_delevelFactor(plan);
	float def = 4000 * factor;
	float atk = 4000 * factor + monster_level_adjustment();
	int hit = as_shubHit(def);
	if(hit <= 0 || as_shubLands <= 0)
	{
		item w = equipped_item($slot[weapon]);
		string statText = w != $item[none] && weapon_type(w) == $stat[Moxie] ? "Moxie " + my_buffedstat($stat[Moxie]) + " (three quarters counts, ranged)"
			: "Muscle " + my_buffedstat($stat[Muscle]);
		return "your plain attacks wouldn't land: " + statText + " against his Defense of about " + floor(def)
			+ (count(plan) > 0 ? " after " + count(plan) + " deleveler" + (count(plan) == 1 ? "" : "s") : "");
	}
	int killRounds = ceil(10000 / (hit * as_shubLands));
	int delevelRounds = have_skill($skill[Ambidextrous Funkslinging]) ? (count(plan) + 1) / 2 : count(plan);
	if(killRounds + delevelRounds > 25)
	{
		return "the kill would take about " + killRounds + " rounds (hits of about " + hit + ", landing " + round(100 * as_shubLands)
			+ "% of the time): too long a fight";
	}
	int hpNeeded = my_mp() / 2 + delevelRounds * as_shubDamage(4000 + monster_level_adjustment()) + killRounds * as_shubDamage(atk);
	if(my_maxhp() < hpNeeded)
	{
		return "he'd take about " + hpNeeded + " HP over the fight (" + killRounds + " rounds of hits of about " + as_shubDamage(atk)
			+ " after " + count(plan) + " deleveler" + (count(plan) == 1 ? "" : "s") + ", plus half your MP as he wakes), and you have "
			+ my_maxhp() + "; more Moxie, Damage Absorption, Damage Reduction or max HP would do it";
	}
	return "";
}

// heals while his next hit could finish you, then the delevelers, then plain attacks
string as_shubFilter(int round, monster enemy, string text)
{
	int hit = as_shubDamage(monster_attack());
	if(my_hp() <= hit * 3 / 2)
	{
		boolean[item] noneUsed;
		item it = as_yogBiggestHealer(noneUsed);
		if(it != $item[none])
		{
			//", none": exactly one item. Left alone, KoLmafia may add a second, such as a damaging one, which angers him
			return "item " + it + ", none";
		}
	}
	item[int] plan = as_shubFightPlan;
	if(as_shubDelevelsUsed < count(plan))
	{
		item first = plan[as_shubDelevelsUsed];
		as_shubDelevelsUsed += 1;
		if(have_skill($skill[Ambidextrous Funkslinging]) && as_shubDelevelsUsed < count(plan))
		{
			item second = plan[as_shubDelevelsUsed];
			as_shubDelevelsUsed += 1;
			return "item " + first + ", " + second;
		}
		return "item " + first + ", none";
	}
	return "attack";
}

boolean as_shub()
{
	if(as_shubLost || as_shubBlocked || !as_deepcityOpen() || !get_property("isMerkinGladiatorChampion").to_boolean()
		|| get_property("shubJigguwattDefeated").to_boolean())
	{
		return false;
	}
	string mode = as_setting("shub", "true");
	if(mode == "false")
	{
		return false;
	}
	use_familiar($familiar[none]);
	foreach i, eff in AS_DAMAGE_EFFECTS
	{
		if(have_effect(eff) > 0)
		{
			cli_execute("uneffect " + eff);
		}
	}
	//attack with whichever stat hits harder: Muscle in melee, or three quarters of Moxie with a ranged weapon
	boolean ranged = floor(my_buffedstat($stat[Moxie]) * 0.75) > my_buffedstat($stat[Muscle]);
	string gear = "sea, 1 " + (ranged ? "moxie" : "muscle") + ", 0.5 weapon damage, 1 weapon damage percent, 0.5 moxie, 3 da, 2 dr, 0.3 hp, -1 ml, "
		+ (ranged ? "-melee" : "melee") + ", +outfit Mer-kin Gladiatorial Gear, -familiar, -equip Pigsticker of Violence, "
		+ "-equip spiky turtle shoulderpads, -equip plastic pumpkin bucket, -equip V for Vivala mask"
		+ (available_amount($item[dark porquoise ring]) > 0 ? ", +equip dark porquoise ring" : "");
	autokol_maximize(gear, false);
	//delevelers within autosea_maxPrice, and only when the fight would be in reach with them
	foreach it in AS_DELEVELERS
	{
		if(count(as_delevelPlan(AS_SHUB_DELEVEL_USES)) >= AS_SHUB_DELEVEL_USES)
		{
			break;
		}
		if(item_amount(it) == 0 && as_unitCost(it) <= as_maxPrice())
		{
			as_acquire(AS_SHUB_DELEVEL_USES - count(as_delevelPlan(AS_SHUB_DELEVEL_USES)), it);
		}
	}
	restore_hp(my_maxhp());
	string problem = as_shubProblem();
	if(problem != "")
	{
		as_warn("Not fighting Shub-Jigguwatt yet: " + problem + ".");
		as_shubBlocked = true;
		return false;
	}
	//never missing or fumbling a plain attack (wiki: gremlin juice and a handful of hand chalk), when they're cheap enough
	foreach it in $items[gremlin juice, handful of hand chalk]
	{
		effect eff = effect_modifier(it, "Effect");
		if(eff != $effect[none] && have_effect(eff) == 0 && as_unitCost(it) <= as_maxPrice() && as_acquire(1, it))
		{
			use(1, it);
		}
	}
	if(mode == "dryrun")
	{
		item[int] plan = as_delevelPlan(AS_SHUB_DELEVEL_USES);
		float factor = as_delevelFactor(plan);
		as_info("Shub-Jigguwatt dry run: ready. Hits of about " + as_shubHit(4000 * factor) + " landing " + round(100 * as_shubLands)
			+ "% after " + count(plan) + " delevelers, his hits about " + as_shubDamage(4000 * factor + monster_level_adjustment())
			+ ", with " + my_maxhp() + " HP. Set autosea_shub = true to fight.");
		as_shubBlocked = true;
		return false;
	}
	as_ensureFishy();
	as_info("Entering the Mer-kin Temple to face Shub-Jigguwatt.");
	string choiceScript = get_property("choiceAdventureScript");
	set_property("choiceAdventureScript", "");
	as_shubDelevelsUsed = 0;
	as_shubFightPlan = as_delevelPlan(AS_SHUB_DELEVEL_USES);
	string page = visit_url("sea_merkin.php?action=temple");
	if(page.contains_text("The temple is empty"))
	{
		set_property("choiceAdventureScript", choiceScript);
		as_info("The Mer-kin Temple is empty: its boss is done for this ascension.");
		as_shubBlocked = true;
		return false;
	}
	//Temple choices 706 (In The Temple of Violence), 707 (Flex Your Pecs: his blessing), 708 (Don't Falter at the Altar)
	//lead into the fight; 709 after it
	for i from 1 to 4
	{
		if(handling_choice() && $ints[706, 707, 708] contains last_choice())
		{
			run_choice(1, false);	//the fight is run below with as_shubFilter, never your normal combat settings
		}
	}
	if(current_round() > 0)
	{
		run_combat("as_shubFilter");
	}
	if(!handling_choice())
	{
		visit_url("choice.php");
	}
	if(handling_choice() && last_choice() == 709)
	{
		as_info("Finishing Shub-Jigguwatt off.");
		run_choice(1);
	}
	set_property("choiceAdventureScript", choiceScript);
	if(get_property("shubJigguwattDefeated").to_boolean() || available_amount(as_violenceItem()) > 0)
	{
		as_info("Shub-Jigguwatt is defeated.");
		return true;
	}
	as_shubLost = true;
	as_warn("The Shub-Jigguwatt fight didn't end in a win. Not trying again this run; check the CLI and session log.");
	return true;
}
