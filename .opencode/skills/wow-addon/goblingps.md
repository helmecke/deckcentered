# GoblinGPS: the engine of step-by-step guides

A guide addon declares its steps; GoblinGPS draws a shared panel and arrow.
Install it through WowAddons and consult its installed source for the latest API.

## API shape

```lua
GoblinGPS.register({
  id = "stable-guide-id",
  icon = fileID or path,
  title = "Guide title",
  slash = { "/guide" },
  events = { "QUEST_TURNED_IN" },
  on_event = function(event, ...) end,
  state = function()
    return {
      progress = "1/2",
      rows = { { text = "Step text", state = "now" } },
      lines = { { text = "Helpful detail", kind = "detail" } },
      place = { map = uiMapID, x = 50, y = 50, label = "Place" },
      key = "step-1",
    }
  end,
})
```

`place.map` is a uiMapID and coordinates are percentages. Change `key` when
the current step changes. Return `nil` when the guide does not apply. Verify
all data and API calls against Forever before use; see the upstream guide at
https://wowaddons.gg/skills/wow-addon/goblingps.md for the complete API,
localization helpers, and example.
