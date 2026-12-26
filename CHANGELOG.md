# Changelog

## Unreleased

### MINOR 3

- An error in one addon's `onEdit` or `onLayout` no longer keeps the other addons from hearing about it.

### MINOR 2

- `GetSpot` answers before the first `Use` too.
- `onLayout` waits for the first `Use`: Edit Mode may have its layout already when you call `New`.

### MINOR 1

- Moves an addon's frame with ElvUI's movers, EllesmereUI's Unlock Mode, BlizzMove or, through LibEditMode, the
  game's Edit Mode: the first the player has, or the one they choose.
- A frame with several shapes keeps a place for each.
