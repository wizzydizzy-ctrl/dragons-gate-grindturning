# GrindTurning

Practice Turn Undead as a Cleric, with optional attacks, corpse stripping, and loot pickup.

## Requirements

- Mudlet 5 or newer with GMCP enabled. Log in as a Cleric and wait for Mudlet to receive your class and vitals.
- Start in a room with supported undead, such as skeletons. Choose an attack style with `wset` if you want to attack after turning.
- For gear replacement, carry an intact spare in inventory or in an accessible backpack. The script checks for a matching piece first in each location. Fallbacks include leather mail, a light soft leather breastplate, or a light bearskin pelt for body armor, and a light leather buckler for shields. Leave enough space to retrieve the spare.
- Prepare Vigor and carry the required runes if you want spell-based fatigue recovery. Keep your weapon unreadied for casting.

## Install or upgrade in Mudlet

Paste this line into the command bar of your Dragon's Gate profile. If your older copy asks you to stop before updating, stop it, apply the upgrade, then start it again.

```lua
lua installPackage("https://github.com/wizzydizzy-ctrl/dragons-gate-grindturning/releases/latest/download/GrindTurningInstaller.mpackage")
```

The same line installs GrindTurning on a fresh profile, upgrades the older local alias package, or checks an existing GitHub install for updates. It saves a profile backup before replacing an older copy. Once installed, use `grindturning status` to see the version.

## Commands

After the script name, use a unique prefix of at least three letters or a singular or plural form. For example, try `grindturning att off` or `grindturning loo item on`. Ambiguous prefixes list the available choices.

Type `grindturning` to start or stop. Use `grindturning status` to check the session. Explicit `start` and `stop` commands also work.

```text
grindturning
grindturning start
grindturning stop
grindturning status
grindturning backpack
grindturning backpack on
grindturning backpack off
grindturning backpack status
grindturning renew on
grindturning renew off
grindturning mincost
grindturning mincost 35
grindturning mincost off
grindturning help
grindturning check
grindturning update
grindturning rollback
```

This script sets Defensive on characters with verified stance eligibility. The status box shows whether the current character is eligible.

## Optional backpack storage

Run `dgcore update` and wait for it to finish. Use Core 0.1.10 or newer and Item Tools 1.1.46 or newer for protected sales. **Open each pack and carry it in inventory.** Leave any personal supplies in place.

```text
grindturning items on
grindturning backpack on
grindturning start
```

Backpack storage starts off and saves separately for each character. The bare `grindturning backpack` flips the setting. When stopped, enabling it schedules a scan for the next start. During training, enabling it starts the check at the next safe opportunity. Use `grindturning status` to see progress such as `5/5 checked`.

GrindTurning records equipped and loose gear, then checks every carried backpack, knapsack and wicker backpack before picking up any items or coins. It packs from the bottom of your inventory list upward, using the first pack last. Each command uses the appropriate `backpack`, `knapsack` or `wicker` keyword. At 24 occupied slots it tries packing before dropping anything. Only unique confirmed loose pickups can be dropped for a more valuable find while the switch is on. Personal items and packed loot stay put.

Only confirmed deposits become eligible for backpack retrieval by SellHunt. Stopping, restarting or turning storage off keeps that record. Manual SellHunt uses recorded deposits after GrindTurning with storage enabled. The automatic Wet Bar trip can also sell confirmed loose pickups from the current training run. Keep at least two slots free for withdrawals at the shop. Check `sellhunt preview` before selling. Avoid replacing recorded loot with an identical item because the game gives descriptions without unique IDs.

If a scan fails, item pickup and shop trips pause while training continues. SellHunt waits for a complete scan. Open and carry every backpack, then stop and restart with storage on. Do this before selling.

## Optional Wet Bar trip

`grindturning renew on` enables the trip for the current race, class and specialization. The setting starts **off**. Use `grindturning renew` to toggle it, `grindturning status` to see progress, and `grindturning renew off` to disable it. You can also use `restock` or the abbreviation `ren`.

You need GMCP room numbers and Item Tools 1.1.43 or newer. Run `dgcore update` to update both installed packages. Carry enough money for renewals before you start. **Put personal valuables in your backpack before enabling the trip.** The trip uses your SellHunt settings and deposits **all** carried money, including coins you had before the sale.

1. At the Wet Bar (1776), GrindTurning checks for **zero Vigor weaves**. A fresh rune report must confirm the count before it leaves. Low fatigue alone will not start the trip.
2. It pauses combat and walks to Ragarn's Runes (1637). It renews Vigor first, then each other reported elemental rune below 100. It checks the receipt and increased count before moving on. If combat prevents a renewal, it tries again every two seconds for up to a minute.
3. At Rurik's Trading Post (1415), it runs SellHunt with your current haggle setting. With a starting inventory record, personal items and containers stay protected and loose sales require unique confirmed pickups. Without a record, regular SellHunt rules apply when carrying loot containers. The trip can also sell confirmed loose pickups without a container. Locksmith fees may apply.
4. After SellHunt finishes back at Rurik's, it walks to the Spur Bank (1453), sends `bank deposit all` once and waits for the teller to confirm the new balance.
5. It returns to room 1776, reads the room again and resumes training with your existing settings.

A blocked exit gets up to five retries. The script stops in place on an unexpected room, an interrupted sale, or an unconfirmed transaction. Check your location and inventory before continuing. During a trip, `grindturning stop` cancels the trip and its sale but keeps the preference. Turning renewal off during a trip also stops training. Neither command reverses a completed transaction.

## Skeleton loot

GrindTurning counts earlier items with the same confirmed pickup word, including cheaper gear it has already dropped. For example, if a leather hood is first and a more valuable bearskin hood is second, it can send `get 2 hood`. If that number fails, it checks the room once and recalculates before retrying. A failed numbered pickup does not teach the script to avoid the keyword.

With attacks off in the Wet Bar, another ordinary skeleton arriving leaves a valid first target in place. A death, departure or another player stripping a skeleton triggers a fresh room check. GrindTurning uses confirmed drop words for items such as the hammered copper shield (`shield`) and ebony parrying shield (`parrying`). It skips a conflicting drop if equipped gear could match.

Use `grindturning mincost 35` to collect items with a **base cost of at least 35 silver** in the Wet Bar or a room with skeletons. The threshold uses the catalog cost before the shop's resale discount. A positive minimum skips unpriced and broken items. Coins and corpse stripping have independent settings.

Use `grindturning mincost` to check the setting or `grindturning mincost off` to clear it. The setting is saved with the character's race, class and specialization. It starts off. Changing the minimum leaves carried items alone.

GrindTurning skips food, drinks and the plain wooden torch even when the minimum is off. Rurik declined the fresh baked apple pie, cold cherry tart, large red pewter tankard of Hithual ale and plain wooden torch. The smooth handled wooden torch, round applewood buckler and slick hardened snakeskin helm can sell and remain eligible.

## What it does

- Turns undead until they are immobilized, then attacks with your selected style if attacks are enabled. With attacks disabled, it continues turning immobilized undead for practice. It tries the first eligible undead and temporarily skips a rejected slot while it checks for a live replacement.
- With a readied shield and a free weapon hand, it checks OR using `stat`. Above **6 OR**, it punches the current undead target to switch to brawling for Shield Use, then rechecks after roundtime. Shield equip messages and inventory can confirm that a shield is readied. This works with regular attacks off. Use `grindturning brawling off` for turning without punches.
- Heart and Sword Clerics sit and use Lay Hands below **40% HP**, then stand and resume turning above **85% HP**.
- All other supported clerics sit and use First Aid below **40% HP**, then stand and resume turning above **85% HP**. These recovery thresholds apply with attacks on or off. Hand Clerics default to martial arts (`ma`) when attacking. An explicit `wset` choice still applies.
- Starts casting Vigor on yourself below 20% fatigue. It continues until you are within 18 fatigue of maximum. Once recovery starts, it finishes pending corpse and coin work, then prioritizes Vigor over optional item pickup and turning. A confirmed cast and fatigue gain let the next cast follow the game’s roundtime.
- Can train with other players present. For skeletons, corpse stripping, silver pickup, and supported item pickup have independent controls. It collects silver reported by a confirmed strip as soon as roundtime clears. If someone else picks up coins, it refreshes the room before selecting any remaining stacks.
- With `grindturning healroom on`, diagnose the room after the coin sweep when another player is present, then cast `invoke 1 at <name>` up to twice per player who is pale or worse before returning to the next action. It also checks once when enabled if another player is present, even if the room has no coins. Prepare a healing spell in slot 1, keep the weapon hand free, and carry its runes. Room healing is off by default and does not require a group.
- With item pickup enabled, collects loose items in the current room, highest known base cost first. With room for another item, it continues down the list. With the minimum off, unpriced and broken loot comes last and is only picked up if there is room. Once a pickup would use the reserved slot, a ground item has to be worth more than each item it would replace. It counts equipped and carried items toward a working limit of 25 and keeps one slot open. At 25, it drops the cheapest eligible carried item first, waits for confirmation, then drops the next cheapest before taking a more valuable item. At 24, it drops one. Equipped gear, carried backpacks and containers, recognized spares, and supplies such as runes and ammunition are protected. GrindTurning leaves its discarded items on the ground for the rest of the room visit. It remembers confirmed drop selectors and selector failures across sessions. Additional item values can go in `DragonGateCombat/LocalCatalogs/DragonGateLootValues.lua`.
- Stows broken armor, mail, shields, bucklers, and similar protective gear in an accessible backpack, then equips an intact spare from your inventory or backpack. It verifies the equipped item before resuming and gives urgent healing priority.
- Retries an incomplete room view once and shows the wait in `grindturning status`. Uses GMCP position and game text to verify sitting and standing. If a recovery reply goes missing, it checks posture or HP before retrying.
- Reuses a recent DGHUD rune report for the current character and deducts weaves after confirmed casts. It refreshes near the Vigor minimum, on an insufficient-runes response, or when the report expires. GrindTurning can still use the last confirmed Vigor weave.

Use `grindturning attack`, `grindturning brawling`, `grindturning group`, `grindturning strip`, `grindturning loot coins`, `grindturning loot items`, `grindturning healroom`, and `grindturning renew`. Run a switch by itself to toggle it or add `on` or `off`.

## What it does not do

- It stays in your training room except for the optional Wet Bar trip. It does not target living monsters.
- It does not cast Righteous Globe or cast Vigor with a weapon readied.
- Its coin pickup is limited to silver in skeleton rooms.

Stay present and able to respond while the script runs. See the [Dragon's Gate Rules of Conduct](https://dragons-gate.com/legal/rules/).

Pickup words confirmed by other compatible packages in the same Mudlet profile are reused for supported loot.

Known failed words are skipped in later sessions. Capacity, weight, and merchant refusals leave the word lists alone.

## Update

`check` reports the installed and available versions. Run `update` while the script is running or stopped. The script continues while Mudlet verifies the download, pauses while Mudlet installs it, and resumes if it was still running when the swap began. If installation fails, Mudlet attempts to restore the previous verified release and resume it. Stop the script before running `rollback` to switch to the previous saved release. Updates are manual.

GrindTurning reads shared item keywords and base costs in silver from DGCore. Use `dgcore update` to refresh both. Without Core, it falls back to Item Tools or bundled data.

With [Dragon’s Gate Core](https://github.com/wizzydizzy-ctrl/dragons-gate-core) installed, `dgcore status` includes this package and `dgcore update` updates it along with the other installed automations.

## Build from source

```bash
python3 build.py GrindTurning 0.1.0 --output dist
python3 tests/run.py dist/GrindTurning.mpackage
# To replay the trip with both dependencies, supply their built packages.
python3 tests/run.py dist/GrindTurning.mpackage /path/to/DragonGateCore.mpackage /path/to/DragonGateItemTools.mpackage
```

Attach both `.mpackage` files and `manifest.json` to the GitHub Release with tag `v0.1.0`.
