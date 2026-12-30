## MODIFIED Requirements

### Requirement: One wheel at a time

DeckCentered SHALL keep at most one shared wheel open. Opening a different wheel SHALL cancel the open one without activating its selection. Opening Blizzard's wheel SHALL also cancel it.

#### Scenario: Open another DeckCentered wheel
- **WHEN** the player presses the launcher of a different wheel while one is open, in or out of combat
- **THEN** the open wheel is cancelled and the requested wheel opens with no aim, on the page its launcher names, else on its start page, which is the first page except on the Quick wheel

#### Scenario: The other wheel is not eligible
- **WHEN** a request for a different wheel is rejected while one is open
- **THEN** the open wheel stays open

#### Scenario: Open Blizzard's wheel outside combat
- **WHEN** the player presses Menu while a shared wheel is open outside combat
- **THEN** Blizzard's wheel opens and the shared wheel closes without a pick
