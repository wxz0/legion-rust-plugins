local providers = {
    { id = "steam", label = "Steam", default_enabled = true, module = "lib/steam.lua" },
    { id = "epic", label = "Epic Games Store", default_enabled = true, module = "lib/epic.lua" },
    { id = "ea", label = "EA app", default_enabled = true, module = "lib/ea.lua" },
    { id = "ubisoft", label = "Ubisoft Connect", default_enabled = true, module = "lib/ubisoft.lua" },
    { id = "wegame", label = "WeGame", default_enabled = true, module = "lib/wegame.lua" },
    { id = "custom_dir", label = "自选目录", default_enabled = false, module = "lib/custom_dir.lua" },
}

local by_id = {}
for _, provider in ipairs(providers) do
    by_id[provider.id] = provider
end

local function provider_key(id)
    return "provider_" .. id
end

local function is_provider_enabled(provider)
    local stored = legion.storage.get(provider_key(provider.id))
    if stored == nil then
        return provider.default_enabled
    end
    return stored == true
end

local function normalize_key(path)
    return path:gsub("\\", "/"):gsub("/+$", ""):lower()
end

local function read_custom_dirs()
    local raw = legion.storage.get("custom_dirs")
    if type(raw) ~= "table" then
        return {}
    end
    local items = {}
    for _, entry in ipairs(raw) do
        if type(entry) == "table" and type(entry.path) == "string" and entry.path ~= "" then
            items[#items + 1] = {
                path = entry.path,
                enabled = entry.enabled ~= false,
            }
        end
    end
    return items
end

return {
    discover = function(provider_id)
        local provider = by_id[provider_id]
        if not provider or not is_provider_enabled(provider) then
            return
        end
        legion.include(provider.module).scan()
    end,

    render_ui = function(_state)
        local controls = {}
        for _, provider in ipairs(providers) do
            controls[#controls + 1] = {
                kind = "toggle",
                id = "source_" .. provider.id,
                label = provider.label,
                value = is_provider_enabled(provider),
            }
        end
        controls[#controls + 1] = {
            kind = "directory_list",
            id = "custom_dirs",
            label = "自选游戏目录",
            description = "选择本地游戏目录后将自动获得只读扫描授权",
            items = read_custom_dirs(),
        }
        return {
            id = "scanner-config",
            slot = "game_scheduler.discovery",
            title = "游戏库扫描来源",
            summary = "管理参与游戏自动识别的平台与自选目录",
            icon = "game",
            controls = controls,
        }
    end,

    on_ui_action = function(control_id, value, _state, _view_id)
        local source_id = control_id:match("^source_(.+)$")
        if source_id and by_id[source_id] then
            legion.storage.set(provider_key(source_id), value == true)
            return
        end
        if control_id == "custom_dirs" and type(value) == "table" and type(value.path) == "string" then
            local target = normalize_key(value.path)
            if target == "" then
                return
            end
            local dirs = read_custom_dirs()
            if value.op == "add" then
                for _, item in ipairs(dirs) do
                    if normalize_key(item.path) == target then
                        item.enabled = true
                        legion.storage.set("custom_dirs", dirs)
                        legion.storage.set(provider_key("custom_dir"), true)
                        return
                    end
                end
                if #dirs < 24 then
                    dirs[#dirs + 1] = { path = value.path, enabled = true }
                    legion.storage.set("custom_dirs", dirs)
                    legion.storage.set(provider_key("custom_dir"), true)
                end
            elseif value.op == "toggle" then
                for _, item in ipairs(dirs) do
                    if normalize_key(item.path) == target then
                        item.enabled = value.enabled == true
                        legion.storage.set("custom_dirs", dirs)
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
                legion.storage.set("custom_dirs", kept)
            end
        end
    end,
}
