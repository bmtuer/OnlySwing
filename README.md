# OnlySwing

**WoW: Forever only.** Shows the game's built-in swing timer bars only for the attack you're actually using.

| You're doing | Bars shown |
|---|---|
| Melee auto-attack, two-hander or weapon + shield | Main hand |
| Melee auto-attack, dual wielding | Main hand + Off hand |
| Auto Shot or wand | Ranged |
| Not attacking, or out of combat | None |

No new bars. OnlySwing controls the ones you already set up in Edit Mode, so they keep their position, size and style. While Edit Mode is open, all bars stay visible so you can move them.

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

OnlySwing only ever hides bars. It never shows a bar that the game wanted hidden, so the native visibility setting still applies on top. It tracks auto-attack (`PLAYER_ENTER_COMBAT` / `PLAYER_LEAVE_COMBAT`), auto-repeat (`START_AUTOREPEAT_SPELL` / `STOP_AUTOREPEAT_SPELL`), combat state, and whether your off-hand slot holds a weapon.

Works alongside addons that recolor or skin the native bars (for example Swing Queue or Shot Window).

## Bugs

Open an issue with the output of `/onlyswing status` and what you were doing.

## Releasing (maintainer notes)

Releases are built by the [BigWigs packager](https://github.com/BigWigsMods/packager). Push a tag like `v0.2.0` and the workflow uploads to GitHub Releases, plus CurseForge and Wago once these are set:

1. Create the CurseForge and Wago projects, then add to `OnlySwing.toc`:
   `## X-Curse-Project-ID: <id>` and `## X-Wago-ID: <id>`
2. Add repo secrets `CF_API_KEY` and `WAGO_API_TOKEN`.

## License

MIT
