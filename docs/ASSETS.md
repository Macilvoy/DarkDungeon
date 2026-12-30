# Asset register

| Asset | Runtime use | Provenance |
| --- | --- | --- |
| T_Fallback.jpg | Replaceable GUI fallback | Project-provided 2 × 2 placeholder |
| SBS Dungeon Crawler Pack | Brick corridor and Refuge textures | Repository source pack |
| SBS Cave Walls Addon | Limestone corridor textures | Repository source pack |
| `Textures/characters/mai-image-2-6 (13).png` | Knight sheet; front-facing crop for Refuge/recruitment and rear-facing figure for combat | Existing repository file; creator, source URL and license unknown |
| `Textures/characters/mai-image-2-6 (14).png` | Rogue sheet; cropped at runtime to the front-facing figure for Refuge/recruitment | Existing repository file; creator, source URL and license unknown |
| `Textures/characters/mai-image-2-6 (15).png` | Cleric placeholder sheet; cropped at runtime to the rear-facing figure for Refuge/recruitment | Existing repository file; creator, source URL and license unknown |
| `Textures/environment/mai-image-2-6 (5).png` | Gate and dungeon doorway sheet; atlas frame `gates_sheet` for Catacombs environment composition | Existing repository file; creator, source URL and license unknown |

The three 1024 × 1024 character sheets and the 1024 × 1024 gate sheet remain unchanged. `assets/environment/dungeon.atlas` exposes them as `knight_sheet`, `rogue_sheet`, `pilgrim_sheet` and `gates_sheet`. The GUI clips a scaled atlas image to a requested source-pixel rectangle; it does not create or modify art files. The character crops are presentation placeholders and should not be treated as a locked match between illustration and class. The gate sheet is currently intended for Catacombs presentation. Verify provenance and licensing before release.

The source packs are retained in the repository. License details and attribution for the SBS packs need verification before release. The three character sheets and gate sheet have no recorded creator, source URL or license in the repository. Record the original source URL, creator, license, attribution requirements, date acquired, modifications and runtime paths when verified. Keep originals and check rights before adding new assets.
## Mobile scenes

The working tree already contained the painted scenes in `assets/scenes` before this interface pass. The preceding handoff identifies these as generated. Their original creation records and release rights remain unverified. The pick atlases supply the three starter and roster portraits. The hub atlases supply the seated and empty tavern scenes. Town, passages and battle atlases supply the town map and expedition environments. No new artwork was imported for this pass.

