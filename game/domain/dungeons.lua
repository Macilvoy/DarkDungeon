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
            silence_cell_warden = {
                name = "Defeat the Cell Warden",
                type = "defeat_enemy",
                enemy_id = "cell_warden",
                reward = { gold = 10 },
            },
            rescue_prisoner = {
                name = "Free the Prisoner",
                type = "rescue",
                room_id = "cells",
                interaction_id = "free_prisoner",
                reward = { gold = 20 },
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
                connections = { "crypt", "ossuary", "cells" },
                forward_connections = { "crypt", "ossuary" },
                discovery = "A cracked memorial names the dead. Scratches lead toward a side chamber.",
            },
            crypt = {
                name = "Flooded Crypt",
                connections = { "entrance", "ossuary", "sanctum", "cells" },
                forward_connections = { "cells", "sanctum" },
                doors = { sanctum = { locked = true, key_id = "crypt_key", consume_key = true } },
                enemy = { id = "grave_watcher", name = "Grave Watcher", health = 18, power = 5, defense = 1, intent_sequence = { "heavy_strike", "strike" } },
                loot = { bandage = 1, crypt_key = 1 },
            },
            cells = {
                name = "Forgotten Cells",
                connections = { "crypt", "sanctum" },
                forward_connections = { "sanctum" },
                discovery = "A chained prisoner is barely conscious behind a rusted gate.",
                enemy = { id = "cell_warden", name = "Cell Warden", health = 16, power = 5, defense = 1, intent_sequence = { "strike", "brace", "sapping_blow" } },
                loot = { bandage = 1 },
                interactions = {
                    free_prisoner = {
                        name = "Prisoner in the Dark",
                        description = "The prisoner is weak but alive. Breaking the rusted lock frees them from the cell.",
                    },
                },
            },
            ossuary = {
                name = "Bone Ossuary",
                connections = { "entrance", "crypt" },
                forward_connections = { "crypt" },
                discovery = "The bones are stacked too neatly. Something has been feeding here.",
                enemy = { id = "bone_archer", name = "Bone Archer", health = 14, power = 7, defense = 0, intent_sequence = { "aimed_shot", "strike", "brace", "poison_shot", "sapping_blow" } },
                hazard = {
                    id = "collapsing_bone_shelf", name = "Collapsing Bone Shelf",
                    warning = "The stacked bones lean over a cracked floor. One careless step could bring the shelf down and crush an arm.",
                    damage = 4, injury = "lost_arm",
                },
                loot = { iron_sword = 1 },
            },
            sanctum = {
                name = "Silent Sanctum", connections = { "crypt" }, forward_connections = {}, exit = true,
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
    drowned_chapel = {
        name = "The Drowned Chapel",
        start_room = "entry",
        exit_room = "sanctuary",
        objectives = {
            discover_choir = { name = "Explore the Flooded Choir", type = "discover_room", room_id = "choir", reward = { gold = 10 } },
            defeat_bell_keeper = { name = "Defeat the Bell Keeper", type = "defeat_enemy", enemy_id = "bell_keeper", reward = { gold = 15 } },
            defeat_drowned_prior = { name = "Defeat the Drowned Prior", type = "defeat_enemy", enemy_id = "drowned_prior", reward = { gold = 40 } },
            silence_chapel_bell = { name = "Silence the Chapel Bell", type = "interact", room_id = "sanctuary", interaction_id = "silence_bell", reward = { gold = 20 } },
        },
        rooms = {
            entry = {
                name = "Flooded Narthex", connections = { "choir" }, forward_connections = { "choir" },
                discovery = "Cold water covers the chapel floor. A bell tolls somewhere below.",
                hazard = { id = "poison_needle_latch", name = "Poison Needle Latch", warning = "A thin metal pin glints inside the chapel door latch. The dark residue can infect anyone it pierces.", damage = 2, injury = "infection", status = { id = "poison", damage = 1, turns = 3 } },
                loot = { bandage = 1 },
            },
            choir = {
                name = "Sunken Choir", connections = { "entry", "sanctuary" }, forward_connections = { "sanctuary" },
                discovery = "The choir stalls are broken. A bell keeper blocks the passage to the sanctuary.",
                enemy = { id = "bell_keeper", name = "Bell Keeper", health = 14, power = 6, defense = 1, intent_sequence = { "strike", "brace", "sapping_blow" } },
                loot = { antidote = 1 },
            },
            sanctuary = {
                name = "Drowned Sanctuary", connections = { "choir" }, forward_connections = {}, exit = true,
                enemy = { id = "drowned_prior", name = "Drowned Prior", health = 24, power = 8, defense = 2, intent_sequence = { "heavy_strike", "brace", "poison_shot", "sapping_blow" } },
                interactions = { silence_bell = { name = "The Drowned Bell", description = "The great bell rings beneath the water. Its chain can be cut to end the tolling." } },
                loot = { rusty_sword = 1 },
            },
        },
    },
}
function M.get(id) return M.definitions[id] end
return M
