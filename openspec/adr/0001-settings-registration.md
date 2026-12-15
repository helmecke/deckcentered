# Register settings directly and keep data with the provider

An independent addon must be able to contribute settings without a core edit,
a required module lifecycle or a second copy of its preferences. It registers
directly through a versioned interface and owns its account-wide data and
behavior, so either addon can run alone.

## Prototype contract

`DeckCentered:RegisterSettings(spec)` accepts `version = 1`, a unique addon
`id`, a display `name` and a nonempty `settings` list. Each toggle has an
`id` unique within the addon, `type = "toggle"`, `category`, `label`,
`get()` returning a boolean and `set(boolean)` applying the change.
Reject incompatible, duplicate or invalid registrations as a whole with
`false, reason`; return `true` on success. A failing callback affects only
its row. Re-read the provider's value after changes and on reopening.

Use `OptionalDeps: DeckCentered` for normal load order. Register after the
provider's saved variables are ready, including when either addon loads late.
DeckClock is the acceptance example: test both load orders, each addon alone,
external changes and persistence across reloads. Keep the core free of
provider names. Version 1 remains experimental until verified in Forever.
