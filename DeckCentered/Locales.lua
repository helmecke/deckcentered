local _, ns = ...
local de = GetLocale() == "deDE"
ns.labels = {
    introduction = de and "DeckCentered verbessert die Controller-Bedienung und die Lesbarkeit auf kleinen "
        .. "Bildschirmen. Jedes installierte DeckCentered-Addon hat eine eigene Unterseite mit seinen Optionen."
        or "DeckCentered improves controller play and readability on small screens. "
        .. "Each installed DeckCentered addon has its own subpage with its options.",
    readFailed = de and "Diese Option konnte nicht gelesen werden und lässt sich nicht ändern."
        or "This option could not be read and cannot be changed.",
    settingsInCombat = de and "DeckCentered: Die Einstellungen sind erst nach dem Kampf verfügbar."
        or "DeckCentered: Settings are available after combat.",
    settingsUnavailable = de and "DeckCentered: Die Einstellungen sind in dieser Spielversion nicht verfügbar."
        or "DeckCentered: Settings are unavailable in this game version.",
    error = de and "Fehler" or "Error",
    anchor = de and "Anker" or "Anchor",
    x = de and "Horizontaler Randabstand" or "Horizontal inset",
    y = de and "Vertikaler Randabstand" or "Vertical inset",
    centeredAxis = de and "Zentriert" or "Centered",
    offsetX = de and "Horizontaler Versatz" or "Horizontal offset",
    offsetY = de and "Vertikaler Versatz" or "Vertical offset",
    resetPlacement = de and "Position zurücksetzen" or "Reset placement",
    wheelQuick = de and "Schnellrad" or "Quick wheel",
    wheelBinding = de and "DeckCentered: Schnellrad öffnen" or "DeckCentered: Open Quick wheel",
    wheelConsumables = de and "Verbrauchsgüter" or "Consumables",
    wheelQuestItems = de and "Questgegenstände" or "Quest items",
    wheelEquipment = de and "Ausrüstung" or "Equipment",
    wheelEquipmentSwitch = de and "Zeigt die Seite mit angelegten Gegenständen, die man benutzen kann."
        or "Shows the page of worn items with a use on the Quick wheel.",
    wheelNoEquipment = de and "DeckCentered: Nichts Angelegtes lässt sich benutzen."
        or "DeckCentered: Nothing you wear has a use.",
    wheelConsumablesSwitch = de and "Zeigt die Seite mit Verbrauchsgütern auf dem Schnellrad."
        or "Shows the consumables page on the Quick wheel.",
    wheelQuestItemsSwitch = de and "Zeigt die Seiten mit Questgegenständen auf dem Schnellrad."
        or "Shows the quest item pages on the Quick wheel.",
    wheelSounds = de and "Radklänge" or "Wheel sounds",
    wheelSoundsSwitch = de and "Spielt beim Öffnen, Schließen, Blättern und Zielen jedes DeckCentered-Rads "
        .. "die Klänge des Radialmenüs."
        or "Plays the radial menu's sounds when any DeckCentered wheel opens, closes, turns a page or aims.",
    wheelNoConsumables = de and "Keine Verbrauchsgüter" or "No consumables",
    wheelNoQuestItems = de and "Keine benutzbaren Questgegenstände" or "No usable quest items",
    wheelAddonWindows = de and "Addon-Fenster" or "Addon windows",
    wheelEmpty = de and "Keine Einträge" or "No entries",
    wheelDead = de and "Tot" or "Dead",
    -- The controller list's hints, where the game has no word.
    select = de and "Auswählen" or "Select",
    close = de and "Schließen" or "Close",
    wheelNothing = de and "Nichts anzuzeigen" or "Nothing to show",
    wheelNoWindows = de and "DeckCentered: Es sind keine Addon-Fenster registriert."
        or "DeckCentered: No addon windows are registered.",
    wheelPageOff = {
        consumables = de and "DeckCentered: Die Seite mit Verbrauchsgütern ist ausgeschaltet."
            or "DeckCentered: The consumables page is switched off.",
        quest = de and "DeckCentered: Die Seite mit Questgegenständen ist ausgeschaltet."
            or "DeckCentered: The quest item page is switched off.",
        equipment = de and "DeckCentered: Die Seite mit der Ausrüstung ist ausgeschaltet."
            or "DeckCentered: The equipment page is switched off.",
    },
    wheelNoController = de and "DeckCentered: Das Schnellrad benötigt einen Controller mit rechtem Stick."
        or "DeckCentered: The Quick wheel needs a controller with a right stick.",
    anchors = {
        TOPLEFT = de and "Oben links" or "Top left",
        TOP = de and "Oben mittig" or "Top center",
        TOPRIGHT = de and "Oben rechts" or "Top right",
        LEFT = de and "Links mittig" or "Middle left",
        CENTER = de and "Mitte" or "Center",
        RIGHT = de and "Rechts mittig" or "Middle right",
        BOTTOMLEFT = de and "Unten links" or "Bottom left",
        BOTTOM = de and "Unten mittig" or "Bottom center",
        BOTTOMRIGHT = de and "Unten rechts" or "Bottom right",
    },
}
