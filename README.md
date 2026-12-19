# Happy Camper Broker

Put camp-buff information and Happy Camper controls on your LibDataBroker bar in WoW Forever.

![Camp buffs and remaining time](https://media.forgecdn.net/attachments/2316/1/happy-camper-png.png)

- Hover for camp buffs, missing buffs, and remaining time.
- Left-click shows or hides the supplies panel.
- Right-click opens Happy Camper options.
- Snooze reminders or adjust their warning time with `/hcldb`.

## Named settings profiles

Open **Profiles** to save warning time and quiet mode. Each character starts with a separate profile. Choose a profile under **Current profile** to share future edits. **Copy from** replaces the active settings once. Use **Save as** first if you want a separate copy. Switching profiles takes effect in game.

Warning time and quiet mode transfer. Snoozes and the original window settings stay local.

## Setup

Requires [Happy Camper](https://www.curseforge.com/wow/addons/happy-camper) addon and a LibDataBroker display.

## What's a broker?

A broker is a small icon or live readout from an addon. Choose **Happy Camper** to check camp buffs and time remaining.

Broker Steward brings your existing position over automatically. If a slot in another display is empty after updating, select the new name above.

- **Ellesmere UI** — In Data Bars, add a **Broker Plugin** block and choose the source.
- **Daylight** — Pick the broker for a **Data Texts** slot in the Info Panel.
- **Standalone bars** — Try [Broker Steward](https://github.com/bhuddleston42/BrokerWarden), Titan Panel or Bazooka. One display is enough.

## UI support

The **Profiles** window automatically matches **Daylight**, **Ellesmere UI** or **ForeverForge UI**. With the standard **Blizzard UI**, it uses Blizzard controls. Your broker bar controls how the camp icon and text look.

[Source code](https://github.com/bhuddleston42/HappyCamperBroker) · [Report an issue](https://github.com/bhuddleston42/HappyCamperBroker/issues)

## Publishing

Push a stable annotated version tag matching the TOC, such as `v1.0.1`, to publish. GitHub Actions validates the source and packages a GitHub release; the connected CurseForge native packager handles the CurseForge Release file through its push webhook. No CurseForge publishing token belongs in this repository or its Actions secrets.

## Feedback

[Report an issue](https://github.com/bhuddleston42/HappyCamperBroker/issues) with the addon version, expected behavior and Lua error if available.

## Testing

Release packaging and Lua syntax are checked automatically. Included regression tests use simulated game APIs. Real gameplay and combinations of third-party addons can expose additional issues; please report them.
