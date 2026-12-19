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
		&& get_property("_olfactionsUsed").to_int() < 3 && my_mp() >= mp_cost($skill[Transcendent Olfaction]) + 20)
	{
		return "skill Transcendent Olfaction";
	}
	return "";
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
		return "";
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
	return "";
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

// cheap healers to buy when the ones you own can't cover the Suckrament (or leave too little for the kill), cheapest
// first: the small ones suit the Mer-kin gutgirdle's ~27-a-round loss and keep the full-HP ones for the kill
item[int] AS_YOG_BUY = {$item[New Age healing crystal], $item[palm-frond fan], $item[cartoon heart], $item[green pixel potion],
	$item[scented massage oil], $item[sew-on bandage]};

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
	//the kill: she hits about every round (Attack 400), so heal before two hits could finish you
	int hit = max(45, expected_damage(enemy));
	skill strongest = $skill[none];
	foreach sk in $skills[Saucegeyser, Weapon of the Pastalord, Saucestorm, Cannelloni Cannon, Stream of Sauce]
	{
		if(have_skill(sk))
		{
			strongest = sk;
			break;
		}
	}
	if(my_hp() <= 2 * hit)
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
	skill best = $skill[none];
	foreach sk in $skills[Saucegeyser, Weapon of the Pastalord, Saucestorm, Cannelloni Cannon, Stream of Sauce]
	{
		if(have_skill(sk))
		{
			best = sk;
			break;
		}
	}
	if(best != $skill[none] && my_mp() >= mp_cost(best))
	{
		return "skill " + best;
	}
	foreach i, it in AS_YOG_MP
	{
		if(!(as_yogUsed contains it) && item_amount(it) > 0)
		{
			as_yogUsed[it] = true;
			return "item " + it + ", none";
		}
	}
	foreach sk in $skills[Saucestorm, Cannelloni Cannon, Stream of Sauce]
	{
		if(have_skill(sk) && my_mp() >= mp_cost(sk))
		{
			return "skill " + sk;
		}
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
	boolean spell = have_skill($skill[Saucestorm]) || have_skill($skill[Saucegeyser]) || have_skill($skill[Cannelloni Cannon])
		|| have_skill($skill[Weapon of the Pastalord]) || have_skill($skill[Stream of Sauce]);
	if(!spell)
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
	int hit = max(45, expected_damage($monster[Yog-Urt, Elder Goddess of Hatred]));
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
	maximize(gear, false);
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
	boolean useGirdle = as_setting("yogGutgirdle", "true").to_boolean() && can_equip(girdle)
		&& (item_amount(girdle) > 0 || as_fetch(1, girdle));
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
	foreach i, it in AS_YOG_BUY
	{
		boolean[item] plan;
		if(as_yogPlan(plan) >= 8 - as_beadsWorn())
		{
			break;
		}
		if(item_amount(it) == 0 && AS_YOG_HEALERS[it] >= loss)
		{
			as_acquire(1, it);
		}
	}
	//and a reserve for the kill when what's left after the Suckrament plan falls short
	foreach i, it in AS_YOG_BUY
	{
		if(!as_yogProblem().contains_text("the kill"))
		{
			break;
		}
		if(item_amount(it) == 0)
		{
			as_acquire(1, it);
		}
	}
	restore_mp(min(my_maxmp(), 200));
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
			+ max(45, expected_damage($monster[Yog-Urt, Elder Goddess of Hatred])) + ". Set autosea_yogUrt = true to fight.");
		return false;
	}
	as_ensureFishy();
	as_info("Entering the Mer-kin Temple to face Yog-Urt.");
	//take the Temple choices here, so the fight is always run with as_yogFilter, never handed to a CCS
	string choiceScript = get_property("choiceAdventureScript");
	set_property("choiceAdventureScript", "");
	clear(as_yogUsed);	//each healing item works once per fight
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

int as_colosseumReflectUntil = 0;	//a bladeswitcher's "bust" sends your damage back at you for 10 rounds

string as_colosseumFilter(int round, monster enemy, string text)
{
	if(round <= 1)
	{
		as_colosseumReflectUntil = 0;
	}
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
		if(have_equipped(w) && as_gladiatorMoves(w) > n % 3)
		{
			return "skill " + sk;
		}
		if(word == "bust")
		{
			as_colosseumReflectUntil = round + 10;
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
	//the ordinary gladiators just get hit, with the weapon that counters them (user, 2026-12-19)
	return "attack";
}

boolean as_colosseum()
{
	if(!as_gladiatorOpen() || !have_outfit("Mer-kin Gladiatorial Gear"))
	{
		return false;
	}
	if(!as_gladiatorTrained())
	{
		return false;	//pearl farming trains the weapons; Status shows the moves learned
	}
	int won = get_property("lastColosseumRoundWon").to_int();
	monster next = as_colosseumMonster(won);
	item weapon = as_colosseumWeapon(won);
	string gear = "+outfit Mer-kin Gladiatorial Gear";
	boolean wield = available_amount(weapon) > 0 && can_equip(weapon);
	if(wield)
	{
		gear += ", +equip " + weapon + ", " + (weapon_type(weapon) == $stat[Moxie] ? "moxie" : "muscle");	//its attack stat
	}
	as_info("Mer-kin Colosseum: round " + (won + 1) + " of 15, against a " + next + (wield ? ", wielding the " + weapon : "") + ".");
	//the danger check judges the gladiator that comes next, not the champions still rounds away
	as_dangerMonster = next;
	try
	{
		return as_seaAdv($location[Mer-kin Colosseum], gear, "as_colosseumFilter");
	}
	finally
	{
		as_dangerMonster = $monster[none];
	}
}

// ---------------------------------------------------------------- Shub-Jigguwatt
// 10,000 HP, Attack and Defense 4,000, stun-immune, 95% elemental resistance (wiki: Shub-Jigguwatt, Elder God of Violence).
// Any damage but a plain attack (a spell, a familiar, retaliation gear or effects, a damaging item) brings a bolt for 20% of
// max HP, doubling each time. A hit over 500 is cut to 500 + (Z - 500)^0.6. As he wakes you lose all your MP, and HP equal
// to half of it. So: no familiar and no damage sources, plain attacks with Muscle (or Moxie, ranged) well over his
// Defense, damage reduction, and delevelers that do no damage to cut his Attack and Defense first.

// delevelers that do no damage, and what each use takes off his Attack and Defense; a dark porquoise ring doubles them
float[item] AS_SHUB_DELEVEL = {$item[crayon shavings]: 0.30, $item[electronics kit]: 0.25, $item[rattler rattle]: 0.25};
int AS_SHUB_DELEVEL_USES = 3;	//each one is a round of his hits at full strength
boolean as_shubLost = false;
boolean as_shubBlocked = false;	//not ready, and said so: not prepared again this run
int as_shubDelevelsUsed;
item[int] as_shubFightPlan;	//the delevelers planned as the fight starts (the held amounts drop as they're used)

float as_shubDelevelMult()
{
	return have_equipped($item[dark porquoise ring]) ? 2 : 1;
}

// the delevelers you hold, strongest first, up to the planned uses
item[int] as_shubDelevelPlan()
{
	item[int] plan;
	item[int] kinds;
	foreach it in AS_SHUB_DELEVEL
	{
		kinds[count(kinds)] = it;
	}
	sort kinds by -AS_SHUB_DELEVEL[value];
	foreach i, it in kinds
	{
		for n from 1 to item_amount(it)
		{
			if(count(plan) < AS_SHUB_DELEVEL_USES)
			{
				plan[count(plan)] = it;
			}
		}
	}
	return plan;
}

// what's left of his Attack and Defense after the plan
float as_shubFactor(item[int] plan)
{
	float f = 1;
	foreach i, it in plan
	{
		f *= max(0.0, 1 - AS_SHUB_DELEVEL[it] * as_shubDelevelMult());
	}
	return f;
}

// a plain attack's damage against Defense `def`, cut by his soft cap (wiki: Weapon Damage; the damage roll averages 15% of
// the weapon's power), and the chance it lands (wiki: Hit Chance: the attack's spread grows with Defense over 200)
float as_shubLands;

int as_shubHit(float def)
{
	item w = equipped_item($slot[weapon]);
	float attack = as_attackPower();
	float roll = w == $item[none] ? 1 : max(1.0, get_power(w) * 0.15);
	as_shubLands = as_landChance(def);
	float z = (max(0.0, attack - def) + roll + numeric_modifier("Weapon Damage")) * (1 + numeric_modifier("Weapon Damage Percent") / 100);
	if(z > 500)
	{
		z = 500 + floor((z - 500) ** 0.6);
	}
	return floor(z);
}

// his hit with Attack `atk` (wiki: Weapon Damage, monster damage: the top of his 20-25% roll)
int as_shubDamage(float atk)
{
	float absorb = min(0.9, max(0.0, ((numeric_modifier("Damage Absorption") / 10) ** 0.5 - 1) / 10));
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
	item[int] plan = as_shubDelevelPlan();
	float factor = as_shubFactor(plan);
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
	maximize(gear, false);
	//delevelers within autosea_maxPrice, and only when the fight would be in reach with them
	foreach it in AS_SHUB_DELEVEL
	{
		if(count(as_shubDelevelPlan()) >= AS_SHUB_DELEVEL_USES)
		{
			break;
		}
		if(item_amount(it) == 0 && as_unitCost(it) <= as_maxPrice())
		{
			as_acquire(AS_SHUB_DELEVEL_USES - count(as_shubDelevelPlan()), it);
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
		item[int] plan = as_shubDelevelPlan();
		float factor = as_shubFactor(plan);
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
	as_shubFightPlan = as_shubDelevelPlan();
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
