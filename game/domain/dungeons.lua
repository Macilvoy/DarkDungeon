local M = {}
M.definitions = {
    catacombs = {
        name = "The Catacombs",
        start_room = "entrance",
        exit_room = "sanctum",
        rooms = {
            entrance = { name = "Buried Gate", connections = { "crypt" }, discovery = "A cracked memorial names the dead." },
            crypt = { name = "Flooded Crypt", connections = { "entrance", "sanctum" }, enemy = { id = "grave_watcher", name = "Grave Watcher", health = 18, power = 5, defense = 1 }, loot = { bandage = 1 } },
            sanctum = { name = "Silent Sanctum", connections = { "crypt" }, exit = true, loot = { rusty_sword = 1 } },
        },
    },
}
function M.get(id) return M.definitions[id] end
return M
