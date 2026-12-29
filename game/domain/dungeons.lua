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
            recover_iron_sword = {
                name = "Recover the Iron Sword",
                type = "collect_item",
                item_id = "iron_sword",
                count = 1,
                reward = { gold = 10 },
            },
            discover_ossuary = {
                name = "Explore the Bone Ossuary",
                type = "discover_room",
                room_id = "ossuary",
                reward = { gold = 10 },
            },
            seal_reliquary = {
                name = "Seal the Whispering Reliquary",
                type = "interact",
                room_id = "sanctum",
                interaction_id = "seal_reliquary",
                reward = { gold = 15 },
            },
        },
        rooms = {
            entrance = {
                name = "Buried Gate",
                connections = { "crypt", "ossuary" },
                discovery = "A cracked memorial names the dead. Scratches lead toward a side chamber.",
            },
            crypt = {
                name = "Flooded Crypt",
                connections = { "entrance", "ossuary", "sanctum" },
                doors = { sanctum = { locked = true, key_id = "crypt_key", consume_key = true } },
                enemy = { id = "grave_watcher", name = "Grave Watcher", health = 18, power = 5, defense = 1, intent_sequence = { "heavy_strike", "strike" } },
                loot = { bandage = 1, crypt_key = 1 },
            },
            ossuary = {
                name = "Bone Ossuary",
                connections = { "entrance", "crypt" },
                discovery = "The bones are stacked too neatly. Something has been feeding here.",
                enemy = { id = "bone_archer", name = "Bone Archer", health = 14, power = 7, defense = 0, intent_sequence = { "aimed_shot", "strike", "brace", "poison_shot" } },
                hazard = {
                    id = "collapsing_bone_shelf", name = "Collapsing Bone Shelf",
                    warning = "The stacked bones lean over a cracked floor. One careless step could bring the shelf down.",
                    damage = 4,
                },
                loot = { iron_sword = 1 },
            },
            sanctum = {
                name = "Silent Sanctum", connections = { "crypt" }, exit = true,
                interactions = {
                    seal_reliquary = {
                        name = "Whispering Reliquary",
                        description = "A reliquary hums behind a cracked silver seal. Pressing the seal closes the whispering vessel.",
                    },
                },
                loot = { rusty_sword = 1 },
            },
        },
    },
}
function M.get(id) return M.definitions[id] end
return M
