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
    wheelCustom = de and "Benutzerdefiniert" or "Custom",
    wheelBinding = de and "DeckCentered: Benutzerrad öffnen" or "DeckCentered: Open Custom wheel",
    wheelAddonWindows = de and "Addon-Fenster" or "Addon windows",
    wheelEmpty = de and "Keine Einträge" or "No entries",
    wheelDead = de and "Tot" or "Dead",
    wheelNoWindows = de and "Keine Addon-Fenster registriert" or "No addon windows are registered",
    wheelNoController = de and "DeckCentered: Das Benutzerrad benötigt einen Controller mit rechtem Stick."
        or "DeckCentered: The Custom wheel needs a controller with a right stick.",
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
