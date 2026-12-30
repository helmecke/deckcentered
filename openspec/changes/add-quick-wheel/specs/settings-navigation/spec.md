# Spec Delta

## MODIFIED Requirements

### Requirement: Native settings pages

DeckCentered SHALL have one entry in the AddOns list of the game's Settings panel. Its main page SHALL show only a short introduction. The core's Quick wheel options and each registered provider SHALL have their own subpage, named after the wheel or the provider, with its options in registration order.

#### Scenario: Core alone
- **WHEN** the player opens the DeckCentered entry and no other addon has registered
- **THEN** the page explains what DeckCentered is, and the only subpage is the Quick wheel's

#### Scenario: Several providers
- **WHEN** Party Frames and Tooltip have registered
- **THEN** each has its own subpage under DeckCentered containing only its own options

#### Scenario: Late registration
- **WHEN** a provider registers after the player has already opened Settings
- **THEN** its subpage becomes available without a reload
