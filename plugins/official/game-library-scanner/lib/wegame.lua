local paths = legion.include("lib/paths.lua")

local wegame = {}

local ignored_dirs = {
    wegame = true,
    tgp = true,
    rail_files = true,
    rail_user_data = true,
    download = true,
    downloads = true,
    temp = true,
    cache = true,
    logs = true,
    config = true,
    components = true,
    plugins = true,
    pallas = true,
    tcls = true,
}

local function normalize_key(path)
    return path:gsub("\\", "/"):gsub("/+$", ""):lower()
end

local function is_ignored_exe(name)
    local lower = name:lower()
    return lower:match("^unins") or lower:match("^setup") or lower:match("^vc_redist")
        or lower:match("^crash") or lower:match("^unitycrash") or lower:match("^easyanticheat")
        or lower:match("^rail_") or lower:match("^wegame") or lower:match("^tgp")
        or lower:match("^tenprotect") or lower:match("^sguard") or lower:match("^ace")
        or lower:match("^bugreport") or lower:match("^cross") or lower:match("launcher%.exe$")
        or lower:match("installer%.exe$") or lower:match("updater%.exe$")
end

local function offer_wegame_executables(root, title, id)
    local offered = 0
    local function scan_dir(directory)
        for _, name in ipairs(legion.list_files(directory)) do
            if paths.child(name) and name:lower():sub(-4) == ".exe" and not is_ignored_exe(name) then
                if legion.candidate(paths.join(directory, name), title, id) then
                    offered = offered + 1
                    if offered >= 8 then
                        return true
                    end
                end
            end
        end
        return false
    end

    local folders = { "", "bin", "bin/x64", "bin/Win64", "Binaries/Win64", "Game", "Game/Binaries/Win64" }
    for _, folder in ipairs(folders) do
        local directory = folder == "" and root or paths.join(root, folder)
        if scan_dir(directory) then
            return
        end
    end

    if offered > 0 then
        return
    end

    -- Fallback for Unreal Engine games laid out as <GameDir>/<Project>/Binaries/Win64/*.exe
    local checked = 0
    for _, child in ipairs(legion.list_files(root)) do
        local lower = child:lower()
        if paths.child(child) and not ignored_dirs[lower] and not lower:find(".", 1, true) then
            checked = checked + 1
            if checked > 12 then
                break
            end
            local sub = paths.join(root, child)
            if scan_dir(paths.join(sub, "Binaries/Win64")) or scan_dir(paths.join(sub, "bin/Win64")) then
                return
            end
        end
    end
end

local function stringify_id(value)
    if type(value) == "string" and value ~= "" then
        return value
    end
    if type(value) == "number" then
        return tostring(math.floor(value))
    end
    return nil
end

local function read_identify(directory)
    local candidates = {
        paths.join(directory, "rail_files/rail_game_identify.json"),
        paths.join(directory, "rail_game_identify.json"),
    }
    for _, identify_path in ipairs(candidates) do
        local text = legion.read_text(identify_path)
        if text ~= nil then
            local data, err = legion.parse.json(text)
            if type(data) ~= "table" then
                legion.metadata_error(identify_path, err or "invalid WeGame identify JSON")
                return nil, true
            end
            local id = stringify_id(data.game_id or data.gameId or data.app_id or data.id)
            local title = nil
            for _, field in ipairs({ "display_name", "friendly_name", "game_name", "name" }) do
                local val = data[field]
                if type(val) == "string" and val ~= "" then
                    title = val
                    break
                end
            end
            local exe = nil
            for _, field in ipairs({ "exe", "executable", "launch_exe", "start_exe" }) do
                local val = data[field]
                if type(val) == "string" and val ~= "" then
                    exe = val
                    break
                end
            end
            return { id = id, title = title, exe = exe }, true
        end
    end
    return nil, false
end

local function parse_folder_identity(folder_name)
    local title, id = folder_name:match("^(.-)%s*%((%d+)%)$")
    if title and id then
        title = title:gsub("^%s+", ""):gsub("%s+$", "")
        return title ~= "" and title or folder_name, id
    end
    return folder_name, nil
end

local function scan_game_dir(directory, hint_title, hint_id, hint_exes, seen_dirs)
    local key = normalize_key(directory)
    if key == "" or seen_dirs[key] then
        return false
    end

    local meta, has_identify = read_identify(directory)
    local folder_title, folder_id = parse_folder_identity(paths.file_name(directory))
    if not has_identify and folder_id == nil and hint_id == nil and (not hint_exes or #hint_exes == 0) then
        return false
    end

    seen_dirs[key] = true
    local title = (meta and meta.title) or hint_title or folder_title
    if type(title) ~= "string" or title == "" then
        title = paths.file_name(directory)
    end
    local id = (meta and meta.id) or folder_id or hint_id

    local offered = false
    if hint_exes then
        for _, raw in ipairs(hint_exes) do
            local executable = paths.executable(directory, raw)
            if executable and legion.candidate(executable, title, id, { verified = true }) then
                offered = true
            end
        end
    end
    if not offered and meta and meta.exe then
        local executable = paths.executable(directory, meta.exe)
        if executable and legion.candidate(executable, title, id, { verified = true }) then
            offered = true
        end
    end
    if not offered then
        offer_wegame_executables(directory, title, id)
    end
    return true
end

function wegame.scan()
    local seen_dirs = {}

    -- 1. Registered Rail / WeGame game entries under HKCU\Software\Rail
    local rail_entries = legion.registry.enum_subkeys(
        "HKCU",
        "Software\\Rail",
        { "InstallPath", "setup", "setup_x64", "ExePath", "Name", "DisplayName" }
    )
    for _, entry in ipairs(rail_entries) do
        local values = entry.values or {}
        local directory = values.InstallPath
        if type(directory) == "string" and directory ~= "" and legion.approve_root(directory) then
            local hint_title = (type(values.DisplayName) == "string" and values.DisplayName ~= "")
                and values.DisplayName
                or ((type(values.Name) == "string" and values.Name ~= "") and values.Name or nil)
            local hint_exes = {}
            for _, field in ipairs({ "setup_x64", "setup", "ExePath" }) do
                if type(values[field]) == "string" and values[field] ~= "" then
                    hint_exes[#hint_exes + 1] = values[field]
                end
            end
            scan_game_dir(directory, hint_title, entry.name, hint_exes, seen_dirs)
        end
    end

    -- 2. Library roots from registry + approved well-known / user roots
    local roots, seen_roots = {}, {}
    local function add_root(path)
        if type(path) ~= "string" or path == "" then
            return
        end
        local key = normalize_key(path)
        if not seen_roots[key] then
            seen_roots[key] = true
            roots[#roots + 1] = path
        end
    end

    local reg_queries = {
        { "HKCU", "Software\\Tencent\\WeGame", "GameInstallPath", nil },
        { "HKCU", "Software\\Tencent\\WeGame", "InstallPath", nil },
        { "HKCU", "Software\\Tencent\\WeGame", "app_path", nil },
        { "HKCU", "Software\\Tencent\\WeGame", "Path", nil },
        { "HKLM", "SOFTWARE\\Tencent\\WeGame", "InstallPath", "both" },
        { "HKLM", "SOFTWARE\\Tencent\\WeGame", "app_path", "both" },
        { "HKLM", "SOFTWARE\\Tencent\\WeGame", "Path", "both" },
        { "HKCU", "Software\\Tencent\\TGP", "InstallPath", nil },
        { "HKCU", "Software\\Tencent\\TGP", "app_path", nil },
    }
    for _, q in ipairs(reg_queries) do
        local value = legion.registry.read_string(q[1], q[2], q[3], q[4])
        if type(value) == "string" and value ~= "" and legion.approve_root(value) then
            add_root(value)
        end
    end
    for _, root in ipairs(legion.roots()) do
        add_root(root)
    end

    table.sort(roots)
    for _, root in ipairs(roots) do
        if not scan_game_dir(root, nil, nil, nil, seen_dirs) then
            local containers = {
                paths.join(root, "rail_apps"),
                paths.join(root, "apps"),
                root,
            }
            for _, container in ipairs(containers) do
                for _, child in ipairs(legion.list_files(container)) do
                    local lower = child:lower()
                    if paths.child(child) and not ignored_dirs[lower] then
                        scan_game_dir(paths.join(container, child), nil, nil, nil, seen_dirs)
                    end
                end
            end
        end
    end
end

return wegame
