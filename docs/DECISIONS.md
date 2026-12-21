# Decisions

Newest first. Each entry: the decision, and why.

## 2026-12-21 (audit)

- **An essential NPC who is beaten stops being hostile when the fight ends.** They came round at 1 HP still hostile and started the same fight again, forever. Now they've had enough, as the loser of a duel has.
- **Out of arrows is not out of the fight.** A fighter with nothing left to shoot puts the bow up (1 AP) for a hand weapon from the pack, or fists. They used to stand idle.
- **A save by hand keeps the player's place; an autosave keeps the way in.** Reopening at the entry mark put a player who saved across a ditch back on the wrong side of it.
- **Some tests play on a real map.** The runner waits on tests that wait on frames, so `test_live_map.gd` can click, walk and fight. The rules tests alone let a fight nobody could walk in stay green for a week.

## 2026-12-13 (Act III, the end, A3.6)

- **The winter moved from day 300 to day 320.** The walk from Alesia to Brigodunon measured 210 to 260 game hours; with the coffles leaving on day 290, a day-300 deadline would have ended most honest games on the road. Day 300 keeps the news (winter quarters, the thanksgiving); the snow on day 320 ends it.
- **The verdict is counted, as the house was.** Barred is a fact (the house's partner, a guest-murderer). Sent away is fame points, because Rome comes for names it knows, and the design wanted the hero's default to be exile. Taken in is what's left, with the choice.
- **The epilogue hangs on the line.** Whether Brigodunon is still on the house's book decides whether the settlement after Uxellodunum collects it. The con from Act I pays out after the game's last battle.

## 2026-12-13 (Act III, the harvest, A3.5)

- **The house's strength is counted, not judged.** Each Act II blow (credit called, book burned or taken, Pens freed or burned) is a point; two break it. One blow alone leaves it buying. Counting makes the Act II choices legible and keeps the harvest's many states to two: broken or bidding.
- **The sale is a deadline, not a scene.** Day 286 moves everyone still on a rope to the house's pen or the road south; day 290 the coffles go. The player has two days to work the routes, and missing them is an outcome, not a failure state.
- **The exemption is evidence, as the council was.** The design's list became points; a standing line subtracts. It always costs something, and for a captive player the only price left is their name, which A3.6 reads.
- **Dannotalos's Aedui are a folk state of their own (15).** Free of Rome and owned by him is neither free nor captive, and the slides need to say so.
- **The house selling back is the line again.** Buying back on Brigodunon's line, or the house buying a captive player, writes the line back onto the book (`folk_line` 11). The original con comes full circle, as the design says.
- **Two small engine keys:** map actors and battle waves take an `if` with dialogue conditions, because who stands on the plain depends on folk states, not just flags.

## 2026-12-13 (Act III, the relief, A3.4)

- **The summons is answered at home.** The ride out with the horse is the king's errand; the choice about Brigodunon's young men is made in Brigodunon, in front of Vellaunos, so the village and the cost are on screen. A war band from Act II needs no summons and goes up on day 265.
- **Brigodunon's men stand in the same place either way.** The council's verdict changes what Vercassivellaunus says, not where they stand. The design says so, and it keeps the rout one scene.
- **The Weak Point pays in ground, not glory.** With the band in the relief, the reward is `band_placed`: a shorter ford fight and an easier woods roll on day 283. Without it, a ring and silver.
- **The rout resolves in dialogue except the ford.** Holding the ford is the one fight; the woods, the surrender and Gundo are rolls or conditions. Everyone still in the column on day 284 becomes a captive by calendar, so a player who never went is not punished by a missing state.
- **Freed in Act II means home.** The day-230 folk events now read `children_freed` as well as the per-child flags; before this, children got out through the back wall still showed as held at Bibracte.
- **Statius comes north only if he left the Pens.** Bought, freed or scattered; a deserter still chained there is sold south.

## 2026-12-13 (Act III, the lines, A3.3)

- **The road lands outside the outer ring.** Alesia's world location now enters `alesia_lines` from the plain; the walls map is north of the lines. Anyone coming from Gaul has the outer works to get through first, which is the relief's problem and now the player's, and it puts the Roman side between the player and the town, as it was.
- **A place in the lines is one flag.** Interpreter, Theron's clerk and digger all set `lines_role`; the interpreter also gets a lead pass that counts as papers at every crossing. The Works and the Wall of the Hungry read the role, not which one, so the cheaper ways in stay worth taking.
- **Stealing the tally costs someone else.** The surveyor's slave is whipped for it, and says nothing. The cheap route has a price the player sees but doesn't pay.
- **`part uid` parts a named companion.** Cintillus has to leave the company in Valgius's dialogue and at the edge of the works, where he isn't the speaker. The engine's `part` took only the speaker.
- **Cintillus's cohort is its own faction.** Fighting out of the arrest turns the cohort, not every Roman on the map, so the clerk and the surveyor's slave don't join a fight they have no part in. The player is remembered (`lines_wanted`) and the clerk won't deal with them after.
- **Gundo's betrayal is a capture.** A Gundo who thinks little of the player sells them to the German horse, who sell them on to the clerk for the bounty. It reuses the lines' capture and gear-return instead of a new prison.

## 2026-12-13 (Act III, the town, A3.2)

- **The road lands outside the town.** Getting in is the act's first question, so the player always arrives outside it. (A3.3 moved the landing further out, to the plain beyond the lines.)
- **Two kinds of crossing.** From day 245 to `lines_closed`, pickets stand on the gaps and failing them only turns the player back; after it, crossings capture. The works close gradually in history, and a capture this early would punish exploring before the act has shown its rules.
- **Captured gear comes back through a person, or a lockpick.** A container's `free_if` flag drops its lock and owner. Ollognatos sets the town's for the king's trust, the player's own pledge, Speech or a day's wait; Vesnius sets the walls' for Latin, silver or two days' digging. The crate and the tent can also be picked or robbed. Capture is meant to cost time and standing, not the run.
- **Phase texts accept dialogue conditions.** Gergovia's siege maps had been written with `if` lists that the engine never read; entering them during the siege threw a script error. The engine now takes `if` or `flag`, and the content test checks both. The validator also rejects `standing faction >= n` (the condition takes a bare number, and the operator form silently passed for everyone) and `[flag x]` in the middle of a line, which was read out as text.
- **The last council's captives go to the walls map for now.** The field of the distribution is A3.5; until then a captive lands where they can still be found.

## 2026-12-13 (Act III systems, A3.1)

- **Hunger counts days, not meals.** One food item a day in the hungry zone, or a point of hunger that costs 2 max HP; outside the zone a point comes back each day. The siege is a few weeks long, so a per-meal system would be bookkeeping with no decisions in it; the choice is whether to carry bread in and whether to give it away.
- **Capture is a dialogue effect, not a combat outcome.** A failed crossing check runs `capture`, which empties the player into a named chest on the other side and moves them. Companions are parted where the player was taken and can be rejoined. Getting the gear back is content, on each map.
- **Traps are terrain that hides as grass.** A trap is a walkable cell that wounds and stops a mover unless seen; it's seen by a Perception roll once a visit within two hexes, or everywhere with the engineers' tablet (`trap_map`). Ditches (`trench`) block until a hurdle fills them, and the filled cell is saved per map.
- **A battle is a fight with a clock.** It ends when the turns run out, the player reaches the goal mark, or every wave is down; leaving by an exit sets a fled flag. Waves enter at marks on set turns. The battle itself is told in news; the player only fights their corner.
- **Brigodunon's people are flags, not objects.** `folk_<id>` holds a state number named in `folk.json`. Dialogue already moves flags, and the journal and slides only need to read them.

## 2026-12-13 (Act III designed)

- **The water chip is people.** Act I was the hostages and Act II the line on the book; Act III is bringing Brigodunon's people home from Alesia, wherever the first two acts put them (the king's yard, the relief, Bibracte, the player). People, not paper, because the act is the payoff and the payoff has faces.
- **Caesar's distribution breaks the forward sale.** VII.89 has Caesar pay his army one captive a man. That turns the house's invented forward purchase from the quartermasters into bad paper, and turns the harvest into a cash scramble, so the credit and the book from Act II decide what Vettius can do. History does the work; the invention only has to sit inside it.
- **The exemption is the last argument.** The Aedui and Arverni were set aside (VII.89-90), and the Cadurci were counted inside the Arvernian quota (VII.75). Whether a Cadurcan is an Arvernian on the field of the distribution is a real ambiguity turned into the climax's lever, never a free one: a standing line on the book counts against it.
- **The lines close.** Free movement between the four stands until about day 255, then a skill crossing with capture on failure. That makes the choice of stand real without locking it, and capture is a way in rather than a game over.
- **Battles are the player's corner.** No mass battles. Each of the three relief days and the two sorties is a local fight that ends on a turn count or a goal, with the battle told around it. The engine already does bands, escape and spawning; it gains traps, waves and turn-limited fights.
- **The player can end as a captive.** Fallout's bad ending, earned when every way out of the distribution fails.
- **The game ends at Brigodunon's gate,** in a scene, with three verdicts (barred, sent away, taken in). A hero is sent away by default, because Rome comes for the men of Alesia; that's Fallout's exile made honest. Uxellodunum (51 BC) is the epilogue in the last slide, not a playable act.
- **The sister's last chance is Empty Bibracte.** If she's still held, the relief has emptied Bibracte of its fighting men, and the player can choose her over Alesia, at the cost of days.
- **The ahistorical path stays no.** Nothing in Act III bends the outcome.

## 2026-12-12 (The reckoning, A2.7)

- **The fall is one scene, not a playable battle.** A map deadline opens `nov_fall` on day 196 and every path ends by leaving the map. The night is a massacre the player can't stop (VII.55), so the choices are where to stand: the gate, one place in the depot, and the morning. Fighting the Aeduan horse in the dark would be a fight against history with a 0% arena number.
- **One place in the depot, not all of them.** Orbius, Cintillus, the pay chest and the long house are mutually exclusive in the night. That is the cost of being there, and it makes the burned map's second ways in (the iron box, Cintillus waiting) worth having.
- **All the hostages are in one house, the vergobret's.** The design had Dannotalos's on his own premises as property. One house is one guard, one back wall, one set of actors, and Dannotalos's claim becomes what he says it is: marks on a tablet he has to buy back in favours. That makes the ransom route a transaction with him rather than a second break-in.
- **Freeing sets `children_freed`, not the Act I `*_out` flags.** Act I's flags say who came out of Noviodunum; Act III can tell the two rescues apart.
- **The Children of Gaul starts only if one of Brigodunon's three is still held.** A player who got all three out in Act I still gets the council, where the hostages of Gaul are a matter, and the slides say what happened to Ateula's hundred names. A quest with nobody to rescue would have been a lie in the journal.
- **The council's vote is fixed, the side matters aren't.** Vercingetorix is confirmed and the Aedui swallow it whatever the player does (VII.63). The hostages add up like the assembly at home: three points frees them, and the druid's verdict counts double because it is law, not argument. The historical default, the Aedui using the hostages to frighten the hesitant (VII.63), is what happens without the player.
- **A faithless Brigodunon is left out even when the hostages go home.** With `brig_faith` and no redemption at the council, "the peoples in the revolt" doesn't include it. That keeps the vergobret's rising route and the name matter meaningful.
- **The bard's satire is on the Aedui who took the pay chest, not on Dannotalos.** The satire on Dannotalos is the player's to order once Bitugenos follows. If he'd already sung it, the best use of the bard companion would have been spent before the player met him.
- **The satire is once an act, by flag (`satire_a2`).** The design's "standing effect" turned out to need no engine: each target is a flag the council, the townsfolk and the slides already read, plus a standing hit for the Aedui.
- **Act ends are a story.json list, checked at the quiet moment.** `act_ends: [{id, if, dialogue}]`, once each, before companions leaving and quiet scenes, never on a road encounter. The Alesia calendar event sets `act2_over`; wherever the player is, the next safe moment closes the act. Act III will add one line.
- **Engine, small:** map actors take a `kill_flag` already; Orbius and Cintillus now set one so the night can close their places if the player killed them first. Negative `heal` isn't damage (it prints "You feel better"), so the night's beatings cost standing, not hit points.

## 2026-12-04 (The war arrives, A2.6)

- **Cabillonum's three faces are three maps, one location.** `map_by_flag` sends the player to the road west of town from day 178 and to the after face from day 180. Map state is keyed by map id, so anything that must hold across faces (Vettius dead, the keeper freed, the strongroom open) is a global flag and every face reads it with `unless_flag`.
- **The riot face starts on the road, not in the town.** The Tribune's Road is the point of day 178, and the ring of carts is where Aristius is; the town is one exit away.
- **The road mob is its own faction (`road_riot`).** Otherwise beating the town's mob in the street would count as holding the road, and the road's end scene would fire from the wrong fight.
- **Talking the road down is a fourth Tribune route (`done_parley`).** The design had hold, rescue, plunder and stand aside, all of them fights or crimes for anyone who isn't a fighter. The column is the obvious lever: the player who rode with it was there and gets +10, one who saw Eporedorix alive rolls straight, anyone else at -15. One try.
- **Leading the mob to the door doesn't burn the book for you.** The design said the book burns. As built, the storm takes the keeper off the strongroom door and lets the player in through the smoke, and the lectern offers the same five things as the open face. Destroyed, held and copied are three different Act III states, and a riot that picks one for the player would take the choice away at the one moment it is most dramatic.
- **Vettius lives through the riot, always.** Dannotalos's spearmen clear the street whether the player goes inside or watches. "The last Roman in Cabillonum, alive because Dannotalos's spearmen stand at his door" is the act's image; the player can still kill him, as before.
- **Fighting the town's mob alone is left in and left near-hopeless.** Two spearmen and four rioters at levels 2-3: the arena gives a lone fighter 0-2%. It is a town, and the rioter warns the player first. The road, with Aristius and four traders beside the player, is the fight that's meant to be won: 58-71% for a sword fighter after trimming the mob from eight to six.
- **The Wall's line fight is three Romans, not six,** and the Nitiobriges fight beside the levy. Six legionaries gave 0-1% even with allies, and a fight against legionaries on open ground in the arena is harder than the real camp. Three, with Teutomatus and his riders, gives a sword fighter 82-98% and a balanced build 42-69% at levels 3-4. It is the moment in Act II where the Gauls win, and the arena says it now feels like it.
- **The Wall's outcome is fixed, so its checks set the cost, not the result.** Failing to rouse the lower town still gets the player to the gate, with fewer people and a little less Honor. Hiding fails the quest; missing the day fails it as `failed_missed` and the slope says so.
- **The wall day can be waited for.** Senognatos lets the player sit with the levy until noon on day 190 (`wait_day 190 11`), so nobody misses it by not knowing the date. The slope's arrival scene runs to noon itself (`wait_day 190 12`).
- **The surety costs an ear, and an ear costs a point of Presence.** "The cost is real" in the design: the plea that loses the uncle's man his ears in Act I is the same sentence, and the new `attr` effect makes it permanent (never below 1). In return the king trusts the player, which opens the King's Errand.
- **The accused follows Act I:** Eppillos if he was spared from the pit (with the surety if the player stood it), else Ategnatos, else the carter who drove the mules. Ollognatos always has someone in the pit, because that is what Ollognatos does. Nothing done by day 186 and the calendar carries out the sentence.
- **The column's lie can be beaten with evidence the player can actually get.** `eporedorix_alive` comes from the Roman sentry at the ditch below Gergovia, the column's own destination. Without it the exposure is a long shot.
- **The papers tie the war back to the house.** Lifted in the column's crush, the grain contracts are Cassignatos's, and they expose or turn the sutler outright. That's the design's "which tie back to the sutler", and it gives a thief a Gergovia route.
- **The King's Errand only gives the token.** The council it opens is A2.7's; the half boar waits in the inventory like the A2.3 stubs did.
- **Engine, small:** `[hour < n]`; `wait_day d h`; `attr ATTR n`; `{choose flag|a|b|c}` in text; exits can take `if_flag` and `unless_flag` like actors (the slope's way down to the camps only exists during the siege).

## 2026-12-01 (The Pens, A2.5)

- **Freed people are an escort, not actors.** Sixty followers on a hex map would wreck pathing, combat and the screen, and Fallout would have done it in text anyway. `src/core/escort.gd` keeps a count, a destination and the time on the road: each day of walking is a Survival roll that loses a few on a failure, a trail broken by the boats makes the roll easier and the losses smaller, more than 24 days and they scatter (about a third get clear), and entering the destination delivers the rest. The destination's own arrival scene closes the quest, so each place gets its words. The world map's panel says who is walking with you.
- **Where they go is the hard part, as the design said, so it's gated.** The grove needs the player to know the way. Bibracte is only safe after day 196; before that it is the partner's city among Rome's friends, and the people say so. Brigodunon needs Vellaunos's yes: a village that rose or split needs hands, one that kept faith with Rome needs convincing (Speech, or Honor 20 to take it on the player's own name). Scattering is always there and costs most of them.
- **Robbing the paymaster starts a clock.** The unpaid Germans go for the Pens eight days later (`stamp germans_turned` and `[since germans_turned >= 8]`): come first and they find an empty fence, storm with them and they want the people as wages, come late and they've been. "Freed from the house is not the same as freed."
- **The German watch follows Wages.** Any settlement but hiring them to the house takes them off the gate (`pens_watch_gone`), which is worth 30 points on the night's Sneak roll. Map actors can't keep hours, so the watch sits there day and night and the text says so; there's no drawn fire for them, because terrain can't go out when they leave.
- **"Bring me the Pens" means turning the overseer.** Bodocnos is Dannotalos's ambactus, so the stock changes hands without moving: Speech, Presence or Dannotalos's own letter persuade him (his partner just tells him), a failed try needs Dannotalos's mark next time, and Dannotalos then makes the player his partner at Bibracte.
- **The forged order is judged by its shape.** Bodocnos can't read Latin but has seen a hundred of the house's orders: a self-written one is a Latin roll at -10, and Statius, the deserter who was a quartermaster's clerk, writes one that always passes, if the player has the seal.
- **"Sell runaways to it" became two betrayals the player can actually commit:** tell Bodocnos the Germans are holding the Mandubian runaway (she turns up in the Pens, and says so), or sell Mageta and Ritumaros's plan to run (they go down on the first barge).
- **Buying everyone costs 1100 silver, twice that after day 196.** Ruinous on purpose; buying one of the named four is cheap and changes nothing for the other sixty.
- **Burning it is the reckless route:** forty of sixty get out still chained, nobody leads them anywhere, Honor -5.
- **Storming is balanced by the arena.** Bodocnos dropped to level 3 (a counter of heads, not a champion), and his spearmen and the paid German watch got nerve -25: hired men by a fence break early. A level-3 sword fighter now wins 72% with Theudo's band, 59% with the unpaid riders, 55% with Haldo's riders, Brigodunon's boys or the crowd (22% for the boys with the watch still on the gate), and 9% alone. Talkers have six other routes.
- **Mageta counts nights, not days,** because Gauls did (VI.18). `{day}` in text shows the day count.
- **Engine, small:** `stamp <flag>` and `[since <flag> >= n]`; `[known <place>]`; `[escort]`; `~ escort <key> <place>`; `{day}` and `{flag x}` in text. Godot now also runs here on Linux (`GODOT=` the Linux binary; screenshots under `xvfb-run`).
- **Art gaps, accepted:** no boats or chains are drawn (the dugouts are in the landing's text), and the chain post is the arms rack.

## 2026-11-28 (The road east, A2.4)

- **Combat leaves a `beaten_<faction>` flag** when the player is standing and every hostile of that faction is down, fled or broken (duels don't count), next to the old `wiped_<faction>` for all dead. Quests that care whether you won, not whether you killed, read it.
- **Maps can hold `quiet_dialogues`:** a scene that opens by itself, once, at the first quiet moment after its conditions hold (after a fight or a dialogue closes). Duel results and the Bone Field's "what about the iron" use it, so a dialogue that ends in a duel doesn't need the player to click the loser to find out.
- **Forced road encounters can wait for a place** (`"near": [x, y, r]`). The paymaster is on the road to the camp, not wherever the player happens to be when the pay is late.
- **Telling the Germans is a skill check before day 205 and free after.** Before Caesar sends over the Rhine it's a forecast; after, everyone knows, and the player only has to say what it means.
- **Buying or taking the god's iron gets the player interdicted alongside Dannotalos** if the druid hears the case. The sworn robber knows where the iron went. The forge route is a real temptation with a real price.
- **Gundo is his own faction,** so the band's going home (`leave_all camp_germans`) doesn't take the companion with it.
- **Haldo's and Wido's duels square the debt win or lose.** It's the settling that matters among them; making the player win would turn an honor route into a fighter's route.
- **Agilo is a level-4 spearman:** about 45% for a balanced build at level 3, 82% for a sword fighter, almost nothing for a talker, who has four other Wages routes.
- **The camp's captive is a debt slave of the house,** not war booty: Caesar says many of the plebs are in servitude for debt (VI.13), which puts the house's business inside the Gallic economy, not only the Roman one.
- **Art, small:** a template can be `lying` (the dying robber); terrain gets a ditch, bone stacks and an arms rack; the hide shelter reuses the tent art (`PROP_ALIAS`); the keeper's dog is a brindled variant of the wolf rig.

## 2026-11-28 (The partner, A2.3)

- **Duels are non-lethal.** A challenge at a feast is an agreement: whoever drops yields at 1 HP, and losing a duel is never game over. The duel engine (`duel <uid> <flag>`) fights one named actor, sets the flag if the player wins, and leaves everyone else out of it. Posidonius says men once fought to the death over the thigh joint; Dannotalos's "we're more civilized now" is the hall's own excuse.
- **Dannotalos is not yet thirty.** He was given to the Sequani as a boy (I.31, about 61 BC), so he can't have been the fifty-year-old the first draft described.
- **The champion is the fighter's route, and stays hard.** The arena gives a sword-and-shield fighter 29% at level 3 and 63% at level 4, a talker almost nothing. Losing costs Honor, not the game, and every other route is open to a talker.
- **Routes that need later content are stubbed, not cut.** The Bone Field's `iron_tally` (A2.4) opens the iron routes with Dannotalos and the druid; joining with the Pens waits for A2.5; the council route waits for A2.7. Each is a condition on a choice that exists, so nothing has to be rewritten later.
- **Interdiction gets its own Line ending,** `done_barred`: nobody delivers to a man the gods have refused, which is not the same as a release in his hand.
- **The steward's escort has a cost.** Walking up with Moricos is the free way past the inner gate, and it makes the night chamber harder: he knows your face and sleeps across the curtain.
- **Dannotalos stands in his hall at night.** The chamber's routes take the player off the map, so the overlap never shows; a night schedule for one actor isn't worth an engine feature yet.

## 2026-11-26 (Act II opening, A2.2)

- **The house's man is Diodotos, not Hermeros, when Epomeduos can't come.** Hermeros is at Avaricum with his pen, his day book and his own scenes, and the ruins still need him; a second freedman keeps both. Diodotos is a placeholder.
- **Paconius is at Cabillonum.** He meant to run for Narbo; the river south runs past Vettius's door, his money ran out, and the only man hiring someone who reads Latin was his old master. That puts the design's "inside hand" where the strongroom is, with a cost: if the book walks out after he let you in, he runs.
- **Robbing or killing the house's man on the road needs Vellaunos's hint first** (`house_waylay`). An unprompted road encounter that offers murder would be a cartoon; the elder saying "not at my hearth" makes it a choice the player was handed.
- **The reminder raiders are unnamed riders who don't speak Gallic,** not "its Germans". The Germanic band is A2.4's content and shouldn't be introduced by a raid it can't yet explain.
- **Following the man takes twelve days and only hears of the Pens.** The compound itself is A2.5; until then the follow reveals Cabillonum and sets `pens_heard`, which A2.5 reads.
- **`quest x failed` is a trap, and a test now catches it.** Several quests have stages named `done` or `failed`; on its own the effect sets that stage and leaves the quest active. A content test rejects an effect whose stage is a status word without the status spelled out.
- **Engine, small:** a `hospitality` roof can cover a list of marks and wait on a flag; a dialogue `travel` moves the world-map position too; an actor's `if_flag` can be a list; a killed actor sets both its template's and its map entry's `kill_flag`.

## 2026-11-21 (Act II systems, A2.1)

- **Opinion is a number underneath and words on screen.** Fallout shows nothing; a bare number invites min-maxing. The character sheet says "Theron thinks well of you", and the five bands are in `story.json` for T to rewrite.
- **Honor moves opinion through a per-companion scale, and named deeds move it through a per-companion table.** Most of what companions care about is already Honor, so one scale covers it without tagging every dialogue. The few things that matter differently to different people (sold captives, the guest-bond, joining the house) are deeds, so Gundo and Theron can disagree about the same act. Only companions who are present react.
- **A companion asks to leave once per low, at a quiet moment, through a dialogue with routes.** Leaving mid-fight would be a punishment with no answer, and a parting that just happens breaks the quest standard. Asking again only after opinion recovers and falls stops a nag loop.
- **A parted companion is a map visitor.** Theron's map entry is hidden once he joins (`unless_flag: theron_joined`), so a parted Theron vanished on the next visit. Actors left behind by the party are marked as visitors and saved with the map regardless of which list they came from.
- **`violate` changes Honor directly, not through the opinion scale.** The guest-bond deed already carries each companion's reaction; going through the Honor scale too would count it twice.
- **Roofs are declared as maps are built.** Brigodunon's hall and Vettius's house got theirs in A2.2; the Bibracte guest-houses get theirs in A2.3.
- **The Decetia settlement (`aedui_wavering`) moved from day 150 to 144,** to match the clock in DESIGN.md and the research. Nothing in Act I read the day.
- **Act II's clock events that are only state changes are silent** (`column_turned`, `gergovia_lifted`): the news text belongs to the events the player would hear about.

## 2026-11-20 (Act II design)

- **Act II runs from day ~120 to ~230, on the corrected clock.** The old range was guessed. Caesar's narrative puts the Bibracte council at about day 215 and the cavalry battle and the retreat into Alesia at about 230 (research/chronology-52bc.md), so Act III is Alesia alone, ~231 to ~284.
- **Brigodunon's own line in the house's book is the personal hook.** Act I can end three ways (rose, kept faith, split) and with the hostages home or not, and Act II has to matter for all of them. Whatever happened, the house is now selling the war forward, and the player's own hill is a line on its paper. "Get Brigodunon off the book before the harvest" is the Fallout water chip: concrete, personal, and on a clock.
- **The forward sale comes from the lost pay chest, and it's invented on attested facts.** At Noviodunum the Aedui seized Caesar's money, hostages and remounts (VII.55). An army without its pay chest selling captives forward to a trading house is not in any source; it's a plausible mechanism, and it ties the revolt's victories to the market's growth, which is the act's irony: every Gallic win raises the price of Gauls.
- **Act I's slides are canon.** They narrate day 196 in advance (Orbius dies, Iccios and Ateula go to Bibracte if they stayed), so Act II builds on them instead of contradicting them.
- **History doesn't wait in Act II either.** Quests tied to a dated event fail when it passes, as Cenabum's bridge does. The free stretch (120 to 160) is where the player explores; the history-heavy stretch (160 to 200) is where they choose which events to be present for.
- **Cabillonum is added, and the Pens stay separate and hidden.** Caesar names Cabillonum for the Aeduan riot against the Roman traders (VII.42), and Hermeros's day book already says "Gergovia and Cabillonum", so the house's seat had a place waiting for it. The Pens are a compound below it, found only by following a lead, like Fallout's Mariposa.
- **The Bone Field is reworked around VI.17 and lockjaw.** Gauls heaped spoils in consecrated places and death with torture was the penalty for touching them. Robbers selling the gods' iron to arm the revolt makes a real dilemma, and lockjaw from old iron is a natural "curse" that a healer can understand and not cure.
- **The council of all Gaul at Bibracte is the act's set piece,** built like the assembly at home: up to three matters, evidence and arguments add up, defaults if the player isn't there. The vote itself is fixed (VII.63).
- **Joining the house is a full path.** Fallout lets you join the Master; this game lets you become Dannotalos's or Vettius's partner. It costs everything else on the book and pays in silver, and it starts Act III's slavers' camp stand.
- **Killing the men doesn't stop the machine; only the paper does.** Killing Vettius hands the book to Hermeros; killing Dannotalos hands his account to the house. The routes that break the house are the book, the credit, the stock, the muscle and the partner's standing. That's both truer and a better design: murder is always available and never the clever answer.
- **Five companions, named and placed.** The war dog (the Bone Field), Theron (Act I, personal quest at Cabillonum), Bitugenos the bard (Bibracte), Gundo the German (the camp), Cintillus the auxiliary (Noviodunum's fall). All names but Theron's are placeholders.

## 2026-11-20 (balance)

- **Combat arena instead of guesswork.** A playtester said wolves were too hard. `tools/arena.sh` runs fresh builds against every random encounter headless and prints win rates, so balance changes can be checked in numbers. It copies the turn loop and reuses `CombatRules` for the math, so it drifts if `CombatRunner` changes.
- **Wolves.** A fresh character lost to three wolves nearly every time: wolves had a person's hit points and nine action points, bit three times a turn, and never broke. Now: lower Strength, Endurance and Agility, and a template `nerve` of -45 so a hurt wolf runs. The three-wolf pack is rarer, and a lone wolf was added. Result: a pair is a fair fight, and the pack punishes a bare dagger but loses to a sword and shield.
- **No forced-death encounters.** T's rule: a random encounter must never be "fight this or die" with no way out. Encounters with people carry `parley` options in `world.json`: pay silver, a skill roll (Speech, Latin, Sneak) that costs the fight if it fails, with the chance shown on the button. Animals have none. A content test fails any human encounter without one. Smaller variants (a lone brigand, a brigand and a slinger, one soldier and a slinger) are the common case; the gangs and the Roman parties are rare and hard.
- **`nerve` on NPC templates** is a flat modifier to morale tests. Use it for animals and anyone with no reason to die for you.

## 2026-11-19 (interface)

- **The interface bar is an object in the world, not a debug strip.** A hammered iron plate under a bronze rim cut with a La Tène wave tendril, riveted end caps, sunk wax-dark wells for the log, health and weapon, a row of bronze studs for action points, and END TURN on a round shield boss modelled on the Vachères boss (ten rivets; see research/dress-and-arms.md). Fallout's bar did the same job in its own world's materials. Iron, bronze and verdigris only: T hates brown, so no leather.
- **The UI art is procedural, from `art/ui.py`,** not painted or downloaded: height fields (hammer dents, blurred noise) lit from the upper left, supersampled. Every piece regenerates from one script, and nine-patch centers tile, so the bar fits any window width.
- **Windows sit above the bar when they fit** (barter, gear, journal, loot, dialogue), as in Fallout; a window too tall for that space (the character sheet) covers the whole screen.
- **The world map hides the turn controls.** Action points and END TURN mean nothing on the road.
- **Two fonts, both SIL Open Font License, in `game/assets/fonts/`:** Cinzel, a face drawn from inscribed capitals, for anything cut into the iron (bar labels, buttons, window titles, names, the health number, the title screen); Alegreya Sans, a humanist sans that stays readable small, for everything read. Latin capitals suit Gaul: the Coligny calendar and Gallic coin legends use them.

## 2026-11-18 (art pass: people, props, weather)

- **Hoods and headwraps are their own layers.** Commoners, refugees, carters, miners and slingers wear a hooded cape (`look.hood`, which comes down under a helmet or cap); older women wear a headwrap (`hair_style: "wrap"`). Bare heads everywhere made every crowd look like a war band. The hood replaces the cloak, so a hooded NPC takes the hood's color.
- **Women walk with a shorter stride** (`STRIDE` in `sprites.py`, legs only, so held gear still lines up). At the man's stride the back foot showed under an ankle-length dress.
- **Ten new props from the research,** each a terrain type like the old ones: market stall, Dressel 1A wine amphorae (sherds of them turn up under Gallic hearths and floors), warp-weighted loom, a granary on posts, a quern, a woodpile, a cart, a Roman leather tent, burnt rubble (walkable, cost 2) and a smithy. Hearth, bed, table and the stores were rebuilt: a clay hearth plate with firedogs and a cauldron, a straw pallet on the floor instead of a framed bed, a low table, a barrel with withy hoops and a dolium. Avaricum, its ruins and both Gergovia maps are dressed with them; the ruins' Roman camp gets tents.
- **Dialogue shows the speaker.** The conversation window draws the speaker's own figure, three times map size and turned three-quarters to the reader, from the same sprite layers as the map. A painted portrait per NPC would never keep up with the content; this one is free and always matches what the player just clicked on. It also shows when an NPC's look contradicts their text (Senodonnos's "blue cloak" was a red one; fixed).
- **Roofs at 48 degrees, Brigodunon and Vindomagos dressed.** The research puts Gallic thatch nearer 48 than 42. Vindomagos's salt store, "of real stone" in its arrival text, is now timber and daub on a stone footing, because the research finds no stone buildings in Gaul before the conquest.
- **Weather and fire are a view layer (`Atmos`), not rules.** Smoke rises from every glowing cell, out at the roof ridge for a hearth indoors; fires throw flickering light that matters at night, and an indoor fire's light shows only while the player is inside. A map can rain (`"weather": "rain"`, optionally gated by `weather_flag`). Avaricum rains from the siege on and the ruins rain: Caesar records cold, constant rain through the whole siege (BG VII.24), and the ruins' arrival text already said so. The ruins have `"fires": false`: the city is dead, so its hearths keep their embers but give no smoke or light.

## 2026-11-18 (Avaricum)

- **One world location, three maps by flag (`map_by_flag`).** The rich city and the siege share a map and change by phase texts and flag-gated actors, containers and exits; the ruins are their own map. The first matching flag wins, so the order is fallen, then siege.
- **Siege dates follow Caesar's count:** siege from day 108, the terrace fire on day 133, the breakout stopped on day 136, the fall on day 137. Calendar events only fire on arrival or world-map moves, so a map can now carry a `deadline` that fires its dialogue on the day while the player is on it. Waiting the siege out inside means the fall.
- **Nobody saves Avaricum.** The quests save people out of it (children, a girl, the miners' pride), never the city. History is the clock; the player's choices are who gets out.
- **Epomeduos and his letter are invented,** to carry the Vettius thread from Gergovia's tablets to Noviodunum. An Aeduan buying grain in Avaricum in 52 BC is plausible: the Aedui were still Roman allies until Bibracte.
- **The ruins are held by a Roman sentry who can be passed four ways** (Latin as a sutler, a bribe, the Aeduan letter's horse seal, or posing as an Aeduan) or fought. A Gallic safe-conduct does nothing there.
- **Screenshot runs can `reload` a map** so actors gated on flags set by the run respawn.

## 2026-11-18 (Gergovia)

- **Gergovia is two maps, the lower town and the plateau,** joined by the gate in the wall. The real oppidum is a plateau with settlement below it; one map that size would be mostly empty walking.
- **A world location can be shut until a flag is set (`open_flag`, `shut_text`).** Gergovia opens on day 7, when Vercingetorix holds it. Before that the uncle's party has the gates shut, which is history, and it keeps the first week at home.
- **The king marches north on day 24 (`verc_north`),** inside the research's window for his move into the Bituriges, and the pit sentence is carried out as he goes. A quest with a clock tied to the calendar, like Avaricum will be.
- **NPCs can be `essential`: at zero health they go down unconscious instead of dying.** Vercingetorix and Ollognatos have to survive the player, because history and the quest web need them. Everyone else can die.
- **An item can be read (`read` names a dialogue).** The Vettius tablets open their own talk from the inventory, so reading them with your own Latin needs no NPC.
- **The tablets bring part of the Act I reveal forward,** from Noviodunum to Gergovia: the hostages are already sold, on paper, to Dannotalos. The player gets the stakes of Act II as a document at the Hub, while there is still most of the game to act on it. They also reveal Noviodunum, so a player who skipped the tally isn't stuck.
- **A map actor who travels with the player isn't spawned twice.** Companions now arrive on maps that also list them.

## 2026-11-18 (figure rework and grit pass)

- **Bodies, heads and ornaments are layers too.** Three bodies (man in trousers, woman in an ankle-length dress, bare-legged Roman), seven hairstyles, moustache or beard, gold or bronze torc, each its own render; the game builds the stack from the NPC's `look` (`body`, `hair_style`, `face`, `torc`, `hide`, `cloak2`) in `Art.figure_layers`. Torcs and moustaches were baked into every figure; the research says they belong to nobles. Hair does more for telling people apart than gear does.
- **Romans get their own kit:** gladius, a tall curved scutum, the pilum with its long shank, the bronze Montefortino. Gauls get an iron Agen-type helmet (new item `iron_helmet`); the raven helm is an iron cap with a bronze bird, re-anchored on the Tintignac find as an heirloom.
- **Cloaks carry a check.** The cloak mask has a second channel for a woven check, so each NPC can have two cloak colors. The Germans wear hide capes instead.
- **Fallout grit, not a filter.** Harder light (a small sun at 4.5 over a 0.32 fill, so shadows read), a one-pixel dark outline on figures, beasts, trees and props (not walls or rock, which join across hexes and would show seams), a darker winter ground with straw patches and lit pebbles, and a color grade per style in `art_styles.json` (contrast, saturation, warm tint, vignette) in the same screen shader the pixel styles use. Roofs follow the harder light.
- **Gear that changes stats waits for T.** The research suggests javelins for the rider archers, hide cloaks for the German riders and padded linen for Vellaunos; those change fights, so they're noted, not done. The Roman forager's leather jerkin became a scutum and helmet with the same protection.

## 2026-11-18 (cleanup pass after the research)

- **The clock follows Caesar, not 240 days.** Caesar's own day counts don't fit in 240; Alesia surrenders about day 284. Events moved: Cevennes 56, scorched earth 105, Avaricum 137, Gergovia 190, new Noviodunum event 196. Seasons: winter to day 70, spring to 160, summer to 255. Roman foragers start at day 45. The "spring assembly" deadline (120) stays as an invented in-game deadline.
- **The Grotto's hanged dead belong to Esus**, the one god the sources tie to hanging. Shrine theft is a capital crime judged by druids, so pardoning Dubnacos is a heavier ask. Epona is now Eponina (the girl's-name form that is attested). Haldo's saddle is explained: Caesar's tribunes gave the Germans their horses and saddles (BG VII.65), because his people think saddles soft (IV.2).
- **Enemies hear their friends fight.** A hostile within 10 hexes of a same-faction fighter joins the fight even if it hasn't seen the player. When a faction's last member dies the game sets `wiped_<faction>`, which Sulicena accepts as proof the riders are dead, so winning the ford by force no longer needs the pay tablet. The toll rider remembers being paid.

## 2026-11-18 (T's first playtest)

- **No brown in the interface.** T hates it. Panels are charcoal iron with iron-gray edges, bone text and brass accents (`src/ui/ui_theme.gd`). The map itself stays earthy; this is about the interface.
- **A hex is half a stride.** The walk cycle used to restart on every hex, so figures stepped with one leg and shuffled. Now each hex moves one leg forward and back, alternating, and a step takes 0.2 s instead of 0.13 s. Facing looks two cells ahead with some slack, so zigzag paths don't flip the figure every step.
- **See-through walls as an oval, not single segments.** Tall things in front of the player thin out smoothly by distance (`LocalMap._see_through`), the way Fallout 2 cuts a window around the player, instead of fading one hex at a time.

## 2026-11-18 (dressing the demo, M7)

- **People are drawn 1.3 times life size against the hexes.** At true scale a person was a smudge next to a house; Fallout cheats the same way. Walls and trees keep their scale.
- **Gear is layers, not variants.** Cloak, mail, cap, helmet, each weapon and each shield are rendered on their own with the body as a holdout, and the game stacks the ones an NPC has equipped (`GEAR` in `art/pack.py` maps items to layers). Cloaks and shields carry color masks, so they recolor like tunics.
- **Cliffs and cave walls are rock masses that join like walls** (a boulder at the center and two toward each rocky neighbor, 64 frames), so cave maps stay plain terrain letters. Loose rocks are random clusters, like trees.
- **Roofs are built in the game, not rendered.** Each house (a wall ring around cells the outside can't reach) gets a hip roof whose height follows each cell's distance from the outside, lit by the same sun as the sprites. Any floor plan gets a roof with no art work. A roof disappears while the player is inside its house and turns see-through while they stand behind it.

## 2026-11-18 (art style proof, M7)

- **The art style is Rendered** (T's pick, from the four in the proof): the Blender sprites drawn as they are, no pixel filter. The pixel styles and placeholders stay behind F2 for now as a comparison and a debugging aid; they are not maintained as alternatives.

- **Sprites come from a Blender script, not hand modeling.** `art/sprites.py` builds every model from primitives and renders it headless under one camera and sun; `art/pack.py` packs the renders into sheets plus `assets/art/art.json`. The whole art set rebuilds with one command, so a style change is an edit and a rerun, not a redraw.
- **Walls auto-tile by neighbor mask.** Each wall type is rendered 64 times (a center post plus any of six arms), and the game picks the frame from which neighbors continue the wall. Maps stay plain terrain letters; no hand-placed wall pieces.
- **One neutral figure, recolored in the game.** The body is rendered once in gray with ID-color masks for tunic, trousers, hair and shield; the game tints those layers from each NPC's `look`. Weapons and shields are separate layers. One render set covers every person in the game.
- **Ground is tiling textures with soft fringes**, not per-hex tiles, so terrain edges don't show the hex grid.
- **The pixel styles are a screen shader over the same sprites**, not separate art. The pixel grid is anchored to the map so standing things don't shimmer when the camera moves. This keeps the choice of style cheap and reversible.
- **Several styles side by side, T picks.** F2 cycles Rendered, Pixel, Pixel with a fixed palette, and the old placeholders. The style is a setting, so the losers can stay as options or be cut.

## 2026-11-17 (world and demo)

- **The world map is a square grid of terrain cells, separate from the hex local maps.** Travel is counted in hours per cell by terrain, like Fallout's world map; hexes would add nothing at that scale.
- **The historical calendar is data (`calendar.json`).** Events fire once on their day and set flags, so dialogue can react to the war's progress without code.
- **Content is checked by tests, not by eye.** A validator rejects unknown dialogue conditions and effects and dangling references to items, quests, nodes, maps and marks; a flood fill proves every actor, container, exit and trigger on a map can be reached; scripted playthroughs walk each quest route through the real `.dlg` files. Writing content is where most bugs will come from, and an agent can't playtest by feel.
- **Dialogue can act on a whole faction (`leave_all`, `fight_all`) and end the demo (`ending`).** Most quest resolutions in the demo send a whole band away or start a fight with it.
- **A reply that leads straight to the end of a conversation closes it**, instead of showing an empty page with a Done button.
- **The demo ends on a text screen when the player reports where the hostages are, then lets them keep playing.** The road north is shown on the world map but closed.

## 2026-11-17 (engine)

- **Dialogue in a custom plain-text format (`.dlg`), not JSON or Ink.** Reads like a script, so T can rewrite it in any editor; conditions, checks and effects are one-line tags. The parser is small, pure GDScript and tested. Format reference: the header of `game/src/core/dialogue.gd`.
- **UI built in code, not in scene files.** Agents can read and change it as text; screenshots via `tools/shot.sh` check the result.
- **The test runner counts engine errors through a custom `Logger`.** GDScript keeps running after a script error, so without this a broken test passed silently. A test that loads every script catches compile errors.
- **Web export includes `data/*.json, *.dlg, *.txt` explicitly.** They are read as raw files, which Godot doesn't pack unless told to.
- **Placeholder art is drawn in code** until M7, so the game runs with no asset files at all.

## 2026-11-17 (design)

- **Full game, not a demo.** T's call. The target is roughly Fallout 1 in scale. The vertical slice (M6) is a step on the way, kept because it proves the game is fun before the bulk of the content is written.
- **Godot 4.7 first, export to the web.** T's call, and correct: Godot exports to HTML5, so there's no need to build a separate browser version first. GDScript only, because Godot 4 C# projects can't export to the web. Use the single-threaded web export unless threads are needed, so hosting doesn't need special cross-origin headers.
- **Claude writes the story and dialogue; T may rewrite later.** T's call. Consequence: every line of text lives in data files, never in code, so a full rewrite never touches code.
- **Rules separated from presentation.** Combat, checks, and stats are plain GDScript with no scene dependencies, so they run headless under tests and an agent can verify them without screenshots.
- **Hex grid, isometric presentation.** Hexes give fair movement and range in every direction, as in Fallout's combat, and Godot's tile maps support hex layouts. Provisional until M0 shows it working.
- **Pre-rendered 3D for art.** Fallout did this. A single Blender camera and lighting rig makes consistent sprites, which is the weak point of AI-made 2D art. Placeholders until M7.
- **History is fixed; local outcomes are not.** The fixed ending is the game's spine and the meaning of the title.
- **Setting: Gaul, 52 BC, the Great Revolt.** T's setting. Fits Fallout's shape: a world ending, factions, a clock.
- **Name: Vae Victis.** T's name. A French wargaming magazine already uses the name; check for conflicts before any commercial release.
- **Quest-fight morale (2026-11-20).** Atepomaros, his cousins and the depot watch had positive template `nerve` (+40 to +60), the opposite of what `nerve` means, so they never broke. Now they're 0 to -20, like other hired men and outlaws, and grotto and ford followers got negative nerve too. A leader's death is a 50-point shock (`leader_shock` in rules.json, was 25 in code), enough to make unhurt followers test. `tools/arena.sh --quest` measures the scripted fights at the levels a player meets them. Group fights are still hard solo; tuning them is open work (see STATUS).
- **Escaping a fight (2026-11-20).** Stepping onto an exit hex in a fight now escapes if no enemy is within `escape_radius` (2) hexes, instead of needing every enemy out of sight within 10. Running for it is now a real choice.
- **Group quest fights get ways out, not weaker bands (2026-11-20).** The arena shows a lone character loses to any band of three or more equals on open ground whatever their stats: numbers decide, and letting the player focus the wounded or making deaths shake the band harder changed nothing measurable. So instead of gutting every band, a fight that a failed roll would start now has outs: caught at the ford's horse line, the player can run (Agility), bluff (Speech), pay Haldo twenty silver or stare him down (Presence); the depot alarm can be outrun. A deliberate fight shows the odds first (pushing past the ford barrier stands the whole band up before it starts). Haldo's five riders stay unwinnable head-on; the ford has six other routes. The depot watch dropped a level each (a level-3 sword-and-shield fighter goes from 28% to 38%). Atepomaros's family (66% at level 3) and the grotto (39% at level 2) stay as they are; both have several other routes.
