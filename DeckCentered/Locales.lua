local _, ns = ...
local de = GetLocale() == "deDE"
ns.labels = {
    general = de and "Allgemein" or "General",
    display = de and "Anzeige" or "Display",
    extensions = de and "Erweiterungen" or "Extensions",
    menuDoubleTap = de and "Doppeltippen auf Menü öffnet Einstellungen" or "Double-tap Menu to open settings",
    nativeWheelSettings = de and "Einstellungszugriff im Spielrad" or "Settings shortcut in gamepad wheel",
    select = de and " Auswählen" or " Select",
    close = de and " Schließen" or " Close",
    move = de and " Zeile" or " Row",
    source = de and "Quelle: " or "Source: ",
    on = de and "Ein" or "On",
    off = de and "Aus" or "Off",
    error = de and "Fehler" or "Error",
    anchor = de and "Anker" or "Anchor",
    x = de and "Horizontaler Randabstand" or "Horizontal inset",
    y = de and "Vertikaler Randabstand" or "Vertical inset",
    centeredAxis = de and "Zentriert" or "Centered",
    resetPlacement = de and "Position zurücksetzen" or "Reset placement",
    openWindow = de and "DeckCentered öffnen" or "Open DeckCentered",
    openFailed = de and "DeckCentered: Das Fenster konnte nicht geöffnet werden. Versuche es mit /dc erneut; "
        .. "melde bei wiederholtem Auftreten: "
        or "DeckCentered: could not open its window. Retry with /dc; if it repeats, report: ",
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
