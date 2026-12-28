package.path = "./?.lua;./?/init.lua;" .. package.path
local simulation = require "scripts.combat_balance"
local report = simulation.run()
assert(report.total == 135, "unexpected balance scenario count")
assert(report.wins > 0 and report.deaths > 0, "fixture must cover both survival and death")
assert(report.max_actions <= 20, "combat exceeded bounded action count")
for _, class_id in ipairs({ "knight", "rogue", "cleric" }) do
    local result = assert(report.by_class[class_id])
    assert(result.total == 45, "each class must cover the full scenario matrix")
end
assert(#report.rows == report.total)
print(simulation.format_summary(report))
print("All deterministic combat balance fixtures passed.")
