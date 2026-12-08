# RETURN: how to send changes back

Anything you change goes back to Mike as one JSON file, never as edited copies of this pack. Call it `story-return-ho-20261208-0136-010b11.json` (in the game repo it goes in docs/story/returns/). Mike pastes it into the Story Room's Import box, where he sees each change and accepts or rejects it.

## Rules

1. An update gives every changed field as from and to. from is the value exactly as it is in this pack, so the Story Room can tell if Mike has changed it since. Include only the fields you mean to change.
2. type is one of entries, beats, scenes, loose or inbox. The ops are update, create and note. There's no delete and no rename: put those in a note.
3. Never change a record whose status is canon, and never set a status to canon. Suggest it in a note.
4. A new record gets an id that isn't in data.json, status brainstorm, and the fields the data model lists for its type. For a scene, lines is the whole list: [{"speaker":"entry_id, or empty for narration","text":"…"}].
5. Keep text plain (no Markdown bold), link records as [[id]], and keep Mike's wording wherever you aren't deliberately changing it.
6. Many small changes beat a few big ones: one idea per change, each with a short why.

## Template

```json
{
  "format": "story_room_return_v1",
  "based_on": "ho-20261208-0136-010b11",
  "fingerprint": "010b11a4",
  "by": "which account or agent wrote this",
  "summary": "one or two lines on what you changed and why",
  "changes": [
    {
      "op": "update",
      "type": "entries",
      "id": "an_existing_id",
      "fields": {
        "body": {
          "from": "the value exactly as it is in this pack",
          "to": "the new value"
        }
      },
      "why": "short reason"
    },
    {
      "op": "create",
      "type": "loose",
      "id": "new_snake_case_id",
      "data": {
        "title": "…",
        "kind": "question",
        "game": "pip_2",
        "body": "…",
        "links": [
          "an_existing_id"
        ],
        "open": true
      },
      "why": "short reason"
    },
    {
      "op": "note",
      "about": "an_existing_id",
      "text": "anything you'd change but aren't allowed to (canon, deletions, renames): Mike decides"
    }
  ]
}
```
