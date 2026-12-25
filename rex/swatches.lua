-- A Rex Lua block. Each instance owns its own RGB values and selection.
local channels = { "Red", "Green", "Blue" }
local defaults = { 199, 175, 252 }
local style = rex.tui.style
local ink = style { fg = "#f4efff", bold = true }
local tints = {
    style { fg = "#ff899a" },
    style { fg = "#8bdfb4" },
    style { fg = "#97baff" },
}
local muted = style { fg = "#b7adc9" }

local function rgb(state)
    return state.rgb or defaults
end

local function hex(values)
    return string.format("#%02X%02X%02X", values[1], values[2], values[3])
end

local function change(self, event)
    local key, state = event.key, self.state
    local row = state.row or 1
    if key == "q" then
        self:close()
        return
    elseif key == "r" then
        state.rgb, state.row = nil, 1
    elseif key == "down" or key == "j" or key == "tab" then
        state.row = row % 3 + 1
    elseif key == "up" or key == "k" then
        state.row = (row + 1) % 3 + 1
    else
        local delta = ({ left = -1, right = 1, h = -1, l = 1, pageup = 16, pagedown = -16 })[key]
        if not delta and key ~= "home" and key ~= "end" then return end
        local old = rgb(state)
        local next_rgb = { old[1], old[2], old[3] }
        local value = old[row] + (delta or 0)
        if key == "home" then value = 0 end
        if key == "end" then value = 255 end
        next_rgb[row] = math.max(0, math.min(255, value))
        state.rgb = next_rgb
    end
    self:set_title("Swatches  " .. hex(rgb(state)))
end

local function draw(self, frame)
    local values = rgb(self.state)
    local color = hex(values)
    local row = self.state.row or 1
    if frame.width < 32 or frame.height < 12 then
        frame:print(1, 1, ink(color))
        if frame.height > 1 then frame:print(1, 2, channels[row] .. " " .. values[row]) end
        return
    end
    local width = math.min(58, frame.width - 4)
    local height = frame.height >= 20 and 6 or 2
    local step = frame.height >= 20 and 2 or 1
    local x = math.floor((frame.width - width) / 2) + 1
    local y = math.floor((frame.height - height - step * 3 - 4) / 2) + 1
    frame:print(x, y, ink("Swatches"))
    frame:print(x + width - 7, y, ink(color))
    local paint = style { bg = color }
    for line = 1, height do
        frame:print(x, y + 1 + line, paint(string.rep(" ", width)))
    end
    local bars = width - 13
    for i, name in ipairs(channels) do
        local tint = tints[i]
        local line = y + height + 3 + (i - 1) * step
        local n = math.floor(values[i] * bars / 255 + 0.5)
        local label = string.format("%s %-5s", i == row and ">" or " ", name)
        frame:print(x, line, (i == row and ink or muted)(label))
        frame:print(x + 8, line, tint(string.rep("━", n)), muted(string.rep("─", bars - n)))
        frame:print(x + width - 3, line, ink(string.format("%3d", values[i])))
    end
    local help = width >= 56 and "↑↓ channel   ←→ adjust   PgUp/Dn ±16   R reset   Q close"
        or "↑↓ select  ←→ edit  R reset"
    frame:print(x, y + height + 3 + step * 3, muted(help))
end

rex.block_type {
    name = "org.blood.swatches",
    title = "Swatches",
    description = "Mix a color using the arrow keys and read its hex value.",
    key = change,
    draw = draw,
}
