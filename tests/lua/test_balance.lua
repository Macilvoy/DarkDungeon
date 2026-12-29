package.path = "./?.lua;./?/init.lua;" .. package.path
local simulation = require "scripts.combat_balance"
local report = simulation.run()
assert(report.total == 810, "unexpected balance scenario count")
assert(report.wins > 0 and report.deaths > 0, "fixture must cover both survival and death")
assert(report.max_actions <= 40, "combat exceeded bounded action count")
assert(report.defends > 0, "balance strategy must exercise the guard action")
for _, row in ipairs(report.rows) do assert(row.ability_used == true, "every scenario must exercise its class ability") end
assert(report.defends > 0, "balance strategy must exercise the guard action")
for _, class_id in ipairs({ "knight", "rogue", "cleric" }) do
    local result = assert(report.by_class[class_id])
    assert(result.total == 270, "each class must cover both encounter matrices")
end
assert(report.by_encounter.crypt.total == 270 and report.by_encounter.ossuary.total == 270 and report.by_encounter.cells.total == 270)
assert(#report.rows == report.total)
print(simulation.format_summary(report))
print("All deterministic combat balance fixtures passed.")
