local M = {}
M.definitions = {
    unremarkable = { name = "Unremarkable", description = "No unusual strengths or weaknesses.", modifiers = {} },
    steadfast = { name = "Steadfast", description = "A disciplined fighter who is harder to wound.", modifiers = { defense = 1 } },
    hardy = { name = "Hardy", description = "Stubbornly resilient and difficult to bring down.", modifiers = { max_health = 3 } },
    aggressive = { name = "Aggressive", description = "Hits harder, but leaves openings in their defense.", modifiers = { power = 1, defense = -1 } },
    frail = { name = "Frail", description = "Physically delicate, but surprisingly forceful.", modifiers = { max_health = -3, power = 1 } },
    resolute = { name = "Resolute", description = "Keeps their footing when others would falter.", modifiers = { max_health = 2, defense = 1 } },
    cunning = { name = "Cunning", description = "Finds openings and turns them into stronger attacks.", modifiers = { power = 1, max_health = -1 } },
}
function M.get(trait_id) return M.definitions[trait_id] end
function M.list() return { "unremarkable", "steadfast", "hardy", "aggressive", "frail", "resolute", "cunning" } end
return M
