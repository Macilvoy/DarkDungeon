local M = {}
M.definitions = {
    catacombs = {
        name = "The Catacombs",
        start_room = "entrance",
        exit_room = "sanctum",
        objectives = {
            silence_grave_watcher = {
                name = "Silence the Grave Watcher",
                type = "defeat_enemy",
                enemy_id = "grave_watcher",
                reward = { gold = 25 },
            },
        },
        rooms = {
            entrance = { name = "Buried Gate", connections = { "crypt" }, discovery = "A cracked memorial names the dead." },
            crypt = {
                name = "Flooded Crypt",
                connections = { "entrance", "sanctum" },
                doors = { sanctum = { locked = true, key_id = "crypt_key", consume_key = true } },
                enemy = { id = "grave_watcher", name = "Grave Watcher", health = 18, power = 5, defense = 1 },
                loot = { bandage = 1, crypt_key = 1 },
            },
            sanctum = { name = "Silent Sanctum", connections = { "crypt" }, exit = true, loot = { rusty_sword = 1 } },
        },
    },
}
function M.get(id) return M.definitions[id] end
return M
