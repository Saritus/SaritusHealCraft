# SaritusHealCraft (SHC)

**World of Warcraft: Forever · Healing theorycraft**

SaritusHealCraft helps you decide which healing spells and ranks to use before a raid. It compares expected healing, mana costs, cast times, healing per second (HPS) and healing per mana (HPM) using your character's actual statistics, talents, equipment and supported set bonuses.

SHC supports Priests, Shamans, Druids and Paladins from levels 1–60. It automatically detects your class and selects the corresponding healing spells, talents and equipment effects. Its primary focus is level 60. It is an out-of-combat preparation tool, not a healing assistant or combat overlay. It does not cast spells, change action bars or require ElvUI. No additional addons are needed.

[CurseForge](https://www.curseforge.com/wow/addons/saritushealcraft) · [GitHub](https://github.com/Saritus/SaritusHealCraft) · [Report an issue](https://github.com/Saritus/SaritusHealCraft/issues)

## Installation and updates

Install SaritusHealCraft through CurseForge, or download the installation ZIP from [GitHub Releases](https://github.com/Saritus/SaritusHealCraft/releases).

For manual installation:

1. Close the game or return to character selection.
2. Extract the ZIP into the Forever installation's `Interface/AddOns` directory. The resulting path should be `Interface/AddOns/SaritusHealCraft/SaritusHealCraft.toc`. Avoid an extra nested addon folder.
3. Enable **SaritusHealCraft** in the AddOns list at character selection and log in to your character.
4. Type `/shc` in chat, or left-click the minimap button, to open the window.

When updating manually, replace the old addon directory with the new one. Your saved preferences are stored separately by WoW and are retained.

## Quick start

1. Equip your intended raid gear and select your talents.
2. Open `/shc` outside combat. Use **Refresh** if you have just changed equipment.
3. Review your detected stats, talents and set bonuses in **Character**. Choose whether to include buffs.
4. Open **Spells** and choose how many recipients to include under **Targets**. Click **HPS** or **HPM** to sort by throughput or efficiency. Click a spell row for details.
5. Visit **Analysis** to identify strong spell ranks and efficiency breakpoints.
6. Choose your spells and ranks manually, then close SHC before the raid.

The window closes automatically when you enter combat and cannot be opened until combat ends. Drag the title bar to move it and the bottom-right corner to resize it. You can adjust its scale and minimap visibility in Settings.

## Spells

The main table contains one row per spell rank and shows the following metrics:

| Column | Meaning |
| --- | --- |
| Spell / Rank | Healing ability and rank. Names follow the selected SHC language, using the client’s official spell names when available; icons follow the client. |
| Average heal | Expected total potential healing including applicable critical strikes and absorption. |
| Mana cost | Net expected mana cost, including applicable modeled refunds or mana-return effects. |
| Cast time | Modified cast or channel time; instant spells are labeled Instant. |
| HPS | Expected potential healing per occupied casting second, including the applicable global cooldown. |
| HPM | Expected potential healing per net mana spent. Free spells have no finite HPM. |

Click any column header to sort; click it again to reverse the order. The highest eligible normal HPS and HPM in the visible table are highlighted.

### Views and filters

- **Targets** filters Spells, HPS vs HPM and Stat Weights together. Click numbers to toggle them. At least one stays selected. Shift-click a number to show only that count, or click **Select all** to include every available count.
- Choose **1** to compare spells that benefit one recipient, including Chain Heal ×1 and Wild Growth ×1. Mana-only abilities also appear here without healing rankings. Select **2** through **5** for group healing, or mix counts such as **1, 2 and 3**. Each row represents one cast with the selected number of recipients. Chain Heal stops at three. Prayer of Mending counts successful charges on distinct injured recipients.
- When comparing one and multiple recipients in HPS vs HPM, squares represent one recipient and circles represent multiple recipients. The chart calculates one efficiency frontier and performance rankings for the selected counts.
- **Additional recipients:** When Holy Binding is talented, Flash Heal gains a two-target row marked `[+self]`, with the potential extra 50% self-healing. With three or more pieces of Garments of the Oracle, applicable Priest heals also have self-healing scenarios based on the 20% chance to heal the caster for 10% of healing on others (2% expected, not guaranteed). Holy Binding and Oracle can contribute to the same caster; they do not count as separate additional recipients. For Prayer of Healing and Prayer of Mending, the caster can be outside the original recipients (up to six distinct beneficiaries) or among them. Holy Nova and legacy Binding Heal already heal the caster when injured, so Oracle cannot extend their recipient limit. Base rows exclude self-healing that would not be used. The Oracle proc's interactions with periodic and triggered heals are estimated.
- **Highest ranks:** Show only the highest rank per spell family among the ranks allowed by **Hide unlearned**. If unlearned ranks are hidden, this is the highest learned/available rank; otherwise, it is the highest modeled rank even when unavailable. For Swiftmend, the same rule applies separately to the source rank of each HoT.
- **Hide unlearned:** Hide unavailable ranks. Turn it off to explore hypothetical spells; these appear dimmed and are excluded from normal performance leaders.
- **Hide dominated:** Hide eligible normal ranks that another rank matches or exceeds in both HPS and HPM, and strictly exceeds in at least one of the two metrics.
- **Search:** Enter a spell name or rank and press Enter. Clear the field and press Enter to reset the search.
- **Include buffs:** Use current effective stats or a captured unbuffed baseline (see Character below).
- **Activated conditions:** Show separate hypothetical results for enabled conditional effects. Select which conditions apply in Settings.

### Row indicators

| Indicator | Meaning |
| --- | --- |
| `[A]` | Absorption rather than direct healing. |
| `[+A]` | Expected absorption included alongside healing, such as Divine Aegis. |
| `[+self]` | Additional caster recipient (Holy Binding and/or Oracle self-healing). |
| `[Oracle]` | Oracle self-healing included; the caster is already one of the specified recipients. |
| ×2, ×3, etc. | Number of distinct modeled healing recipients. |
| `[Mana]` | Mana resource effect rather than a heal. |
| `*` | Activated condition or a refund/proc-adjusted cost. |
| Dimmed row | Unlearned or unavailable spell. |

### Spell details

Click a row or a graph point to inspect the calculation in more depth. Details include healing and absorption separately, non-critical healing range, scaling coefficients, downranking, critical chance, mana discounts and refunds, global cooldown, cast time, cooldown and mana-pool efficiency. When comparable client mana costs or cast times differ from the normal spell model, a warning shows both values. Missing data, incompatible hypothetical modifications, temporary free/instant-cast effects and API cast times for channeled spells do not trigger misleading warnings.

Flash Heal with Holy Binding shows the primary heal and self-healing separately. Casting on yourself or healing another player while you are already at full health provides no additional effective self-healing. Renew includes full-duration healing, per-tick healing and delivery HPS. Penance includes individual volleys and complete channel healing. Prayer of Mending includes only the selected number of successful triggers; actual bounces can revisit a player, and delivery timing is not predictable. Absorption remains separate in the detail breakdown even when included in the main total. Chain Heal details show each jump separately. Riptide details show periodic healing and cooldown. Healing Stream Totem shows full-duration healing and delivery HPS. Mana Spring and Mana Tide show gross return per recipient and the maximum party return; Water Shield shows potential charge returns, including supported relic effects. Mana resource effects are not ranked as heals.

Druid spell details separate direct healing, periodic healing and Bloom on natural expiration. Rejuvenation and Regrowth account for extra ticks from Nature's Splendor and applicable gear; Wild Growth displays first and last tick values as well as mean tick healing. Swiftmend has a row for each Rejuvenation or Regrowth source rank. It requires your existing HoT, does not consume it, and does not include that earlier cast's mana cost or healing a second time. When both HoTs are present, Swiftmend uses the larger full periodic amount. With the Idol of Synthesis equipped, the shown cooldown assumes the required source HoT and the details show the shorter cooldowns possible with additional own HoTs on the target. Innervate displays an estimated gross spirit-based mana return; the target's actual benefit depends on their regeneration and missing mana.


### Paladin

Holy Light, Flash of Light, Holy Shock and Light's Vigil include all modeled ranks. Holy Power increases the size of critical heals rather than the chance to crit. Illumination returns an expected portion of the base spell mana cost on critical heals. Holy Shock's normal row assumes an ally without your Oath of Light (so Boundless Light can apply).

To compare healing your marked target, enable **Oath of Light** under Settings, then **Activated conditions**. The resulting additional row represents one target, not a second recipient. You can also enable Infusion of Light, Divine Favor or the applicable Libram's Holy Light timing condition. They are separate temporary scenarios, not permanent ordinary-cast bonuses. Divine Favor includes its activation mana cost if it is not already active.

Light's Vigil is a two-spell combination: casting Vigil prepares the target, then Holy Shock activates the group heal. Select target counts 1–5 to compare the number of injured recipients. Mana cost and HPS include the lowest available Holy Shock rank and its occupied global cooldown; the initial cast-time column is the Vigil preparation cast. The details show both costs and occupied time. A normal Holy Shock row is still available separately. No independent ordinary Holy Shock heal is added to the combination.

Lay on Hands uses your maximum health and assumes a full mana pool is spent. Templar's Bulwark absorbs damage on yourself based on maximum health. Neither emergency ability is ranked as a repeatable heal. Seal of Light and Seal of Wisdom show their per-proc potential, not a guaranteed amount per cast. Blessing of Wisdom and Greater Blessing of Wisdom show full-duration gross mana per recipient (not a guaranteed return to the caster); their active regeneration is already reflected in your stats. With Libram of Divinity, Judgement shows its party heal at each modeled recipient count, and compatible set/talent returns are included when identifiable.

Recognized Paladin set bonuses and librams are detected from equipment. Static item stats, including any active proc already reflected by the client, are not counted twice. The detailed spell model includes the spell-specific healing, cast-time, cooldown, crit and mana effects that can be calculated separately.


## Analysis

The HPS vs HPM and Efficiency breakpoints charts support zooming from 1x to 16x. Hold **Ctrl** and scroll the mouse wheel over the plot to zoom around the pointer. To move the visible area when zoomed in, hold the **middle mouse button** or **Alt + left mouse button** and drag the plot. Zoom out with Ctrl + mouse wheel to return to the full chart. Each graph and selected spell group remembers its own zoom during the current session. Ordinary mouse-wheel scrolling still scrolls the window. Zoom and panning change the displayed region only, not the underlying calculation, rankings or efficiency transitions.

### HPS vs HPM

The scatter plot compares eligible, normally available paid spell ranks. The horizontal axis is HPM; the vertical axis is HPS. Teal points are on the efficiency frontier: no other compared rank is at least as good in both metrics and strictly better in one. Gray points are dominated. Turn on **Color spells in analysis charts** in Settings to use a distinct predefined color for each spell family across all ranks and target counts. The legend identifies the colors; larger points and the teal connecting line still indicate the efficiency frontier, and smaller points are dominated. Hover a point to see its spell name and rank (and target count where applicable). Click it to open the spell details.

Use the spell-group buttons to compare similar healing abilities. Both charts share the same groups: for example, Standard heals includes Lesser Heal, Heal and Greater Heal, while Flash Heal and Binding Heal belong to Fast heals. Prayer of Healing and Holy Nova share Group heals. A spell stays in its group at every target count, including Chain Heal and Prayer of Mending with only one recipient. Choose any combination of target counts to narrow the scatter plot; the selected group remains available even when none of its spells can heal that many targets. Groups with no eligible learned spells are hidden.

A short cast, a smaller heal or a shield can be useful even when it is mathematically dominated by a different kind of heal. Free, long-cooldown emergency, conditional and unlearned rows do not compete for normal performance leaders. As before, Healing Stream Totem and Tranquility are included in their dedicated Totems and Channel groups, not in the ordinary All ranking, because their delivery differs from ordinary casts. Swiftmend is excluded from unconditional performance leaders because it requires a HoT on the target. For other Druid HoTs, use delivery HPS to distinguish the healing delivered over their duration from the potential generated per cast.

The compact Performance leaders section shows the highest HPS, highest HPM and a balanced option for the selected spell group and target counts. The balanced result weights relative HPS and HPM equally using their geometric mean.

### Efficiency breakpoints

Select one of the same functional spell groups to compare all eligible ranks of its member spells as healing power increases. For example, Standard heals compares each rank of Lesser Heal, Heal and Greater Heal against the others, rather than evaluating each spell separately. The highlighted light line follows the highest HPM in the selected group; the list below the chart shows the estimated transitions between spells or ranks. Your current healing power is marked, and all other character stats remain fixed. When spell colors are enabled, curves for different spells in a group use their predefined spell colors. Hover a current-power point to identify its rank and HPM; click for details.

This chart ignores the shared Targets filter. Choose one supported target count and, where applicable, the self-healing scenario. Curves are included only if they support that exact scenario; a two-target self-healing effect is never substituted for two native healing targets. Smaller scenarios never include healing from additional recipients. Breakpoints show mana efficiency, not the best spell for every situation: consider cast time, cooldown, range and healing delivery when deciding which spell to use.

### Stat Weights

The **Stat Weights** heatmap compares the effect of adding equipment stats to your current character, individually for every spell rank and target count. Columns represent Healing Power, Intellect, Spirit, Crit Rating, Haste Rating and MP5; click a column header to sort. The values account for the selected character snapshot, supported talent and equipment effects, and temporary overrides. Every value is calculated from exactly one additional equipment stat point. The heatmap shares the target counts, rank filters and search with the spell table. All target counts use the same score scale.

The single display unit is **Impact Score (bp)**: the absolute gain in the selected metric divided by a common reference performance, multiplied by 10,000. The starting reference is the best baseline value among learned spells across all target counts; if there is no positive learned reference, modeled ranks are used. If the median nonzero absolute score is below 1 bp, SHC divides the common reference by 10 until that typical score is at least 1 bp (using modeled gains if no learned spell has a nonzero gain). This improves readability without changing relative weights. The reference shown above the table is shared across all target counts and stays the same when sorting, searching or filtering. One bp is 0.01% of that shared reference, **not** of the individual spell. Twice the score means twice the absolute gain for the same stat increase and metric. Healing Power is not forced to any fixed weight. Green signifies gain, red loss, gray zero; a dash means not applicable. Click any cell, including the spell name, to open spell details.

- **Total healing (default):** expected healing and supported absorbs within the selected fight duration, starting with full mana. Presets are 1, 3, 5, 8 and 10 minutes; enter a custom duration between 0.5 and 20 minutes in the adjoining field and press Enter. The default is 5 minutes.
- **HPS:** healing per occupied cast second, as in Spells.
- **HPM:** healing per expected net mana cost.
- **Average heal:** expected total per cast.
- **Casting endurance:** approximate seconds of repeated use before net mana expenditure exhausts the starting pool. Sustainable casts or casts without a finite comparison show a dash.

The time model assumes repeated use of a single spell, full utilization, no external mana cooldowns or consumables, and expected supported refunds. It maintains the five-second-rule regeneration difference (including talent and gear contributions), uses fractional expected casts for frequent spells and actual cooldown opportunities for sparse spells, counts only effects delivered within the fight, and assumes HoTs can be distributed without overwriting them. Shields assume full consumption. Spells that require another spell or an unpredictable trigger, conditional rows and short-lived casting buffs are not extrapolated across an entire fight. Resource-only abilities are not ranked. This is a planning estimate, not a mixed-rotation or combat simulator. Stat weights are local to the current character and chosen metric; a new set bonus or unique item proc cannot be inferred from raw stat differences.

## Character

SHC reads character level, race, healing power, class-appropriate healing crit (Holy or Nature), haste, Intellect, Spirit, mana, regeneration, spell availability, equipment, healing-relevant talents and recognized set bonuses. Static equipment and enchant bonuses already reflected in the client's stats are not added a second time. Hypothetical set bonus changes assume separately listed flat bonuses stack; the current character uses the client's actual stats. Supported Druid equipment effects include Grovekeeper Raiment, Wildheart and Feralheart Nature's Bounty, Devout cloth set bonuses and several idols; Spirit, Intellect and crit changes from supported talents and equipment are included automatically.

### Buffed and unbuffed stats

With **Include buffs** enabled, SHC uses current effective character statistics. To compare with an unbuffed character, remove unwanted temporary stat buffs and use **Capture unbuffed baseline** in Character (or `/shc baseline`). You can then reapply buffs and switch Include buffs on or off.

A baseline is valid only for the same equipment, talents and level in the current session. If no matching baseline is available, SHC shows live values and displays a warning rather than guessing which buffs to subtract. Capture another baseline after relevant character changes. You do not need to remove raid buffs simply to use the calculator in its live mode.

### Temporary overrides

Enter an absolute value in a statistic's Override field and press Enter. Clear the field and press Enter to restore automatic detection. Use `+` and `-` to adjust individual healing talent ranks, and the set bonus switches to explore the effect of enabling or disabling a bonus. The displayed talent list is not a full talent-build planner and does not enforce talent prerequisites.

Use **Reset overrides** to restore the detected character. Overrides do not change your real gear, talents or spells and are reset when reloading or logging out. The detected and effective columns distinguish actual stats from simulated values. An absolute healing power, crit or mana override takes precedence over derived changes.

## Settings

- **Language:** Automatic follows the game client (German for deDE, English otherwise). Select **English** or **Deutsch** to override it. The selected language is saved and takes effect immediately, without a UI reload. Spell names, UI, talent and set descriptions, tooltips and exports follow this selection. Search also accepts English spell names. German numeric fields use a decimal comma; a period is accepted as well. Diagnostics retain technical identifiers, and TSV numeric values use a decimal period for consistent export formatting. Names of items and auras supplied directly by WoW may still follow the game client’s language.
- Display preferences: window scale and minimap launcher visibility. Spell filters are available directly in the Spells tab; buff and activated-condition toggles are available in Spells and Analysis. Use **Reset window** if the window becomes difficult to locate or resize.
- Supported set mana-return effects are included automatically in net cost and HPM. Random returns are averages, not guaranteed refunds. The detail panel shows the initial mana cost and expected return separately.
- **Show activated-condition rows:** Compare normal results with additional conditions selected below, such as Renewed Hope on a target with Weakened Soul, Power Infusion or Litany of Light, or a Riptide-primed Chain Heal and Nature's Swiftness. Druid conditions include Nature's Swiftness, Clearcasting, Nature's Grace, a target with your Rejuvenation for the relevant idol, direct-only downranked Regrowth and Dreamstate. Paladin conditions include Oath of Light, Infusion of Light, Divine Favor and a supported Libram's Holy Shock timing requirement. Only your class's conditions are shown. Enabled conditions are evaluated together, so select only those relevant to your comparison.
- **Diagnostics and exports:** Copy character diagnostics or all spell data (all target counts, regardless of filters). The tables use tab-separated values suitable for pasting into a spreadsheet. Use Ctrl+A and Ctrl+C (Cmd+A and Cmd+C on Mac) in the copy window.

Window preferences and filters are saved locally by WoW. Spell mechanics and coefficients are maintained by SHC, not editable in the interface.

## Interpreting the results

SHC estimates **raw healing potential**, not guaranteed effective raid healing. It assumes the selected targets benefit from the full heal, all modeled ticks and bounces occur, and absorption is consumed. Critical healing is probability-weighted; the displayed average is not necessarily the amount of an individual cast.

Cast-time HPS measures potential generated per occupied casting second, which can differ substantially from healing actually delivered over time. For Renew, use the separate delivery HPS to understand its periodic throughput. Penance, Prayer of Mending and Riptide have cooldown constraints. Healing Stream Totem assumes all recipients stay in range for the entire duration; Water Shield refunds depend on triggers and an internal cooldown, so SHC does not deduct them from each heal's mana cost. A high HPM rank may be too small for an urgent heal, and a high HPS rank may cause unnecessary overhealing. Mana-pool estimates do not account for regeneration during casting, potions or external mana sources.

Some coefficients, downranking rules, critical interactions and special effects are modeled estimates. In particular, Healing Stream Totem uses an estimated coefficient and conservative non-critical guardian model. When maintenance changes are not confirmed by observable client costs or timings, SHC uses the earlier model. The detail panel exposes the calculation assumptions, and ordinary gear stats are included through the client. Special item effects are not comprehensively modeled. The Oracle three-piece expected self-heal uses a tooltip-based proc model; precise server eligibility and interactions have not been combat-log validated. The five-piece Renew bonus assumes an additional tick at unchanged per-tick strength. Druid low-rank level growth and the shared downranking rule, Tranquility haste interactions, and Innervate regeneration estimates are approximate. Nature's Bounty uses its measured average proc rate; Clearcasting is a separate activated scenario rather than a guaranteed refund on every spell. Full-duration Bloom assumes the HoT expires naturally; a refresh does not trigger Bloom, and a dispel gives only half its normal amount. Paladin Oath bonuses use the displayed maximum-level flat amounts with estimated lower-level scaling; their precise interaction with downranked spells is not yet measured. Holy Shock and Light's Vigil scaling, Illumination's multi-recipient proc behavior, several relic interactions and low-rank growth are estimates. Vigil assumes at most one Illumination refund per activation and is not extrapolated across an entire fight. Unpredictable melee procs, seal-dependent returns without a recognized seal, situational damage prevention, and unconfirmed item effects are not treated as guaranteed healing or mana. Utility abilities without a mana-based healing amount (resurrection, dispels and rage-based tank self-healing) are not ranked. Treat very small differences in HPM or HPS as approximate rather than definitive.

## Commands

| Command | Action |
| --- | --- |
| `/shc` or `/saritushealcraft` | Toggle the calculator outside combat. |
| `/shc refresh` | Rescan your character. |
| `/shc baseline` | Capture the current statistics as an unbuffed baseline. |
| `/shc minimap` | Toggle the minimap launcher. |
| `/shc help` | Display the available commands. |

Left-click the minimap button to open SHC, drag it to move it, or right-click it to hide it. Use `/shc minimap` to restore it.

## Troubleshooting and support

If SHC is missing from the AddOns list, check the Forever installation directory, folder nesting and whether the addon is enabled. If a patch marks the addon out of date, check for a compatible update. If the calculator is closed during combat, this is intentional.

If a statistic or spell result looks incorrect, reset temporary overrides, refresh the character and review any warnings in Settings. Check the relevant talent, set bonus and spell detail. If an issue persists, report it through [GitHub Issues](https://github.com/Saritus/SaritusHealCraft/issues), including your addon version, game build, affected spell rank and relevant calculation or diagnostic export. Only share information you are comfortable disclosing.

To uninstall, remove the `SaritusHealCraft` directory from `Interface/AddOns` with the game closed. To remove saved preferences as well, back up and delete the corresponding `SaritusHealCraft.lua` and `.lua.bak` files in the account's WTF SavedVariables directory.

SHC is an independent addon, not affiliated with Blizzard or ElvUI. It does not upload data or use an external network connection.
