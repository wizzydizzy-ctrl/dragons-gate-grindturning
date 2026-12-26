# GrindTurning

Trains Turn Undead as a Cleric, with separate attack, stripping, and loot switches.

## Install in Mudlet

Run this from the command line in a Dragon's Gate profile. Requires Mudlet 5 or newer and GMCP.

```lua
lua installPackage("https://github.com/wizzydizzy-ctrl/dragons-gate-grindturning/releases/latest/download/GrindTurning.mpackage")
```

## Commands

```text
grindturning start
grindturning stop
grindturning status
grindturning help
grindturning check
grindturning update
grindturning rollback
```

Toggles include attack, group, strip, loot coins, and loot items. With attack off the script keeps turning immobilized undead.

A bare switch flips the setting. Add `on` or `off` to set it explicitly. Run one combat package at a time. TheHunt and GrindTurning accept `wset` to select the attack style, or you can prefix it with the package command.

TheHunt and GrindTurning save preferences by race, class, and path in the profile's `DragonGateCombat` folder. Spellcasting uses the character's actual skill and prepared spells. Public builds have starter targets and spells. Spell damage rankings use estimates. See the [public spell list](https://www.dragons-gate.com/manual/characters/classes/spells/).

Stay present and able to respond while the script runs. See the [Dragon's Gate Rules of Conduct](https://dragons-gate.com/legal/rules/).

## Update

`check` reports the installed and available versions. Stop the script before running `update`. The updater validates the release URL, archive size, and SHA-256. It saves the installed version's release archive before replacing it. Use `rollback` to restore the previous verified release. Updates are manual.

## Build from source

```bash
python3 build.py GrindTurning 0.1.0 --output dist
```

Attach the `.mpackage` and `manifest.json` to the GitHub Release with tag `v0.1.0`.
