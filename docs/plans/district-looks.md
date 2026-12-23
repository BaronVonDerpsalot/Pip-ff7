# District looks

A proposal for the user to correct. The table lives in `scripts/district_look.gd`; the builder (`scripts/district_3d.gd`) reads it per chunk. Nothing new is loaded: every row is a colour, a pick from models already in the town, or one shared material, so draw calls stay where they were (a banner is two shared-material boxes, two per square).

| District | Feel | Houses | Floor | Bunting and banner | NPCs |
|---|---|---|---|---|---|
| Lantern Market | the festival heart, unchanged reference | all seven | beige dirt, grey-beige stone | red, gold, teal, cream, green; no banner | as before |
| Organ Courtyard | brass and cream stone | shops, inns, timber houses; cream and rust | pale flagstone | gold, cream, copper; brass banner | warm cream, frogs only from two skins |
| Reed Row | damp, green, on stilts | stilt and single houses; teal walls | olive-grey planks, silty ground | sea green, teal; green banner | cool tint, slight hue turn |
| Bandstand Green | pastel summer park | house_a and house_b; pink, butter, sage | warm pink-cream | pink, yellow, sky; pink banner | bright, hue turned warm |
| Committee Hall | formal, cool | inns and shops only; grey and cream, slate roofs | slate-blue stone | navy and white; navy banner | cool, slightly blue |
| Steam Baths | bathhouses in steam | brick-red roofs, cream walls | dark wet stone | white, blue, red; red banner | warm, hue turned |

Country lanes between districts keep the default look. Tree leaf tint also follows the district. Grass is one shared terrain material, so it is not per district (changing it would split the terrain into more draw calls).

Not done here: gate signs and map entries (other threads).

## One landmark each (THE-321)
Reed Row has the first: the washing strung over Washing Lane, with reed bundles round it (`docs/recipes/landmarks.md`). The user said yes to four more on 2026-12-23: brass pipes in the Organ Courtyard, a lantern tree in the Lantern Market, a maypole on Bandstand Green and flags round Hall Square. The Steam Baths have their steam.
