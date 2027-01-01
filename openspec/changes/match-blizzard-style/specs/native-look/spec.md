# Spec Delta

## ADDED Requirements

### Requirement: The game's words

Where the game's own hints, dialogs or unit frames have a word for the same thing, a DeckCentered button hint or unit state SHALL use it, in the client's language, such as Select, Back, Close, No, Dead and Offline. Where another spec quotes such a word, the game's word is meant. Where the client lacks it, DeckCentered's own word SHALL show.

#### Scenario: Another language
- **WHEN** the client runs in French and a footer offers closing
- **THEN** it reads as the game's own footers do, in French

#### Scenario: A dead member
- **WHEN** a party frame or party wheel shows a dead member in German
- **THEN** it says "Tot", as the game does

#### Scenario: The word is missing
- **WHEN** the client lacks the game's word
- **THEN** DeckCentered's word shows and no error is raised

## RENAMED Requirements

- FROM: `### Requirement: Only windows and dialogs glow`
- TO: `### Requirement: Only windows, dialogs and lists glow`

## MODIFIED Requirements

### Requirement: The window with the controller glows

While a window of a DeckCentered module has the controller, it SHALL show the glow the game draws around its focused windows, in the colour and opacity of the game's Gamepad settings, following a change at once. While a dialog of the window has the controller, the dialog SHALL glow instead. The glow SHALL go whenever the controller is given back.

#### Scenario: Open with the controller
- **WHEN** a window takes the controller
- **THEN** it glows in the chosen colour and opacity

#### Scenario: Setting changed while shown
- **WHEN** the player changes the glow's colour or opacity in the game's settings
- **THEN** the glow changes with it

#### Scenario: Controller given back
- **WHEN** the window closes, combat starts, a wheel, the controller list or a game menu opens, the controller is switched off or disconnected or the module's switch is turned off
- **THEN** the window keeps no glow

### Requirement: Only windows, dialogs and lists glow

A window of the game's layout `PortraitFrameTemplate` or `Dialog` SHALL glow with that layout's art, and a window naming no layout counts as a dialog. The open controller list SHALL glow as the game's menus do, in the same colour and opacity. The game's other layouts SHALL show none, its other portrait and dialog ones among them. Wheels SHALL show none, as the game's radial. Where the client lacks the glow's template or art, the window or list SHALL work without a glow and raise no error.

#### Scenario: Another frame
- **WHEN** a window of another layout takes the controller
- **THEN** it shows no glow

#### Scenario: No layout
- **WHEN** a window that names no layout takes the controller
- **THEN** it glows as a dialog

#### Scenario: A list
- **WHEN** the controller list opens, such as the addon list or History's filter
- **THEN** it glows as a game menu does, and the window behind it does not

#### Scenario: The list closes
- **WHEN** the list closes or gives way
- **THEN** its glow goes with it

#### Scenario: A wheel
- **WHEN** a wheel opens
- **THEN** it shows no glow

#### Scenario: The client cannot draw it
- **WHEN** the game's glow template or its art is missing
- **THEN** the window or list works with the controller without a glow and raises no error
