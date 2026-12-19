local function mode_label(mode)
    if mode == "quiet" then
        return "安静模式"
    elseif mode == "performance" then
        return "野兽模式"
    elseif mode == "balanced" then
        return "均衡模式"
    end
    return "未知"
end

local function clamp_percent(value)
    if type(value) ~= "number" then
        return 0
    end
    if value < 0 then
        return 0
    elseif value > 100 then
        return 100
    end
    return math.floor(value + 0.5)
end

return {
    render_ui = function(state)
        local current_mode = state.performance_mode or "balanced"
        local conservation = state.battery_conservation == true
        local note = legion.storage.get("profile_note") or ""
        local temp_target = legion.storage.get("temp_target") or 80
        local battery = state.battery_percent
        local battery_value = clamp_percent(battery)
        local battery_detail = battery ~= nil and (tostring(battery_value) .. "%") or "未读取"

        return {
            {
                id = "main",
                slot = "sidebar",
                title = "快捷控制",
                summary = "SDK v3 声明式 UI 与私有存储示例",
                icon = "sliders",
                controls = {
                    {
                        kind = "badge",
                        id = "status",
                        label = "当前：" .. mode_label(current_mode),
                        tone = "accent",
                    },
                    {
                        kind = "progress",
                        id = "battery_meter",
                        label = "电池电量",
                        detail = battery_detail,
                        value = battery_value,
                        tone = battery_value <= 20 and "warning" or "positive",
                    },
                    {
                        kind = "select",
                        id = "performance_mode",
                        label = "性能模式",
                        value = current_mode,
                        options = {
                            { value = "quiet", label = "安静" },
                            { value = "balanced", label = "均衡" },
                            { value = "performance", label = "野兽" },
                        },
                    },
                    {
                        kind = "toggle",
                        id = "conservation",
                        label = "电池养护",
                        value = conservation,
                    },
                    {
                        kind = "slider",
                        id = "temp_target",
                        label = "提醒温度阈值",
                        min = 60,
                        max = 95,
                        step = 5,
                        value = temp_target,
                        unit = "°C",
                    },
                    {
                        kind = "input",
                        id = "profile_note",
                        label = "场景备注",
                        placeholder = "例如：夜间办公 / 外接屏幕",
                        value = note,
                        max_len = 64,
                    },
                    {
                        kind = "text",
                        id = "saved_summary",
                        label = "当前配置",
                        text = (note ~= "" and (note .. " · ") or "") .. tostring(temp_target) .. "°C",
                    },
                    {
                        kind = "button",
                        id = "one_click_quiet",
                        label = "一键安静并养护",
                        confirm = "确认切换至安静模式并开启电池养护？",
                    },
                },
            },
            {
                id = "summary",
                slot = "dashboard",
                title = "快捷控制",
                icon = "sliders",
                controls = {
                    {
                        kind = "toggle",
                        id = "dash_conservation",
                        label = "电池养护",
                        value = conservation,
                    },
                    {
                        kind = "button",
                        id = "dash_quiet",
                        label = "切换安静模式",
                    },
                },
            },
            {
                id = "automation_hint",
                slot = "automation",
                title = "快捷控制偏好",
                summary = "展示 automation 槽位与私有配置重置",
                icon = "spark",
                controls = {
                    {
                        kind = "badge",
                        id = "auto_mode",
                        label = "模式：" .. mode_label(current_mode),
                        tone = "neutral",
                    },
                    {
                        kind = "button",
                        id = "reset_prefs",
                        label = "重置插件偏好",
                        danger = true,
                        confirm = "确认清除本插件保存的备注与温度阈值？",
                    },
                },
            },
        }
    end,

    on_ui_action = function(control_id, value, _state, _view_id)
        if control_id == "conservation" or control_id == "dash_conservation" then
            legion.set_conservation(value == true)
        elseif control_id == "performance_mode" then
            legion.set_performance(value)
        elseif control_id == "temp_target" and type(value) == "number" then
            legion.storage.set("temp_target", value)
        elseif control_id == "profile_note" and type(value) == "string" then
            legion.storage.set("profile_note", value)
        elseif control_id == "one_click_quiet" then
            legion.set_performance("quiet")
            legion.set_conservation(true)
        elseif control_id == "dash_quiet" then
            legion.set_performance("quiet")
        elseif control_id == "reset_prefs" then
            legion.storage.delete("profile_note")
            legion.storage.delete("temp_target")
        end
    end,
}
