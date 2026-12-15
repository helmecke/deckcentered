local _, ns = ...
local de = GetLocale() == "deDE"
ns.labels = {
    general = de and "Allgemein" or "General",
    display = de and "Anzeige" or "Display",
    extensions = de and "Erweiterungen" or "Extensions",
    empty = de and "Keine allgemeinen Einstellungen." or "No general settings.",
    select = de and " Auswählen" or " Select",
    close = de and " Schließen" or " Close",
    move = de and " Zeile" or " Row",
    source = de and "Quelle: " or "Source: ",
    on = de and "Ein" or "On",
    off = de and "Aus" or "Off",
    error = de and "Fehler" or "Error",
}
