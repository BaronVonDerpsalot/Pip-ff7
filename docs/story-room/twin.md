# Story Room twin: working on the story from the twin account

Mike has two Claude accounts, and the roles never swap:

- **The owning account** had the Story Room first. It holds **the original**, the artifact titled "Story Room", and Christine's view.
- **The twin account** got the Story Room second. It holds **the twin**, the artifact titled "Story Room (twin)".

Neither account can open or edit the other's artifact. When Mike works on the story from the twin account (for example, when the owning account is out of quota for a few days), he uses the twin: its own copy of the app, loaded from a handover pack. Changes made in the twin go back to the original as a return file, which Mike reviews and imports there.

Below, "the original" always means the owning account's artifact and "the twin" always means the twin account's.

One copy is live at a time. While the twin is in use, don't write in the original; send the twin's changes back before carrying on there. If both get edited anyway, the import marks every clash and asks which to keep.

## Making the twin (once, on the twin account)

1. Publish the app as a new artifact on the twin account. The page is `tools/story_room/index.html` in this repo, or `app/index.html` from the newest handover pack if that's newer (the pack's copy is always the version the original was running). Title it "Story Room (twin)".
2. Declare its capabilities, after publishing, exactly as the original has them:
   ```json
   {"artifact":{},"mcp":{"servers":[{"server":"Google Drive","tools":["create_file","search_files","download_file_content","trash_file"]}]},"assets":{},"db":{"rules":[{"path":"","read":"owner","write":"owner"},{"path":"shared_entries","read":"view","write":"owner"},{"path":"ideas","read":"admin","write":"admin"},{"path":"requests","read":"admin","write":"admin"}]},"downloads":{},"sample":{},"user":{}}
   ```
   The twin has one capability the original doesn't: `artifact`, which lets it republish its own page (below). The original leaves it off, because only Claude publishes the original. Both declare `mcp` with Google Drive's four tools, for the Drive drop (below).
3. Don't share the twin with anyone. Christine's spoiler-free view belongs to the original; the twin never writes to it.

## Keeping the twin's page up to date (8 Dec 2026)

The twin updates its own page; nobody needs to paste it in any more. A twin made before 8 Dec needs it done by hand one last time: republish it from the newest `tools/story_room/index.html` and redeclare its capabilities with `artifact` added, as above.

- Every page has a **build**: an FNV hash of its own `<style>` and main `<script>`, read from where it's served (`appBuildOf`, `appBuildLoad`). The title doesn't count, so the twin and the original share a build when they run the same code.
- A handover's `data.json` names the original's build (`app_build`), and the zip carries the page as `app/index.html` (the "The app" chip, on by default).
- Loading a handover whose page differs from the twin's: once the story has loaded, the twin offers "Update this twin's page?" with both builds. Two taps, then `artifact.publish` saves the pack's page and the twin reloads into it. The story lives in the database, so it isn't touched.
- Room → Twin → Update the page takes the zip or the page on its own (the original's Hand over → Save just the app), so a code-only change needs no fresh handover.
- When the last handover's build differs from the twin's, the twin banner and the Twin card say the page is out of date.
- Only a twin offers this. The original refuses a page file, and anything that isn't the Story Room's page (doctype, the hand-over block, the return format) is refused.
- Loading a newer handover first shows what it changes against what's in the twin now (new, changed, gone), plus any unsent changes it would drop.
- A twin's return file names its build too, and the original's import notes when the twin ran an older page.
- Tested in Playwright (`tools/story_room/tests/twin-sync.test.mjs`): builds, a pack carrying the page, load then update in light and dark at 390px, two-tap publish, no `artifact` capability, a same-build page, a stranger's page, the load preview, the return file's build, and guests seeing none of it.

## The round trip

1. **Owning account (the original):** Room → Export → Hand over… → Download .zip. The defaults are right (brief, data.json, the app). Give the zip to the twin account: leave it in a folder on the PC, or attach it to the twin account's chat.
2. **Twin account (the twin):** Room → Twin → Load a handover… → pick the zip (or its `data.json`, or the one-file .md). A handover loads only into an empty room or an existing twin, never into a room that has a story of its own, so the original can't be overwritten by mistake. Loading a newer handover into a twin replaces everything in it and warns first if changes haven't been sent back.
3. **Twin account (the twin):** work as normal. Every page shows a "Twin" banner. The Write tab, roleplay and Claude drafting run on the twin account's quota.
4. **Twin account (the twin):** Room → Twin → Send changes back. It compares the room with the handover it was loaded from and saves `story-return-<handover id>.json` (or copies it). Commit it to `docs/story/returns/`, or hand the file over directly.
5. **Owning account (the original):** Room → Bring changes back → Open a return file… (or Paste one). Each change is a card. Clean ones start accepted; anything Mike changed in the original since the handover shows was / yours now / from the twin, and waits for a pick. Apply takes two taps, and the whole import is one entry in the Inbox's change list, so Undo takes it all back out.
6. Next time, start from a fresh handover (step 1). Don't keep writing in the old twin.

## What comes back, and what doesn't

Comes back: games (spine, parked items, notes), entries, beats, scenes and their lines, loose ends, inbox notes, and story flag meanings (9 Dec: a handover's flags with a meaning or note load into the twin's `flags`, and return files carry type `flags`; test `tests/return-flags.test.mjs`). New records, changed fields and deletions.

Stays in the twin: roleplay sessions, the pitch shelf, the twin's own change log, visual specs (loaded for reference only), renamed ids, settings. If any of these matter, redo them in the original by hand.

From a twin, Mike's own edits come back as his, canon included. From an agent's return file (one written by hand from a pack's RETURN.md), canon records and deletions are locked, and a new record asking to be canon comes in as brainstorm.

## How it works (for whoever builds next)

- Block "bring changes back (import) and twin mode" just before `/* ---------- ask claude ---------- */`. `twinBoot`, `imReadFile` / `imUnzip` / `imParseText`, `imBuild`, `imCardHtml`, `viewImport` (route `#import`), `imApply`, `twinLoad`, `twinDiff`, `twinSend`, `imRoomHtml` (Room page, after Export), `twinBannerHtml` (prepended in `render()`), `imAct` (all `data-im` actions; own capture-phase listeners, plus a swipe handler on `.imcard`).
- Collections: `twin/meta` `{handover, fingerprint, made, loaded, sent, records}` marks a room as a twin; `twin_base/<type>__<id>` `{type, id, rec}` holds the handover's records to diff against. Both are covered by the default owner-only rule.
- Return format `story_room_return_v1`: `{source:"twin"|absent, based_on, fingerprint, by, summary, changes:[{op:"update", type, id, fields:{k:{from,to}}} | {op:"create", type, id, data} | {op:"delete", type, id, from} | {op:"note", about, text}]}`. A field set to null means "remove it". `created`, `updated` and `edited_by` are never compared.
- A clash is a field whose current value matches neither `from` nor `to`. Picks default to "Keep yours".
- `queueShareSync` does nothing in a twin.
- Tested in Playwright with two mock rooms (36 checks): the real 27 Nov pack loaded into an empty twin, edits there (a body, a canon record's tags, a new loose end, a deleted one, a game's spine), send back, a clashing edit in the original, the import with "take theirs", undo of the whole import, an agent's file pasted inside a chat reply (canon edit and delete locked, canon create demoted, note to inbox, missing id locked), and the original refusing to load a pack. Screenshots at 390px, light and dark.

## The Drive drop (8 Dec 2026, Mike picked it over files only)

The same round trip without carrying files: each Claude account's own Google Drive connector, both signed in to the same Google login, is the shared shelf. The zip route still works underneath and is the fallback for any failure.

- Original: Room → Hand over… → **Send to Drive**. Uploads the pack's `data.json` as `Pip Story Room handover <id>.json`, and the page as `Pip Story Room page <build>.html` unless that build is already there.
- Twin (or an empty room): Room → Twin → **Fetch from Drive**. Reads the newest handover; if its `app_build` differs from this page, also reads the matching page file. Then the usual load card (with its preview), then the page offer. If the newest handover is the one already loaded, it goes straight to the page offer, or says everything is current.
- Twin: **Send changes back to Drive** writes `Pip Story Room return <handover> <stamp>.json`. Original: Room → Bring changes back → **Fetch from Drive** opens the newest one as import cards.
- Nothing on Drive is overwritten: every send is a new file and the newest wins. After each send the page bins older copies to Drive's trash (restorable for 30 days): it keeps the newest 10 handovers, 10 returns (binned by the twin when it sends one) and 3 pages, never the newest of each nor the page the handover it just sent needs (`drvPrune`, `DRV_KEEP`, `DRV_KEEP_PAGES`). If binning fails, the send still counts.
- Uploads go as a file argument (`$file`) where the viewer supports it, otherwise inline text up to about 900 KB (bigger says to use the zip). Downloads read the base64 from whatever field the connector returns.
- Every Drive failure says what fixes it (connect Drive, reconnect, allow it for this page, or use the zip), by error code.
- Guests never see any of it, and the page never touches `mcp` until an owner presses a Drive button.
- **Sync button** (8 Dec 2026, Mike asked for it): the last button in the bottom tab bar, ⇅ Sync, opens a small menu of the same Drive actions from any page. In a twin: Send changes back, Fetch the newest handover (or the newer page), Twin details. In an empty room: Fetch a handover. In the original: Send a handover, Fetch changes back. Each one goes to where its result normally shows (Room → Twin, Bring changes back, or the Hand over sheet) and runs there, so loading, importing and page updates still need their usual confirm. A gold dot on it means the twin has changes not yet sent back (compared with a hash of what it last sent, `sentHash` in `twin/meta`) or runs an older page than the original. Guests don't get the button. Code: `syncDue`, `syncDot`, `openSyncMenu`, `syncPick`, just before "Room page section and the twin banner". Tested in `tests/sync-button.test.mjs` (42 checks, light and dark at 390px).
- **Loads that stop partway** (10 Dec 2026): a load writes several hundred documents (records, visual specs, the comparison copy), and the database throttles bursts. Twice a load stopped partway, which left the twin nearly empty and counted every missing record as a change to send back. Now each write retries with backoff (`twinWrite`, 4 at a time), and the twin marks itself mid-load (`loading` in `twin/meta`) before it clears anything. While that mark is there, Send changes back is refused, Sync offers only "Fetch the handover again", the banner and the dot say the last load didn't finish, and the load card shows Try again, which carries on. Tested with a throttling mock in `tests/sync-button.test.mjs`.
- **Big imports** (11 Dec 2026): every save (`put`, `remove`) retries throttled and transient errors with backoff, and an import's change-list entry is split into parts of about 300 KB ("part 1 of 3"…), so one import of hundreds of records (the merged world-filler return, 494 changes, about 1 MB) applies in one go. Each part undoes on its own. Tested in `tests/import-big.test.mjs` with a throttling mock that refuses documents over 1 MB. The old page never finished that import.
- **Never backwards** (11 Dec 2026): a handover too big for the Drive upload (over about 900 KB where the viewer can't send it as a file) goes by zip, so Drive can still hold an older one. Fetch from Drive now refuses a handover made before the one the twin has (`twinOlder`, by `made`), and so never offers that handover's older page either. A zip that's older still loads if picked on purpose, but its card warns first and its page isn't offered.
- Code: block "Google Drive drop" before "Room page section and the twin banner": `drv`, `drvSay`, `drvFiles`, `drvText`, `drvUpload`, `drvNewest`, `drvRead`, `drvSendHandover`, `drvFetchHandover`, `drvSendReturn`, `drvFetchReturn`. `twinSend("drive")` for the return.
- Tested with a mock Drive connector in `tests/twin-sync.test.mjs` (both upload routes, the round trip in light and dark, three failure cases). The real connector's payload shapes are read defensively but haven't been seen from a page yet: the first real send is the check.
