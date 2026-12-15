# Organize settings by purpose and let DeckCentered render them

Players should find a setting without knowing which addon supplied it.
Group declarative rows under shared right-side category tabs instead of adding
a tab per addon. Keep General, show Display for `display` and use Extensions
for unknown categories. Only create additional tabs with content.

The host owns layout, focus, source attribution and contextual prompts so that
extensions do not have to implement controller navigation. From `/dc`, verify
tab changes, toggling, closing and return to normal input. Keep mouse access,
respect the player's mappings and suspend input during combat or interruptions.
The passive clock never takes focus. Opening `/dc` itself by controller is
outside this first test.
