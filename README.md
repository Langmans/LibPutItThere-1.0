# LibPutItThere-1.0

[![CI](https://github.com/Langmans/LibPutItThere-1.0/actions/workflows/ci.yml/badge.svg)](https://github.com/Langmans/LibPutItThere-1.0/actions/workflows/ci.yml)
![Coverage](https://img.shields.io/badge/coverage-100%25-brightgreen)
![WoW: Forever](https://img.shields.io/badge/WoW-Forever%20%2816001%29-c79c6e)
![WoW: Classic Era](https://img.shields.io/badge/WoW-Classic%20Era%20%2811509%29-c79c6e)
[![License: MIT](https://img.shields.io/badge/license-MIT-yellow)](https://github.com/Langmans/LibPutItThere-1.0/blob/main/LICENSE)

Lets the player move an addon's frame with **whatever they already move the rest with**, for addons that put a
bar, a window or a tracker on the screen.

> [!NOTE]
> **Inspiration:** Soakbar. With ElvUI on I wanted to move it with ElvUI's own movers and not with Edit Mode, and
> so for every addon I make.

| The player has | The frame is moved with |
|---|---|
| ElvUI | a mover of its own among ElvUI's (`/moveui`), kept in the ElvUI profile |
| EllesmereUI | a mover in its Unlock Mode |
| [BlizzMove](https://github.com/Kiatra/BlizzMove) | dragging, once you start it with `Toggle`: the rest of the time the mouse goes through |
| none of these | the game's Edit Mode, if [LibEditMode](https://github.com/p3lim-wow/LibEditMode) is there |

The first one there is wins, unless the player chose another. The library needs none of them, and embeds none: an
addon that wants Edit Mode brings LibEditMode along itself.

## Using it

```lua
local LibPutItThere = LibStub("LibPutItThere-1.0")

-- At PLAYER_LOGIN or later.
local place = LibPutItThere:New({
    frame = MyBar,
    key = "MyAddonMover", -- a global name of your own, for the mover
    addon = "MyAddon", -- your folder
    title = "My bar", -- what the player sees on the mover
    default = { point = "CENTER", x = 0, y = -200 },
    way = db.profile.mover, -- the player's choice, or nil
    get = function(spot)
        return db.profile.places[spot]
    end,
    set = function(spot, where)
        db.profile.places[spot] = where
    end,
    onEdit = function(on)
        MyBar:ShowExample(on)
    end,
})
place:Use()
```

- Put `ElvUI`, `EllesmereUI` and `BlizzMove` in your `.toc`'s `OptionalDeps`, so they load first.
- `spot` is an Edit Mode layout's name, or a name for the other way. ElvUI keeps its places itself.
- Changing `way` takes a reload: LibEditMode does not let go of a frame.
- All addons share one copy of the library, so its path in an error names the addon that brought that copy. Read on
  to the first line of an addon's own code. An error in one addon's `onEdit` or `onLayout` does not stop the others.

| Call | Does |
|---|---|
| `place:Use(variant, default)` | puts the frame in its place; again after a change of scale, profile or default. A frame with several shapes gives each a `variant` with a place of its own |
| `place:Toggle()` | starts or ends the moving, for a button in your options; false in Edit Mode, which only the player opens |
| `place:CanToggle()` | whether that button makes sense |
| `place.way` | `"elvui"`, `"ellesmere"`, `"blizzmove"`, `"editmode"`, or nil |
| `LibPutItThere:GetWays()` | the ways this player has, best first, to choose from; `LibPutItThere.names` has their names |

More options of `New`: `ways` (the only ones to use), `settings` (for LibEditMode's dialog), `onMoved`,
`onLayout`, and `hang` with `width` and `height` for a frame that you hang from its holder yourself.

## Embedding

In `.pkgmeta`:

```yaml
externals:
  Libs/LibPutItThere-1.0:
    url: https://github.com/Langmans/LibPutItThere-1.0.git
    tag: 3
```

and include `Libs\LibPutItThere-1.0\lib.xml` after LibStub. The `.toc` also lets it
load on its own, from the AddOns folder.

## Versions

The major version is in the name: a change that breaks the API becomes
`LibPutItThere-2.0`. Within it, `MINOR` (in `LibPutItThere-1.0.lua`) goes up by one
with every new feature, and a release's tag is the MINOR it ships; CI fails on
another.

## Development

busted and luacov on Lua 5.1, StyLua, WoW Lua LS, all through
`lua tests/check.lua` (`tests\setup-lua.ps1` builds the tools on Windows). Line
and type coverage are held at 100%.

## License

MIT, see [LICENSE](https://github.com/Langmans/LibPutItThere-1.0/blob/main/LICENSE).
