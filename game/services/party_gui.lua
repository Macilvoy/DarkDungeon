-- Presentation-only local party screens. Callers supply the existing GUI helpers.
local M = {}
local transport = require "game.services.loopback_party"
local battle_art = require "main.battle_art"
local join_code = ""
local join_mode = false
local POLL_SECONDS = 0.65

local function center(ui, y, text, color, scale)
    ui.label(360, y, text, color, scale or 0.68, gui.PIVOT_CENTER, 0.1, 650)
end

local function button(ui, y, title, command, tint)
    ui.button(360, y, 520, 72, title, command, tint)
end

local function commit_party_outcome(owner, snapshot)
    local outcome = snapshot and snapshot.outcome
    if not outcome or type(outcome.player_results) ~= "table" then return end
    owner.party_committed = owner.party_committed or {}
    owner.party_commit_pending = owner.party_commit_pending or {}
    for _, record in ipairs(outcome.player_results) do
        if record.party_id == owner.party_id and record.player_id == owner.party_player_id
            and record.character_id == owner.party_character_id then
            local operation_id = tostring(record.operation_id or "")
            if operation_id ~= "" and not owner.party_committed[operation_id] and not owner.party_commit_pending[operation_id] then
                owner.party_commit_pending[operation_id] = true
                msg.post("#bootstrap", "party_commit_result", { data = json.encode(record) })
            end
        end
    end
end

local function title(ui, text, subtitle)
    center(ui, 1080, text, ui.C.ivory, 0.92)
    center(ui, 1034, subtitle, ui.C.muted, 0.52)
end

local function entry(ui)
    title(ui, "GATHER THE COMPANY", "Loopback party play · 1–4 local browser clients")
    if not join_mode then
        button(ui, 846, "INVITE", "party:create_invite")
        button(ui, 752, "JOIN", "party:open_join")
        button(ui, 658, "CANCEL", "party:cancel", ui.C.panel_alt)
    else
        center(ui, 904, "JOIN BY INVITE CODE", ui.C.gold, 0.66)
        ui.box(360, 834, 300, 64, ui.C.panel, 0.02)
        center(ui, 834, join_code == "" and "_ _ _ _ _" or join_code, ui.C.ivory, 0.82)
        local digits = {"1","2","3","4","5","6","7","8","9","0"}
        for index, digit in ipairs(digits) do
            local row = math.floor((index - 1) / 5)
            local column = (index - 1) % 5
            ui.button(160 + column * 100, 732 - row * 84, 82, 66, digit, "party:digit:" .. digit, ui.C.panel_alt)
        end
        ui.button(260, 544, 180, 66, "CLEAR", "party:clear_code", ui.C.panel_alt)
        ui.button(460, 544, 180, 66, "BACKSPACE", "party:backspace", ui.C.panel_alt)
        button(ui, 454, "JOIN PARTY", "party:join", ui.C.green)
        button(ui, 360, "CANCEL  /  BACK", "party:cancel_join", ui.C.panel_alt)
    end
end

local function roster(ui, snapshot)
    center(ui, 946, "PARTY ROSTER", ui.C.gold, 0.72)
    for index, player in ipairs(snapshot.players or {}) do
        local y = 884 - (index - 1) * 58
        local state = player.alive == false and "FALLEN" or (player.ready and "READY" or "WAITING")
        local leader = player.id == snapshot.leader_id and " · HOST" or ""
        local health = player.health and ("  /  HP " .. tostring(player.health)) or ""
        center(ui, y, player.name .. "  /  " .. player.character_id .. "  /  " .. state .. health .. leader, player.alive == false and ui.C.danger or ui.C.text, 0.56)
    end
end

local function lobby(ui, snapshot)
    title(ui, "PARTY " .. tostring(snapshot.code), "Share this code with friends · " .. tostring(#(snapshot.players or {})) .. " / 4 players")
    roster(ui, snapshot)
    if snapshot.phase == "matchmaking" then
        center(ui, 590, "Searching for a party · up to five minutes", ui.C.gold, 0.66)
        button(ui, 492, "CANCEL SEARCH", "party:leave", ui.C.red)
    elseif snapshot.phase == "forming" then
        center(ui, 600, "Invite party · host starts when everyone is here", ui.C.muted, 0.60)
        if snapshot.is_leader then button(ui, 490, "START 30 SECOND READY CHECK", "party:start_ready") end
        button(ui, 398, "CANCEL / LEAVE", "party:leave", ui.C.red)
    elseif snapshot.phase == "ready_check" then
        center(ui, 604, "READY CHECK · " .. tostring(snapshot.ready_seconds or 0) .. " SECONDS", ui.C.gold, 0.66)
        button(ui, 492, "READY", "party:ready", ui.C.green)
        button(ui, 398, "LEAVE PARTY", "party:leave", ui.C.red)
    elseif snapshot.phase == "voting" then
        center(ui, 604, "VOTE FOR THE EXPEDITION", ui.C.gold, 0.66)
        for index, dungeon_id in ipairs(snapshot.dungeon_options or {}) do
            local y = 510 - (index - 1) * 92
            local votes = 0
            for _, selected in pairs(snapshot.votes or {}) do if selected == dungeon_id then votes = votes + 1 end end
            button(ui, y, string.upper(dungeon_id:gsub("_", " ")) .. "  ·  " .. votes .. " VOTES", "party:vote:" .. dungeon_id)
        end
    end
end

local function expedition(self, ui, snapshot)
    if snapshot.combat then
        local active_class = "knight"
        for _, participant in ipairs(snapshot.players or {}) do
            if participant.id == snapshot.active_player_id then active_class = participant.class_id or active_class; break end
        end
        battle_art.draw(self, active_class, snapshot.dungeon_id == "drowned_chapel" and "sanctuary" or "crypt", 194, 565, 505, 644)
        center(ui, 1110, "THE SHARED DESCENT  /  " .. tostring(snapshot.tile_index or 0) .. " / " .. tostring(snapshot.tile_count or 0), ui.C.ivory, 0.64)
    else
        title(ui, snapshot.phase == "complete" and "EXPEDITION COMPLETE" or "THE SHARED DESCENT",
            string.upper(tostring(snapshot.dungeon_id or "CHOOSING DESTINATION"):gsub("_", " ")) .. " ? " .. tostring(snapshot.tile_index or 0) .. " / " .. tostring(snapshot.tile_count or 0))
        roster(ui, snapshot)
    end
    local tile = snapshot.tile or {}
    if not snapshot.combat then
        center(ui, 634, string.upper(tile.name or "UNKNOWN TILE"), ui.C.gold, 0.86)
        center(ui, 582, tile.event or "", ui.C.text, 0.60)
    end
    if snapshot.active_player_id then
        center(ui, 526, "TURN · " .. tostring(snapshot.active_player_id == snapshot.viewer_id and "YOUR ACTION" or "WAITING FOR PARTY MEMBER"), ui.C.ivory, 0.58)
    end
    if snapshot.phase == "complete" or snapshot.phase == "failed" or snapshot.phase == "retreated" then
        local result = snapshot.outcome or {}
        center(ui, 468, string.upper(tostring(result.result or snapshot.phase)), ui.C.gold, 0.76)
        center(ui, 420, "LOOT " .. tostring(result.loot or 0) .. "  /  GATE " .. string.upper(tostring(result.gate_id or "NONE")), ui.C.text, 0.60)
        if snapshot.viewer_alive == false then center(ui, 365, "YOUR ADVENTURER FELL · SPECTATING", ui.C.danger, 0.60) end
        local pending = next(self.party_commit_pending or {}) ~= nil
        if pending then center(ui, 325, "SAVING YOUR ADVENTURER'S RESULT...", ui.C.gold, 0.54)
        else button(ui, 290, "RETURN TO REFUGE", "party:leave") end
    elseif snapshot.viewer_alive == false then
        center(ui, 470, "YOUR ADVENTURER FELL", ui.C.danger, 0.72)
        center(ui, 424, "You are spectating the shared expedition.", ui.C.text, 0.58)
        button(ui, 330, "LEAVE PARTY", "party:leave", ui.C.panel_alt)
    elseif snapshot.combat then
        center(ui, 468, snapshot.combat.enemy .. " · HP " .. snapshot.combat.enemy_hp, ui.C.danger, 0.68)
        center(ui, 428, "INTENT · " .. snapshot.combat.intent, ui.C.gold, 0.56)
        button(ui, 346, "ATTACK", "party:attack", ui.C.red)
        button(ui, 260, "CLASS ABILITY", "party:ability")
        button(ui, 174, "GUARD", "party:guard", ui.C.panel_alt)
    elseif snapshot.decision == "passage" then
        ui.box(360, 388, 610, 188, ui.C.panel, 0.01)
        center(ui, 466, "CHOOSE A PASSAGE", ui.C.gold, 0.66)
        ui.button(220, 350, 210, 72, "LEFT", "party:decision:left")
        ui.button(500, 350, 210, 72, "RIGHT", "party:decision:right")
    elseif snapshot.decision == "loot" then
        ui.box(360, 388, 610, 188, ui.C.panel, 0.01)
        center(ui, 466, "OPEN THE COFFER?", ui.C.gold, 0.66)
        ui.button(220, 350, 210, 72, "TAKE LOOT", "party:decision:take", ui.C.green)
        ui.button(500, 350, 210, 72, "LEAVE IT", "party:decision:leave", ui.C.panel_alt)
    elseif snapshot.phase == "complete" then
        center(ui, 450, "EXTRACTED · " .. tostring((snapshot.outcome or {}).loot or 0) .. " LOOT TOKENS", ui.C.gold, 0.68)
        button(ui, 350, "RETURN TO REFUGE", "party:leave")
    elseif tile.kind == "exit" then
        local gate = snapshot.exit_gate or { id = "normal", label = "Clear Route", available = true, reward = 0 }
        center(ui, 460, string.upper(gate.id) .. " EXIT GATE", ui.C.gold, 0.70)
        center(ui, 420, tostring(gate.label or "Clear Route") .. "  /  +" .. tostring(gate.reward or 0) .. " G", ui.C.text, 0.54)
        if gate.available then button(ui, 330, "EXTRACT THE PARTY", "party:extract", ui.C.green)
        else center(ui, 330, "GATE SEALED · COMPLETE THE REQUIRED OBJECTIVE", ui.C.danger, 0.48) end
    else
        button(ui, 350, "ADVANCE · NEXT DELVER", "party:advance")
        button(ui, 260, "RETREAT BETWEEN ENCOUNTERS", "party:retreat", ui.C.panel_alt)
    end
    center(ui, 112, table.concat(snapshot.log or {}, "  ·  "), ui.C.muted, 0.40)
    button(ui, 62, "LEAVE / SPECTATE", "party:leave", ui.C.panel_alt)
end

function M.render(self, snapshot, mode, ui)
    if not self.party_id and self.snapshot and self.snapshot.party_binding_id and self.snapshot.party_binding_id ~= "" then
        self.party_id = self.snapshot.party_binding_id
        self.party_player_id = self.snapshot.party_binding_player_id
        self.party_character_id = self.snapshot.party_binding_character_id
        self.party_snapshot = nil
        self.party_request_pending = false
    end
    local scene = ui.box(360, 650, 720, 1280, ui.C.bg, -0.8)
    gui.set_texture(scene, "passages")
    gui.play_flipbook(scene, snapshot and snapshot.dungeon_id == "drowned_chapel" and "drowned_chapel" or "catacombs")
    local tile_index = snapshot and snapshot.tile_index or nil
    if tile_index ~= nil and tile_index ~= self.party_seen_tile then
        self.party_seen_tile = tile_index
        local pulse = ui.box(360, 650, 720, 1280, vmath.vector4(0.74, 0.55, 0.28, 0.20), 0.02)
        gui.animate(pulse, "color.w", 0, gui.EASING_OUTQUAD, 0.34)
    end
    local combat_round = snapshot and snapshot.combat and snapshot.combat.round or nil
    if combat_round and combat_round ~= self.party_seen_round then
        self.party_seen_round = combat_round
        local pulse = ui.box(360, 590, 620, 270, vmath.vector4(0.56, 0.07, 0.06, 0.24), 0.03)
        gui.animate(pulse, "color.w", 0, gui.EASING_OUTQUAD, 0.24)
    end
    if not snapshot then
        entry(ui)
    elseif snapshot.phase == "forming" or snapshot.phase == "matchmaking" or snapshot.phase == "ready_check" or snapshot.phase == "voting" then
        lobby(ui, snapshot)
    else
        expedition(self, ui, snapshot)
    end
end

function M.get_join_code()
    return join_code
end

function M.handle_command(self, command, snapshot, mode, ui)
    local function report(text)
        if ui and type(ui.refresh) == "function" then ui.refresh(text) end
    end
    local digit = command:match("^party:digit:(%d)$")
    if digit and #join_code < 5 then join_code = join_code .. digit; report("Invite code: " .. join_code); return true end
    if command == "party:clear_code" then join_code = ""; report("Invite code cleared."); return true end
    if command == "party:backspace" then join_code = join_code:sub(1, -2); report("Invite code: " .. join_code); return true end
    if command == "party:open_join" then join_mode = true; report("Enter the host's five digit code."); return true end
    if command == "party:cancel_join" then join_mode = false; report("Join cancelled."); return true end
    if command == "party:cancel" then self.screen = "refuge"; report("Party setup cancelled."); return true end
    if command:sub(1, 6) ~= "party:" then return false end
    if self.party_request_pending then return true end
    local character_id = snapshot and snapshot.selected_id or ""
    local character = character_id ~= "" and snapshot.characters and snapshot.characters[character_id]
    local max_health = tonumber(character and character.max_health) or 20
    local health = tonumber(character and character.health) or max_health
    local class_id = tostring(character and character.class_id or "knight"):lower()
    local function identify()
        if not self.party_player_id then
            math.randomseed(os.time() + math.floor((os.clock() or 0) * 1000))
            self.party_player_id = "local-" .. tostring(os.time()) .. "-" .. tostring(math.random(100000, 999999))
            self.party_character_id = character_id
        end
        local character_name = character_id ~= "" and snapshot.characters and snapshot.characters[character_id]
        return self.party_player_id, (character_name and character_name.name) or "Delver", character_id ~= "" and character_id or "local"
    end
    local player_id, player_name, character_id = identify()
    local path, method, body
    if command == "party:create_invite" or command == "party:create_random" then
        if character_id == "" then report("Select an adventurer from the roster first."); return true end
        path, method = "/api/party", "POST"
        body = { mode = command == "party:create_random" and "random" or "invite",
            player_id = player_id, name = player_name, character_id = character_id, class_id = class_id, health = health, max_health = max_health }
    elseif command == "party:join" then
        if character_id == "" then report("Select an adventurer from the roster first."); return true end
        if #join_code ~= 5 then report("Enter the five digit invite code first."); return true end
        path, method = "/api/join", "POST"
        body = { code = join_code, player_id = player_id, name = player_name, character_id = character_id, class_id = class_id, health = health, max_health = max_health }
    else
        local action = command:match("^party:([%w_]+)")
        if command:match("^party:vote:") then
            action = "vote"
            body = { dungeon_id = command:sub(12) }
        elseif command:match("^party:decision:") then
            action = "decision"
            body = { choice = command:sub(16) }
        elseif command == "party:ready" then
            body = { ready = true }
        else
            body = {}
        end
        local allowed = { start_ready = true, ready = true, vote = true, advance = true,
            decision = true, attack = true, guard = true, ability = true, extract = true, retreat = true, leave = true }
        if not allowed[action] then return true end
        if not self.party_id then report("Create or join a party first."); return true end
        body.party_id, body.player_id, body.action = self.party_id, player_id, action
        path, method = "/api/action", "POST"
    end
    self.party_request_pending = true
    transport.request(self, path, method, body, function(owner, response)
        owner.party_request_pending = false
        if response.ok and response.party then
            owner.party_snapshot = response.party
            owner.party_id = response.party.id
            owner.party_code = response.party.code
            commit_party_outcome(owner, response.party)
            if command == "party:create_invite" or command == "party:create_random" or command == "party:join" then
                msg.post("#bootstrap", "party_bind", {
                    party_id = response.party.id, player_id = owner.party_player_id,
                    character_id = owner.party_character_id or "local",
                })
                if command == "party:join" then join_mode = false; join_code = "" end
            end
            if command == "party:leave" or response.party.phase == "closed" then
                local has_dead_result = false
                for _, record in ipairs((response.party.outcome or {}).player_results or {}) do
                    if record.player_id == player_id and record.outcome == "dead" then has_dead_result = true end
                end
                if not owner.party_commit_saved and not has_dead_result then
                    msg.post("#bootstrap", "party_unbind", { party_id = response.party.id, player_id = player_id })
                end
                owner.party_snapshot = nil
                owner.party_id = nil
                owner.party_code = nil
                owner.party_player_id = nil
                owner.party_character_id = nil
                owner.party_commit_saved = nil
                owner.screen = "refuge"
            end
            if response.party.phase == "complete" then
                report("The party extracted. The shared result is ready for review.")
            else
                report("Party updated: " .. tostring(response.party.phase) .. ".")
            end
        else
            report("Party request failed: " .. tostring(response.error or "server error"))
        end
    end)
    report("Contacting loopback party server...")
    return true
end

function M.update(self, dt, ui)
    if not self.party_id or self.party_request_pending then return end
    self.party_poll_elapsed = (self.party_poll_elapsed or 0) + (dt or 0)
    if self.party_poll_elapsed < POLL_SECONDS then return end
    self.party_poll_elapsed = 0
    self.party_request_pending = true
    local requested_party_id = self.party_id
    local requested_player_id = self.party_player_id
    local path = "/api/state?party_id=" .. transport.query(requested_party_id)
        .. "&player_id=" .. transport.query(requested_player_id)
    transport.request(self, path, "GET", nil, function(owner, response)
        if owner.party_id ~= requested_party_id or owner.party_player_id ~= requested_player_id then return end
        owner.party_request_pending = false
        if response.ok and response.party then
            owner.party_snapshot = response.party
            owner.party_id = response.party.id
            owner.party_code = response.party.code
            commit_party_outcome(owner, response.party)
            if type(ui.refresh) == "function" then ui.refresh(nil) end
        elseif response.error then
            if response.error == "ready_expired" and response.party_id == requested_party_id then
                msg.post("#bootstrap", "party_unbind", {party_id=requested_party_id, player_id=requested_player_id})
                owner.party_id, owner.party_code, owner.party_snapshot = nil, nil, nil
                owner.party_player_id, owner.party_character_id = nil, nil
                owner.screen = "refuge"
                if type(ui.refresh) == "function" then ui.refresh("Ready check expired.") end
                return
            elseif response.error == "party_not_found" and owner.party_id == requested_party_id and owner.party_player_id == requested_player_id then
                msg.post("#bootstrap", "party_recover", { party_id = requested_party_id, player_id = requested_player_id, reason = "party_not_found" })
                owner.party_id, owner.party_code, owner.party_snapshot = nil, nil, nil
                owner.party_player_id, owner.party_character_id = nil, nil
            end
            if type(ui.refresh) == "function" then ui.refresh("Party connection: " .. tostring(response.error)) end
        end
    end)
end

function M.on_message(self, message_id, message, ui)
    if message_id ~= hash("party_commit_ack") then return false end
    local operation_id = message.operation_id or ""
    self.party_commit_pending = self.party_commit_pending or {}
    self.party_committed = self.party_committed or {}
    self.party_commit_pending[operation_id] = nil
    if message.ok then
        self.party_committed[operation_id] = true
        self.party_commit_saved = true
    end
    if ui and type(ui.refresh) == "function" then ui.refresh(message.feedback or (message.ok and "Party result saved." or "Party result save failed; will retry.")) end
    return true
end

return M
