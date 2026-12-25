# CampHelper

WoW Forever addon. When you walk up to a campsite, a window lists the objects already placed, the buff or utility each one gives, and whether the fire still has room.

![camphelper](camphelper.png)

The panel stays hidden until a fire or camp object is actually nearby, then it stays up until you walk away (~40 yards). You do not need to keep hovering. **Camp Benefits** lasts an hour after you leave — that buff does not keep the window up. Hover the campfire once if the slot cap (3 / 5 / 10) is missing. Nameplates, mouseover/target, and world-object tooltips are how it first notices the camp.
Forever has no addon API for “objects at this camp.”

## Install

Copy the `CampHelper` folder into `_forever_/Interface/AddOns` so the path ends with `Interface/AddOns/CampHelper/CampHelper.toc`. A new `.toc` needs a **full client quit**, not `/reload`. Lua-only edits after that are `/reload`.

EllesmereUI is optional. If it is loaded, the window skins through `RegisterSkin` (Blizzard Skins+ → Window Skins → Third-Party Addons → CampHelper).

## Use

Walk up to a fire. The panel pops on its own. Drag it; `/ch lock` freezes it. Close hides it until `/ch on`.

| Command | What it does |
|---|---|
| `/ch` | Status |
| `/ch on` / `/ch off` | Show or hide |
| `/ch lock` | Toggle dragging (`/ch unlock` is the same toggle) |
| `/ch test` | Fake Basic Campfire with Fish Bowl + Camp Chair for 60s |
| `/ch test off` | Clear the fake camp |
| `/ch dump` | Print what it has logged |
| `/ch reset` | Default position and on |

`/camphelper` is the same slash.

## Slots

| Fire | Feature slots |
|---|---|
| Basic Campfire | 3 |
| Journeyman Campfire | 5 |
| Expert Campfire | 10 |

The fire itself is not a slot. A T2/T3 of the same profession replaces T1 and still counts as one. One object per player; camp features share a 1-hour cooldown.

If you have a placeable camp item in bags and the fire has room, those items are listed at the bottom.

## Limits

- English object names (plus localized `GetItemNameByID` when the client has them). Generic names like **Chair** and **Anvil** only log after the camp is already known.
- Nameplates are not on every prop. Mouse the missing objects once.
- Combat: it will not read secret unit names. The last snapshot stays until you leave.
- Not a tooltip addon and not a map-share addon. It does not place items for you.
