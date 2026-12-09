# Story Room build plan and handover

Last updated: 8 Dec 2026

## Where things stand

The Story Room is the artifact titled "Story Room" (slug `33b2ae54-843a-4414-acb0-6c4694fb84a4`). It is a single index.html of about 6,600 lines (source: `tools/story_room/index.html`), data in the artifact's own database. Live version after the engine export (8 Dec): `1796724033-5cff`; after the twin sync helper with the Drive drop: `1796725628-1495`; after the Drive auto-prune and the shot list's Pip line: `1796729308-e4cc`. Declares Google Drive: create_file, search_files, download_file_content, trash_file. New cinematics let Pip appear unless unticked (`pipOk`; unticking stores `pip_ok:false`).

Mike agreed a feature plan on 14 Nov 2026, taking inspiration from articy:draft X (features only, personal use). Items 1, 2, 3 and 4 are built and live, plus two extras (3b, agreed 17 Nov; 3c, agreed 19 Nov). Visual specs, NPC hooks and the cross-account handover and twin were built between 3c and 4; see the other notes in this folder.

## The plan, in order

1. **Story map (nested flow view).** DONE 14 Nov. Beats tab, "Story map" view. Series > game > beat > scene, dashed slots for anything missing, a "next gap" banner for the next unreleased game.
2. **Script room: write and read.** DONE 14 Nov. See "Script room" below.
3. **Script room: roleplay.** DONE 14 Nov. See "Roleplay" below.
3b. **Tell it back: answer gaps in place.** DONE 17 Nov (Mike's idea from an artifact comment; he agreed it goes before flags). See "Gap cards" below.
3c. **Export filter, brief layout, live briefs.** DONE 19 Nov, for voice sessions. See "Export and live briefs" below.
4. **Story state flags plus conditional lines.** DONE 8 Dec. See "Story flags" below.
5. **Playthrough checking.** DONE 8 Dec, live. Mike picked 1c 2b 3b 4a. See "Playthrough check" below.
6. **Export with engine templates.** DONE 8 Dec, live. Mike picked 1a 2b 3a 4a. See "Engine export" below.
7. **Later:** dependency chains (beats already have `requires` and `leads_to`, plus a flow graph with loop detection), change history (a `claude_changes` log with undo already exists).

## Engine export (item 6, built 8 Dec)

Mike's picks (8 Dec, cards "1a 2b 3a 4a"): 1a Godot gets a lines file in the format the game's dialogue box already reads, plus the JSON for the rest; 2b download buttons plus a live feed in the database; 3a every scene goes out, canon or not, each marked with its status; 4a no counters, flags stay on/off and the game counts anything it needs to.

- **Neutral feed** (`engineFeed(gid)`, schema `pip_engine_v1`): `flags_in` (on when the game starts, carried from earlier games by the playthrough walk; `maybe:true` when unsure), `flags` (id, means, `from` if another game owns it, `set_by` / `cleared_by` / `needed_by` / `needs_not` as `scene#line_key` or beat id), `speakers` (id → name), `places` (id, name, within), `beats` (story order: title, order, status, role, place, `needs {all, none}`, `sets {on, off}`, requires, leads_to, scene ids), `scenes` (walk order: status, beat, place, lines `{k, speaker?, text, when?, sets?, draft?}`; no speaker is narration), `screens` (screens and cinematics: kind, status, shot, place, time, beats, state_of, route, exits, `sign_text`, video, `pip` for cinematics, `files` from `asset_manifest`). No bodies, hooks, disguise notes or art direction. `story_date` is the latest `updated` it covers, so the text only changes when the story does.
- **Godot template** (`engGodotLines`): `lines/<game>.txt` in the `scripts/dialogue_box.gd` format: `== <scene id>` per scene, `Name: text` with the speaker's display name, narration in brackets, a `# title · status · beat · place` comment under each header, and `#? only if a, not b; sets c, clears d` comment lines before a line with flags. The loader skips `#` lines, so the file works today and every line plays; the flags are in the JSON as data. The game's hand-written `lines/slice.txt` is separate; the game side decides whether to swap.
- **Other engines**: Phaser and web engines read the JSON as it is. A new engine is one more entry in `ENGINES`.
- **Live feed**: collection `engine_feed`, one doc per game with any beats, scenes or specs: `{game, name, schema, fingerprint, generated, story_date, json, godot_lines, godot_lines_file, chars, about}`. Written by the owner's app at the end of `syncBriefs` (same debounce and readiness), only when the fingerprint of the two texts changes. "Rewrite now" on the live brief also checks it. Default owner-only db rule; guests never subscribe (checked in test). A chat reads it with `db_get` on `engine_feed/pip_2` and takes `json` or `godot_lines`. With 8 Dec data, Pip 2's doc is about 87k characters, mostly the 216 screens.
- **Where it shows**: Room → Export, "For the game engine" (owner only, needs a single game picked): counts, Download `<game>.txt` / `<game>.json` (copy box when downloads aren't available), and the live feed's state.
- **Public repo**: the file header reminds whoever commits it to check for real place names. Nothing scrubs automatically.
- Test: `tools/story_room/tests/engine.test.mjs` (same harness; an optional third argument, a handover `data.json`, builds the feeds from real data and prints sizes). Checks the lines file parses exactly as `dialogue_box.gd` parses it.
- Code landmarks: block "engine export (build item 6, 8 Dec)" just before `extraAct`. `engineFeed`, `engCond` / `engSets`, `ENGINES`, `engGodotLines`, `engJson`, `syncEngine`, `engineExportHtml`, `engAct` (`exp-eng`, called from `expAct`).

## Playthrough check (item 5, built 8 Dec)

Mike's picks (8 Dec, card answer "1c 2b 3b 4a"); each pick is one switch in `PT`:
1c a check page under Beats plus the flags live in the table read; 2b a flag set by a line that only plays sometimes is "maybe" (amber), `PT.maybe` ("soft" | "count" | "strict"); 3b scenes inside one beat can be played in any order, `PT.anyOrder`; 4a flags carry over from earlier games, `PT.carry`.

- **The walk** (`ptWalk`): games in order, then each game's beats by `order`, the beat's `needs` checked on the way in, its scenes (`scenesOfBeat`), each line's `cond` checked then its `sets` applied, the beat's `sets` applied on the way out, then scenes with no beat. A flag is on, off or maybe. With any-order beats, each scene starts from the state the beat began with, a flag set in a sister scene is amber "depends on order", and after the beat a set nobody clears is on and a clash is maybe. Story data has no player choices, so "maybe" only comes from quest order.
- **Problems**: red `unset` (with where it's first set later, or "nothing sets it"), `cleared`, `never` (a `!flag` line whose flag is always set by now); amber `order`, `maybe`, `maybe_not`.
- **Where it shows**: Beats menu → "Playthrough check" (`#playcheck`, red count on the menu): red and amber lists in story order, each with a tap to the line or beat, "▶ Read the whole game", flags coming in from earlier games and flags at the end. Table read: a ⚑ button toggles a tray of the flags as they stand at this line (saved as `sr_pttray`), the line's own problems as chips, beat problems on the scene's title card. "Next" on the end card now follows the walk and skips scenes with no lines. Health: "Flags used before they're set". A flag's page links to the check when it's used too early. `storyDump` ends with a PLAYTHROUGH PROBLEMS block.
- Owner-only: guests render through `renderGuest` and never reach these routes (checked in test).
- Test: `tools/story_room/tests/playthrough.test.mjs` (same harness as `flags.test.mjs`).
- Code landmarks: block "playthrough check (build item 5, 8 Dec)" just before `extraAct`. `PT`, `ptGroups`, `ptScenes`, `ptWalk`, `ptMsg` / `ptShort`, `viewPlaycheck`, `ptReadHtml`, `ptAct` (`pt-*` actions, called from `extraAct`).

## Story flags (item 4, built 8 Dec)

Mike's picks (8 Dec, card answer "1a 2a 3a 4b"): flags get their own owner-only ledger; a flag exists as soon as something uses it; beats get their own needs and sets; a field can hold several flags and "not". Counters (scoops at least 2) were left for the engine export.

- **Syntax.** A line's `cond` and `sets`, and a beat's `needs` and `sets`, are strings of snake_case flag ids separated by spaces. A leading `!` means "must not be set" in `cond` / `needs`, and "clears it" in `sets`. Example: `cond: "has_key !door_open"`. The word `not` before an id also works when typing. `flagExpr` normalises whatever is typed (slugs each id, drops repeats); old single-flag values are already valid, so nothing needed migrating (no scene used a flag on 8 Dec).
- **Ledger.** Collection `flags`, doc id = flag id: `{means, game, note, created, updated}`. A flag used by a line or beat shows in the ledger without a doc ("No meaning yet"); the doc is written only when Mike saves a meaning, or adds a flag from the ledger page. Covered by the default owner-only db rule, so no capability change. Added to `COL`, so the owner subscribes in `boot`; guests never do (they stop at `setupSharing`). Flags are not in `SHARE_TYPES`, and `pubDoc` copies a whitelist of fields, so beat `needs` / `sets` never reach Christine's view (checked in test).
- **Where it shows.** Beats menu → "Story flags" (`#flags`): flags grouped by game, the current Beats game first, with meaning and counts, and a red "nothing sets it". `#flag-<id>`: edit meaning, game and note; lists Set by, Cleared by, Needed by and "Only while it's not set", each row jumping to the beat or to the line in the script room; delete only when nothing uses it. Beat record page: a "Story flags" section with the beat's own flags plus a roll-up of its scenes' lines. Beats list and story map show ⚑ lines. Scene record, script room, table read and both Markdown exports print flags as words ("only if has_key, not door_open", "sets x, clears y").
- **Typing a flag.** Every flag box (both line editors and the beat editor) has `data-flagin` and a `[data-flagsug]` row after its `.flagrow`: tapping in shows a hint and the six best matches (same game first), typing narrows them, and a "+ new flag" chip appears for an unknown id. Picking keeps a typed `!`. Suggestions only clear when another input gets focus, so a button press never shifts the layout under the finger.
- **Health.** "Flags nothing sets": a line or beat waits on a flag that nothing sets.
- **Claude.** `storyDump` ends with a STORY FLAGS block (id, game, meaning, counts); `recordDump` prints a beat's flags; the write_scene tool and SCENES rule explain the syntax and ask Claude to reuse ids. file_record and update_record take a beat's `needs` and `sets` too (normalised by `flagExpr`; an empty string clears one on update; entries and loose ends drop them), added 9 Dec, test `tools/story_room/tests/beat-flags-tools.test.mjs`. Not yet live: the artifact still runs the page from before.
- **Exports.** `snapshot()` (story.json and the handover's data.json) has `flags`: `[{id, game, means, note?, set_by, cleared_by, needed_by, needs_not}]`, where a scene line is `scene_id#line_key` and a beat is its id. `HO_COLS` explains the syntax. The brief layout prints a beat's flags under it.
- **Fixed on the way.** Editing an existing line in the script room had been failing silently since it was built: the two lines reading the flag boxes had slipped into the end of a `//` comment, so `scEditSave` threw "c is not defined" and nothing saved. Reproduced on the old page, fixed, and covered in the test.
- **Not done.** The twin (other account) still runs the old page; republish it from that account when it next needs to. Return files carry flag meanings since 9 Dec (`flags` is in `IM_TYPES`; see twin.md). Playthrough checking (flags used before they're set, in story order) is item 5.
- Code landmarks: block "story flags (build item 4, 8 Dec)" just before `extraAct`. `flagTerms`, `flagExpr`, `flagPlain` / `flagHtml` (words), `flagLedger` (every flag with its uses), `flagNeverSet`, `flagDump`, `flagExport`, `flagSuggest` / `flagPick`, `beatFlagFieldsHtml`, `beatFlagsHtml`, `viewFlags`, `viewFlag`, `flagAct` (all `flag-*` actions, called from `extraAct`).

## Export and live briefs (item 3c, built 19 Nov)

Why: Mike runs story sessions in voice mode. The raw collections are noisy for that (ids, versions, gloss arrays, change-log copies), and the old story.md was every game at once.

- **Export section** (Room page, `exportHtml`): game chips (All, Series, each game; defaults to the next unreleased game), the Bible's filter box (`filterBox("export")`, same syntax, `S.q.export`), Layout Brief/Full, toggles for settled questions (closed loose ends), scene lines and inbox. Options live in `S.exp`, saved in localStorage `sr_exp`. Download names: `brief-pip-2.md`, `story-pip-2.md`; story.json stays the full unfiltered snapshot.
- **Scope** (`expSel(game, filter)`): a game's own records, plus series-wide records one hop away in either direction (links via `linksOf`, plus scene speakers), plus every canon series `rule_*` entry. Then the filter narrows it with `matchRec`. `null` means everything.
- **Brief layout** (`toBrief(gid, sel, o)`): header with how to read it (status marks, ids for mapping back, B/Q numbers, parked etiquette, "rules records that say not to reveal something stay that way"), spine, Rules and lore first, beats in story order as B1… with scenes and lines, open questions as Q1… (open loose ends not parked, then unfinished readiness items), Parked (parked loose ends, parked readiness items, `gap_parked`), Already settled (closed loose ends with resolutions), Cast, places and the rest by kind, optional inbox. Links become names (`plainSnip`). No volatile timestamps in the text: the header date is the latest `updated` of the records covered, so the text only changes when the story does.
- **Full layout**: `toMarkdown(sel, o)` now takes the same selection and options.
- **Live briefs**: collection `briefs`, one doc per game (not series): `{game, name, text, chars, generated, layout:"brief", about}`. Written by the owner's app only (`briefReady`: owner, not preview, not read-only, all collections loaded), debounced 4s after any data snapshot (`queueBriefSync` is called next to `queueShareSync`), and only when the text differs, so no churn. Default owner-only db rule covers it; guests never subscribe or write (verified in test). "Rewrite now" on the Export section forces a check.
- Catch: briefs only refresh while Mike has the app open. Records Claude writes straight into the database (as on 19 Nov) show up in the brief the next time he opens the room.
- How a chat uses it: `db_get` on `briefs/pip_2` in this artifact and read `text`. For voice, either read it in text first in the same chat, or download brief.md and add it to the project.
- Code landmarks: block "export scope, the brief layout, live briefs" just before `/* ---------- ask claude ---------- */`. `expOpts`, `expSel`, `expSummary`, `exportHtml`, `expAct` (all `exp-*` actions, called first from `extraAct`), `toBrief`, `syncBriefs`, `briefFor`. `filterRefresh` calls `expRefresh` for the export box.

## Script room (item 2, built 14 Nov)

Two routes, both owner-only (guests render through `renderGuest`, which never reaches them):

- `#script-<scene>`: write mode. Screenplay layout (speaker name centred in caps with a per-speaker colour, dialogue in a centred column, narration italic full width, `cond` as a parenthetical, `sets` and an over-140-character warning under the line). Sticky composer at the bottom: speaker chips (cast of the scene, Pip, Narration, "Someone else…" select), a textarea, Add. Enter adds the line (also caught through `beforeinput` for phone keyboards; Shift+Enter is a newline). Typing `pip:` / `firefly:` / `n:` at the start of a line switches speaker. After each line the speaker flips back to whoever spoke before, for dialogue ping-pong. Tap a line to edit it in place (speaker, text, flags, move, add below, delete with a second tap); the composer hides while editing. Canon scenes show the lock bar and no composer. Bottom tabs are hidden on this route. Header has ▶ Read and 🎭 Play.
- `#read-<scene>`: table read. Title card (game, beat, place, cast), then one line at a time in a game-style text box with the last three lines above for context. Tap to advance, tap the left edge (28%) to go back; arrow keys and space on desktop. ✎ jumps to write mode with that line open in the editor. End card: next scene in the same game, read again, edit, done. Top bar and tabs hidden.
- Entry points: the scene record page ("Open/Write the script", "▶ Table read", "🎭 Roleplay"), and "▶ Read" / "🎭 Play" in write mode.

Code landmarks: block "script room" just before the gap-cards and roleplay blocks. `viewScript`, `scLinesHtml`, `scComposerHtml`, `scRefresh` (updates the page, chips and draft bar without touching the textarea when data arrives), `scAdd`, `scEditSave`, `scMove`, `scDelete`, `scSave` (optimistic local write, then `put`), `scDraftBar`, `viewRead`, `rdStep`, `rdNextScene`, `scriptAct` (all `sc-*` and `rd-*` actions except the older `rd-park`, `rd-interview`, `rd-tellback`, `rd-brain`; called first from `extraAct`). State in `S.sc` (reset when leaving a script route) and `S.rd`. Body classes `scripting` (script and play routes) and `reading` set in `render()`.

Line keys: edits find lines by `k`. Lines that never had one get a temporary `i<index>` key in memory, replaced by a real `lineKey()` on the first save from the script room (`S.scRemap` keeps scrolling pointed at the right line).

Writes from the script room are Mike's own, so they go straight through `put`, not `commit`, and do not change the scene's status.

## Roleplay (item 3, built 14 Nov)

Mike's design choices (asked before building): Mike picks one character, Claude plays **everyone else** in the scene plus short narration; the roleplay **continues the scene** (picks up after the last line by default, or after a line he chooses, or from the top); kept lines land in the scene with a **per-line draft mark**.

- Route `#play-<scene>`, owner-only (guest path never reaches it). Uses the script room's screenplay layout and sticky composer; tabs hidden (body class `scripting`).
- **Setup** (no session yet): "You play" chips (suggested cast: scene speakers + characters the scene/beat mention + Pip, plus "Someone else…"), "Claude plays" toggle chips plus "Add someone…", "Picks up" select, optional note for the take, Start. "New take" remembers the last setup in `S.pl.lastSetup`.
- **Play**: "In the script so far" (last 3 context lines, faded, tap to show earlier), then the roleplay. Composer chips: Mike's character, Narration, 🎬 Direction. Typing `(…)`, `[…]` or `ooc:` also makes a direction (steers Claude, not dialogue, can't be kept). `n:` / `firefly:` prefixes work as in the script room. Send button reads "Go on" when empty: Claude carries on or opens the scene. Stop while streaming. Each line has a ☆ keep button (46px); tap the line to edit/delete it. "↻ Another take" replaces Claude's last reply (two taps if it had a ★). "New take…" (two taps) discards the session.
- **Drop**: "★ N → script" chip opens a sheet: where (at the end, at the very start, after any line; defaults to where the take started if that wasn't the end), "Drop them in". Lines go into the scene via `scSave` with `draft:"roleplay"`; session lines get `dropped:true, into:<new key>` (shown ✓ "in the script", and excluded from the take's context). Canon locked scenes show Unlock first. Nothing reaches the scene without this tap.
- **Draft lines in the script**: dashed outline and "draft from roleplay" tag; editor shows "Keep as written" (clears the mark); saving a changed text or speaker also clears it; a bar above the page offers "Keep all" (two taps). Table read shows a "draft from roleplay" flag; record page shows "draft"; `sceneLineText` (what the Write tab sends Claude) adds "[draft from roleplay, not approved]"; Markdown export adds "draft". The old form editor (Edit) preserves the mark. Drafts do not change scene status; canon is still only set by Mike.
- **Claude's knowledge**: one stateless `S.sample` call per turn (`plPrompt`), not the story bible dump. Contains: scene title/notes, beat record, place record, Mike's take note, each Claude character's full record plus up to 8 things that record mentions (short), Mike's character's record framed as writer background only, the script so far (up to the pick-up point), the improv so far, rules (never speak/act for Mike's character, ≤140 chars per line, 1–3 lines a turn, character only knows record/beat/place/what's been said, no new named characters, no big lore). Output is `id: text` / `N: text` lines, parsed by `plParse` (resolves ids or names, drops any line for Mike's character, joins unprefixed text onto the previous line). Model follows the Write tab's model pick; "auto" means the default tier; `cache:false`.
- **Storage**: collection `roleplays`, doc id = scene id: `{scene, you, them[], after (scene line key, "" = from the top), note, lines:[{k,speaker,text,by:"mike"|"claude"|"dir",keep?,dropped?,into?}], created, updated}`. Covered by the default owner-only db rule; no capability change was needed. Subscribed in `boot` only when `S.mode==="owner"` (guests never subscribe; verified in test). Sessions survive closing the app: reopening the scene resumes it (record page button reads "Back to the roleplay").
- Code landmarks: block "roleplay" just before `/* ---------- actions ---------- */`. `viewPlay`, `plSetupHtml`, `plLinesHtml`, `plLineHtml`, `plComposerHtml`, `plDropHtml`, `plRefresh` (data refresh without touching the textarea), `plPrompt`, `plParse`, `plRun` (stream, abort, errors; state in `S.plRun`, survives leaving the route), `plSend`, `plDrop`, `plSave`, `plDiscard`, `playAct` (all `pl-*` actions, called from `extraAct`). UI state in `S.pl` (reset when leaving a play route). Setup inputs carry `data-fresh` so `restoreInputs` doesn't carry values between scenes.
- Not done, possible later: speaking NPC lines aloud (the `tts` capability exists), dictation for Mike's lines (`dictation` capability). Since 9 Dec a rename moves the roleplay with it (`rpFollowRename`: a renamed scene takes its session, a renamed character keeps its place in every session; not part of the rename's undo; test `tools/story_room/tests/roleplay-rename.test.mjs`).

## Gap cards in Tell it back (item 3b, built 17 Nov)

Mike's choices: an answer goes **straight onto the record the gap is about**, marked as his words, falling back to the inbox when no record fits; built before flags.

- Tell it back's prompt (`tellbackTask`) now asks for `[GAP @record_id: question | question]`: the record the answer belongs on (usually the beat where the hole bites), one question per `|`, names not [[links]] inside. Older answers in the `[GAP: …]` form still work: points are split on `?` and `;`, no target.
- `gapRender` (used by `viewAsk` for every turn that isn't streaming) swaps each marker for a card in place: one row per question, each with a textarea, a "Goes on" select (the suggested record, the game's beats, the game's own notes, or Inbox), and Save / Finding it as I go / Skip. Cards are `span`s styled as blocks so they can sit inside paragraphs and list items.
- **Save** appends `Mike’s answer: … (to the gap “…”)` to the record's body (or the game's `note`), or adds an inbox item `Gap: … / My answer: …` (`source:"gap"`). Written with `put`, since these are Mike's own words; not undoable from the card (edit the record instead). Locked canon records are written too, on purpose: it's his answer.
- **Finding it as I go** adds `{q, at}` to the game record's `gap_parked`; `gapParkedRule` feeds that list into the next Tell it back, which writes `[PARKED: label]` (shown as a grey chip) instead of raising it again. Undo removes it.
- **Skip** only hides the row for that telling. Undo brings it back.
- Row state lives on the thread turn as `t.gaps["<gap>.<point>"]`, saved with the thread in localStorage (`loadThread` keeps it).
- A footer counts settled/open and offers "▶ Tell it back again with my answers" (`gap-again`), which runs a fresh Tell it back for the same game. The prompt tells Claude to treat "Mike’s answer:" lines as fact even on brainstorm or maybe records.
- Code landmarks: block "tell it back: answer the gaps where they sit" before the roleplay block. `gapScan` (balanced-bracket parse), `gapPoints`, `gapGame`, `gapTargets`, `gapCardHtml`, `gapRender`, `gapAnswerText`, `gapAct` (all `gap-*` actions, called from `extraAct`); `gapParkedRule` next to `tellbackTask`.
- The interview mode reads `gap_parked` too (9 Dec): parked questions are listed in its rules and it won't ask them. Test `tools/story_room/tests/interview-parked.test.mjs`.
- Not done: if a released game's beat gets an answer, the "Mike’s answer" line is part of the body Christine's view would receive if that beat is shared.

## Decisions and rules

- Canon is only ever set by Mike. Claude-written content lands as brainstorm (or, for roleplay lines, as draft-marked lines Mike chose to drop in).
- Stable snake_case ids, never renamed (an alias system exists for renames).
- Phone-first: Android Claude app, often used in bed. Keep taps few and text large.
- Christine's spoiler-free guest view must hold for every new feature. Guests render through a separate path (`renderGuest`), so owner-only views are safe by default; anything shown to guests must go through the shared/sealed data. Scene lines never go to guests (only record bodies are shared).
- Mike's actual problem is getting the story written, not getting it into the engine. Order work accordingly.
- Mike writes by discovery: he does not have Pip 2's ending yet and expects to find it as he goes. The room must never treat an undecided ending as being behind. New features that list gaps or ask questions have to respect parked items (see below).
- Left out on purpose: an "area" nesting level in the story map. Beats show their place as a tag; grouping by place would scramble story order.
- Mike prefers to discuss design in chat rather than in artifact comment threads ("in artifact is clunky").
- Story sessions: Mike likes doing them in voice. The loop is: read the live brief, talk, get a write-up doc at the end, then a text chat applies it to the records (as on 19 Nov), with the change list shown first for veto by number.

## Parking ("finding it as I go")

Added 14 Nov. Any readiness checklist item except loose ends can be parked from the story map or the spine view. Stored on the game record as `parked: {key: true}` using the readiness keys (`logline`, `want`, `threat`, `joy`, `ending`, `handoff`, `middle`, `role_opening`, `role_climax`, `role_ending`). `readiness()` marks each item `parked` and returns `parkedN`. Parked items drop out of `mapGaps`, the next-gap banner and the interview prompt, and show as a solid "finding it as you go" marker. Parking the ending beat also parks the ending image; hand-off stays open on purpose, and the next game's slot says it is waiting on the ending. An item that gets filled in stops counting as parked by itself. Free-text gaps parked from Tell it back live separately in the game's `gap_parked` (see "Gap cards"). Loose ends park by `needed_by` ("later" or a later game).

## What already existed (do not rebuild)

Beats with roles (opening, climax, ending, stinger), order, `requires`, `leads_to`; scenes attached to beats with speaker lines; spine fields and an 11-item readiness checklist per game; flow graph; place tree; loose ends with "needed by"; in-joke stubs ("needs explaining"); Christine's ideas and requests; pitch shelf; health check; Markdown export (now filterable, with a Brief layout and live briefs); a Write tab that calls Claude (brainstorm, interview, tell it back with gap cards, map an arc) with tools that write records; the script room (write + table read + roleplay).

## Code landmarks

- Views are functions returning HTML strings: `viewBeats`, `viewBible`, `viewRecord`, `viewAsk`, `viewScript`, `viewRead`, `viewPlay`, `viewMore` (Room page, includes `exportHtml`). `render()` picks by `S.route`.
- Beats tab modes live in `S.beatsMode` (map, spine, list, graph, scenes); menu entries in `tabMenuItems`.
- Clicks: one delegated handler on `data-act`; newer actions go in `extraAct` (export in `expAct`, script room actions in `scriptAct`, roleplay in `playAct`, gap cards in `gapAct`).
- Story map code: `mapHtml`, `mapGameHtml`, `mapGameBody`, `mapBeatHtml`, `mapSceneRow`, `mapGaps`, `parkBtn`, `mapParked`; action `rd-park`.
- Scenes: `sceneBodyHtml` (read view on the record page), `lineEditorHtml` (the old form editor, still used by Edit), `draftScene` and `draftSceneForBeat` (write lines with Claude).
- Writes go through `put(type,id,data)`; Claude-made changes through `commit(ops,label)` so they can be undone. Flag meanings are Mike's own writes (`put("flags",…)`). Roleplay sessions write directly to the `roleplays` collection (`plSave`), and live briefs to `briefs` (`syncBriefs`), both outside `COL`.
- Record bodies render through `glossMark`, which does not do Markdown bold; keep text written into bodies plain.

## Practical notes for whoever builds next

- `read_artifact` saves an oversized result to a JSON file (array of 4 text blocks; the document is the third block, index 2, wrapped in an `untrusted-document-…` tag). Strip the tag and you have the real page.
- `read_file` and `list_files` refuse on this artifact; `publish_files` with slug, base_version and `index.html` from disk works.
- `bash tools/story_room/tests/run-all.sh` runs every test file and prints pass or fail per file; `routes.test.mjs` sweeps every page for script errors (with `docs/story/data.json` as a third argument, over the real story: 718 owner pages on 9 Dec). Run both before publishing.
- Test in Playwright with a mock `window.claude.use("db"|"user"|"sample")` (Firestore-like `collection().doc().set()/delete()` and `onSnapshot`; a `sample` function that streams through `onText` and honours `signal`) and sample data shaped like the real collections, then screenshot at 390px wide in light and dark before publishing. Block the Google Fonts requests in the test. Chromium is at /opt/pw-browsers (set `PLAYWRIGHT_BROWSERS_PATH`). To test the Write tab, seed `localStorage.sr_ask` with a thread, guarded by a flag kept in localStorage (a sessionStorage flag doesn't reliably survive reloads in the harness).
- Writing records straight into the database from a chat (db_write): read each doc first, use `update` with only the changed fields plus `ifVersion`, and log a `claude_changes` doc (`{label, ops:[{type, id, before, after}], authority, created, undone:false}`, type is the `S` key, e.g. `loose` for `loose_ends`) so Mike can undo from the app. Done this way on 19 Nov in five groups (`ch_19nov_pip2_1` to `_5`).
- Pip 2 beats: only the climax role is set (`hub_4_the_general`, 19 Nov). Opening and ending are unset on purpose for now.
- Artifact comment threads: this artifact counts as possibly shared, so replies need `reply_shared_comment` with `shared_live:"others"`.
