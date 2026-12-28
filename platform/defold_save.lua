local M = {}
function M.save(key, value) return sys.save(key, value) end
function M.load(key) return sys.load(key) end
function M.save_backup(key, value) return sys.save(key, value) end
function M.load_backup(key) return sys.load(key) end
return M
