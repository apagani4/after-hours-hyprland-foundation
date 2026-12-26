-- Small owner-only content files for local After Hours widgets.
-- Widget placement stays exclusively in Noctalia Settings.
local store = {}
local directory = noctalia.pluginDataDir()

function store.path(name)
  if type(directory) ~= "string" or type(name) ~= "string"
      or not name:match("^[%w_%-]+%.json$") then return nil end
  return directory .. "/" .. name
end

function store.load(name, fallback)
  local path = store.path(name)
  if not path then return fallback end
  local data = noctalia.readFile(path)
  if type(data) ~= "string" or #data > 32768 then return fallback end
  local decoded = noctalia.json.decode(data)
  return type(decoded) == "table" and decoded or fallback
end

function store.save(name, value)
  local path = store.path(name)
  if not path then return false end
  local encoded = noctalia.json.encode(value)
  if type(encoded) ~= "string" or #encoded > 32768 then return false end
  local pending = path .. ".new"
  if not noctalia.writeFile(pending, encoded) then return false end
  return noctalia.renameFile(pending, path) == true
end

return store
