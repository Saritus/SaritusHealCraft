# SaritusHealCraft (SHC) — v1.3

**WoW Forever | Priest healing theorycraft | Out-of-combat preparation**

SaritusHealCraft helps you choose which healing spells and ranks to put on your action bars before a raid. It reads your current character and calculates expected healing, healing per second (HPS), healing per mana (HPM), mana costs and cast times. It also shows which ranks offer the strongest trade-off between throughput and efficiency.

Version **1.2** incorporates two rounds of live diagnostics from v1.0 and v1.1 on Forever build 71139 (German client). Those releases successfully read character data, localized traits, set IDs, spellbook costs and cast times. The current update has been tested offline, but its new crit heuristic, updated UI and healing amounts still require live validation. Please treat numerical results as theorycraft estimates until the in-game validation described below has been performed. It targets the Forever 1.60.1 interface (16001); the reference data are from several Forever sources, including build 71139-era data, rather than a single independently verified client dump.

## Installation

1. Exit World of Warcraft or return to the character-selection screen.
2. Extract the ZIP directly into your **Forever** `Interface/AddOns` directory. The archive already contains a `SaritusHealCraft` folder. The usual layout is:

   ```text
   World of Warcraft/
     _forever_/
       Interface/
         AddOns/
           SaritusHealCraft/
             SaritusHealCraft.toc
             README.md
             Core/
             Classes/
             Engine/
             UI/
             Tests/
   ```

   If your Forever installation uses a different game directory, use the directory opened by the Battle.net launcher for that installation. Do not extract into Retail or Classic Era by mistake. Make sure the `.toc` file is directly inside `AddOns/SaritusHealCraft`, not an extra nested folder.
3. Launch Forever and enable **SaritusHealCraft** in the AddOns list at character selection.
4. Log in to a Priest and type `/shc` in chat, or click the minimap button.

No additional libraries, ElvUI installation, account, companion program or network connection are required. The included `Tests` directory is not loaded by WoW; it can remain in place. The archive can also be extracted into a repository, keeping the complete addon folder together.

## Quick start

1. Equip the gear you intend to use and select your actual talents.
2. Open `/shc` while out of combat. Use **Refresh** if you have just changed equipment.
3. Verify the automatically detected statistics and healing talent ranks in **Character**. Check any yellow warnings in **Settings**.
4. In **Spells**, select **Single target** or **Multi-target**. Click **HPS** or **HPM** to sort; click again to reverse the order.
5. Click a spell row to inspect its calculation and assumptions. Use **Analysis** to identify the best throughput/efficiency trade-offs and healing-power breakpoints.
6. Close the window and choose your spells and ranks manually. SHC does not change action bars, cast spells, or make decisions during combat.

## The four tabs

### Spells

The default columns are Spell, Rank, Average heal, Mana cost, Cast time, HPS and HPM. Every included rank has its own row. Spell names and icons are read from the client when available. Column headers sort the results. The best eligible normal HPS and HPM results in the visible list are highlighted.

- **Single target:** Direct heals, Renew, Penance, shields and applicable racial abilities. Flash Heal includes the potential self-healing from Holy Binding when talented.
- **Multi-target:** Prayer of Healing and Holy Nova have separate rows for one through five targets. Prayer of Mending assumes all modeled charges trigger. The optional legacy Binding Heal records only appear if the client says they are actually learned.
- **Highest ranks:** Show the highest available rank per spell family. With hypothetical spells visible, an entirely unlearned family can also be displayed.
- **Hide unlearned:** Hide ranks that the character does not currently have access to. Turn it off to inspect hypothetical ranks; these are dimmed and excluded from normal performance leaders.
- **Group spells:** Group rows by spell family, sorting within the family. Disable this for a global ranking.
- **Hide dominated:** Hide eligible normal ranks that are beaten on both HPS and HPM (at least one strictly better). A dominated rank can still be useful for its cast time, delivery pattern or lower overhealing.
- **Search:** Enter a spell name or rank and press Enter to apply. Clear the field and press Enter to remove the filter.
- **Include buffs:** Use current effective character statistics, including temporary buffs. See the baseline instructions below.
- **Activated conditions:** Add separate rows showing the hypothetical result of enabled conditional modifiers, such as a Litany of Light refund. Configure the conditions in Settings.

Markers: `[A]` denotes a shield; `[+A]` means expected absorption contributes to the total (e.g. Divine Aegis); `[+self]` includes Holy Binding self-healing; `[Mana]` is a resource effect, not a heal; `*` indicates an activated condition or a refund/proc-adjusted cost. These are potential values, not observed raid healing.

### Spell details

Click a row or a graph point to inspect the rank's spell ID, availability, healing-only and absorption values, base healing range, coefficient, rank penalty, healing-power and talent contributions, crit probability, initial/net mana cost, cast time, GCD, cooldown, healing delivery, mana per second, casts per starting mana pool and potential healing per pool.

Renew shows full-duration healing, per-tick healing and delivery HPS. Penance shows volley and full-channel healing. Prayer of Mending shows the maximum assumed successful triggers and variable delivery time. Absorption remains distinguishable from healing even when both contribute to the main table.

At the bottom is optional **rank calibration**, intended for testing discrepancies. Enter a replacement base min/max, coefficient (decimal, e.g. `0.85714`), mana cost or base cast time. For Penance/Prayer of Mending you can adjust the assumed maximum number of volleys/triggers if client testing establishes a different value. Press Enter to apply; clear the input and press Enter to restore the default. These are model inputs, not changes to your actual spells. Use **Reset rank calibration** to discard them.

### Analysis

**HPS vs HPM** plots each eligible normal paid spell rank. Hover a point to see its identity and calculated metrics; click for details. Teal points are on the efficiency frontier, gray points are dominated. The category buttons allow more meaningful comparisons of direct heals, HoTs, channels and absorption. The overall graph can include effects with very different delivery patterns. Multi-target results assume the stated number of targets all benefit.

Performance leaders show the highest HPS, highest HPM and a balanced option. The balanced score is the geometric mean of HPS divided by the best HPS and HPM divided by the best HPM. These are not universal casting recommendations: fast reactive healing, absorbs, cooldowns and overhealing may change your practical choice. Free, long-cooldown emergency, conditional and unlearned rows do not compete for normal leaders.

**Efficiency breakpoints** plots HPM against healing power for eligible ranks of one selected spell family. The graph marks your current healing power and estimates the thresholds at which the most efficient rank changes. Other stats and modifiers are held fixed. Group spells are compared at one target, so multiplying all ranks by the same target count does not affect their crossover under this model. The curves are calculated from the same engine as the table; the threshold search is numerical and may miss extremely narrow intervals or differ from the live game due to rounding or unverified mechanics.

### Character

The addon reads level, race, healing power, Holy spell crit, haste, Intellect, Spirit, mana, reported regeneration, learned spells, equipment, healing-relevant talents and recognizable set bonuses. Equipped gear and enchants are already reflected in effective stats reported by the game. Changes are automatically refreshed while the window is open; manual refresh is also available.

**Quick overrides:** Enter a number in an Override field and press Enter to replace the effective value. Blank + Enter restores automatic data. Change talent ranks with the `+`/`-` buttons and set-bonus states with Enabled/Disabled. The Reset buttons undo individual edits; Reset overrides restores all character and rank overrides. All adjustments are temporary and reset on logout or `/reload`. The simplified talent list allows independent rank experiments and does not enforce a legal talent build.

The detected and effective columns help distinguish the actual character from the simulated model. Absolute healing power, crit and mana overrides take precedence over derived changes. Spirit and Intellect changes model Spiritual Guidance and stat-derived crit/mana approximately; verify at level 60 before using those changes for close rankings. The addon does not need a full item database or saved gear profiles.

**Buffed and unbuffed calculations:** The game reports effective stats, not a universally reliable decomposition of every temporary buff. With Include buffs enabled, SHC uses current values. With it disabled, SHC uses a matching unbuffed snapshot captured in the current session.

- Remove unwanted temporary buffs, then click **Capture unbuffed baseline** (or `/shc baseline`). Harmless auras can remain if they do not affect your healing stats. The baseline is also captured automatically when no helpful auras are detected.
- Reapply buffs and switch Include buffs on/off to compare the two states.
- Gear, talent or level changes invalidate a mismatching baseline. Capture again when necessary.
- If no valid baseline exists, SHC explicitly warns and shows live stats instead of inventing an unbuffed estimate. A manually captured snapshot is only as accurate as the buff state you captured.

### Settings

Control display filters, window scaling, minimap visibility, expected set mana-return procs and activated conditions. You can also view calculation assumptions and warnings, restore the default downranking model and copy diagnostics or the visible spell table as tab-separated text. In-game copy windows use normal Ctrl+A/Ctrl+C (Cmd+A/Cmd+C on Mac); no external clipboard access is required.

SHC's main window can be dragged by the title bar and resized at the bottom-right. Settings retain your window position, size, scale, filters and model preferences across sessions. Character and spell calibration overrides are deliberately temporary.

## Understanding the numbers

**Average heal** is expected raw potential including the probability of a critical heal. For a standard 150% crit multiplier, expected healing is non-critical mean × (1 + 0.5 × crit probability). The underlying non-critical range is modeled from base healing, level-dependent growth, effective healing coefficient, healing power and applicable modifiers. Some abilities do not crit; others have multiple healing events.

**HPS** is potential healing generated per occupied casting second, not necessarily healing delivered per second in the raid. It divides the expected amount by the longer of cast/channel time and applicable GCD. Instant spells therefore use the GCD. Renew's full potential may produce very high cast HPS but its delivery HPS is much lower. Penance and Prayer of Mending also have cooldown-based throughput shown separately. No cast latency or movement is simulated.

**HPM** is expected healing divided by net expected mana cost. The main cost column displays that net cost; the initial cost, discounts and refunds appear in spell details. Conditional free casts have no finite HPM and are marked with a dash rather than being ranked as infinite efficiency. Optional set mana procs are expected values, not guaranteed refunds. Mana-pool estimates use net expected costs and ignore regeneration during casting, potions and other external mana sources.

**Absorption and self-healing** count as potential value when applicable. Divine Aegis is modeled as expected non-periodic crit-triggered absorption, with a provisional cap. A shield that expires unused is not effective healing. Flash Heal plus Holy Binding assumes both targets benefit. A self-heal or multi-target result should not be read as healing delivered to one target.

**Downranking:** The default community model retains full healing-power scaling through a 17-level gap, then reduces the original coefficient by 5% per additional level, with a 10% floor. This formula is not officially established; sources disagree. Settings allow you to change the grace period, decay, floor and optional legacy sub-level-20 penalty. Use the same assumptions when comparing gear and spells. Level-dependent base healing is separately approximated for some ranks, especially while leveling.

## Spell, talent and set coverage

SHC's built-in database models the rank families below. Rank availability is checked against the client's spellbook when possible. The racial families are shown only for the character's race.

| Family | Included ranks | Treatment |
| --- | ---: | --- |
| Lesser Heal | 3 | Direct |
| Heal | 4 | Direct |
| Greater Heal | 5 | Direct |
| Flash Heal | 7 | Direct plus Holy Binding when talented |
| Renew | 10 | Full duration / ticks |
| Prayer of Healing | 5 | 1–5 targets; disputed legacy rank visibility determined by spellbook |
| Holy Nova | 6 | 1–5 targets |
| Penance | 4 | Full channel / volleys |
| Prayer of Mending | 3 | Maximum triggers |
| Power Word: Shield | 10 | Absorption |
| Desperate Prayer | 7 | Dwarf emergency heal |
| Divine Grace | 7 | Human conditional emergency heal |
| Contingency Plan | 5 | Gnome ward, base heal and absorb |
| Dark Sacrifice | 5 | Undead health-to-mana effect |
| Binding Heal | 6 legacy records | Only if actually known |

Healing talents in both Holy and Discipline are detected or manually adjustable. Modeled spell modifiers include Spiritual Healing, Spiritual Guidance, Divine Fury, Holy Specialization, Improved Renew, Improved Healing, Holy Binding, Litany of Light, Twin Disciplines, Mental Agility, Improved Power Word: Shield, Soul Warding, Renewed Hope, Divine Aegis, Inner Focus, Power Infusion, and selected free-cast effects. Meditation and other relevant talents may be displayed even where their effect is already represented by live stats or is not part of per-cast healing optimization. Set-specific handling is provided for healing-relevant Devout, Virtuous and Conviction thresholds, including the mana-return model and cooldown changes. Other gear's ordinary stats are included through the client, not via a second item database.

Utility-only spells, damage-based Shadow self-healing/leech, unavailable legacy spells such as Lightwell, resurrection and encounter simulation are outside the current per-cast healer scope. New or unidentified item effects are not guaranteed to be modeled; a diagnostic warning or manual override may be needed. No comprehensive proc database is bundled.

## Initial testing checklist

This version is suitable for initial in-game evaluation rather than claiming fully verified accuracy. The most useful first test is a report of your actual character snapshot:

1. Enable Lua error reporting using `/console scriptErrors 1`, then `/reload`.
2. On your Priest, open `/shc`. Confirm all four tabs open, scroll, and resize correctly.
3. Check that the detected healing power, crit, haste, mana, Spirit and Intellect match the character sheet. Check every healing talent and the set-piece counts against the talent/equipment panels. In Settings, copy diagnostics if anything is missing or incorrect.
4. Verify that learned ranks and mana costs agree with the spellbook, particularly Penance and Prayer of Healing. Disable Hide unlearned to inspect any records that are missing.
5. Compare a non-critical heal with the detail panel's expected normal range (not the crit-weighted average). For direct heals record several dozen noncritical casts on a friendly target missing enough health to avoid overhealing. For Renew, record ticks and full duration. Use two equipment configurations with different healing power, keeping talents and buffs fixed. Record both healing-power values and the actual observed healing range/mean. This helps estimate scaling: `(mean B - mean A) / (healing power B - healing power A)`.
6. Test Holy and Discipline separately when possible: Flash Heal with/without Holy Binding; Penance volleys; Renewed Hope and Divine Aegis; maximum Prayer of Mending triggers; Litany mana refund; shield scaling; set bonuses. Do not assume a proc's maximum potential is always consumed.
7. Check Include buffs and the baseline capture procedure, and verify a gear change invalidates an old baseline. Change a single override and confirm Reset restores the detected result.
8. Check both graphs and the single/multi-target views. Enter combat with the window open: it and the launcher should hide, `/shc` should refuse to open, and the window should remain closed after combat.

Send your report with game build, spell ID/rank, character diagnostics, expected versus observed values, active talents/buffs and the full Lua error (if any). Avoid including any private information you do not want to share. Copy calculation in the detail view includes the model inputs needed to diagnose disagreements. The included offline test suite checks mathematical regressions and basic mocked UI callbacks; it cannot substitute for these client tests.

## v1.3 changes

Version 1.3 adds automated release checks and packaging for GitHub and CurseForge. Healing calculations and spell data are unchanged from v1.2.

## v1.2 changes

- Holy Specialization is now treated as a potentially separate spell-specific critical chance modifier. **Settings → Advanced model assumptions → Holy Specialization crit mode** cycles between Auto (default), Add separately and Already included. Auto compares the reported Holy school crit with other schools, treating an equal value as evidence that the talent is not included; if inconclusive it assumes a separate bonus. This is an explicitly provisional heuristic, not direct proof of effective spell crit. An absolute Holy crit override remains the final effective value. The Character tab and diagnostics distinguish raw API crit from the talent adjustment. See [Forever Holy Specialization spell data](https://www.wowhead.com/forever/spell=14889/holy-specialization) for the spell-specific modifier.
- Diagnostics now report all six school crit values, inferred crit mode, set counts and modeled set effects, mana-proc preference and selected conditions. Full TSV export adds normal healing bounds, effective crit, tick expectation, effective coefficient, expected mana return and resource effects.
- Removed misleading delivery HPS for absorption, resource effects and unpredictable bouncing heals; cast-time potential and cooldown-limited throughput remain available.
- Fixed Analysis category selection when switching between single and multi-target views.
- v1.1 live report confirms client mana and cast-time reads are active. Healing magnitudes and crit treatment still require controlled live testing.
- All releases use two-component version numbers only (v1.0, v1.1, v1.2, etc.).

## v1.1 changes

- Use client costs and cast times from the selected snapshot, including live fallback when an unbuffed baseline is missing. Healing-power-only overrides no longer disable client costs. Haste overrides use modeled timing while keeping client mana costs when applicable.
- Modeled half-mana ties round down, matching the six observed diagnostic examples from build 71139. Other hypothetical costs remain estimates.
- Breakpoint curves use the same available client costs as the spell table.
- **Settings → Copy all spell data** exports both views regardless of table filters. The export now includes spell ID, conditional state, cost/timing source, occupied time, GCD, delivery and cooldown HPS, coefficient and rank multiplier.
- Character diagnostics explicitly state requested buffs, actual snapshot source and whether client costs/timing are enabled. Spell details identify the cost and cast source.

## Known limitations in v1.3

- The actual Forever UI API, rendering, talent IDs, spellbook rank IDs, mana rounding and client behavior still require live testing. The addon uses guarded API reads where possible and labels incomplete scans. Unknown rank availability can fall back to level/talent inference; inspect diagnostics if the result looks wrong.
- Penance rank costs and healing values differ between historical databases; the model uses post-tuning estimates (rank 4: 425 per volley and 19% per volley). Prayer of Mending's high-rank coefficient and maximum charge count are provisional. Base-growth interpolation, Gnome racial coefficients, Dark Sacrifice Spirit contribution, Divine Aegis cap/stacking, Holy Binding interaction, haste/GCD rules, spell-specific mana refunds and free-cast eligibility require validation.
- Crits are modeled with a standard 150% multiplier. The Holy Specialization auto heuristic can be wrong if other school-specific effects exist; compare the API school values and adjust the setting if necessary. Some special spells may behave differently. All ranks are evaluated assuming full potential, no overhealing, no interrupted channels, no unused HoT ticks, no lost bounces and full shield consumption. No actual combat history is collected.
- Current effective stats are read directly to avoid adding gear/talent bonuses twice. Unbuffed reconstruction requires a matching snapshot, as described above. Item-specific proc effects beyond the listed sets are not comprehensively implemented.
- English interface; client-localized spell names are used where available. Talent recognition includes localized spell names and some German labels, but a full German interface is not part of this release.
- Focus is Priest level 60; lower-level ranks are supported through the same engine but their scaling is less validated. Other healing classes are intentionally not included yet.

## Commands and troubleshooting

| Command | Action |
| --- | --- |
| `/shc` or `/saritushealcraft` | Toggle the window outside combat |
| `/shc refresh` | Rescan your character |
| `/shc baseline` | Capture the current stats as an unbuffed baseline |
| `/shc minimap` | Toggle minimap launcher |
| `/shc help` | Show available commands |

Left-click the minimap button to open SHC, drag to move it, right-click to hide it. It is hidden during combat. The addon is not intended for use in combat and deliberately closes on entering combat.

If the addon does not appear, verify the Forever installation path, folder nesting, AddOns enablement and the client interface version. If a patch marks it out of date, only enable it for testing after checking compatibility. If the window is off-screen, use Settings → Reset window when accessible, or reset the SavedVariables file with WoW closed. If the values look wrong, reset overrides, refresh, check warnings, and compare the selected spell's details to the client tooltip. Missing talents can be overridden temporarily. If a Lua error occurs, copy the full error and include the steps to reproduce it.

To uninstall, remove `Interface/AddOns/SaritusHealCraft` with the game closed. To remove saved preferences as well, delete the `SaritusHealCraftDB` SavedVariables file(s) in the applicable WTF account SavedVariables directory (usually named `SaritusHealCraft.lua` and `SaritusHealCraft.lua.bak`). This does not change the character's gear or spellbook. Back up the files first if you want to retain preferences.

## Reference material

SHC is specific to Forever; it does not intentionally use unchanged Classic Era coefficients as a substitute for Forever mechanics. These publicly available sources informed the first model. They may reflect different client builds; game observations take precedence when sources conflict.

- [Blizzard's Forever class deep dive](https://worldofwarcraft.blizzard.com/en-us/news/24301514) and [hotfix notes](https://worldofwarcraft.blizzard.com/en-us/news/24315281/wow-forever-hotfixes-november-16-2026)
- [Forever Codex Priest spells and talents](https://forever-codex.com/classes/priest/), [ForeverDiff Priest](https://foreverdiff.com/classes/priest/), [ForeverDB](https://foreverdb.net/class/priest), [Questing.wiki spellbook](https://questing.wiki/wow-forever/spells/priest/)
- [Forever talent calculator](https://wowfdb.com/talents/priest/)
- [GuildLoot healing research](https://guildloot.de/en/forever/guide/priest-healing/) and [Forever downranking calculator](https://wowdownrank.forever.ozgar.se/)
- [Forever API development kit](https://github.com/Thunderz96/forever-addon-kit), [Forever API reference](https://wowaddons.gg/forever-api/C_Traits)
- [Virtuous set](https://foreverdiff.com/sets/vestments-of-the-virtuous-1675/), [Devout set](https://www.wowhead.com/forever/item-set=182/vestments-of-the-devout), [Conviction set](https://foreverchanges.pro/sets/2104/vestments-of-conviction)

SaritusHealCraft is an independent addon, not affiliated with Blizzard or ElvUI. It uses no external network access, combat automation, overlays, action-bar modifications, tooltip modifications or gameplay hooks. No data are uploaded. Settings are saved locally by WoW. Version 1.2 is intended for personal testing before a future public CurseForge release.
