local classes = require "game.domain.classes"
local profiles = require "game.services.profile"
local traits = require "game.domain.traits"
local hub = require "game.services.hub"
local quirks = require "game.domain.quirks"
local town = require "game.domain.town"
local M = {}
local MAX_ROSTER_SIZE = 8
local RECRUITMENT_COST = 50
local TRAIT_POOLS = {
    knight = { "steadfast", "hardy", "aggressive" },
    rogue = { "aggressive", "frail", "cunning" },
    cleric = { "resolute", "hardy", "steadfast" },
}
local NAMES = {
    knight = { "Mara", "Tomas", "Vera", "Dain" },
    rogue = { "Oren", "Sera", "Kest", "Nera" },
    cleric = { "Ilya", "Lena", "Edda", "Silas" },
}
local function generate(profile)
    profile.recruitment_cycle = (profile.recruitment_cycle or 0) + 1
    profile.recruitment_candidates = {}
    for _, class_id in ipairs(classes.list()) do
        local names = assert(NAMES[class_id], "candidate names missing for class")
        local index = ((profile.recruitment_cycle - 1) % #names) + 1
        local trait_pool = assert(TRAIT_POOLS[class_id], "candidate traits missing for class")
        local trait_id = trait_pool[((profile.recruitment_cycle - 1) % #trait_pool) + 1]
        table.insert(profile.recruitment_candidates, {
            id = "candidate-" .. tostring(profile.recruitment_cycle) .. "-" .. class_id,
            name = names[index], class_id = class_id, trait_id = trait_id,
            quirk_id = quirks.for_recruitment(class_id, profile.recruitment_cycle),
        })
    end
end
function M.get_candidates(profile)
    if profiles.roster_count(profile) >= town.capacity(profile.town_rank or "F", (profile.facilities or {}).town_hall or 0) then return {} end
    if type(profile.recruitment_candidates) ~= "table" then profile.recruitment_candidates = {} end
    if #profile.recruitment_candidates == 0 then generate(profile) end
    local cost = profiles.roster_count(profile) == 0 and 0 or math.max(1, math.floor(RECRUITMENT_COST * (1 - hub.recruitment_discount(profile))))
    local result = {}
    for _, candidate in ipairs(profile.recruitment_candidates) do
        local trait = assert(traits.get(candidate.trait_id), "candidate trait definition missing")
        table.insert(result, { id = candidate.id, name = candidate.name, class_id = candidate.class_id,
            trait_id = candidate.trait_id, trait_name = trait.name, trait_description = trait.description,
            quirk_id = candidate.quirk_id or "homesick", cost = cost })
    end
    return result
end
function M.recruit_candidate(profile, candidate_id)
    assert(profiles.roster_count(profile) < town.capacity(profile.town_rank or "F", (profile.facilities or {}).town_hall or 0), "roster is full")
    local index, candidate
    for i, entry in ipairs(profile.recruitment_candidates or {}) do
        if entry.id == candidate_id then index, candidate = i, entry; break end
    end
    assert(candidate, "recruitment candidate is no longer available")
    local cost = profiles.roster_count(profile) == 0 and 0 or math.max(1, math.floor(RECRUITMENT_COST * (1 - hub.recruitment_discount(profile))))
    assert(profile.gold >= cost, "not enough gold to recruit this adventurer")
    local entry = profiles.recruit(profile, candidate.name, candidate.class_id, candidate.trait_id, candidate.quirk_id or "homesick")
    profile.gold = profile.gold - cost
    table.remove(profile.recruitment_candidates, index)
    return entry, cost
end
M.MAX_ROSTER_SIZE = MAX_ROSTER_SIZE
M.RECRUITMENT_COST = RECRUITMENT_COST
return M
