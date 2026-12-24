local paths = legion.include("lib/paths.lua")

local function scan_item(item_path)
    local text = legion.read_text(item_path)
    if text == nil then
        return
    end
    local data, err = legion.parse.json(text)
    if type(data) ~= "table" then
        legion.metadata_error(item_path, err or "invalid Epic manifest")
        return
    end
    if data.bIsIncompleteInstall == true or data.bIsApplication == false then
        return
    end
    local directory = data.InstallLocation
    local launch = data.LaunchExecutable
    if type(directory) ~= "string" or directory == "" or type(launch) ~= "string" or launch == "" then
        return
    end
    local executable = paths.executable(directory, launch)
    if executable and legion.approve_root(directory) then
        local title = (type(data.DisplayName) == "string" and data.DisplayName ~= "")
            and data.DisplayName or paths.file_name(directory)
        local id = type(data.AppName) == "string" and data.AppName ~= "" and data.AppName or nil
        legion.candidate(executable, title, id, { verified = true })
    end
end

return {
    scan = function()
        for _, root in ipairs(legion.roots()) do
            for _, name in ipairs(legion.list_files(root)) do
                if paths.child(name) and name:lower():sub(-5) == ".item" then
                    scan_item(paths.join(root, name))
                end
            end
        end
    end,
}
