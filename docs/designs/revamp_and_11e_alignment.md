# Omnispex Technical Revamp & 11th Edition Rule Alignment

*   **Author:** Omnispex Engineering
*   **Status:** Finalized / Ready for Implementation
*   **Date:** 2026-11-06

---

## Overview

Omnispex is a cross-platform companion application for Warhammer 40,000 (11th Edition) and Kill Team (3rd Edition / 2024). This design document details the foundational architectural refactoring, parser corrections, and user interface redesign required to stabilize Omnispex into a production-grade system.

The core objectives are:
1. Eliminating parser dropouts and data corruption to ensure all supported datasheets (including multi-model units such as Deffkoptas) and detachment DP costs parse directly from source data.
2. Replacing hardcoded heuristics, redundant client-side caching, and duplicate calculations with a streamlined, Rust-driven data flow.
3. Transforming the In-Battle view from an offline combat simulator into an active tabletop match console (tracking rounds, turns, CP, and VP).
4. Evolving the Wishlist into an integrated physical miniature collection tracking system cross-referenced directly in the Roster Builder.
5. Executing clean, mobile-first UX redesigns across all application views.

---

## Problem Statement

The current codebase contains several structural flaws, parser blind spots, and user experience breakdowns:

1. **Parser Unit Dropouts**: The BattleScribe parser in [`crates/omnispex_core/src/parser/bsdata.rs`](file:///c:/Users/kamil/Coding/Projects/omnispex/crates/omnispex_core/src/parser/bsdata.rs) only looks for inline `<profile type="Unit">` elements on root selection entries. Units that reference their characteristics through child model `<infoLink>` tags to `sharedProfiles` (such as *Deffkoptas*) evaluate to `None` and are dropped entirely from the catalogue.
2. **Hardcoded Detachment Heuristics**: The parser inferred detachment DP costs through string matching in `infer_detachment_dp` rather than reading values directly from official 11th Edition Munitorum Field Manual (MFM) YAML data files. This resulted in War Horde being incorrectly assigned 1 DP instead of its official 3 DP cost in the bundled catalogue.
3. **Enhancement Selection Failure**: Character enhancement assignment fails when detachment name matching defaults to `standalone_enhancements`. Furthermore, the UI omits the enhancement picker when no enhancements resolve, providing no user feedback.
4. **Redundant In-Battle Screen**: The In-Battle view currently duplicates the Mathhammer combat calculator rather than tracking live match state: battle rounds (1–5), active turns (Attacker/Defender), Command Points (CP), Primary Objective VP, and Secondary Mission VP.
5. **Dart Heap Bloat and Redundant Memory Management**: [`flutter_ui/lib/services/bsdata_service.dart`](file:///c:/Users/kamil/Coding/Projects/omnispex/flutter_ui/lib/services/bsdata_service.dart) maintains an in-memory map of full deserialized faction JSON objects (`_loadedFactions`), frequently passing 500KB JSON payloads across FFI and executing ineffective memory-scoping methods (`scopeMemoryToListBuilder`, `scopeMemoryToBrowser`) that wipe Dart maps while Rust already holds the catalogue in native memory.
6. **Kill Team Data Malformation**: The Kill Team dataset contains hand-seeded hybrid data mixing obsolete rules with non-existent units rather than clean, schema-compliant 3rd Edition (2024 / Hivestorm) rosters.
7. **Visual Density and Hierarchy Deficits**: Screens suffer from badge overload, redundant text, cramped responsive containers, and unpolished mobile layouts.

---

## Goals & Non-Goals

### Goals
*   **Data Completeness**: Parse all datasheets from targeted BSData repositories without dropping multi-model or indirectly linked profiles (verifying Deffkoptas, Crisis Suits, and similar units appear with full characteristics and weapons).
*   **Authoritative Detachment Costs**: Read detachment DP costs directly from official MFM YAML data without hardcoded string guessing tables.
*   **Tabletop Match Console**: Replace the In-Battle screen with a dedicated match tracker providing round/turn management, CP increment/spend controls, and primary/secondary VP scoring.
*   **Collection Integration**: Evolve the existing Wishlist and `PersonalDataStore` pipeline into a physical miniature collection system tracking model counts and hobby painting stages (`Unbuilt`, `Assembled`, `Primed`, `BattleReady`, `ParadeReady`), cross-referenced on active army rosters.
*   **Streamlined Data Transport**: Eliminate `_loadedFactions` and ineffective cache-scoping methods from Dart. Serve lightweight summary DTOs from Rust across the unified JSON-RPC FFI bridge (`Wh40kUnitSummaryDto`), loading full unit datasheets on demand only.
*   **Roster Sharing**: Support generating short 6-character unique share codes via Cloudflare Worker D1 with scheduled TTL cleanup.
*   **Settings & Tournament Filters**: Provide explicit toggles for Legends and Crucible content, access key regeneration, and theme density configuration.
*   **Modular, Mobile-First UI**: Redesign the Main Shell, Roster Builder, In-Battle Console, and Collection views using strict 4/8pt spatial rhythm, clear visual hierarchy, and single primary CTAs.

### Non-Goals
*   **Combat Engine Mechanics**: Modifying the mathematical combat engine (`omnispex_core::engine::pipeline`), which is already verified and tested.
*   **Authentication Friction**: Introducing mandatory email/password account logins; the cryptographic key-based authentication model (`omnispex_<64-hex>`) remains unchanged.
*   **Legacy Rulesets**: Supporting legacy 9th or 10th edition rule variants.
*   **Plain Text List Importing**: Multi-dialect plain text roster importing (deferred to post-stabilization feature backlog).

---

## Terminology & Glossary

*   **DP (Detachment Points)**: The army construction resource cap introduced in Warhammer 40,000 11th Edition governing detachment selection (e.g., Incursion games have a 2 DP cap; Strike Force games have a 3 DP cap). Flagship detachments (such as War Horde) cost 3 DP; modular detachments cost 1 DP.
*   **MFM (Munitorum Field Manual)**: The official Games Workshop publication specifying points and DP costs for Warhammer 40,000 factions and detachments.
*   **Legends**: Official Warhammer rules for out-of-production miniatures. Valid for narrative and open play, but excluded from competitive matched-play tournament standards.
*   **Crucible**: Narrative, campaign, or playtest supplement rulesets requiring player consent.
*   **MEQ / TEQ**: Standard defensive benchmark archetypes (Marine Equivalent and Terminator Equivalent) used for damage output calibrations.

---

## Critical User Journeys (CUJs)

### CUJ 1: Building a Valid 11e Ork Roster with Enhancements
*   **Given**: A player starts a new 2,000 pt (3 DP) Strike Force roster for Orks.
*   **When**: The player selects the War Horde detachment (3 DP) and adds a Warboss character and a unit of Deffkoptas.
*   **Then**: The roster correctly displays 3/3 DP spent, Deffkoptas appear with complete 11e profiles and weapon options, and the Warboss displays a functional Enhancement picker populated with War Horde enhancements.

### CUJ 2: Tracking a Tabletop Match
*   **Given**: Two players have set up their armies for a 5-round matched play game.
*   **When**: The player advances through Battle Rounds 1 to 5, toggling Attacker/Defender turns, logging CP expenditure, and scoring Primary and Secondary objectives.
*   **Then**: The screen displays an active, readable scoreboard with current VP breakdown, remaining CP, and automatic end-of-game match logging.

### CUJ 3: Cross-Referencing Roster with Collection
*   **Given**: A player has logged their physical miniature collection in the Collection tab.
*   **When**: The player inspects their active army roster.
*   **Then**: Each unit entry displays an ownership indicator (e.g. `Owned: 3/3`, `Missing: 1`), with an aggregate readiness summary at the top of the roster.

### CUJ 4: Sharing a Roster
*   **Given**: A player has finalized an army roster.
*   **When**: The player taps "Share Roster", generating a unique code, and a second player enters that code on another device.
*   **Then**: The second device retrieves the complete read-only roster payload from the Cloudflare Worker and imports it into local storage.

---

## Proposed Architecture & Technical Plan

### 1. Architectural System Overview

The redesigned system establishes a strict unidirectional data flow. Rust (`omnispex_core`) remains the sole authority for data parsing, rule validation, benchmark calculations, and list serialization. The Dart layer (`flutter_ui`) acts purely as a presentation layer consuming compact DTOs over the unified native JSON-RPC FFI bridge, eliminating heavy in-memory JSON caching.

```mermaid
flowchart TD
    subgraph DataSources["Authoritative Data Sources"]
        MFM["Official 11e MFM YAML"]
        BS["BSData Catalogue XML/JSON"]
        WorkerD1["Cloudflare Worker D1 (Sync / Share)"]
    end

    subgraph RustCore["crates/omnispex_core"]
        MfmParser["MFM Parser (Detachment DP & Unit Pts)"]
        BsParser["Recursive Profile & InfoLink Parser"]
        DomainModels["Domain Models (archetypes, unit, catalogue, wishlist, matches)"]
        KTFighting["KT Fighting Engine (resolve_optimal_kt_melee_duel)"]
    end

    subgraph NativeBridge["crates/omnispex_flutter (Unified JSON-RPC)"]
        EngineState["Native Catalogue Memory & Indexes"]
        DispatchCommand["api::dispatch_command (Opcode Dispatcher)"]
        RPCs["wh40k_get_unit_summaries, wh40k_get_unit_detail, wh40k_search_units, kt_resolve_duel"]
    end

    subgraph FlutterUI["flutter_ui (Presentation Layer)"]
        Bridge["OmnispexRustBridge (callRpc / native / WASM web)"]
        RiverpodState["Riverpod State (ActiveMatchNotifier, PersonalDataStoreUi)"]
        MainShell["Main Shell Navigation"]
        ListBuilding["List Building & Roster Builder Screens"]
        MatchConsole["Tabletop Match Console (Rounds 1-5, VP, CP)"]
        CollectionView["Collection & Hobby Tracker Screen"]
        KillTeamView["Kill Team Operatives & Duel Screen"]
    end

    MFM --> MfmParser
    BS --> BsParser
    MfmParser --> DomainModels
    BsParser --> DomainModels
    DomainModels --> EngineState

    EngineState --> DispatchCommand
    DispatchCommand --> RPCs
    RPCs --> Bridge
    Bridge --> RiverpodState

    RiverpodState --> ListBuilding
    RiverpodState --> MatchConsole
    RiverpodState --> CollectionView
    Bridge --> KillTeamView
    WorkerD1 <--> RiverpodState
```

---

### 2. Parser & Data Integrity Architecture (`crates/omnispex_core`)

#### 2.1 Multi-Model & Indirect Profile Resolution (Fixing Deffkoptas)
*   **The Cause**: The current parser in [`crates/omnispex_core/src/parser/bsdata.rs`](file:///c:/Users/kamil/Coding/Projects/omnispex/crates/omnispex_core/src/parser/bsdata.rs) inspects only direct child profiles of selection entries (`profile.profile_type == "Unit"`). Units structured as multi-model boxes or upgrade packages (such as Deffkoptas) place their physical model profile inside child selection entries or reference it via `<infoLink type="profile" targetId="...">` pointing to `sharedProfiles`. Furthermore, relying on first-match profile resolution truncates heterogeneous squads (e.g., Boss Nob vs. Boyz).
*   **The Solution**:
    1.  Refactor profile resolution into a recursive, composite lookup:
        *   Stage A: Check immediate profiles on the selection entry.
        *   Stage B: Inspect `info_links` with `target_type == "profile"`. Resolve the target profile by ID against `index.profiles_by_id`.
        *   Stage C: Recursively traverse child `selection_entries` (e.g. model selection entries within a unit selection entry) and evaluate their profiles and info links.
        *   Stage D: Construct composite `ModelGroup` structures within `UnitProfile`, preserving distinct model stats and characteristics for multi-model squads. The baseline squad model profile is prioritized as the head element (index 0) of `model_groups` so headline summary DTOs accurately represent standard squad defenses.
    2.  Cycle Detection & Recursion Cap: Maintain an explicit `visited: HashSet<String>` of entry IDs during traversal and enforce a maximum recursion depth cap of 16 levels.
    3.  Extract composite weapon options: aggregate weapons attached both to root entries and child model selection entries, deduplicating weapon profiles by profile ID or weapon name.

#### 2.2 Direct MFM Detachment DP Binding (Fixing War Horde)
*   **The Cause**: Detachment DP costs were previously inferred via string matching in `infer_detachment_dp`, leading to War Horde defaulting to 1 DP in bundled data.
*   **The Solution**:
    1.  Remove `infer_detachment_dp` completely.
    2.  [`crates/omnispex_core/src/parser/bsdata.rs`](file:///c:/Users/kamil/Coding/Projects/omnispex/crates/omnispex_core/src/parser/bsdata.rs) assigns a neutral unverified status (`is_unverified_cost = true`) during raw XML parsing.
    3.  During catalogue compilation, [`crates/omnispex_core/src/parser/mfm.rs`](file:///c:/Users/kamil/Coding/Projects/omnispex/crates/omnispex_core/src/parser/mfm.rs) (`merge_mfm_into_faction`) performs authoritative detachment DP cost assignment directly from `MfmDetachment.dp`.
    4.  If an unmapped detachment occurs, do not silently default to 1 DP. Flag the detachment with `is_unverified_cost = true` and record a blocking `ValidationIssue` on the roster validation report.
    5.  Rule Invariant Note: Official 11th Edition rules permit an Incursion (1,000 pt, 2 DP cap) army to legally select a single 3 DP Flagship detachment (e.g. War Horde) provided it is the only detachment chosen (already modeled in [`crates/omnispex_core/src/domain/army_list.rs#L317-L319`](file:///c:/Users/kamil/Coding/Projects/omnispex/crates/omnispex_core/src/domain/army_list.rs#L317-L319)).

#### 2.3 Enhancement Association & Rule Enforcement
*   **The Cause**: Enhancements were matched by scanning character strings for detachment names; unmatched items were orphaned into `standalone_enhancements`, and empty lists caused the UI dropdown to disappear without notice.
*   **The Solution**:
    1.  In [`crates/omnispex_core/src/parser/bsdata.rs`](file:///c:/Users/kamil/Coding/Projects/omnispex/crates/omnispex_core/src/parser/bsdata.rs), enhancements are resolved using BattleScribe category links and parent selection group hierarchies (`Enhancement` category).
    2.  Enhancements belonging to a specific detachment are explicitly grouped under that detachment's data structure (`DetachmentData.enhancements: Vec<EnhancementData>`).
    3.  Rule Invariant Enforcement:
        *   Epic Heroes / Named Characters cannot equip enhancements. Detected via the `Epic Hero` category link preserved during model group resolution. The UI disables the enhancement picker for Epic Heroes with an explanatory tooltip: `"Epic Heroes cannot take Enhancements"`.
        *   Per-Character Cap: Each eligible Character model can take at most 1 Enhancement.
        *   Army-Wide Cap: Maximum of 3 enhancements total per army list (enforced in `BattleSize::enhancement_limit`).
        *   Uniqueness: Enhancements are unique (each enhancement can only be taken once per army).
    4.  The UI Roster Builder guarantees that eligible characters display an Enhancement selector with clear states: enabled when enhancements are available, or disabled with an explanatory tooltip when unavailable.

#### 2.4 Defensive Archetype & Benchmark Alignment
*   **The Cause**: Outdated Toughness baselines were maintained in benchmark calibration tests, while placeholder weapon lists were hardcoded in Dart.
*   **The Solution**:
    1.  In [`crates/omnispex_core/src/domain/archetypes.rs`](file:///c:/Users/kamil/Coding/Projects/omnispex/crates/omnispex_core/src/domain/archetypes.rs) ([`ArchetypeRoster::default()`](file:///c:/Users/kamil/Coding/Projects/omnispex/crates/omnispex_core/src/domain/archetypes.rs#L18-L85)), update defensive benchmark archetypes:
        *   MEQ (Marine Equivalent): Toughness = 5, Wounds = 2, Save = 3+.
        *   TEQ (Terminator Equivalent): Toughness = 6, Wounds = 3, Save = 2+, Invulnerable = 4+.
    2.  In [`flutter_ui/lib/services/simulation_service.dart`](file:///c:/Users/kamil/Coding/Projects/omnispex/flutter_ui/lib/services/simulation_service.dart#L16-L100), remove hardcoded placeholder weapons ([`SimulationService.defaultWeapons`](file:///c:/Users/kamil/Coding/Projects/omnispex/flutter_ui/lib/services/simulation_service.dart#L16)).

---

### 3. Streamlined Data Transport & Native FFI Bridge

To resolve the 500KB JSON payload serialization and Dart heap bloat, data access is channeled through the existing unified JSON-RPC dispatcher:

```mermaid
sequenceDiagram
    participant Dart as Flutter UI (Dart Bridge)
    participant FFI as Native JSON-RPC Dispatcher
    participant Rust as EngineState (Rust)

    Note over Dart,Rust: Step 1: Lightweight Catalogue Browsing
    Dart->>FFI: callRpc("wh40k_get_unit_summaries", {faction_id, include_legends})
    FFI->>Rust: Query index for faction units via Wh40kFactionUnitsRequestDto
    Rust-->>FFI: Vec<Wh40kUnitSummaryDto> (~30-50 bytes per unit)
    FFI-->>Dart: JSON string buffer (LAST_RESULT_BUF)
    Note over Dart: Fast list render without holding full profiles

    Note over Dart,Rust: Step 2: On-Demand Datasheet Inspection
    Dart->>FFI: callRpc("wh40k_get_unit_detail", {id_or_name})
    FFI->>Rust: Fetch full unit profile & weapons via Wh40kLookupRequestDto
    Rust-->>FFI: Complete Wh40kUnitDetailDto (~2-4 KB)
    FFI-->>Dart: JSON string buffer (LAST_RESULT_BUF)
    Note over Dart: Render bottom sheet / modal
```

*   **Unified Dispatcher Compliance**: All operations route through `omnispex_call_json` / `omnispex_invoke` calling into [`api::dispatch_command`](file:///c:/Users/kamil/Coding/Projects/omnispex/crates/omnispex_flutter/src/api.rs#L540-L750). This guarantees seamless execution across Desktop, Mobile (`dart:ffi`), and Web (`rust_bridge_web.dart` via WASM).
*   **Explicit Opcode Schemas**:
    *   `"wh40k_get_unit_summaries"`: Accepts `Wh40kFactionUnitsRequestDto`:
        ```rust
        #[derive(Deserialize)]
        pub struct Wh40kFactionUnitsRequestDto {
            pub faction_id: String,
            #[serde(default)]
            pub include_legends: bool,
        }
        ```
        Returns serialized `Vec<Wh40kUnitSummaryDto>`.
    *   `"wh40k_get_unit_detail"`: Reuses existing [`Wh40kLookupRequestDto`](file:///c:/Users/kamil/Coding/Projects/omnispex/crates/omnispex_flutter/src/api.rs#L345-L349) supporting `id_or_name: String` (aliased to `unit_id`).
*   **Deprecation of Client-Side Cache Scoping**: Delete `_loadedFactions`, `scopeMemoryToListBuilder`, and `scopeMemoryToBrowser` in [`flutter_ui/lib/services/bsdata_service.dart`](file:///c:/Users/kamil/Coding/Projects/omnispex/flutter_ui/lib/services/bsdata_service.dart). Dart retains only active roster models and the lightweight summary list. Native memory remains owned and indexed in Rust's `EngineState`.

---

### 4. Tabletop Match Assistant Architecture

The In-Battle screen transitions from a duplicate Mathhammer calculator into an interactive tabletop match console:

#### 4.1 Match State Model
*   **Client State Management**: Tabletop match UI state (round pills, Attacker/Defender turn, CP +/- buttons) is managed in Flutter Riverpod state via `activeMatchStateProvider` for instant responsiveness without FFI tick overhead.
*   **Battle Round**: Integer 1 to 5. Advancing from Round 5 triggers the Match Summary & Log dialog.
*   **Active Turn**: Enum (`AttackerTurn`, `DefenderTurn`). Toggling turns prompts an automated end-of-turn scoring check.
*   **Command Points (CP)**:
    *   Starting pool: 0 CP (or 1 CP based on mission packet).
    *   Automated CP generation: +1 CP at the start of each player turn.
    *   Increment / Decrement controls with a reason tag (e.g. `Command Re-roll`, `Heroic Intervention`).
*   **Victory Points (VP)**:
    *   Primary Objectives: Tracked per round (max 15 VP per round, capped at 50 VP total for the match).
    *   Secondary Objectives: Two active secondary slots with configurable target tracking (capped at 40 VP total).
    *   Painted Army Bonus: 10 VP toggle (applied if 100% of miniatures are Battle Ready).
    *   Total Match Score: Capped at 100 VP. Enforced via [`Wh40kMatchDetails.calculated_player_score()`](file:///c:/Users/kamil/Coding/Projects/omnispex/crates/omnispex_core/src/domain/matches.rs#L127-L137) and [`Wh40kRoundScore`](file:///c:/Users/kamil/Coding/Projects/omnispex/crates/omnispex_core/src/domain/matches.rs#L56-L65).

#### 4.2 Scoring Engine, Persistence & Snapshotting
*   **Active Local Snapshotting**: The application snapshots the active `MatchState` to local secure storage on every round transition, turn change, or score update so live tabletop matches survive application termination.
*   **Completed Match Sync**: Completed matches are archived to local match history and synced to Cloudflare Worker D1 `match_history`.

---

### 5. Miniature Collection Management & Roster Cross-Referencing

The Collection view evolves the existing [`WishlistItem`](file:///c:/Users/kamil/Coding/Projects/omnispex/crates/omnispex_core/src/domain/wishlist.rs) / [`PersonalDataStore`](file:///c:/Users/kamil/Coding/Projects/omnispex/crates/omnispex_core/src/storage.rs#L64) pipeline:

#### 5.1 Collection Schema & Invariants
*   **Data Model**: Extends [`WishlistItem`](file:///c:/Users/kamil/Coding/Projects/omnispex/crates/omnispex_core/src/domain/wishlist.rs) and [`WishlistItemUi`](file:///c:/Users/kamil/Coding/Projects/omnispex/flutter_ui/lib/models/omnispex_models.dart#L631-L658):
    *   `unit_id`: String (BSData GUID).
    *   `faction_slug`: String (stable faction identifier).
    *   `unit_name`: String (normalized name for fallback resolution).
    *   `quantity_owned`: Total physical models owned.
    *   Hobby Painting Breakdown: Tracks models across [`AcquisitionStateUi`](file:///c:/Users/kamil/Coding/Projects/omnispex/flutter_ui/lib/models/omnispex_models.dart#L526-L533) (`unbuilt`, `assembled`, `primed`, `battleReady`, `paradeReady`).
*   **Mathematical Invariant**: `quantity_owned = unbuilt + assembled + primed + battleReady + paradeReady`. The UI ensures stage sliders enforce this equality.
*   **Sync Pipeline**: Reuses the existing atomic `/api/sync` endpoint on Cloudflare Worker, preventing parallel database debt.

#### 5.2 Roster Builder Cross-Referencing
*   **Multi-Squad Allocation**: When evaluating ownership on an army roster containing duplicate unit entries, owned models are allocated sequentially across squads rather than evaluated independently, preventing multi-squad double-counting.
*   **Visual Status Indicator**:
    *   Full Ownership: Green badge (`Owned: X/X` • `Battle Ready: Y/X`).
    *   Partial Ownership: Amber badge (`Owned: A/X` • `Missing: B`).
    *   Unowned: Red outline badge (`Missing`).
*   **Roster Readiness Header**: Displays an aggregate completion bar at the top of the roster (e.g. `Roster Readiness: 85% Built, 60% Battle Ready`).

---

### 6. Cloud Sharing Architecture

#### 6.1 Unique Share Code Generation & Public Retrieval
*   **Backend Endpoints**:
    *   `POST /api/rosters/:id/share` (Authenticated): Generates a 6-character uppercase alphanumeric code (base-32 Crockford, omitting ambiguous characters like `0`, `O`, `1`, `I`). Accepts an optional request body `{ "roster_json": string }`, falling back to querying `army_rosters` by `(key_hash, id)`.
    *   `GET /api/share/:code` (Public): Unauthenticated endpoint returning read-only roster JSON.
*   **Authentication Order Guard**: In [`services/cloud-worker/src/index.ts`](file:///c:/Users/kamil/Coding/Projects/omnispex/services/cloud-worker/src/index.ts), route `GET /api/share/:code` before `extractBearerKey(request)` alongside `/health` to prevent 401 Unauthorized errors for public users.
*   **Collision Retry Policy**: The Worker handler attempts insertion and, upon a unique constraint collision on `share_code`, regenerates a new code and retries up to 3 times before returning an error.
*   **Rate Limiting & Payload Caps**: Enforce a maximum payload size of 500 KB and IP-based rate limiting on the share generation endpoint.

#### 6.2 D1 Table DDL & Scheduled Expiration Cleanup
*   **Database Schema (`schema.sql`)**:
    ```sql
    CREATE TABLE IF NOT EXISTS shared_rosters (
      share_code TEXT PRIMARY KEY,
      key_hash TEXT NOT NULL,
      roster_json TEXT NOT NULL,
      expires_at INTEGER NOT NULL,
      created_at INTEGER NOT NULL
    );
    CREATE INDEX IF NOT EXISTS idx_shared_rosters_expires_at ON shared_rosters(expires_at);
    CREATE INDEX IF NOT EXISTS idx_shared_rosters_key_hash ON shared_rosters(key_hash);
    ```
*   **Automated TTL Cleanup**: Add a scheduled Cloudflare Worker cron trigger (`crons = ["0 3 * * *"]` in `wrangler.toml`) running `DELETE FROM shared_rosters WHERE expires_at < unixepoch()` to prevent D1 database bloat.

---

### 7. Settings, Vault & Application Personalization

#### 7.1 Tournament Content Filtering
*   Datasheets and detachments carry flags (`is_legends: bool`, `is_crucible: bool`).
*   Settings view introduces explicit toggles: `Show Legends Content` and `Show Crucible Content`.
*   When disabled, filtered items are completely hidden from unit add menus and detachment pickers.

#### 7.2 Cryptographic Key Management
*   Settings displays the current truncated access key (`omnispex_...abcd`).
*   "Generate New Key" action: Invokes `AuthService.generateNewKey()`, writing the fresh `omnispex_<64-hex>` key to secure storage and calling `/api/auth/verify` on the worker to register the new key hash in `api_keys`.

#### 7.3 Appearance & Display Density
*   Theme Mode: System, Dark, Light.
*   Roster Density: Compact (minimalist stat line) vs. Detailed (full weapon cards). Persisted in `UserSettingsUi`.

#### 7.4 Vector Reticle Application Icon
*   Replace standard Flutter placeholder assets with a custom Omnispex vector-rendered targeting reticle / auspex icon across Android (`res/mipmap-*`), Web (`favicon.png`, `icons/*`), and Desktop.

---

### 8. Kill Team 2024 (3rd Edition) & Combat Engine

#### 8.1 3e Hivestorm Operative Datacard Schema
*   Align operative records in [`crates/omnispex_core/src/kill_team/domain/catalogue.rs`](file:///c:/Users/kamil/Coding/Projects/omnispex/crates/omnispex_core/src/kill_team/domain/catalogue.rs) with the 2024 Hivestorm ruleset:
    *   Attributes: APL (Action Point Limit), Move, Save, Wounds.
    *   Weapons: Attacks, Ballistic/Weapon Skill, Normal Damage, Critical Damage, Special Rules (e.g. `Ceaseless`, `Lethal 5+`, `Piercing 1`), and Critical Rules (e.g. `Devastating 2`, `Severe`).

#### 8.2 Minimax Melee Duel Engine Reuse
*   **Reuse Existing Verified Engine**: The 2024 3e close combat resolution sequence is already implemented in [`crates/omnispex_core/src/kill_team/engine/fighting.rs`](file:///c:/Users/kamil/Coding/Projects/omnispex/crates/omnispex_core/src/kill_team/engine/fighting.rs) ([`resolve_optimal_kt_melee_duel`](file:///c:/Users/kamil/Coding/Projects/omnispex/crates/omnispex_core/src/kill_team/engine/fighting.rs#L77-L92)).
*   **Opcode Schema (`"kt_resolve_duel"`)**:
    ```rust
    #[derive(Deserialize)]
    pub struct KtMeleeDuelRequestDto {
        pub attacker_crits: u32,
        pub attacker_normals: u32,
        pub attacker_wounds: u32,
        pub attacker_norm_dmg: u32,
        pub attacker_crit_dmg: u32,
        #[serde(default)]
        pub attacker_brutal: bool,
        #[serde(default)]
        pub attacker_shock: bool,
        pub defender_crits: u32,
        pub defender_normals: u32,
        pub defender_wounds: u32,
        pub defender_norm_dmg: u32,
        pub defender_crit_dmg: u32,
        #[serde(default)]
        pub defender_brutal: bool,
        #[serde(default)]
        pub defender_shock: bool,
    }
    ```
    Returns `{ "attacker_wounds_remaining": u32, "defender_wounds_remaining": u32 }`.
*   The UI exposes this engine through an interactive visual sequence allowing users to tap dice to Strike or Parry, updating operative wound pools and combat dice states in real time.
*   Strict module isolation between `src/wh40k` and `src/kill_team` is preserved.

---

## Risks & Mitigations

| Risk | Impact | Architectural Mitigation |
|---|---|---|
| **Circular XML Links in BattleScribe Data** | Engine panic via infinite recursion / stack overflow | Bound recursion depth to 16 levels and maintain a `visited: HashSet<String>` of entry IDs in `bsdata.rs`. |
| **Unmapped Detachment DP Costs** | Undercharging detachment costs, validating illegal army lists | Never silently fallback to 1 DP. Flag unmapped detachments with `is_unverified_cost = true` and record a blocking `ValidationIssue`. |
| **D1 Storage Exhaustion on Shared Rosters** | Database quota overflow and service disruption | Enforce 30-day expiration timestamps and schedule a daily Worker cron cleanup (`DELETE FROM shared_rosters WHERE expires_at < unixepoch()`). |
| **Public Share Endpoint Flooding (DoS)** | Worker CPU limit exhaustion / spam | Route `GET /api/share/:code` before auth, cap payload size at 500 KB, and enforce IP-based rate limiting. |
| **Share Code Generation Collision** | Failed roster share request (HTTP 500) | On unique constraint collision, regenerate Crockford base-32 code and retry insertion up to 3 times. |
| **Ephemeral GUID Invalidation across BSData Releases** | Broken collection links and lost painting progress | Store composite stable keys (`faction_slug` + normalized `unit_name`) alongside `unit_id` in `WishlistItem`. |
| **Multi-Squad Model Double-Counting** | Inaccurate collection ownership badges on duplicate units | Sequentially allocate owned models across duplicate squads in the army roster rather than checking each squad independently. |
| **Mid-Game Match State Loss on OS Process Termination** | Lost game progress during live tabletop play | Snapshot active `MatchState` to local secure storage on every round, turn, or score tick for automatic crash recovery. |

---

## Alternatives Considered

### 1. Hardcoding Manual Exception Tables for Parser Dropouts and Detachment Costs
*   **Description**: Maintaining an explicit dictionary of hardcoded unit exceptions (e.g. manual fallback definitions for Deffkoptas) and detachment DP costs (e.g. `match detachment_name { "war horde" => 3, ... }`).
*   **Why Rejected**:
    *   *Fragile and Unmaintainable*: Game balance dataslates and Munitorum Field Manuals are updated quarterly by Games Workshop. Any rulebook update would require manual code modifications and application redeployments.
    *   *Failure to Address Core Architecture*: It fails to address the underlying parser architectural flaw (inability to traverse indirect profile `infoLinks` to `sharedProfiles`). Resolving links natively ensures that all multi-model units across all factions parse cleanly without special casing.
    *   *Data Corruption*: Hardcoded heuristics caused the initial War Horde defect where an arbitrary string match defaulted it to 1 DP rather than its official 3 DP cost.

### 2. Full In-Memory Faction Deserialization in Dart (`_loadedFactions`)
*   **Description**: Continuing to pass entire 500KB+ JSON catalogue blobs across the FFI boundary and storing fully deserialized `BsDataFaction` object graphs in Dart heap memory.
*   **Why Rejected**:
    *   *Dart Memory Pressure & UI Stutter*: Constructing thousands of nested Dart objects on every faction switch triggers garbage collection pauses and degrades frame rates on mobile devices.
    *   *Ineffective Memory Reclaim*: Methods like `scopeMemoryToListBuilder()` gave an illusion of memory reclamation by dropping Dart references while native Rust memory already held the complete dataset.
    *   *Better Alternative*: Rust's `EngineState` already maintains the indexed catalogue in native memory. Exposing compact summary DTOs (~30–50 bytes per unit) for browsing and querying full datasheets only on modal inspection keeps the Dart heap minimal and the UI fluid.

### 3. Preserving the Mathhammer Simulator as the Primary In-Battle View
*   **Description**: Keeping the combat dice probability calculator as the primary view on the In-Battle navigation tab.
*   **Why Rejected**:
    *   *Mismatch with Player Reality*: During live tabletop games, players do not spend time configuring multi-variable dice simulations between phases. Players require an immediate, high-contrast console to track Battle Rounds (1–5), player turns, CP generation/expenditure, and Primary/Secondary VP tallies.
    *   *Redundancy*: Combat probability calculations remain accessible as contextual actions from unit datasheets. Moving match scoring to the primary In-Battle tab fulfills the actual tabletop game workflow.

### 4. Introducing an Embedded SQLite Database for Miniature Collections
*   **Description**: Bundling a local SQLite engine (e.g. via `sqflite` or `drift`) to manage miniature collection models and hobby progression.
*   **Why Rejected**:
    *   *Unnecessary Architectural Complexity*: SQLite introduces C-library build dependencies, compilation overhead on Flutter Web (requiring WebAssembly SQLite builds), and dual-schema synchronization overhead.
    *   *Adequacy of Existing Infrastructure*: Omnispex already features a clean Cloudflare Worker D1 backend with local JSON persistence in secure storage. Evolving `WishlistItem` and `PersonalDataStore` aligns with the current architecture without adding platform-specific native dependencies.

### 5. Mandatory Email/Password Accounts with OAuth (Auth0 / Firebase)
*   **Description**: Replacing the token-based key vault with traditional email/password or social authentication.
*   **Why Rejected**:
    *   *High User Friction*: Players at gaming tables require match tracking functionality without mandatory account registration or verification emails.
    *   *Privacy & Maintenance*: Storing user emails and passwords incurs security liabilities and compliance obligations. The cryptographic access key model (`omnispex_<64-hex>`) provides anonymous tenancy with straightforward multi-device sync via the key vault.

---

## Detailed Implementation Plan

The implementation is executed as a unified, phased transition across the Rust engine, native FFI layer, Cloudflare Worker backend, and Flutter UI presentation layer.

### Phase 1: Core Rust Engine & Parser Remediation (`crates/omnispex_core`)

1.  `[Modify]` **`crates/omnispex_core/src/domain/catalogue.rs`**:
    *   *Rationale*: Support tournament content flags and unverified detachment cost states.
    *   *Modifications*:
        *   Add `pub is_crucible: bool` (with `#[serde(default)]`) to `DatasheetUnit`.
        *   Add `pub is_legends: bool`, `pub is_crucible: bool`, and `pub is_unverified_cost: bool` (all with `#[serde(default)]`) to `DetachmentData`.
2.  `[Modify]` **`crates/omnispex_core/src/domain/wishlist.rs`**:
    *   *Rationale*: Support miniature collection tracking and hobby painting progression.
    *   *Modifications*:
        *   Extend `WishlistItem` with `pub faction_slug: String`, `pub unbuilt: u32`, `pub assembled: u32`, `pub primed: u32`, `pub battle_ready: u32`, and `pub parade_ready: u32` (all with `#[serde(default)]`).
3.  `[Modify]` **`crates/omnispex_core/src/parser/bsdata.rs`**:
    *   *Rationale*: Fix silent datasheet dropouts (Deffkoptas), eliminate hardcoded detachment heuristics (`infer_detachment_dp`), properly associate enhancements with detachments, and add tournament content flags (`is_legends`, `is_crucible`).
    *   *Modifications*:
        *   Rewrite profile resolution to resolve child model selection entries and dereference `<infoLink>` elements against `index.profiles_by_id`, aggregating heterogeneous model profiles into `ModelGroup`. The baseline squad model profile is prioritized as the head element (index 0).
        *   Implement cycle detection via `visited: HashSet<String>` and bound recursion depth to 16 levels.
        *   Extract weapon selections recursively from parent unit and child model selection entries, deduplicating weapon profiles by ID.
        *   Delete `infer_detachment_dp`. Assign a neutral unverified status (`is_unverified_cost = true`) during raw parsing.
        *   Group enhancements cleanly under `DetachmentData.enhancements` by category ID and parent group structure.
        *   Tag items containing `Legends` or `Crucible` categories/keywords with boolean flags.
4.  `[Modify]` **`crates/omnispex_core/src/parser/mfm.rs`**:
    *   *Rationale*: Ensure `merge_mfm_into_faction` binds authoritative detachment DP costs from 11th Edition MFM YAML specifications (War Horde = 3 DP, Green Tide = 1 DP). Flag unmapped detachments with `is_unverified_cost = true` and record a blocking `ValidationIssue`.
5.  `[Modify]` **`crates/omnispex_core/src/domain/archetypes.rs`**:
    *   *Rationale*: Update defensive benchmark archetypes in [`ArchetypeRoster::default()`](file:///c:/Users/kamil/Coding/Projects/omnispex/crates/omnispex_core/src/domain/archetypes.rs#L18-L85) (MEQ Toughness: 5; TEQ Toughness: 6).
6.  `[Modify]` **`crates/omnispex_core/src/domain/army_list.rs`**:
    *   *Rationale*: Enforce enhancement validation invariants: reject enhancements on Epic Heroes, enforce per-character 1-enhancement cap, update `BattleSize::enhancement_limit` (max 3 enhancements), and enforce enhancement uniqueness.
7.  `[Modify]` **`crates/omnispex_core/src/kill_team/domain/catalogue.rs`**:
    *   *Rationale*: Sanitize operative and weapon models to align with authentic 2024 3rd Edition (Hivestorm) rules (APL, Save, Wounds, Attacks, BS/WS, Normal/Critical Dmg, Special/Crit Rules).
8.  `[Create]` **`crates/omnispex_core/tests/parser_tests.rs`**:
    *   *Rationale*: Integration tests validating that Deffkoptas parses with complete multi-model profile and wargear, War Horde parses with 3 DP, and enhancements link to detachments.

---

### Phase 2: Native FFI Bridge & Dispatcher (`crates/omnispex_flutter`)

9.  `[Modify]` **`crates/omnispex_flutter/src/api.rs`**:
    *   *Rationale*: Add opcode handlers to [`dispatch_command`](file:///c:/Users/kamil/Coding/Projects/omnispex/crates/omnispex_flutter/src/api.rs#L540-L750):
        *   `"wh40k_get_unit_summaries"`: Accepts `Wh40kFactionUnitsRequestDto { faction_id, include_legends }`, returns serialized JSON array of [`Wh40kUnitSummaryDto`](file:///c:/Users/kamil/Coding/Projects/omnispex/crates/omnispex_flutter/src/api.rs#L52-L93).
        *   `"wh40k_get_unit_detail"`: Reuses existing handler with [`Wh40kLookupRequestDto`](file:///c:/Users/kamil/Coding/Projects/omnispex/crates/omnispex_flutter/src/api.rs#L345-L349) supporting `id_or_name: String` (aliased to `unit_id`).
        *   `"kt_resolve_duel"`: Accepts `KtMeleeDuelRequestDto`, invokes [`resolve_optimal_kt_melee_duel`](file:///c:/Users/kamil/Coding/Projects/omnispex/crates/omnispex_core/src/kill_team/engine/fighting.rs#L77-L92) from `crates/omnispex_core/src/kill_team/engine/fighting.rs`, and returns `{ "attacker_wounds_remaining": u32, "defender_wounds_remaining": u32 }`.
10. `[Modify]` **`flutter_ui/lib/bridge/omnispex_rust_bridge.dart`**:
    *   *Rationale*: Add typed Dart client wrapper methods for new opcodes invoking `callRpc`.

---

### Phase 3: Cloudflare Worker Sharing Architecture (`services/cloud-worker`)

11. `[Modify]` **`services/cloud-worker/schema.sql`**:
    *   *Rationale*: Add `shared_rosters` table DDL with `key_hash TEXT NOT NULL` and index on `expires_at`.
12. `[Modify]` **`services/cloud-worker/wrangler.toml`**:
    *   *Rationale*: Add scheduled cron trigger:
        ```toml
        [triggers]
        crons = ["0 3 * * *"]
        ```
13. `[Modify]` **`services/cloud-worker/src/index.ts`**:
    *   *Rationale*:
        *   Route `GET /api/share/:code` before `extractBearerKey(request)` alongside `/health` (unauthenticated).
        *   Implement `POST /api/rosters/:id/share` (authenticated): accepts optional `{ "roster_json": string }`, generates 6-character Crockford base-32 code with up to 3 collision retries, enforces 500 KB payload cap, and stores in D1.
        *   Implement `scheduled()` cron handler running `DELETE FROM shared_rosters WHERE expires_at < unixepoch()`.
14. `[Modify]` **`services/cloud-worker/test/worker.test.mjs`**:
    *   *Rationale*: Automated unit tests for unauthenticated share retrieval, authenticated share generation with collision retries, and cron cleanup.

---

### Phase 4: Flutter UI Services, State & Independent UX Redesign (`flutter_ui`)

15. `[Modify]` **`flutter_ui/lib/services/simulation_service.dart`**:
    *   *Rationale*: Remove hardcoded placeholder weapons list ([`SimulationService.defaultWeapons`](file:///c:/Users/kamil/Coding/Projects/omnispex/flutter_ui/lib/services/simulation_service.dart#L16-L100)).
16. `[Modify]` **`flutter_ui/lib/services/bsdata_service.dart`**:
    *   *Rationale*: Eliminate `_loadedFactions`, `scopeMemoryToListBuilder`, and `scopeMemoryToBrowser`. Replace with `getUnitSummaries(factionId)` and on-demand `getUnitDetail(unitId)` consuming compact FFI DTOs.
17. `[Modify]` **`flutter_ui/lib/services/personal_data_service.dart`**:
    *   *Rationale*: Extend local storage serialization and cloud sync for miniature collection models, hobby painting progression, and add `shareRoster` / `getSharedRoster` client methods.
18. `[Modify]` **`flutter_ui/lib/services/auth_service.dart`**:
    *   *Rationale*: Add support for access key regeneration via `generateNewKey()`, writing to secure storage and registering key hash with `/api/auth/verify`.
19. `[Modify]` **`flutter_ui/lib/models/omnispex_models.dart`**:
    *   *Rationale*:
        *   Refactor `WishlistItemUi` to track hobby painting stages (`unbuilt`, `assembled`, `primed`, `battleReady`, `paradeReady`).
        *   Define `MatchStateUi` for active tabletop scorekeeping.
        *   Add `showLegends`, `showCrucible`, `themeMode`, and `rosterDensity` to `UserSettingsUi`.
        *   Update `BattleSizeUi.enhancementLimit` (max 3 enhancements).
20. `[Modify]` **`flutter_ui/lib/providers/app_state_provider.dart`**:
    *   *Rationale*: Define `activeMatchStateProvider = StateNotifierProvider<ActiveMatchNotifier, MatchStateUi>` with methods: `advanceRound()`, `toggleTurn()`, `modifyCp(int delta, {String? reason})`, `setPrimaryScore(int round, int vp)`, `setSecondaryScore(int slot, int vp)`, `toggleBattleReady(bool value)`, `resetMatch()`.
21. `[Modify]` **`flutter_ui/lib/screens/main_shell.dart`**:
    *   *Rationale*: Rebrand `Wishlist` navigation tab to `Collection`. Clean up bottom navigation bar hierarchy.
22. `[Modify]` **`flutter_ui/lib/screens/in_battle_screen.dart`**:
    *   *Rationale*: Completely redesign the view into a high-contrast Tabletop Match Console (Rounds 1–5 pills, Attacker/Defender toggle, CP counters with +/- controls, Primary 50 VP and Secondary 40 VP scoring cards, 10 VP Battle Ready switch, and local snapshotting on every score tick).
23. `[Modify]` **`flutter_ui/lib/screens/wishlist_screen.dart`**:
    *   *Rationale*: Redesign and rebrand as the Collection & Hobby Tracker screen: faction filter, model count controls, and hobby stage sliders maintaining the invariant equality.
24. `[Modify]` **`flutter_ui/lib/screens/army_list_builder_screen.dart`**:
    *   *Rationale*: Redesign with clean visual hierarchy:
        *   Display official detachment DP costs (e.g. War Horde 3 DP) with live pool tracker.
        *   Enhancement selector dropdown with explicit disabled tooltips for Epic Heroes or when limit is reached.
        *   Unit cards display miniature collection status with multi-squad allocation (`Owned: X/X` or `Missing: Y`).
        *   Header displays aggregate roster painting completion (`Roster Readiness: Z% Battle Ready`).
        *   "Share Roster" action opens share code generation dialog.
25. `[Modify]` **`flutter_ui/lib/screens/list_building_screen.dart`**:
    *   *Rationale*: Modernize roster list view with clean card layout and share code import dialog.
26. `[Modify]` **`flutter_ui/lib/features/kill_team/screens/kt_combat_screen.dart`**:
    *   *Rationale*: Redesign to display 2024 3e Operative cards and embed the interactive Strike/Parry Duel visualizer reusing `resolve_optimal_kt_melee_duel`.
27. `[Modify]` **`flutter_ui/lib/screens/settings_screen.dart`**:
    *   *Rationale*: Add tournament filters (`Show Legends Content`, `Show Crucible Content`), "Regenerate Access Key" button, Theme Mode picker, and Roster Density options.
28. `[Create]` **`flutter_ui/lib/widgets/share_code_dialog.dart`**:
    *   *Rationale*: Dialog supporting 6-character share code display and public code entry.
29. `[Create]` **`flutter_ui/lib/widgets/strike_parry_duel_dialog.dart`**:
    *   *Rationale*: Interactive dice resolution widget for Kill Team 3e close combat.
30. `[Modify]` **App Icon Assets**:
    *   `flutter_ui/android/app/src/main/res/mipmap-*/*`
    *   `flutter_ui/web/favicon.png`
    *   `flutter_ui/web/icons/*`
    *   *Rationale*: Replace standard Flutter placeholder icons with custom Omnispex vector reticle icon assets.
31. `[Modify]` **`flutter_ui/test/widget_test.dart`**:
    *   *Rationale*: Refactor test setup to avoid mutating deleted `loadedFactionsMap`.
32. `[Create]` **`flutter_ui/test/services/bsdata_service_test.dart`**:
    *   *Rationale*: Test lightweight DTO queries and absence of heap bloat.
33. `[Create]` **`flutter_ui/test/screens/in_battle_screen_test.dart`**:
    *   *Rationale*: Regression testing for match assistant state progression, scoring caps, and local snapshotting.
