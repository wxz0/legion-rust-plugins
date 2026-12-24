local paths = legion.include("lib/paths.lua")

return {
    scan = function()
        local entries = legion.registry.enum_subkeys(
            "HKLM",
            "SOFTWARE\\Ubisoft\\Launcher\\Installs",
            { "InstallDir", "Executable" },
            "both"
        )
        for _, entry in ipairs(entries) do
            local values = entry.values or {}
            local directory = values.InstallDir
            if type(directory) == "string" and directory ~= "" and legion.approve_root(directory) then
                local title = paths.file_name(directory)
                local raw_exe = values.Executable
                local executable = type(raw_exe) == "string" and raw_exe ~= ""
                    and paths.executable(directory, raw_exe) or nil
                if executable then
                    legion.candidate(executable, title, entry.name, { verified = true })
                elseif type(raw_exe) ~= "string" or raw_exe == "" then
                    paths.offer_executables(directory, title, entry.name)
                end
            end
        end
    end,
}
