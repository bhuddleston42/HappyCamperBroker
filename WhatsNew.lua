-- Generated from CHANGELOG.md by tools/release-notes.cjs --write.
local addon, ns = ...
local notes = {
    {"version", "1.1.1"},
    {"heading", "New"},
    {"item", "Open What's New in settings to read recent changes in game."},
    {"version", "1.1.0"},
    {"item", "Save named profiles for warning time and quiet mode. Share future changes or copy settings once."},
}
function ns.ShowWhatsNew()
    LibStub("StewardProfiles-1.0"):ShowNews(addon, "Happy Camper Broker", notes)
end
