-- Thin asynchronous HTTP/JSON adapter for the local party server.
-- No game rules or profile mutations belong in this module.
local M = {}

M.BASE_URL = "http://127.0.0.1:8765"

local function base_url()
    if html5 and type(html5.run) == "function" then
        local ok, origin = pcall(html5.run, "window.location.origin")
        if ok and type(origin) == "string" and origin ~= "" and origin ~= "null" then return origin end
    end
    return M.BASE_URL
end

local function decode(response)
    if type(response) ~= "string" or response == "" then
        return { ok = false, error = "No response from the loopback server." }
    end
    local ok, value = pcall(json.decode, response)
    if not ok or type(value) ~= "table" then
        return { ok = false, error = "The loopback server returned invalid JSON." }
    end
    return value
end

function M.request(owner, path, method, body, callback)
    assert(type(path) == "string" and path:sub(1, 1) == "/", "API path must begin with /")
    assert(type(method) == "string", "HTTP method required")
    assert(type(callback) == "function", "request callback required")
    local headers = { ["Content-Type"] = "application/json", ["Cache-Control"] = "no-cache" }
    local data = body and json.encode(body) or ""
    http.request(base_url() .. path, method, function(_, _, result)
        local payload = decode(result.response)
        if result.status < 200 or result.status >= 300 then
            payload.ok = false
            payload.error = payload.error or result.error or ("HTTP " .. tostring(result.status))
        end
        callback(owner, payload, result.status, result)
    end, headers, body and data or nil, { timeout = 4 })
end

function M.query(value)
    return (tostring(value or ""):gsub("([^%w%-_%.~])", function(character)
        return string.format("%%%02X", string.byte(character))
    end))
end

return M
