local _, ns = ...
local de = GetLocale() == "deDE"
ns.labels = {
    general = de and "Allgemein" or "General",
    display = de and "Anzeige" or "Display",
    extensions = de and "Erweiterungen" or "Extensions",
    menuDoubleTap = de and "Doppeltippen auf Menü öffnet Einstellungen" or "Double-tap Menu to open settings",
    select = de and " Auswählen" or " Select",
    close = de and " Schließen" or " Close",
    move = de and " Zeile" or " Row",
    source = de and "Quelle: " or "Source: ",
    on = de and "Ein" or "On",
    off = de and "Aus" or "Off",
    error = de and "Fehler" or "Error",
}
