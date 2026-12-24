local paths = legion.include("lib/paths.lua")

local function collect_metadata(node, state, parent_tag)
    if type(node) ~= "table" then
        return
    end
    local tag = type(node.tag) == "string" and node.tag:lower() or ""
    local text = type(node.text) == "string" and node.text or ""
    if text ~= "" then
        if tag == "contentid" and state.id == nil then
            state.id = text
        elseif tag == "title" or tag == "gametitle" then
            local locale = node.attrs and (node.attrs.locale or node.attrs.Locale) or ""
            if state.title == nil then
                state.title = text
            elseif locale == "en_US" or locale == "zh_CN" then
                state.title = text
            end
        elseif tag == "filepath" and (parent_tag == "executable" or parent_tag == "launcher") then
            state.executables[#state.executables + 1] = text
        end
    end
    if type(node.children) == "table" then
        for _, child in ipairs(node.children) do
            collect_metadata(child, state, tag)
        end
    end
end

local function scan_install(directory)
    local xml_path = paths.join(directory, "__Installer/installerdata.xml")
    local text = legion.read_text(xml_path)
    if text == nil then
        return false
    end
    local doc, err = legion.parse.xml(text)
    if type(doc) ~= "table" then
        legion.metadata_error(xml_path, err or "invalid EA manifest")
        return false
    end
    local state = { id = nil, title = nil, executables = {} }
    collect_metadata(doc, state, "")
    local title = (state.title and state.title ~= "") and state.title or paths.file_name(directory)
    if #state.executables == 0 then
        paths.offer_executables(directory, title, state.id)
    else
        local offered = 0
        for _, value in ipairs(state.executables) do
            local relative = value:gsub("^%[[Ii][Nn][Ss][Tt][Aa][Ll][Ll][Dd][Ii][Rr]%][/\\]*", "")
            local executable = paths.executable(directory, relative)
            if executable and legion.candidate(executable, title, state.id, { verified = true }) then
                offered = offered + 1
            end
        end
        if offered == 0 then
            paths.offer_executables(directory, title, state.id)
        end
    end
    return true
end

return {
    scan = function()
        for _, root in ipairs(legion.roots()) do
            if not scan_install(root) then
                for _, child in ipairs(legion.list_files(root)) do
                    if paths.child(child) then
                        scan_install(paths.join(root, child))
                    end
                end
            end
        end
    end,
}
