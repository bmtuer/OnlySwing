# OnlySwing

Displays the game's native swing timer bars for only the attack you're using. **WoW: Forever only.** 

| Character action | Bars visible |
|---|---|
| Melee auto-attack, two-hander or weapon + shield | Main hand |
| Melee auto-attack, dual wielding | Main hand + Off hand |
| Auto shot or wand | Ranged |
| Not attacking, or out of combat | None |

OnlySwing controls the native swing timer bars that are configured in Esc -> Edit Mode, so they keep their position, size and style. While Edit Mode is open, all bars stay visible so you can move them.

## Install

1. Install from CurseForge or Wago, or unzip into `World of Warcraft\_forever_\Interface\AddOns\`.
2. Make sure the built-in swing timer is on, with each bar's Edit Mode visibility set to **In Combat** or **Always Visible**.
3. `/reload`

## Commands

| Command | What it does |
|---|---|
| `/onlyswing on` / `off` | Turn OnlySwing on or off (off restores normal behavior) |
| `/onlyswing grace <0-3>` | Seconds to keep a bar up after you stop attacking (default 1.5). Stops flicker when you chain mobs. |
| `/onlyswing status` | Show what OnlySwing currently sees. Include this in bug reports. |

## How it works

It tracks auto-attack (`PLAYER_ENTER_COMBAT` / `PLAYER_LEAVE_COMBAT`), auto-repeat (`START_AUTOREPEAT_SPELL` / `STOP_AUTOREPEAT_SPELL`), combat state, and whether your off-hand slot holds a weapon.

Works alongside addons that recolor or skin the native bars (for example Swing Queue or Shot Window).

## Bugs

Open an issue with the output of `/onlyswing status` and what you were doing.

## License

MIT
