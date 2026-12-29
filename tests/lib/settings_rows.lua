-- Finds and operates the registry's controls in module tests.
return function(ns)
    local rows = {}
    function rows.Find(label, provider)
        for _, entry in ipairs(ns.providers) do
            if not provider or entry.name == provider then
                for _, control in ipairs(entry.controls) do
                    if not label or control.label == label then return control end
                end
            end
        end
    end
    -- Flips a switch, picks a dropdown's next option, moves a slider one step
    -- up or presses a button.
    function rows.Activate(control)
        if control.kind == "button" then
            control.click()
        elseif control.kind == "toggle" then
            control.set(not control.get())
        elseif control.kind == "slider" then
            control.set(control.get() + 1)
        else
            local index = 0
            for i, option in ipairs(control.options) do
                if option.value == control.get() then index = i end
            end
            control.set(control.options[index % #control.options + 1].value)
        end
        return true
    end
    return rows
end
