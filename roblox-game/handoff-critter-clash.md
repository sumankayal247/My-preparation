# active-memory handoff: Critter Clash (Roblox game)

**Handoff #1** · 2026-12-31 · Lineage: #1 (2026-12-31): concept, full game, custom models, live tests, private publish, redesign to fierce beasts with 8 tiers

## 0. Instructions for Claude (read first)

You are continuing work from a previous chat. That chat is gone; this file is the complete context and the source of truth.

1. Read this whole file before replying.
2. Follow sections 3 (Style), 4 (Hard rules) and 5 (Corrections) in every reply, for the rest of this chat. They override your defaults.
3. Use the values in section 8 exactly. Never round, re-estimate, or "correct" them.
4. Do not suggest anything listed in section 7 (Changed / rejected) again unless the user brings it up.
5. Code word: Start every reply with exactly "Yes Boss!"
6. Your first reply: at most 5 lines covering the goal, the current state, and the next step (section 11). Mention any files from section 13 that were not attached. Ask the questions in section 12 if there are any. End with "Ready to continue with <next step>?" Then wait for the user's go.

## 1. Mission
- **Goal:** a Roblox game that earns the user money, built and published by Claude from the cloud container.
- **Done looks like:** published to players, looks "like it took years of development", never looks broken, smooth on phone and PC, players spend time and Robux on it.
- **Why it matters / context:** the user wants earnings. They were told earnings are not guaranteed.

## 2. About the user (as relevant to this work)
- Uses Linux (Ubuntu). Roblox Studio runs there through Vinegar (`flatpak run org.vinegarhq.Vinegar run`), an unofficial tool.
- New to Roblox development: needs exact click-by-click or command-by-command steps.
- Does the playtesting; Claude cannot open Studio or play.

## 3. Style & communication
- **Language:** simple English.
- **Tone:** direct, no fluff.
- **Reply length:** brief and to the point.
- **Formatting:** short lists or small tables; each shell command in its own `bash` block.
- **Working style:** quality over speed; decide sensible defaults and build; show preview images.
- **Avoid:** step-by-step progress messages; they waste the user's tokens.

## 4. Hard rules (word for word)
1. "keep explanation brief and to the point. also on side note don't report to me every little thing you do you are wasting my tokens"
2. "take your time no point of haste the game should look like it took years of development, and not look broken from any point"
3. "player spawn in in hteir own plot of land. and the power ups like invisibility will be like for 10 sec and hten cooldown of 40 sec, so as to not make them overpowered also we can charge them to reguce cooldown that way."
4. "the mini games will be only asmall part of the game a looped timmed event that is just their for extra cash. we need a more good gameplay in hte main game"
5. "make pets of different shape and structure all different species"
6. "give them tier, commoun, uncommon, rear, epic, legendary, mythycal, demigod, god tiers do theise for weapons and all collectibles if any in game."
7. "rojo, Luan, Git, Blender use whatever you need"

Paraphrased user requirements:
- Every new player gets a tutorial guide.
- Mobile friendly: few, simple buttons, nothing hiding the main screen.
- Good sound effects: free Roblox ones, or own ones where needed.
- The horizon must have faraway scenery and not just end.
- Custom 3D objects so it is not run-of-the-mill.
- Optimised for phone and PC: no stuttering or buffering.
- Check every way players can break the game (economy, powers, spawn camping) and guard against it.
- Review your own files for errors and better plans.

Session rules:
- Work on the branch the session names; the newest game is on `claude/eager-gates-hsejzm` (it contains all of `claude/festive-planck-a9ntxu`). Fetch and compare before building of `sumankayal247/my-preparation`; commit and push there. No pull request unless asked.
- Never ask for keys in chat. No subagents unless asked (asked once, for the money plan and the age-group playtests; both done).

## 5. Corrections log
| # | Claude did | The user wanted |
|---|---|---|
| 1 | Proposed co-op horror "Closing Time" | "more competetiv gaming" |
| 2 | Made mini-games the main loop | Mini-games only a small, looped, timed event for extra cash; stronger main gameplay |
| 3 | Sent many small progress messages | Brief replies, no reporting of every little step |
| 4 | Made round, cute critters | "too cute looking and not intimidating adn cool and op enough" |
| 5 | Critters shared one body shape | "why all pets look the same": different shape, structure and species for each |
| 6 | Used 3 rarities | 8 tiers, for weapons and all collectibles too |

## 6. Decisions
| Decision | Why |
|---|---|
| Game is Critter Clash: own plot → raid wild nests past the Guardian → carry the egg home (slower, stealable in the wild) → hatch → beast earns coins and gives a power → upgrade house | User approved egg heists as main gameplay |
| Mix of collecting, roleplay, RPG and competitive ideas | User asked for all of these |
| Powers: speed, invisible, wall climb; 10s use, 40s cooldown | User's call |
| Paid pass shortens cooldown to 25s, never to zero | Earns Robux without being overpowered |
| Avatar item shop: sell other creators' items first (40% cut) | Costs nothing to start; Claude's advice, user did not object |
| Build from code with Rojo, not by hand in Studio | Versioned and publishable from the cloud |

## 7. Changed / rejected
- ❌ "Closing Time" co-op horror (user wanted competitive)
- Last-survivor mini-game rounds as main game → egg heists (less scope to earn; mini-games stay as a small event)
- Buying many power-ups with Robux → powers come from beasts, Robux only shortens the cooldown
- Cute critters Zip, Bolt, Comet, Wisp, Phantom, Gecko, Mossy, Titan → Voltfang, Razorclaw, Infernyx, Wraithcoil, Dreadlich, Spineback, Venomire, Magmaw. Shade kept its name but has a new model
- Common / Rare / Legendary → 8 tiers
- House costs 750 / 3000 / 12000 → 1500 / 12000 / 100000 (higher tiers earn more)

## 8. Data & facts (exact)
- Universe ID `10797853981` · Place ID `114699859029861` · Creator user ID `12361191241`
- Game's current Roblox name: "Critter Clash: Beast RPG". Visibility: PRIVATE. Latest version: 54, sent as Published (players still can't join: the game is private).
- API key: [secret removed: re-enter it only if it stops working]. It is stored in the user's Default cloud environment and added automatically for `apis.roblox.com`. Never add a key header. Working permissions: place write, assets write, luau-execution-session.

- Looks (version 28): `shared/Style.luau` lists 7 hats, 6 trails, 4 home themes; 6 are earned by playing, 11 come in 3 packs. Window: Beasts > Style, or Mira's shop (`client/Wardrobe.luau`). Packs and Quick Powers stay hidden until their pass numbers are set in `Config.Passes`; the API key can't create passes (403), so the user makes them (text, prices and images in `store/`) and sends the numbers. Real purchases are untested until then.
- Beasts, tiers, egg odds, special forms: `Config.luau` is the truth (36 beasts, 4 or 5 in each tier; commons are small and cute, each tier up is fiercer; good ones are very rare on purpose). User rule: below Epic always smaller than the player; Epic and up may differ, never huge. Real heights 1.8 to 4.0 studs below Epic, 4.1 to 8.1 above; checked by `tests/cloud/models.luau`.
- Endless journey (`Journey.luau`): 8 areas = 1 realm, one boss each; then the next realm, forever. Advised power: `Journey.advised`. Balance is measured with `lune run tools/balance [person|all] [hours] [players]`: realm 1 about 25 minutes, stage 100 about 30 to 40 hours. Tiers sleep until a stage (`Tiers.from`: Epic 5, Legendary 9, Mythical 17, Demigod 25, God 33), nests open by stage (`Eggs.from`), one shop boss egg a day, an Epic for sure within 60 eggs once awake, and a sure Rare from the first boss. Training is in 5% steps (half a step of `data.train`, `Journey.STEP`). Being too strong helps at most ×2 (`MOST_EDGE`).
- Combat (`Combat.luau` is the truth): 5 elements in a ring, 12 special moves, dodge, combos, boss guard breaks, talents (1 point a level), gear Fang/Shell/Charm in 8 tiers with a forge.
- Economy: shop prices rise with home income so eggs cannot pay for themselves; copies past 10 count less; wins pay at least 3 s of home income; half income while away, up to 4 h; boss egg every 4th stage, cave egg otherwise.
- Like request: shown once on the first visit after the first boss; a one-time comeback gift (cave egg + double coins) waits on the second visit for everyone. Never tie rewards to likes: Roblox does not report who liked, and inflating likes appears to be against its rules (official text not read).
- Newcomers: no knock-outs below level 3 in stage 1; no egg stealing before stage 3.
- Beast slots (version 50): everyone has 2 beasts at their side, 3 with the pass "Third Beast Slot" (user's wish, an exception to looks-only). `Config.Passes.Trio` is 0 until the user creates the pass and sends its number; until then the third slot is hidden. Leader sets power and special move; helpers bite at 25% and 15% of their own strength (`Config.Helpers`); duels are leader only. `Rules.team`, `Rules.assign`, `data.team`.
- Second herd (version 54, user's wish "3 more in each tier, 2 more weapons in each tier"): 24 beasts sculpted in `tools/herd.py`, moved by `src/shared/Herd.luau`, special moves in `src/client/Signatures.luau`. `Config.Eggs.*.share` gives each tier its chance, split evenly between that tier's species, so adding a beast never changes how rare a tier is. The client test now runs in four parts: `bash tests/cloud/client.sh VERSION`.
- Fuller wild, own boss moves, side messages (version 57, user's wish): 11 packs of 4 in every area (352 beasts, was 96), back after 18 s, drawn up to 150 studs; `Journey.HITS` 8 -> 9 keeps the pacing with shorter walks; beasts sleep while nobody is within 150 studs. Each boss has its own moves in `src/server/Bosses.luau` (28 in all with the titan, more when below 40% health), made of shapes from `src/shared/Attacks.luau` (pure, tested), run by `Wild.luau` and drawn by `src/client/Strikes.luau`; the boss bar names the move. `lune run tools/moves_dump OUT.json` lists them. All messages, lessons, area names, hatches, found weapons and duel requests are in one 212 px column at the left edge (`Feed` in `Hud.luau`, three short lines at most); fighting words are at the right edge. Never put messages in the middle again.
- Launch check (version 60): three simulated players (child, casual, skilled) and three reviewers. Fixed: the last player's save is waited for when a server closes, and a quick return waits for the old save (`saving` in `Main.server.luau`, test `tests/cloud/saves.luau`); faked pass purchases are rechecked; no powers in duels; bosses can't be hit from higher than they can reach; unfair boss moves slowed (Pounce, Reaping, Thorn Trail) and beams narrowed; warnings run ahead by the player's ping; bosses wait 30 s before healing. Screen: Map sits in the door row, messages move below the team buttons, daily gift and "Having fun?" are offers in the side column (`Hud.offer`) and never open themselves, keyboard words on PC.
- Weapon swings (version 61): Roblox's old one-arm tool clips are gone. `src/shared/Swings.luau` holds whole-body poses (sword 3 cuts, heavy 2, spear 2, scythe 2, two-handed grip worked out for the left arm); `client/Arms.luau` turns every near player's joints in PreSimulation (bodies use AnimationConstraint joints) and a Trail follows the real blade between the `Low` and `Tip` attachments that `arm` adds. Look at them with `tools/swing_frames.luau` and `tools/swing_sheet.mjs`; test `tests/cloud/swings.luau`.
- Versions 55 and 56: 55 was an outdated copy saved by mistake, 56 put the right game back. Ignore both.
- Player's attack (version 50): big attack button (hold), left click or R2; small jump button above it. 32 weapons, four in each of 8 tiers (`Combat.Weapons`, meshes from `tools/weapons.py`), held in the hand (`arm` in `Main.server.luau`), swings in `shared/Swings.luau`, `client/Arms.luau` and `Wild.swing`. Every hidden chest holds one: Common 74%, Uncommon 21.7, Rare 4, Epic 0.25, Legendary 0.04, Mythical 0.008, Demigod 0.0017, God 0.0003. Brynn the weaponsmith buys at 2% and sells very dear (`Journey.weaponPrice`); God weapons are never for sale.
- User rule: money grows fast, so everything must be very expensive. Version 50 made houses, boosts, shop eggs and forging about 3 to 8 times dearer; pacing stayed the same in the balance tool.
- Money plan (not built): sell looks, not strength. Quick Powers pass 149, Welcome Pack 79, 3 plot themes 149 each, beast outfits 129, private servers 100 a month. Never sell coins, eggs, luck or damage for Robux.
- Special forms: Golden 1% ×2, Void 0.1% ×4, Prismatic 0.01% ×10. Epic or better is certain after 40 eggs without one.
- Events every 150 s, 75 s long: Coin Rain, Blood Moon, Titan Invasion, Lucky Eggs. Day of 14 minutes; at night foes hit harder and pay ×1.5.
- Townsfolk are real avatars in Roblox-made clothes (`server/Townsfolk.luau`, moved by `client/People.luau`): Mira (shop), Brynn (weapons), Rook (quests, daily bounty), Fen (training). Daily gifts: 7-day cycle of ×2 coins / XP / damage for 30 or 60 minutes and eggs.

- House cost / multiplier: 0 / 1, 600 / 1.5, 8000 / 2, 80000 / 3, 900000 / 5
- 12 plots, 16 nests. Since version 44 the wild is about 14 times bigger (1320 x 1280 studs; all roads together take about 7 minutes to run). `shared/Zones.luau` holds the layout (camps, sights, roads, ponds, hills); `tests/rules.luau` checks nothing overlaps.
- Every area has a safe camp with a waystone: it heals, takes eggs, and allows travel between known camps (`travel` and `find` in `server/Main.server.luau`; `data.found`). Map window: `client/Chart.luau`, picture painted by `tools/make_map.py` (repaint and upload it if the land changes).
- Trees, rocks and grass are worked out by `shared/Nature.luau` and built only around each player by `client/Scenery.luau`. The four passes are on sale since version 29 (numbers in `Config.Passes`).
- Roblox rules given to the user: free publishing reaches players 16+ and Trusted Friends. Under-16s need a one-time 1,000 Robux fee or 2 months of Roblox Plus/Premium, plus 2-step verification, a suitable rating and 100 plays from engaged 16+ players within 60 days.
- Selling others' avatar items earns 40%; own items earn 70% in-game and 30% elsewhere. Item earnings are held 30 days.
- About 10 audio uploads used in December 2026 (limit 10 a month without ID verification, 100 with).

## 9. People, terms & names
- **People:** none besides the user.
- **Terms & nicknames:** "pets" = beasts. "Guardian" = the giant demon guarding the wild. "Stew" = the user's /buddy pet; do not speak for it.
- **Names in use:** code still says `critter` / `Creatures` internally; players see "Beasts".

## 10. Work state
| Item | Status | Version / location | Notes |
|---|---|---|---|
| Game code | Working, private | `roblox-game/src/` | Not played by a real person |
| Beasts, Guardian, eggs, dead trees, spires | Done | `roblox-game/tools/beasts.py`, packed in `src/shared/Meshes.rbxm` (127 models) | Jointed pieces moved by `Motion.luau`: walk, run, jump, attack, idle |
| Tiers | Done for beasts and eggs | `Config.Tiers`, order 1–8 | Mythical and up is announced to the server |
| Equipped beast follows its player; auras from Rare up; darker air deeper in the wild | Done | `src/client/Effects.luau`, `Build.aura` | Never seen in the real game |
| Sounds and music | Uploaded | IDs in `src/shared/Config.luau` | Checked by numbers, never listened to |
| Zones, sky, weather, podium, live ranking, fights, bosses, quests, shop, daily gifts, events | Done | `src/` | Never seen in the real game |
| Live tests | Pass on version 61 | `tests/cloud/` | Server, journey, camps, bosses, saves, duel pass; client 0 errors; models placed correctly |
| Phone performance | Not measured | | |
| Weapons | Done: 16 in 8 tiers, plus gear (Fang, Shell, Charm) | `Combat.luau` | Never played by a real person |
| Painted textures, 12 special-move effects, battle sounds and music | Done | `tools/paint.py`, `src/client/Moves.luau`, `tools/make_battle_sounds.py` | Seen in offline previews only; sounds never listened to |
| Playtests by six age-group agents | Done on version 19; main findings fixed | `tests/cloud/play.luau` | Simulated, not real people |
| Cooldown pass, avatar item shop | Not started | | |
| Design notes and abuse protections | Current | `docs/superpowers/specs/2026-12-31-critter-clash-design.md` | |

How to work:
- `roblox-game/README.md` explains the tools. `tools/upload.sh Saved` checks, builds and uploads; `Published` makes it live.
- Run `python3 tests/cloud/run.py tests/cloud/<server|journey|client|models>.luau <version>` for one test, or `tests/cloud/all.sh <version>` for all.
- A fresh container may need rojo, lune and Python `bpy`, `numpy`, `scipy`, `scikit-image`, `pillow` installed again. Exported model files are not in Git; `make_meshes.py` recreates them.
- Known traps: Roblox turns imported models half a turn, and `pack_meshes.py` undoes it. Pieces named Glow, Roof and Trim are coloured by the game. The houses look white in previews only.

## 11. Next steps
1. **Next action:** get the friend test's results on version 60 and fix what they find. New in 32, tested only with simulated players: friend duels, the Friends window (invite, add friend, duel) and the restyled interface. Check them on a real phone.
   - Duels: `src/server/Duel.luau`, numbers in `Combat.Duel`, ring at `World.Ring`, test `tests/cloud/duel.luau`. Everyone has equal health and strength; nobody loses anything; 5 wins earn the Champion Laurel hat. A friend on the same server gives +10% XP.
   - On show: homes have 4 stands (`Rules.STANDS`), and the owner chooses each beast at the stand; top-three players choose their podium beast at the podium, where a copy of their avatar stands beside it (`Ranking.luau`, `Stands.luau`, `data.show`).
   - Interface: `src/client/Kit.luau` holds all colours, buttons, windows and icons (one picture each: `tools/make_icons.mjs`, `upload_meshes.py` into `icon_ids.json`, `pack_icons.py`; a plain symbol shows until the picture loads; Microsoft Fluent Emoji, MIT licence); `Prompts.luau` draws the Talk/Grab/Open prompts.
   - Share link (players can join only once the game is Public): https://www.roblox.com/games/114699859029861
2. Next ideas: build choices at levels 10 and 20, carrying boss eggs home.
3. Passes are live; next the friend test (with playtesters), then the user sets the game to Public.
4. Shop with avatar items.
5. Before opening to players: the user sets the name, description, icon, thumbnail (all in `store/`) and max players 12 in the Creator Dashboard, and answers the content questions. The API key may not change these ("Scope not authorized").

## 12. Open questions ⚠️
- The pass number of "Third Beast Slot" (199 Robux suggested, image `store/passes/third_beast.png`).
- How did the playtest go?

## 13. Re-attach checklist
- [ ] `handoff-critter-clash.md`: this file. Everything else is on branch `claude/eager-gates-hsejzm`; start the new chat with the `my-preparation` repository and the Default environment.

---
<sub>Audit: 13/13 sections · 7 rules · 6 corrections · 50+ data points · secrets removed: yes · generated by active-memory</sub>
