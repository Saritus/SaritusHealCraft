# Regression safety net

Run from the root of SaritusHealCraft:

```sh
python3 Tests/check_source.py
find Core Classes Engine UI Tests -name '*.lua' -print0 | xargs -0 -n1 luac -p
lua Tests/run.lua
lua Tests/behavior.lua
```

The independent GitHub Actions test workflow executes all four checks with
Lua 5.1 and 5.3. The release workflow also gates packaging on them. The
entire Tests directory is excluded from distribution by .pkgmeta.

## What the tests protect

- **run.lua**: formula-specific and bug-specific assertions, recorded
  client observations, scanner behavior, mocked callbacks, and invariants.
- **behavior.lua**: characterization tests (the pre-refactor behavior,
  not a second implementation of the formulas). Synthetic client
  profiles cover every level 1–60 of each supported healer, all ranks and
  recipient scenarios, individual talent ranks, set-bonus thresholds,
  scanned equipment IDs, relics, item effects, experimental stat
  overrides, active auras and baseline selection. The suite also captures
  filters, sort order, spell groups, frontiers, leaders, breakpoint
  transitions, every stat-weight metric, multiple fight lengths,
  diagnostic and spell exports, saved settings, mock UI layout and
  styling, spell details, clicks, and combat/event handling.
- **check_source.py**: manifest, localization literals and format
  arguments, and exclusion of development-only assets from release packages.

Synthetic profiles isolate mechanics; a max-rank-everywhere profile is
intentionally not a legal character build. The frozen results describe
the current implementation, not independently verified game mechanics.
The UI adapter tests text, geometry, colors, visible controls, and
callbacks; it cannot guarantee pixel-exact rendering or in-client API
behavior. Some ordering and rounding are inherently interpreter-sensitive;
numeric fields allow a small floating-point tolerance.

## Frozen fixtures

The TSV files under Fixtures are plain-text, per-class contracts plus a
common settings/events contract. Each line identifies a scenario and a
record; subsequent tab-delimited fields are typed (n = number, s = string,
b0/b1 = boolean, - = absent). Strings escape tabs, CR, LF and backslashes.
The field order is defined in behavior.lua. A mismatch reports the
scenario, record, field, expected value and actual value. Missing and
extra records are errors. A normal test run never rewrites fixtures.

**Do not regenerate the baseline during a behavior-preserving refactor.**
If intentionally changing a feature, first review the expected behavioral
change, then use an explicit local recording command:

```sh
lua Tests/behavior.lua --record-contract
lua Tests/behavior.lua
```

Review the fixture diff and existing targeted tests before committing.
Recording is disabled in CI. The snapshot files are deliberately larger
than the addon source; they never ship to players.
