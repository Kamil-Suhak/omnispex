# omnispex

Offline-first companion app and CLI for **Warhammer 40,000** and **Kill Team**: combat probability math, match history & scoring, 11th Edition datasheet/detachment browser, army list validator, and faction wishlists.

## Architecture

All domain logic lives in a shared Rust core and targets both a CLI and a Flutter UI (Android, Web, Desktop):

- `crates/omnispex_core` — exact stage probabilities + Monte Carlo discrete wound allocation (`engine/`), BSData 11e + MFM v1.6 cross-reference parser (`parser/`, `domain/catalogue.rs`), army list validation (`domain/army_list.rs`), wishlists, 40K/Kill Team match analytics, and versioned local JSON persistence (`storage.rs`).
- `crates/omnispex_cli` — standalone CLI (`simulate`, `run-matchup`, `build-catalogue-bundle`, `search-units`, `validate-list`, `match-stats`).
- `crates/omnispex_flutter` — C-ABI / WebAssembly bridge compiled to `.so` (Android), `.dll` (Windows), and `.wasm` (Web).
- `flutter_ui` — dark-first Flutter client consuming the Rust bridge with pre-compiled offline faction data.

## Notable Design Choices

- **Rust core over Dart logic:** Keeps combat simulation, BSData XML resolution, and list legality rules identical across the CLI, Android, and Web without maintaining two implementations.
- **Exact math + Monte Carlo:** Computes exact stage probabilities where closed-form math holds, and runs discrete Monte Carlo wound allocation where multi-damage spillover and special abilities interact, explicitly flagging unsupported rules instead of silently dropping them.
- **Confirmed violations vs. prose rules:** The list validator separates hard structural errors (points, Detachment Points, Rule of 3/2, Warlord/Epic Hero uniqueness, transport capacity) from unverified free-text rules.
- **Offline at the table:** Game catalogues are bundled ahead of time; personal data (lists, wishlists, match logs) lives in a versioned local store (`v0 -> v1 -> v2`) isolated from catalogue updates.

## Local Development & CLI

```bash
# Run Rust workspace tests
cargo test --workspace

# Ad-hoc combat simulation
cargo run -p omnispex_cli -- simulate \
  --attacks 20 --bs 3 --str 4 --ap 0 --dmg 1 \
  --target-t 4 --target-sv 3 --target-w 2 --target-count 5

# Search units or validate a list against a local bundle
cargo run -p omnispex_cli -- search-units --bundle ./flutter_ui/assets/data/wh40k_11e_bundle.json --query "Terminator" --faction "Space Marines"
cargo run -p omnispex_cli -- validate-list --list ./my_list.json --bundle ./flutter_ui/assets/data/wh40k_11e_bundle.json

# Flutter UI tests
cd flutter_ui && flutter test
```

Release packaging, cross-compilation (Android APK/AAB, Web Wasm, Desktop), and signing instructions are in [docs/DEPLOYMENT.md](docs/DEPLOYMENT.md).

## Data Provenance & License

Game data comes from [BSData/wh40k-11e](https://github.com/BSData/wh40k-11e) and [BSData/wh40k-11e-mfm](https://github.com/BSData/wh40k-11e-mfm) (MFM v1.6). Unofficial fan project, not affiliated with Games Workshop. Licensed under [MIT](LICENSE).
