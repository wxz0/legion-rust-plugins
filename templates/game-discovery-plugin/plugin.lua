local function normalize_key(path)
    return path:gsub("\\", "/"):gsub("/+$", ""):lower()
end

local function read_dirs()
    local raw = legion.storage.get("dirs")
    if type(raw) ~= "table" then
        return {}
    end
    local items = {}
    for _, entry in ipairs(raw) do
        if type(entry) == "table" and type(entry.path) == "string" and entry.path ~= "" then
            items[#items + 1] = { path = entry.path, enabled = entry.enabled ~= false }
        end
    end
    return items
end

return {
    discover = function(provider_id)
        if provider_id ~= "custom_dir" then
            return
        end
        local configured = legion.storage.get("dirs")
        local roots = {}
        if type(configured) == "table" then
            for _, entry in ipairs(configured) do
                if type(entry) == "table" and entry.enabled ~= false
                    and type(entry.path) == "string" and legion.approve_root(entry.path) then
                    roots[#roots + 1] = entry.path
                end
            end
        else
            roots = legion.roots()
        end
        for _, root in ipairs(roots) do
            for _, name in ipairs(legion.list_files(root)) do
                if name:lower():sub(-4) == ".exe" then
                    legion.candidate(root .. "/" .. name, name:sub(1, -5))
                end
            end
        end
    end,

    render_ui = function(_state)
        return {
            id = "dirs",
            slot = "game_scheduler.discovery",
            title = "示例目录配置",
            icon = "game",
            controls = {
                {
                    kind = "directory_list",
                    id = "dirs",
                    label = "扫描目录",
                    items = read_dirs(),
                },
            },
        }
    end,

    on_ui_action = function(control_id, value)
        if control_id ~= "dirs" or type(value) ~= "table" or type(value.path) ~= "string" then
            return
        end
        local target = normalize_key(value.path)
        local dirs = read_dirs()
        if value.op == "add" then
            for _, item in ipairs(dirs) do
                if normalize_key(item.path) == target then
                    item.enabled = true
                    legion.storage.set("dirs", dirs)
                    return
                end
            end
            dirs[#dirs + 1] = { path = value.path, enabled = true }
            legion.storage.set("dirs", dirs)
        elseif value.op == "toggle" then
            for _, item in ipairs(dirs) do
                if normalize_key(item.path) == target then
                    item.enabled = value.enabled == true
                    legion.storage.set("dirs", dirs)
                    return
                end
            end
        elseif value.op == "remove" then
            local kept = {}
            for _, item in ipairs(dirs) do
                if normalize_key(item.path) ~= target then
                    kept[#kept + 1] = item
                end
            end
            legion.storage.set("dirs", kept)
        end
    end,
}
