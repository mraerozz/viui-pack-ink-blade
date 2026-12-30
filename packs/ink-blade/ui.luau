-- Ink & Blade v0.2.9 — Unified self-contained dark ink-wash & torn xuan-paper UI pack.
-- Shares one canonical 16:9 shell across Transition, Pause (instant 0 ms Game tab),
-- Game drawer, Settings, PengVIn Mods, Help, Save/Load, Alert, and Photo Studio.

local INK_DARK = { 0.071, 0.078, 0.094, 1.0 }
local INK_TEXT = { 0.925, 0.914, 0.882, 1.0 }
local INK_MUTED = { 0.640, 0.632, 0.608, 1.0 }
local INK_HEADER = { 0.549, 0.580, 0.635, 1.0 }
local INK_VERMILION = { 0.722, 0.176, 0.169, 1.0 }
local WHITE = { 1.0, 1.0, 1.0, 1.0 }
local HAIRLINE = { 1.0, 1.0, 1.0, 0.10 }

local pause_tab = "command"
local pause_scroll_by_tab = { command = 0.0, game = 0.0 }
local last_pause_t = -10.0

local settings_state = { scroll = 0.0, dragging_id = nil, last_tab = nil, selected_id = nil, last_ctrl = "On Foot", first_tab = 1 }
local pengvin_state  = { scroll = 0.0, dragging_id = nil, last_tab = nil, selected_id = nil, last_ctrl = "On Foot", first_tab = 1 }

local function ensure_fonts()
    viui.fonts.load("serif", "assets/NotoSerif-Regular.ttf")
    viui.fonts.load("sans", "assets/NotoSans-CondensedMedium.ttf")
end

local function with_alpha(col, a)
    return { col[1], col[2], col[3], a }
end

local function point_in_rect(px, py, rx, ry, rw, rh)
    return px >= rx and py >= ry and px <= rx + rw and py <= ry + rh
end

local function clamp(v, lo, hi)
    if v < lo then return lo end
    if v > hi then return hi end
    return v
end

local function norm_wheel(w)
    if math.abs(w) >= 120 then
        return math.round(w / 120)
    end
    return w
end

local function fmt_dollars(n)
    local num = math.floor(tonumber(n) or 0)
    local neg = num < 0
    if neg then num = -num end
    local s = tostring(num)
    local out = ""
    local len = #s
    for i = 1, len do
        out = out .. string.sub(s, i, i)
        local rem = len - i
        if rem > 0 and rem % 3 == 0 then
            out = out .. ","
        end
    end
    return (neg and "-$" or "$") .. out
end

local function ink_layout(ctx)
    local sw, sh = ctx.screen.width, ctx.screen.height
    local s = math.min(sh / 1080.0, sw / 1920.0)
    local uw = math.min(sw, sh * (16.0 / 9.0))
    local ux = (sw - uw) * 0.5
    local nav_y = 28 * s
    local nav_h = 46 * s
    local list_x = ux + uw * 0.052
    local list_y = 138 * s
    local list_w = uw * 0.49
    local list_h = sh - list_y - 90 * s
    local div_x = ux + uw * 0.578
    local right_x = ux + uw * 0.618
    local right_w = ux + uw - right_x - uw * 0.052
    return {
        sw = sw, sh = sh, s = s, uw = uw, ux = ux,
        nav_x = ux + uw * 0.152, nav_y = nav_y, nav_h = nav_h, nav_w = uw * 0.696,
        rule_x = ux + uw * 0.04, rule_y = 108 * s, rule_w = uw * 0.92,
        list_x = list_x, list_y = list_y, list_w = list_w, list_h = list_h,
        div_x = div_x, right_x = right_x, right_w = right_w,
        sec_hdr_h = 42 * s, row_h = 72 * s, sec_gap = 12 * s,
        legend_y = sh - 58 * s,
    }
end

-- Keep the camera preview clear outside Photo Studio's controls.
local function draw_backdrop(d, ctx, x, y, w, h)
    x, y = x or 0, y or 0
    w, h = w or ctx.screen.width, h or ctx.screen.height
    local t = (ctx.time and ctx.time.elapsed) or 0
    local u, v = 0.055 + 0.05 * math.sin(t * 0.083), 0.045 + 0.04 * math.cos(t * 0.063)
    d.rect(x, y, w, h, { 0.028, 0.036, 0.052, 0.78 }, 0)
    d.image_uv("assets/ink_mist.png", x, y, w, h, u, v, u + 0.89, v + 0.91, with_alpha(WHITE, 0.54))
    local edge = { 0.012, 0.014, 0.023, 0.67 }
    local clear = with_alpha(edge, 0)
    local side, cap = w * 0.47, h * 0.40
    d.gradient(x, y, side, h, edge, clear, clear, edge)
    d.gradient(x + w - side, y, side, h, clear, edge, edge, clear)
    d.gradient(x, y, w, cap, edge, edge, clear, clear)
    d.gradient(x, y + h - cap, w, cap, clear, clear, edge, edge)
end

local function draw_hrule(d, x, y, w, alpha)
    local a = alpha or 0.44
    local half = w * 0.5
    d.gradient(x, y, half, 1.2,
        { 0.70, 0.68, 0.64, 0.0 },
        { 0.70, 0.68, 0.64, a },
        { 0.70, 0.68, 0.64, a },
        { 0.70, 0.68, 0.64, 0.0 }
    )
    d.gradient(x + half, y, half, 1.2,
        { 0.70, 0.68, 0.64, a },
        { 0.70, 0.68, 0.64, 0.0 },
        { 0.70, 0.68, 0.64, 0.0 },
        { 0.70, 0.68, 0.64, a }
    )
end

local function draw_scrollbar_divider(d, x, y, h, scroll, max_scroll, view_h, total_h, s)
    local line_w = math.max(1, 2 * s)
    local half = h * 0.5
    local tip = with_alpha(INK_TEXT, 0)
    local center = with_alpha(INK_TEXT, 0.68)
    d.gradient(x, y, line_w, half, tip, tip, center, center)
    d.gradient(x, y + half, line_w, half, center, center, tip, tip)
    if max_scroll > 2 and total_h > view_h then
        local thumb_h = clamp((view_h / total_h) * h, 48 * s, h * 0.75)
        local thumb_y = y + (scroll / max_scroll) * (h - thumb_h)
        d.rect(x - 1 * s, thumb_y, line_w + 2 * s, thumb_h, with_alpha(INK_TEXT, 0.88), s)
    end
end

local function draw_keycap(d, x, y, key, h, s, dark)
    local kh = h or (28 * s)
    local fpx = math.max(12, kh * 0.71)
    local tw = d.font_measure("sans", key, fpx)
    local kw = math.max(kh, tw + 11 * s)
    local bg = dark and { 0.14, 0.15, 0.18, 0.90 } or WHITE
    local fg = dark and INK_TEXT or INK_DARK
    d.rect(x, y, kw, kh, bg, 2 * s)
    if dark then
        d.outline(x, y, kw, kh, with_alpha(INK_TEXT, 0.35), 2 * s, 1.0)
    end
    d.font_text("sans", x + kw * 0.5, y + (kh - fpx) * 0.42, key, fpx, fg, 1)
    return kw
end

local function draw_pad_badge(d, x, y, label, h, s)
    local r = h * 0.48
    local cx = x + r
    local cy = y + h * 0.5
    if label == "LB" or label == "RB" or label == "LT" or label == "RT" then
        local w = h * 1.32
        d.rect(x, y + h * 0.1, w, h * 0.80, WHITE, 5 * s)
        d.font_text("sans", x + w * 0.5, cy - h * 0.32, label, h * 0.60, INK_DARK, 1)
        return w
    end
    d.circle(cx, cy, r, WHITE, 0)
    if label == "L" or label == "R" then
        d.circle(cx, cy, r * 0.78, INK_DARK, math.max(1, s * 1.5))
    end
    if label == "≡" then
        for i = -1, 1 do
            d.line(cx - r * 0.48, cy + i * 4 * s, cx + r * 0.48, cy + i * 4 * s, INK_DARK, math.max(1, 2 * s))
        end
        return r * 2
    end
    local fpx = math.max(11, h * 0.67)
    d.font_text("sans", cx, cy - fpx * 0.54, label, fpx, INK_DARK, 1)
    return r * 2
end

local function draw_brush_row_3slice(d, x, y, w, h, s)
    local tail = 38 * s
    local ok = d.image_3slice("assets/brush_row.png", x, y, w + tail, h, 64, 256, WHITE)
    if not ok then
        -- Same 64 / 1728 / 256 source regions for packs using separate textures.
        local unit = math.min(h / 160, (w + tail) / 320)
        local left, right = 64 * unit, 256 * unit
        local mid = w + tail - left - right
        if d.image("assets/brush_row_m.png", x + left, y, mid, h, WHITE) then
            d.image("assets/brush_row_l.png", x, y, left, h, WHITE)
            d.image("assets/brush_row_r.png", x + left + mid, y, right, h, WHITE)
        else
            d.rect(x, y, w, h, { 0.86, 0.84, 0.80, 0.96 }, 3 * s)
        end
    end
end

local function draw_diamond(d, cx, cy, r, col)
    d.triangle(cx, cy - r, cx + r * 0.68, cy, cx - r * 0.68, cy, col)
    d.triangle(cx - r * 0.68, cy, cx + r * 0.68, cy, cx, cy + r, col)
end

local function draw_star(d, x, y, r)
    local b = r * 0.28
    d.triangle(x, y - r, x + b, y, x - b, y, WHITE)
    d.triangle(x, y + r, x - b, y, x + b, y, WHITE)
    d.triangle(x - r * 0.83, y, x, y - b, x, y + b, WHITE)
    d.triangle(x + r * 0.83, y, x, y + b, x, y - b, WHITE)
end

local function fit_line(d, font, text, size, width)
    if not text or text == "" then return "" end
    if d.font_measure(font, text, size) <= width then return text end
    local lo, hi = 0, utf8.len(text) or #text
    while lo < hi do
        local mid = math.ceil((lo + hi) / 2)
        local off = utf8.offset(text, mid + 1)
        local prefix = off and string.sub(text, 1, off - 1) or text
        if d.font_measure(font, prefix .. "...", size) <= width then
            lo = mid
        else
            hi = mid - 1
        end
    end
    local off = utf8.offset(text, lo + 1)
    return (off and string.sub(text, 1, off - 1) or "") .. "..."
end

-- Track Latin display titles without splitting composed or shaped text.
local function draw_heading(d, L, y, label, px)
    local x, width = L.right_x, L.right_w
    local text = fit_line(d, "serif", label, px, width)
    if #text < 2 or text:find("[^ -~]") then
        d.font_text("serif", x, y, text, px, INK_TEXT, 0)
        return
    end
    local advances, total = {}, 0
    for i = 1, #text do
        advances[i] = d.font_measure("serif", text:sub(i, i), px)
        total += advances[i]
    end
    local gap = math.min(px * 0.055, (width - total) / (#text - 1))
    if gap <= 0 then
        d.font_text("serif", x, y, text, px, INK_TEXT, 0)
        return
    end
    for i = 1, #text do
        d.font_text("serif", x, y, text:sub(i, i), px, INK_TEXT, 0)
        x += advances[i] + gap
    end
end

local function wrap_lines(d, font, text, px, width)
    local lines = {}
    if not text or text == "" then return lines end
    local normalized = text:gsub("\r\n", "\n"):gsub("\r", "\n")
    for paragraph in (normalized .. "\n"):gmatch("([^\n]*)\n") do
        local line = ""
        for word in paragraph:gmatch("%S+") do
            local candidate = line == "" and word or line .. " " .. word
            if d.font_measure(font, candidate, px) <= width then
                line = candidate
            else
                if line ~= "" then table.insert(lines, line) end
                line = word
                if d.font_measure(font, word, px) > width then
                    line = ""
                    for _, code in utf8.codes(word) do
                        local char = utf8.char(code)
                        if line ~= "" and d.font_measure(font, line .. char, px) > width then
                            table.insert(lines, line)
                            line = ""
                        end
                        line = line .. char
                    end
                end
            end
        end
        table.insert(lines, line)
    end
    return lines
end

local function has_rich_runs(paragraphs)
    for _, paragraph in ipairs(paragraphs or {}) do
        for _, run in ipairs(paragraph) do
            if run.kind == "keycap" or run.kind == "icon" then return true end
        end
    end
    return false
end

local function layout_help_runs(d, paragraphs, body_px, width, s)
    local body, rich = {}, {}
    local function measure(text) return d.font_measure("sans", text, body_px) end
    local space = measure(" ")
    local line, plain, x, gap = {}, "", 0, false
    local function finish()
        table.insert(body, plain)
        table.insert(rich, line)
        line, plain, x, gap = {}, "", 0, false
    end
    local function place(kind, text, w, icon_id)
        if x > 0 and x + (gap and space or 0) + w > width then finish() end
        local prefix = gap and x > 0 and " " or ""
        local last = line[#line]
        if kind == "text" and last and last.kind == "text" then
            local joined = last.text .. prefix .. text
            local end_x = last.x + measure(joined)
            if end_x <= width then
                last.text, x = joined, end_x
                plain, gap = plain .. prefix .. text, false
                return
            end
            finish()
            prefix = ""
        end
        if prefix ~= "" then x = x + space end
        table.insert(line, { kind = kind, x = x, text = text, icon_id = icon_id })
        plain, x, gap = plain .. prefix .. text, x + w, false
    end
    local function words(text)
        for token in text:gmatch("%s*%S+") do
            local word = token:match("%S+")
            gap = gap or #token > #word
            local w = measure(word)
            if w > width then
                if #line > 0 then finish() end
                for _, code in utf8.codes(word) do
                    local char = utf8.char(code)
                    place("text", char, measure(char))
                end
            else
                place("text", word, w)
            end
        end
        if text:match("%s$") then gap = true end
    end
    for _, paragraph in ipairs(paragraphs) do
        for _, run in ipairs(paragraph) do
            local text = run.label or run.text or "?"
            if run.kind == "text" then
                words(text)
            else
                local kh = 28 * s
                local w = run.kind == "keycap"
                    and math.max(kh, d.font_measure("sans", text, math.max(12, kh * 0.71)) + 11 * s)
                    or math.max(23 * s, measure(text))
                if w <= width then
                    place(run.kind, text, w, run.icon_id)
                else
                    words(text)
                end
            end
        end
        finish()
    end
    return body, rich
end

local function draw_help_line(d, runs, left, y, step, px, s)
    for _, run in ipairs(runs) do
        local x = left + run.x
        if run.kind == "keycap" then
            local h = 28 * s
            draw_keycap(d, x, y + (step - h) * 0.5, run.text, h, s, false)
        else
            local size = 23 * s
            local drawn = run.kind == "icon" and run.icon_id
                and d.icon(run.icon_id, x, y + (step - size) * 0.5, size, size, INK_TEXT)
            if not drawn then
                d.font_text("sans", x, y, run.text, px, INK_TEXT, 0)
            end
        end
    end
end

local function draw_wrapped(d, alias, x, y, max_w, text, px, col, line_h)
    if not text or text == "" then return y end
    local cy = y
    local s = line_h / 28.0
    local first_para = true
    for para in string.gmatch(text .. "\n", "([^\n]*)\n") do
        if not first_para then cy = cy + 6 * s end
        first_para = false
        local cur = ""
        for word in string.gmatch(para, "%S+") do
            local cand = (cur == "") and word or (cur .. " " .. word)
            if d.font_measure(alias, cand, px) > max_w and cur ~= "" then
                d.font_text(alias, x, cy, cur, px, col, 0)
                cy = cy + line_h
                cur = word
            else
                cur = cand
            end
        end
        if cur ~= "" then
            d.font_text(alias, x, cy, cur, px, col, 0)
            cy = cy + line_h
        end
    end
    return cy
end

local function draw_option_pips(d, cx, y, count, active_idx, s)
    if not count or count <= 1 or count > 10 then return end
    local pw = 16 * s
    local gap = 6 * s
    local total = count * pw + (count - 1) * gap
    local sx = cx - total * 0.5
    for i = 1, count do
        local col = i == active_idx and INK_DARK or with_alpha(INK_DARK, 0.30)
        d.rect(sx + (i - 1) * (pw + gap), y, pw, 2.5 * s, col, 1)
    end
end

local function draw_chevron(d, cx, cy, dir, sz, col)
    local thick = math.max(1.8, sz * 0.22)
    if dir < 0 then
        d.line(cx + sz * 0.45, cy - sz * 0.65, cx - sz * 0.35, cy, col, thick)
        d.line(cx - sz * 0.35, cy, cx + sz * 0.45, cy + sz * 0.65, col, thick)
    else
        d.line(cx - sz * 0.45, cy - sz * 0.65, cx + sz * 0.35, cy, col, thick)
        d.line(cx + sz * 0.35, cy, cx - sz * 0.45, cy + sz * 0.65, col, thick)
    end
end

local function draw_row(d, x, y, w, h, s, selected, hovered)
    if selected then
        draw_brush_row_3slice(d, x, y, w, h, s)
    else
        if hovered then d.rect(x, y, w, h, with_alpha(WHITE, 0.055), 0) end
        d.line(x, y + h, x + w, y + h, HAIRLINE, 1)
    end
end

local function draw_section_header(d, L, title, y)
    d.font_text("sans", L.list_x + 12 * L.s, y + 6 * L.s, title, 24 * L.s, INK_HEADER, 0)
    d.line(L.list_x, y + L.sec_hdr_h - 4 * L.s, L.list_x + L.list_w, y + L.sec_hdr_h - 4 * L.s, HAIRLINE, 1.0)
end

local function draw_pill_btn(d, p, x, y, w, h, label, s, enabled, primary)
    local hov = enabled ~= false and point_in_rect(p.x, p.y, x, y, w, h)
    local bg = hov and with_alpha(INK_TEXT, 0.92)
        or (primary and with_alpha(INK_VERMILION, 0.30) or with_alpha(WHITE, 0.10))
    local border = hov and with_alpha(INK_TEXT, 0.95)
        or (primary and with_alpha(INK_VERMILION, 0.85) or with_alpha(INK_TEXT, 0.30))
    local fg = (enabled == false) and with_alpha(INK_MUTED, 0.55)
        or (hov and INK_DARK or INK_TEXT)
    d.rect(x, y, w, h, bg, 4 * s)
    d.outline(x, y, w, h, border, 4 * s, 1.0)
    d.font_text("sans", x + w * 0.5, y + (h - 19 * s) * 0.45, fit_line(d, "sans", label, 19 * s, w - 12 * s), 19 * s, fg, 1)
    return hov and p.left_pressed
end

local function draw_legend_items(d, p, L, items)
    local rx = L.ux + L.uw - 48 * L.s
    local ly = L.legend_y
    for i = #items, 1, -1 do
        local it = items[i]
        if it.key then
            local fpx = 21 * L.s
            local lw = d.font_measure("sans", it.label, fpx)
            local kw = math.max(28 * L.s, d.font_measure("sans", it.key, math.max(12, 20 * L.s)) + 11 * L.s)
            local total = kw + 10 * L.s + lw
            local sx = rx - total
            draw_keycap(d, sx, ly, it.key, 28 * L.s, L.s, false)
            d.font_text("sans", sx + kw + 10 * L.s, ly + 4 * L.s, it.label, fpx, it.enabled == false and INK_HEADER or INK_TEXT, 0)
            if it.enabled ~= false and it.on_click and p.left_pressed and point_in_rect(p.x, p.y, sx - 4 * L.s, ly - 6 * L.s, total + 8 * L.s, 40 * L.s) then
                it.on_click()
            end
            rx = sx - 28 * L.s
        else
            local bw = (it.width or 126) * L.s
            local sx = rx - bw
            if draw_pill_btn(d, p, sx, ly - 2 * L.s, bw, 32 * L.s, it.label, L.s, it.enabled ~= false, it.primary) then
                if it.on_click then it.on_click() end
            end
            rx = sx - 20 * L.s
        end
    end
end

local function row_focus(sections, x, y, w, h, scroll, header, row, gap, px, py, remembered, dragging, line_h, pressed)
    local cy = y - scroll
    local first, partial, preview, previous, hovered, dragged
    local inside = point_in_rect(px, py, x, y, w, h)
    for _, sec in ipairs(sections) do
        if sec.title and sec.title ~= "" then cy = cy + header end
        if sec.lines then cy = cy + #sec.lines * line_h end
        for _, item in ipairs(sec.items or {}) do
            if cy + row > y and cy < y + h then
                if inside and py >= cy and py < cy + row then hovered = item end
                if not item.disabled and item.kind ~= "unknown" then
                    if item.kind == "preview" then
                        preview = preview or item
                    elseif cy >= y and cy + row <= y + h then
                        first = first or item
                    else
                        partial = partial or item
                    end
                    if item.id and item.id == remembered then previous = item end
                    if item.id and item.id == dragging then dragged = item end
                end
            end
            cy = cy + row
        end
        cy = cy + gap
    end
    local hit = pressed and hovered and not hovered.disabled and hovered.kind ~= "unknown" and hovered
    return dragged or hit or previous or first or partial or preview, hovered
end

--------------------------------------------------------------------------------
-- 0. SEAMLESS TRANSITION CURTAIN (`on_render_transition`)
--------------------------------------------------------------------------------

function on_render_transition(ctx)
    draw_backdrop(viui.draw, ctx)
    return true
end

--------------------------------------------------------------------------------
-- 1. ESC PAUSE MENU (`on_render_pause`) — includes instant 0 ms GAME tab!
--------------------------------------------------------------------------------

local NAV_TABS = {
    { id = "command",  label = "COMMAND",  desc = "Navigate menus, toggle UI overrides, or switch hot-reloadable Luau theme packs." },
    { id = "map",      label = "MAP",      desc = "Open the full world map and place navigation waypoints." },
    { id = "game",     label = "GAME",     desc = "Save, load, start a new playthrough, or run live mission controls." },
    { id = "help",     label = "HELP",     desc = "Browse gameplay guides, brief history, and tutorials." },
    { id = "photo",    label = "PHOTO",    desc = "Enter photo mode to frame and capture cinematic shots." },
    { id = "settings", label = "SETTINGS", desc = "Configure controls, display, camera, audio, and accessibility." },
    { id = "pengvin",  label = "MODS",     desc = "Manage runtime mod settings and diagnostics." },
    { id = "exit",     label = "EXIT",     desc = "Return to the title screen or exit to desktop." },
}

local function build_command_sections(ctx, p)
    local mission = { title = "Mission", items = {}, lines = {} }
    local activity = p.activity or { active = false, chapter = "", title = "", actions = {} }
    if activity.active then
        if activity.chapter ~= "" then
            table.insert(mission.lines, { text = activity.chapter, font = "sans", size = 20, color = INK_MUTED })
        end
        if activity.title ~= "" then
            table.insert(mission.lines, { text = activity.title, font = "serif", size = 26, color = INK_TEXT })
        end
        for _, action in ipairs(activity.actions or {}) do
            table.insert(mission.items, {
                label = action.label,
                val = action.is_danger and "EXIT" or "ACTION",
                desc = "Execute live mission control directly through the engine pause flow.",
                mission = true,
                danger = action.is_danger,
                disabled = not action.actionable or action.index == nil,
                act = function()
                    if action.actionable and action.index ~= nil then
                        viui.actions.pause_row(action.index)
                    end
                end,
            })
        end
    else
        table.insert(mission.lines, { text = "No active activity", font = "sans", size = 21, color = INK_MUTED })
    end

    local pack_idx = 1
    if p.packs then
        for i, pk in ipairs(p.packs) do
            if pk.id == p.active_pack_id then pack_idx = i break end
        end
    end

    return {
        mission,
        {
            title = "Game & Modules",
            items = {
                { label = "Resume Game", val = "ESC", desc = "Close the pause menu and return to gameplay immediately.", act = function() viui.actions.pause_resume() end },
                { label = "Vehicle Controls", val = "Panel", desc = "Toggle engine, lights, hazards, door locks, roof, hood, and trunk.", act = function() viui.actions.toggle_vehicle() end },
                { label = "Radio Interface", val = (ctx.radio and ctx.radio.radio_on) and "On" or "Off", desc = "Browse live radio stations, adjust volume, and control track playback.", act = function() viui.actions.toggle_radio() end },
                { label = "Weapon Hotbar", val = "Toggle", desc = "Open or close the horizontal PC weapon hotbar overlay.", act = function() viui.actions.toggle_weapons() end },
                { label = "HUD Layout Editor", val = "F8", desc = "Drag, resize, and toggle visibility for every independent HUD widget.", act = function() viui.actions.open_editor() end },
            },
        },
        {
            title = "UI Overrides & Pack",
            items = {
                { label = "Custom ESC Menu", val = p.replace_stock and "On" or "Off", desc = "Replace the stock pause page with VIUI's GPU-rendered menu.", stepper = true, act = function() viui.actions.toggle_replace_esc() end },
                { label = "Custom Settings Menu", val = p.custom_settings and "On" or "Off", desc = "Bind Settings directly to the live engine ViewModel with a 1-click Stock fallback.", stepper = true, act = function() viui.actions.toggle_custom_settings() end },
                { label = "Custom Weapon Wheel", val = p.replace_wheel and "On" or "Off", desc = "Render the custom radial or Luau cross selector over the live engine wheel.", stepper = true, act = function() viui.actions.toggle_replace_wheel() end },
                { label = "Modular HUD Mode", val = p.hud_mode or "Dynamic", desc = "Cycle between Dynamic, Always On, and Off for custom HUD widgets.", stepper = true, act = function() viui.actions.cycle_modular_hud() end },
                {
                    label = "Active Theme Pack", val = p.active_pack_name or p.active_pack_id or "Default",
                    desc = "Click left/right arrows to switch between all installed theme & Luau packs live.",
                    pack_stepper = true,
                    act_prev = function()
                        if p.packs and #p.packs > 0 then
                            local prev = ((pack_idx - 2) % #p.packs) + 1
                            viui.actions.select_pack(p.packs[prev].id)
                        end
                    end,
                    act_next = function() viui.actions.next_pack() end,
                },
            },
        },
    }, mission
end

local function build_game_sections(p)
    local ga = p.game_available or { save = true, load = true, new = true }
    local game_sec = {
        title = "Game",
        items = {
            {
                label = "Save Game", val = ga.save and "SAVE" or "LOCKED",
                desc = "Save your current progress to an available slot.",
                disabled = not ga.save,
                act = function() viui.actions.pause_nav("save") end,
            },
            {
                label = "Load Game", val = ga.load and "LOAD" or "LOCKED",
                desc = "Load a previously saved playthrough.",
                disabled = not ga.load,
                act = function() viui.actions.pause_nav("load") end,
            },
            {
                label = "New Game", val = ga.new and "START" or "LOCKED",
                desc = "Begin a fresh story playthrough from the opening.",
                danger = true,
                disabled = not ga.new,
                act = function() viui.actions.pause_nav("new") end,
            },
        },
    }

    local mission = { title = "Mission", items = {}, lines = {} }
    local activity = p.activity or { active = false, chapter = "", title = "", actions = {} }
    local seen = {}
    if activity.active then
        if activity.chapter ~= "" then
            table.insert(mission.lines, { text = activity.chapter, font = "sans", size = 20, color = INK_MUTED })
        end
        if activity.title ~= "" then
            table.insert(mission.lines, { text = activity.title, font = "serif", size = 26, color = INK_TEXT })
        end
        for _, action in ipairs(activity.actions or {}) do
            if action.index ~= nil then seen[action.index] = true end
            table.insert(mission.items, {
                label = action.label,
                val = action.is_danger and "EXIT" or "ACTION",
                desc = "Execute live mission control directly through the engine pause flow.",
                mission = true,
                danger = action.is_danger,
                disabled = not action.actionable or action.index == nil,
                act = function()
                    if action.actionable and action.index ~= nil then
                        viui.actions.pause_row(action.index)
                    end
                end,
            })
        end
    else
        table.insert(mission.lines, { text = "No active activity", font = "sans", size = 21, color = INK_MUTED })
    end
    for _, mr in ipairs(p.mission_rows or {}) do
        if not seen[mr.index] then
            table.insert(mission.items, {
                label = mr.label,
                val = mr.is_danger and "EXIT" or "ACTION",
                desc = "Execute live mission control directly through the engine pause flow.",
                mission = true,
                danger = mr.is_danger,
                disabled = false,
                act = function() viui.actions.pause_row(mr.index) end,
            })
        end
    end

    return { game_sec, mission }, mission
end

function on_render_pause(ctx)
    local p = ctx.pause
    if not p then return false end
    ensure_fonts()

    -- Reset local tab selection if Pause was closed and reopened.
    local elapsed = (ctx.time and ctx.time.elapsed) or 0
    if elapsed < last_pause_t or (elapsed - last_pause_t) > 0.35 then
        pause_tab = "command"
        pause_scroll_by_tab.command = 0.0
        pause_scroll_by_tab.game = 0.0
    end
    last_pause_t = elapsed

    local d = viui.draw
    local L = ink_layout(ctx)
    local s, px, py, click = L.s, ctx.pointer.x, ctx.pointer.y, ctx.pointer.left_pressed

    draw_backdrop(d, ctx)

    -- Top navigation bar flanked by [Q] / [E] keycaps.
    local step = L.nav_w / #NAV_TABS
    draw_keycap(d, L.nav_x - 52 * s, L.nav_y + 9 * s, "Q", 28 * s, s, false)
    draw_keycap(d, L.nav_x + L.nav_w + 24 * s, L.nav_y + 9 * s, "E", 28 * s, s, false)

    local tab_index = math.floor((px - L.nav_x) / step) + 1
    local over_nav = py >= L.nav_y and py < L.nav_y + L.nav_h and NAV_TABS[tab_index]
    local preview_tab = over_nav or (pause_tab == "game" and NAV_TABS[3] or NAV_TABS[1])
    local hovered_title = preview_tab.id == "command" and "COMMAND HUB" or preview_tab.label
    local hovered_desc = preview_tab.desc
    if click and over_nav then
        if over_nav.id == "command" or over_nav.id == "game" then
            pause_tab = over_nav.id
            pause_scroll_by_tab[over_nav.id] = 0.0
        else
            viui.actions.pause_nav(over_nav.id)
        end
    end
    for i, tab in ipairs(NAV_TABS) do
        local tx = L.nav_x + (i - 1) * step
        local is_active = (tab.id == pause_tab)
        if is_active then
            d.image("assets/brush_tab.png", tx - 6 * s, L.nav_y - 4 * s, step + 12 * s, L.nav_h + 8 * s, WHITE)
        elseif over_nav == tab then
            d.rect(tx + 2 * s, L.nav_y + 2 * s, step - 4 * s, L.nav_h - 4 * s, with_alpha(WHITE, 0.10), 3 * s)
        end
        d.font_text("sans", tx + step * 0.5, L.nav_y + 9 * s, tab.label, 26 * s, is_active and INK_DARK or with_alpha(INK_TEXT, 0.82), 1)
    end
    draw_hrule(d, L.rule_x, L.rule_y, L.rule_w, 0.42)

    if ctx.hud and ctx.hud.ready then
        local cash = fmt_dollars(ctx.hud.cash)
        local wallet_x = L.ux + L.uw - 34 * s
        local size = 25 * s
        local available = wallet_x - (L.nav_x + L.nav_w + 108 * s)
        size *= math.min(1, available / math.max(1, d.font_measure("sans", cash, size)))
        local dx = wallet_x - d.font_measure("sans", cash, size) - 24 * s
        draw_star(d, dx, L.nav_y + 23 * s, 14 * s)
        draw_star(d, dx + 10 * s, L.nav_y + 14 * s, 5 * s)
        draw_star(d, dx + 10 * s, L.nav_y + 32 * s, 4 * s)
        d.font_text("sans", wallet_x, L.nav_y + (L.nav_h - size) * 0.5, cash, size, INK_TEXT, 2)
    end

    local sections, mission
    if pause_tab == "game" then
        sections, mission = build_game_sections(p)
    else
        sections, mission = build_command_sections(ctx, p)
    end

    local mission_line_h = 38 * s
    local total_h = math.max(0, #sections - 1) * L.sec_gap
    for _, sec in ipairs(sections) do
        total_h = total_h + L.sec_hdr_h + #(sec.lines or {}) * mission_line_h + #sec.items * L.row_h
    end
    local max_scroll = math.max(0, total_h - L.list_h)
    local cur_scroll = pause_scroll_by_tab[pause_tab] or 0.0
    if ctx.pointer.wheel ~= 0 and point_in_rect(px, py, L.list_x - 20 * s, L.list_y, L.list_w + 60 * s, L.list_h) then
        cur_scroll = clamp(cur_scroll - norm_wheel(ctx.pointer.wheel) * L.row_h, 0, max_scroll)
    end
    cur_scroll = clamp(cur_scroll, 0, max_scroll)
    pause_scroll_by_tab[pause_tab] = cur_scroll

    draw_scrollbar_divider(d, L.div_x, L.list_y, L.list_h, cur_scroll, max_scroll, L.list_h, total_h, s)

    d.push_clip(L.list_x - 8 * s, L.list_y - 4 * s, L.list_w + 56 * s, L.list_h + 8 * s)
    local focused, hovered = row_focus(sections, L.list_x, L.list_y, L.list_w, L.list_h, cur_scroll,
        L.sec_hdr_h, L.row_h, L.sec_gap, px, py, nil, nil, mission_line_h, click)
    local cy = L.list_y - cur_scroll
    for _, sec in ipairs(sections) do
        draw_section_header(d, L, sec.title, cy)
        cy = cy + L.sec_hdr_h
        if sec == mission then
            for _, line in ipairs(mission.lines or {}) do
                local size = line.size * s
                local fitted = fit_line(d, line.font, line.text, size, L.list_w - 44 * s)
                d.font_text(line.font, L.list_x + 22 * s, cy + (mission_line_h - size) * 0.45, fitted, size, line.color, 0)
                cy = cy + mission_line_h
            end
        end

        for _, item in ipairs(sec.items) do
            local vis = (cy + L.row_h >= L.list_y - 10 * s) and (cy <= L.list_y + L.list_h + 10 * s)
            if vis then
                local selected = focused == item
                draw_row(d, L.list_x, cy, L.list_w, L.row_h, s, selected, hovered == item)
                if selected and not item.disabled then
                    hovered_title = string.upper(item.label)
                    hovered_desc = item.desc
                end
                if hovered == item and not item.disabled then
                    if click then
                        if item.pack_stepper then
                            if px < L.list_x + L.list_w * 0.74 then
                                item.act_prev()
                            else
                                item.act_next()
                            end
                        elseif item.act then
                            item.act()
                        end
                    end
                end

                local lx = L.list_x + 22 * s
                if item.mission then
                    local seal = item.disabled and with_alpha(WHITE, 0.38) or WHITE
                    d.image("assets/ink_seal.png", lx, cy + (L.row_h - 26 * s) * 0.5, 26 * s, 26 * s, seal)
                    lx = lx + 34 * s
                end
                local label_col = selected and INK_DARK or (item.danger and { 0.90, 0.44, 0.42, 1.0 } or INK_TEXT)
                if item.disabled then label_col = with_alpha(label_col, 0.40) end
                local label = item.mission and fit_line(d, "sans", item.label, 27 * s, L.list_w * 0.60 - 56 * s) or item.label
                d.font_text("sans", lx, cy + (L.row_h - 27 * s) * 0.45, label, 27 * s, label_col, 0)

                local val_cx = L.list_x + L.list_w * 0.74
                local val_col = item.disabled and with_alpha(INK_TEXT, 0.40) or (selected and INK_DARK or INK_TEXT)
                if selected and (item.stepper or item.pack_stepper) then
                    draw_chevron(d, L.list_x + L.list_w * 0.55, cy + L.row_h * 0.5, -1, 14 * s, INK_DARK)
                    draw_chevron(d, L.list_x + L.list_w * 0.93, cy + L.row_h * 0.5, 1, 14 * s, INK_DARK)
                end
                local value = fit_line(d, "sans", item.val or "", 26 * s, L.list_w * 0.33)
                d.font_text("sans", val_cx, cy + (L.row_h - 26 * s) * 0.45, value, 26 * s, val_col, 1)
            end
            cy = cy + L.row_h
        end
        cy = cy + L.sec_gap
    end
    d.pop_clip()

    -- Right atmospheric focal panel: emblem + title + description + session dossier.
    local emb_w, emb_h = 268 * s, 310 * s
    d.image("assets/ink_emblem.png", L.right_x + (L.right_w - emb_w) * 0.5, L.list_y - 18 * s, emb_w, emb_h, WHITE)

    local title_y = L.list_y + 298 * s
    draw_heading(d, L, title_y, hovered_title, 44 * s)
    draw_hrule(d, L.right_x, title_y + 60 * s, L.right_w, 0.40)
    local after_desc = draw_wrapped(d, "sans", L.right_x, title_y + 82 * s, L.right_w, hovered_desc, 24 * s, INK_MUTED, 32 * s)

    local dos_y = math.max(title_y + 176 * s, after_desc + 30 * s)
    d.image("assets/ink_seal.png", L.right_x, dos_y, 36 * s, 36 * s, WHITE)
    d.font_text("sans", L.right_x + 50 * s, dos_y + 5 * s, "SESSION DOSSIER", 23 * s, INK_HEADER, 0)
    d.line(L.right_x, dos_y + 46 * s, L.right_x + L.right_w, dos_y + 46 * s, HAIRLINE, 1.0)

    local stats = {}
    if ctx.hud and ctx.hud.ready then
        stats[#stats + 1] = { "HEALTH", tostring(ctx.hud.health) .. " / " .. tostring(ctx.hud.max_health) }
        stats[#stats + 1] = { "WALLET", fmt_dollars(ctx.hud.cash) }
        stats[#stats + 1] = { "BANK", fmt_dollars(ctx.hud.bank) }
        stats[#stats + 1] = { "WEAPON", ctx.hud.active_weapon or "Unarmed" }
    end
    if ctx.radio then
        stats[#stats + 1] = { "RADIO", ctx.radio.radio_on and (ctx.radio.now_playing ~= "" and ctx.radio.now_playing or "On") or "Off" }
    end
    if ctx.vehicle then
        stats[#stats + 1] = { "VEHICLE", ctx.vehicle.in_vehicle and (ctx.vehicle.engine_running and "Running" or "Parked") or "On Foot" }
    end
    stats[#stats + 1] = { "PACK", p.active_pack_name or p.active_pack_id or "default" }

    local sy = dos_y + 62 * s
    for _, row in ipairs(stats) do
        d.font_text("sans", L.right_x, sy, row[1], 22 * s, INK_HEADER, 0)
        d.font_text("sans", L.right_x + L.right_w, sy, fit_line(d, "sans", row[2], 23 * s, L.right_w * 0.76), 23 * s, INK_TEXT, 2)
        sy = sy + 38 * s
    end

    draw_legend_items(d, ctx.pointer, L, {
        { key = "F8", label = "Layout Editor", on_click = function() viui.actions.open_editor() end },
        { key = "R", label = "Next Pack", on_click = function() viui.actions.next_pack() end },
        { key = "Esc", label = "Resume", on_click = function()
            viui.actions.pause_resume()
        end },
    })
    return true
end

--------------------------------------------------------------------------------
-- 2. NATIVE GAME SUBDRAWER FALLBACK (`on_render_game`) — unified shell
--------------------------------------------------------------------------------

local game_drawer_scroll = 0

function on_render_game(ctx)
    local rows = {}
    for _, row in ipairs(ctx.pause.rows or {}) do
        if row.kind == "game" or row.kind == "mission" then
            table.insert(rows, row)
        end
    end
    local count = #rows
    ensure_fonts()
    local d = viui.draw
    local L = ink_layout(ctx)
    local s, p = L.s, ctx.pointer

    draw_backdrop(d, ctx)
    if count == 0 then return true end
    local step = L.nav_w / #NAV_TABS
    for i, tab in ipairs(NAV_TABS) do
        local tx = L.nav_x + (i - 1) * step
        local is_active = tab.id == "game"
        if is_active then
            d.image("assets/brush_tab.png", tx - 6 * s, L.nav_y - 4 * s, step + 12 * s, L.nav_h + 8 * s, WHITE)
        end
        d.font_text("sans", tx + step * 0.5, L.nav_y + 9 * s, tab.label, 26 * s, is_active and INK_DARK or with_alpha(INK_TEXT, 0.82), 1)
    end
    draw_hrule(d, L.rule_x, L.rule_y, L.rule_w, 0.42)

    local total_h = L.sec_hdr_h + count * L.row_h
    local max_scroll = math.max(0, total_h - L.list_h)
    local inside = point_in_rect(p.x, p.y, L.list_x, L.list_y, L.list_w, L.list_h)
    if p.wheel ~= 0 and inside then
        game_drawer_scroll = clamp(game_drawer_scroll - norm_wheel(p.wheel) * L.row_h, 0, max_scroll)
    end
    game_drawer_scroll = clamp(game_drawer_scroll, 0, max_scroll)
    draw_scrollbar_divider(d, L.div_x, L.list_y, L.list_h, game_drawer_scroll, max_scroll, L.list_h, total_h, s)

    d.push_clip(L.list_x - 8 * s, L.list_y - 4 * s, L.list_w + 56 * s, L.list_h + 8 * s)
    local cy = L.list_y - game_drawer_scroll
    local selected
    for i, row in ipairs(rows) do
        local top = cy + L.sec_hdr_h + (i - 1) * L.row_h
        if row.actionable and top >= L.list_y and top + L.row_h <= L.list_y + L.list_h then
            selected = row
            break
        end
    end
    draw_section_header(d, L, "Game & Activity", cy)
    cy = cy + L.sec_hdr_h
    for _, row in ipairs(rows) do
        local hovered = inside and row.actionable and p.y >= cy and p.y < cy + L.row_h
        draw_row(d, L.list_x, cy, L.list_w, L.row_h, s, row == selected, hovered)
        if hovered and p.left_pressed then
            viui.actions.pause_row(row.index)
        end
        local col = row == selected and INK_DARK or (row.actionable and (row.is_danger and { 0.90, 0.44, 0.42, 1.0 } or INK_TEXT) or with_alpha(INK_TEXT, 0.40))
        local label = row.label ~= "" and row.label or row.action or ""
        d.font_text("sans", L.list_x + 22 * s, cy + (L.row_h - 27 * s) * 0.45, fit_line(d, "sans", label, 27 * s, L.list_w - 44 * s), 27 * s, col, 0)
        cy = cy + L.row_h
    end
    d.pop_clip()

    local emb_w, emb_h = 268 * s, 310 * s
    d.image("assets/ink_emblem.png", L.right_x + (L.right_w - emb_w) * 0.5, L.list_y - 18 * s, emb_w, emb_h, WHITE)
    draw_heading(d, L, L.list_y + 298 * s, "GAME", 44 * s)
    draw_hrule(d, L.right_x, L.list_y + 352 * s, L.right_w, 0.40)
    draw_wrapped(d, "sans", L.right_x, L.list_y + 368 * s, L.right_w, "Save, load, start a new playthrough, or execute active mission controls.", 21 * s, INK_MUTED, 28 * s)

    draw_legend_items(d, p, L, {
        { key = "Esc", label = "Back" },
    })
    return true, { L.list_x, L.list_y, L.list_w, L.list_h }
end

--------------------------------------------------------------------------------
-- 3. SETTINGS & PENGVIN MODS (`on_render_settings`, `on_render_pengvin`)
--------------------------------------------------------------------------------

local CAT_ICONS = {
    "assets/cat_controls.png",
    "assets/cat_controller.png",
    "assets/cat_gameplay.png",
    "assets/cat_display.png",
    "assets/cat_ui.png",
    "assets/cat_camera.png",
    "assets/cat_audio.png",
    "assets/cat_access.png",
}

local CONTROL_MAPS = {
    ["On Foot"] = {
        { "Move",        { "W", "A", "S", "D" }, "L" },
        { "Walk",        { "Alt" },              "L" },
        { "Sprint",      { "Shift L" },          "RB" },
        { "Crouch",      { "C" },                "R3" },
        { "Jump / Vault",{ "Space" },            "A" },
        { "Weapon Wheel",{ "Tab" },              "LB" },
        { "Interact",    { "E" },                "X" },
        { "Melee",       { "F" },                "B" },
        { "Reload",      { "R" },                "B" },
        { "Cover",       { "Q" },                "RB" },
        { "Look",        { "mouse:move" },       "R" },
        { "Pause Menu",  { "Esc" },              "≡" },
    },
    ["Aiming"] = {
        { "Aim",         { "mouse:rmb" },        "LT" },
        { "Fire",        { "mouse:lmb" },        "RT" },
        { "Cycle Weapon",{ "mouse:scroll" },     "LB" },
        { "Reload",      { "R" },                "X" },
        { "Focus / Zoom",{ "Shift L" },          "RS" },
        { "Swap Shoulder",{ "H" },               "L3" },
        { "Switch Target",{ "mouse:move" },      "R" },
    },
    ["Melee"] = {
        { "Light Attack",{ "mouse:lmb" },        "B" },
        { "Heavy Attack",{ "F" },                "X" },
        { "Dodge",       { "Space" },            "A" },
        { "Block",       { "R" },                "X" },
        { "Lock On",     { "mouse:rmb" },        "LT" },
    },
    ["Land / Water Vehicles"] = {
        { "Accelerate",  { "W" },                "RT" },
        { "Brake / Rev", { "S" },                "LT" },
        { "Steer",       { "A", "D" },           "L" },
        { "Handbrake",   { "Space" },            "RB" },
        { "Enter / Exit",{ "F" },                "Y" },
        { "Headlights",  { "H" },                "→" },
        { "Radio Wheel", { "Q" },                "LB" },
        { "Horn",        { "E" },                "L3" },
        { "Drive-By Aim",{ "mouse:rmb" },        "LB" },
    },
    ["Aircraft"] = {
        { "Throttle Up", { "W" },                "RT" },
        { "Throttle Down",{ "S" },               "LT" },
        { "Pitch / Roll",{ "Numpad" },           "L" },
        { "Yaw Left/Right",{ "A", "D" },         "LB" },
        { "Landing Gear",{ "G" },                "L3" },
        { "Exit Aircraft",{ "F" },               "Y" },
        { "Fire",        { "Space" },            "A" },
    },
    ["Bicycle"] = {
        { "Pedal / Sprint",{ "W", "Shift L" },   "A" },
        { "Brake / Rev", { "S" },                "LT" },
        { "Steer",       { "A", "D" },           "L" },
        { "Bunny Hop",   { "Space" },            "RB" },
        { "Mount / Exit",{ "F" },                "Y" },
    },
    ["Swimming"] = {
        { "Swim",        { "W", "A", "S", "D" }, "L" },
        { "Fast Swim",   { "Shift L" },          "A" },
        { "Dive",        { "Space" },            "RB" },
        { "Surface",     { "C" },                "L" },
        { "Look",        { "mouse:move" },       "R" },
    },
    ["Parachute"] = {
        { "Steer",       { "W", "A", "S", "D" }, "L" },
        { "Brake / Flare",{ "Shift L" },         "LT" },
        { "Deploy Chute",{ "mouse:lmb" },        "A" },
        { "Detach Chute",{ "F" },                "Y" },
    },
}

local function draw_control_map(d, L, state, p)
    local rx, ry, rw, s = L.right_x, L.list_y, L.right_w, L.s
    local rows = CONTROL_MAPS[state.last_ctrl] or CONTROL_MAPS["On Foot"]
    local row_h, key_h = 56 * s, 26 * s
    local label_x = rx + rw * 0.49
    local kb_x = label_x + 20 * s
    local sep_x = rx + rw * 0.80
    local pad_x = sep_x + 26 * s
    local limit = math.max(0, #rows * row_h - L.list_h)
    if state.map ~= rows then state.map, state.map_scroll = rows, 0 end
    local inside = point_in_rect(p.x, p.y, rx, ry, rw, L.list_h)
    state.map_scroll = clamp(state.map_scroll - (inside and norm_wheel(p.wheel) or 0) * row_h, 0, limit)
    local cy = ry - state.map_scroll
    d.push_clip(rx, ry, rw, L.list_h)
    for _, entry in ipairs(rows) do
        local name, keys, pad_btn = entry[1], entry[2], entry[3]
        d.font_text("sans", label_x, cy + (row_h - 25 * s) * 0.45, name .. ":", 25 * s, INK_TEXT, 2)
        local kx, ky = kb_x, cy + (row_h - key_h) * 0.5
        for _, k in ipairs(keys) do
            if string.sub(k, 1, 6) == "mouse:" then
                d.image("assets/glyph_mouse_" .. string.sub(k, 7) .. ".png", kx, ky, key_h, key_h, WHITE)
                kx += key_h + 5 * s
            else
                kx += draw_keycap(d, kx, ky, k, key_h, s, false) + 5 * s
            end
        end
        d.line(sep_x, ky + 2 * s, sep_x, ky + key_h - 2 * s, with_alpha(WHITE, 0.32), 1)
        draw_pad_badge(d, pad_x, ky, pad_btn, key_h, s)
        cy += row_h
    end
    d.pop_clip()
    if limit > 0 then
        local bottom = ry + L.list_h
        if state.map_scroll < limit then
            local fog = { 0.02, 0.026, 0.04, 0.88 }
            local clear = with_alpha(fog, 0)
            d.gradient(rx, bottom - 50 * s, rw, 50 * s, clear, clear, fog, fog)
        end
        d.image("assets/glyph_mouse_scroll.png", rx + rw - 30 * s, bottom - 36 * s, 30 * s, 30 * s, WHITE)
    end
end

local function category_layout(L)
    L.nav_y = 84 * L.s
    L.nav_x = L.list_x + 54 * L.s
    L.list_y = 198 * L.s
    L.list_h = L.sh - L.list_y - 90 * L.s
end

local function category_title(d, L, label, center)
    local s, y = L.s, L.nav_y + L.nav_h + 14 * L.s
    local side = center - L.list_x
    local text = fit_line(d, "sans", label, 26 * s, 2 * side - 20 * s)
    local gap = d.font_measure("sans", text, 26 * s) * 0.5 + 16 * s
    if side > gap then
        draw_hrule(d, L.list_x, y + 14 * s, side - gap, 0.58)
        draw_hrule(d, center + gap, y + 14 * s, side - gap, 0.58)
    end
    d.font_text("sans", center, y, text, 26 * s, INK_TEXT, 1)
    d.line(L.list_x, L.list_y - 7 * s, L.list_x + L.list_w, L.list_y - 7 * s, with_alpha(WHITE, 0.24), 1)
end

local function draw_text_tabs(d, p, L, tabs, active_index, state, on_select)
    local n = #tabs
    if n == 0 then return end
    local s = L.s
    local start_x = L.nav_x
    local avail_w = L.list_w - 108 * s
    local fpx = 24 * s
    local widths, total = {}, 0
    for i, tab in ipairs(tabs) do
        local w = math.min(avail_w * 0.45, math.max(92 * s, d.font_measure("sans", string.upper(tab.label), fpx) + 34 * s))
        widths[i] = w
        total = total + w
    end
    local first = state.first_tab or 1
    if total <= avail_w then
        first = 1
    else
        if active_index ~= state.visible_tab then
            first = active_index
            local used = widths[first]
            while first > 1 and used + widths[first - 1] <= avail_w do
                first -= 1
                used += widths[first]
            end
        end
        if point_in_rect(p.x, p.y, L.nav_x, L.nav_y, avail_w, L.nav_h) and p.wheel ~= 0 then
            first = first - norm_wheel(p.wheel)
        end
        first = clamp(first, 1, n)
    end
    state.first_tab, state.visible_tab = first, active_index

    local z_x = L.nav_x - 54 * s
    local c_x = start_x + math.min(total, avail_w) + 18 * s
    local zw = draw_keycap(d, z_x, L.nav_y + 9 * s, "Q", 28 * s, s, false)
    local cw = draw_keycap(d, c_x, L.nav_y + 9 * s, "E", 28 * s, s, false)
    if p.left_pressed and n > 1 then
        if point_in_rect(p.x, p.y, z_x - 4 * s, L.nav_y, zw + 8 * s, L.nav_h) then
            on_select(tabs[((active_index - 2) % n) + 1])
        elseif point_in_rect(p.x, p.y, c_x - 4 * s, L.nav_y, cw + 8 * s, L.nav_h) then
            on_select(tabs[(active_index % n) + 1])
        end
    end

    category_title(d, L, tabs[active_index].label, (z_x + c_x + cw) * 0.5)
    local tx = start_x
    for i = first, n do
        local tab, tw = tabs[i], widths[i]
        if tx + tw > start_x + avail_w + 1 then break end
        local is_active = (i == active_index)
        local hov = point_in_rect(p.x, p.y, tx, L.nav_y, tw, L.nav_h)
        if is_active then
            d.image("assets/brush_tab.png", tx - 6 * s, L.nav_y - 4 * s, tw + 12 * s, L.nav_h + 8 * s, WHITE)
        elseif hov then
            d.rect(tx + 2 * s, L.nav_y + 2 * s, tw - 4 * s, L.nav_h - 4 * s, with_alpha(WHITE, 0.10), 3 * s)
        end
        d.font_text("sans", tx + tw * 0.5, L.nav_y + 10 * s, fit_line(d, "sans", string.upper(tab.label), fpx, tw - 16 * s), fpx, is_active and INK_DARK or INK_TEXT, 1)
        if p.left_pressed and hov and not is_active then
            on_select(tab)
        end
        tx = tx + tw
    end
end

local function render_settings_page(ctx, state, is_pengvin)
    local s_vm = ctx.settings
    if not s_vm then return false end
    ensure_fonts()

    if state.last_tab ~= s_vm.active_tab then
        state.last_tab = s_vm.active_tab
        state.scroll = 0.0
        state.dragging_id = nil
        state.selected_id = nil
        state.last_ctrl = "On Foot"
        state.map_scroll = 0
    end

    local d = viui.draw
    local L = ink_layout(ctx)
    local s, px, py = L.s, ctx.pointer.x, ctx.pointer.y
    local click, down = ctx.pointer.left_pressed, ctx.pointer.left_down
    if not down then state.dragging_id = nil end

    draw_backdrop(d, ctx)

    category_layout(L)
    local tabs = s_vm.tabs or {}
    local tab_count = #tabs
    local active_tab_label = is_pengvin and "Mods" or "Settings"
    local active_idx_1 = clamp(s_vm.active_tab or 1, 1, math.max(1, tab_count))

    if is_pengvin then
        if tabs[active_idx_1] then active_tab_label = tabs[active_idx_1].label end
        draw_text_tabs(d, ctx.pointer, L, tabs, active_idx_1, state, function(tab)
            viui.actions.settings_select_tab(tab.index)
        end)
    else
        local icon_sz = 40 * s
        local tab_step = math.min(64 * s, (L.list_w - 110 * s) / math.max(1, tab_count))
        local total_tabs_w = math.max(1, tab_count) * tab_step
        local strip = math.max(640 * s, total_tabs_w + 110 * s)
        local tabs_start_x = L.list_x + (strip - total_tabs_w) * 0.5
        local tab_y = L.nav_y + 3 * s
        local z_x = L.nav_x - 54 * s
        local c_x = L.list_x + strip - 28 * s
        local z_w = draw_keycap(d, z_x, tab_y + 6 * s, "Q", 28 * s, s, false)
        local c_w = draw_keycap(d, c_x, tab_y + 6 * s, "E", 28 * s, s, false)
        if click and tab_count > 1 then
            if point_in_rect(px, py, z_x - 4 * s, tab_y, z_w + 8 * s, 40 * s) then
                viui.actions.settings_select_tab((active_idx_1 - 2) % tab_count + 1)
            elseif point_in_rect(px, py, c_x - 4 * s, tab_y, c_w + 8 * s, 40 * s) then
                viui.actions.settings_select_tab(active_idx_1 % tab_count + 1)
            end
        end
        for i, tab in ipairs(tabs) do
            local tx = tabs_start_x + (i - 1) * tab_step + (tab_step - icon_sz) * 0.5
            local is_active = (tab.index == s_vm.active_tab)
            local hov = point_in_rect(px, py, tx - 5 * s, tab_y - 4 * s, icon_sz + 10 * s, icon_sz + 8 * s)
            if is_active then
                active_tab_label = tab.label
                d.image("assets/icon_tab_frame.png", tx - 7 * s, tab_y - 6 * s, icon_sz + 14 * s, icon_sz + 12 * s, WHITE)
            elseif hov then
                d.rect(tx - 4 * s, tab_y - 4 * s, icon_sz + 8 * s, icon_sz + 8 * s, with_alpha(WHITE, 0.12), 4 * s)
            end
            local icon_path = CAT_ICONS[((i - 1) % #CAT_ICONS) + 1]
            d.image(icon_path, tx, tab_y, icon_sz, icon_sz, is_active and INK_DARK or (hov and WHITE or with_alpha(WHITE, 0.90)))
            if click and hov and not is_active then
                viui.actions.settings_select_tab(tab.index)
            end
        end
        category_title(d, L, active_tab_label, L.list_x + strip * 0.5)
    end

    local sections = s_vm.sections or {}
    local total_h = math.max(0, #sections - 1) * L.sec_gap
    for _, sec in ipairs(sections) do
        total_h = total_h + (sec.title ~= "" and L.sec_hdr_h or 0) + #(sec.items or {}) * L.row_h
    end
    local max_scroll = math.max(0, total_h - L.list_h)
    if ctx.pointer.wheel ~= 0 and point_in_rect(px, py, L.list_x - 16 * s, L.list_y, L.list_w + 56 * s, L.list_h) then
        state.scroll = clamp(state.scroll - norm_wheel(ctx.pointer.wheel) * L.row_h, 0, max_scroll)
    end
    state.scroll = clamp(state.scroll, 0, max_scroll)

    draw_scrollbar_divider(d, L.div_x, L.list_y, L.list_h, state.scroll, max_scroll, L.list_h, total_h, s)

    local is_controls_tab = (not is_pengvin)
        and (string.find(string.lower(active_tab_label), "control") ~= nil)
        and (string.find(string.lower(active_tab_label), "controller") == nil)
    local focused, hovered = row_focus(sections, L.list_x, L.list_y, L.list_w, L.list_h, state.scroll,
        L.sec_hdr_h, L.row_h, L.sec_gap, px, py, state.selected_id, state.dragging_id, 0, click)
    state.selected_id = focused and focused.id
    local preview = hovered or focused
    if preview and preview.kind == "preview" then state.last_ctrl = preview.title end

    d.push_clip(L.list_x - 8 * s, L.list_y - 4 * s, L.list_w + 56 * s, L.list_h + 8 * s)
    local cy = L.list_y - state.scroll
    for _, sec in ipairs(sections) do
        if sec.title and sec.title ~= "" then
            draw_section_header(d, L, sec.title, cy)
            cy = cy + L.sec_hdr_h
        end
        for _, item in ipairs(sec.items or {}) do
            local vis = (cy + L.row_h >= L.list_y - 10 * s) and (cy <= L.list_y + L.list_h + 10 * s)
            if vis then
                local hov = hovered == item
                local selected = focused == item
                draw_row(d, L.list_x, cy, L.list_w, L.row_h, s, selected, hov)
                local disabled = item.disabled == true
                local fg = selected and INK_DARK or (disabled and INK_HEADER or INK_TEXT)
                d.font_text("sans", L.list_x + 27 * s, cy + (L.row_h - 28 * s) * 0.45, fit_line(d, "sans", item.title, 28 * s, L.list_w * 0.50), 28 * s, fg, 0)
                local value_y = cy + (L.row_h - 27 * s) * 0.45
                local kind = item.kind
                local val_cx = L.list_x + L.list_w * 0.72
                if kind == "bool" then
                    local txt = item.value_bool and "On" or "Off"
                    if selected and not disabled then
                        draw_chevron(d, L.list_x + L.list_w * 0.56, cy + L.row_h * 0.5, -1, 13 * s, INK_DARK)
                        draw_chevron(d, L.list_x + L.list_w * 0.88, cy + L.row_h * 0.5, 1, 13 * s, INK_DARK)
                    end
                    d.font_text("sans", val_cx, value_y, txt, 27 * s, fg, 1)
                    if selected and not disabled then
                        draw_option_pips(d, val_cx, cy + L.row_h - 10 * s, 2, item.value_bool and 2 or 1, s * 0.78)
                    end
                    if click and hov and not disabled then
                        viui.actions.settings_set_bool(item.id, not item.value_bool)
                    end
                elseif kind == "float" or kind == "int_slider" then
                    local minv = item.min or 0
                    local maxv = item.max or 1
                    local stepv = item.step or 1
                    local val = item.value_num or minv
                    local frac = (maxv > minv) and clamp((val - minv) / (maxv - minv), 0, 1) or 0
                    local tr_x = L.list_x + L.list_w * 0.54
                    local tr_w = L.list_w * 0.27
                    local tr_y = cy + L.row_h * 0.5
                    local track_col = selected and with_alpha(INK_DARK, 0.48) or with_alpha(WHITE, 0.28)
                    local fill_col = selected and INK_DARK or WHITE
                    d.line(tr_x, tr_y, tr_x + tr_w, tr_y, track_col, math.max(1, 1.6 * s))
                    d.line(tr_x, tr_y, tr_x + tr_w * frac, tr_y, fill_col, math.max(1, 2 * s))
                    local tx = tr_x + tr_w * frac
                    d.line(tx - 3.5 * s, tr_y + 9 * s, tx + 3.5 * s, tr_y - 9 * s, fill_col, math.max(3.0, 5 * s))
                    d.triangle(tx - 6 * s, tr_y + 13 * s, tx - 3 * s, tr_y - 2 * s, tx + 3 * s, tr_y, fill_col)
                    local val_str = (kind == "float") and string.format("%.2f", val) or tostring(math.floor(val + 0.5))
                    d.font_text("sans", L.list_x + L.list_w * 0.955, value_y, val_str, 27 * s, fg, 2)
                    if hov and click and not disabled and point_in_rect(px, py, tr_x - 10 * s, cy, tr_w + 20 * s, L.row_h) then
                        state.dragging_id = item.id
                    end
                    if state.dragging_id == item.id and down and not disabled then
                        local nf = clamp((px - tr_x) / tr_w, 0, 1)
                        local nv = minv + nf * (maxv - minv)
                        if kind == "float" then
                            viui.actions.settings_set_float(item.id, nv)
                        else
                            local snapped = minv + math.floor(((nv - minv) / math.max(1, stepv)) + 0.5) * stepv
                            viui.actions.settings_set_int(item.id, math.floor(clamp(snapped, minv, maxv) + 0.5))
                        end
                    end
                elseif kind == "enum" or kind == "int" then
                    local txt = (item.value_label and item.value_label ~= "") and item.value_label or tostring(math.floor((item.value_num or 0) + 0.5))
                    if selected and not disabled then
                        draw_chevron(d, L.list_x + L.list_w * 0.56, cy + L.row_h * 0.5, -1, 13 * s, INK_DARK)
                        draw_chevron(d, L.list_x + L.list_w * 0.88, cy + L.row_h * 0.5, 1, 13 * s, INK_DARK)
                    end
                    d.font_text("sans", val_cx, value_y, fit_line(d, "sans", txt, 27 * s, L.list_w * 0.28), 27 * s, fg, 1)
                    local pip_n = item.option_count or (item.options and #item.options or 0)
                    if selected and not disabled and pip_n > 1 then
                        draw_option_pips(d, val_cx, cy + L.row_h - 10 * s, pip_n, item.selected_option or 1, s * 0.78)
                    end
                    if click and hov and not disabled then
                        if kind == "enum" then
                            local max_i = math.max(1, (item.enum_max or 0) + 1)
                            local cur_i = item.enum_idx or 0
                            local delta = (px < val_cx) and -1 or 1
                            viui.actions.settings_set_enum(item.id, (cur_i + delta) % max_i)
                        else
                            local val = math.floor((item.value_num or 0) + 0.5)
                            local st = item.step or 1
                            local delta = (px < val_cx) and -st or st
                            local nv = clamp(val + delta, item.min or -99999, item.max or 99999)
                            viui.actions.settings_set_int(item.id, math.floor(nv + 0.5))
                        end
                    end
                elseif kind == "action" then
                    d.font_text("sans", val_cx, value_y, is_pengvin and "Run" or "Edit", 27 * s, fg, 1)
                    if click and hov and not disabled then
                        viui.actions.settings_trigger(item.id)
                    end
                elseif kind == "preview" then
                    d.font_text("sans", val_cx, value_y, "View", 27 * s, selected and INK_DARK or INK_MUTED, 1)
                end
            end
            cy = cy + L.row_h
        end
        cy = cy + L.sec_gap
    end
    d.pop_clip()

    if is_controls_tab then
        draw_control_map(d, L, state, ctx.pointer)
    else
        local info = state.dragging_id and focused or hovered or focused
        if info then
            draw_heading(d, L, L.list_y, info.title or active_tab_label, 43 * s)
            draw_hrule(d, L.right_x, L.list_y + 60 * s, L.right_w, 0.40)
            local after_y = L.list_y + 80 * s
            if is_pengvin and info.value_label and info.value_label ~= "" then
                d.font_text("sans", L.right_x, after_y, "VALUE:  " .. fit_line(d, "sans", info.value_label, 20 * s, L.right_w - 80 * s), 20 * s, INK_HEADER, 0)
                after_y = after_y + 34 * s
            end
            local desc = (info.desc and info.desc ~= "") and info.desc or "Adjust this option to customize gameplay and visuals."
            after_y = draw_wrapped(d, "sans", L.right_x, after_y, L.right_w, desc, 21 * s, INK_TEXT, 29 * s)
            if info.disabled and info.disabled_reason and info.disabled_reason ~= "" then
                after_y = draw_wrapped(d, "sans", L.right_x, after_y + 12 * s, L.right_w, info.disabled_reason, 19 * s, INK_VERMILION, 26 * s)
            end
            if info.options and #info.options > 0 then
                local oy = after_y + 24 * s
                local ostep = 32 * s
                local visible = math.max(0, math.floor((L.list_y + L.list_h - oy) / ostep))
                local first = clamp((info.selected_option or 1) - math.floor(visible / 2), 1, math.max(1, #info.options - visible + 1))
                for oi = first, math.min(#info.options, first + visible - 1) do
                    local opt = fit_line(d, "sans", info.options[oi], 20 * s, L.right_w)
                    d.font_text("sans", L.right_x, oy, opt, 20 * s, oi == info.selected_option and INK_TEXT or INK_MUTED, 0)
                    oy = oy + ostep
                end
            end
        end
    end

    local legend = {}
    if is_pengvin then
        legend[#legend + 1] = { key = "R", label = "Next Pack", on_click = function() viui.actions.next_pack() end }
        legend[#legend + 1] = { label = "Stock PengVIn", width = 148, on_click = function() viui.actions.settings_toggle_stock() end }
    else
        if not is_controls_tab and viui.actions.settings_restore_defaults then
            legend[#legend + 1] = { label = "Restore Defaults", width = 166, on_click = function() viui.actions.settings_restore_defaults() end }
        end
        legend[#legend + 1] = { label = "Stock UI", width = 112, on_click = function() viui.actions.settings_toggle_stock() end }
    end
    legend[#legend + 1] = { key = "Esc", label = "Back", on_click = function() viui.actions.settings_back() end }
    draw_legend_items(d, ctx.pointer, L, legend)
    return true
end

function on_render_settings(ctx)
    return render_settings_page(ctx, settings_state, false)
end

function on_render_pengvin(ctx)
    return render_settings_page(ctx, pengvin_state, true)
end

--------------------------------------------------------------------------------
-- 4. HELP (`on_render_help`) — unified shell + rich text runs
--------------------------------------------------------------------------------

local help_view = { list = 0, page = 0, first_tab = 1 }

function on_render_help(ctx)
    local help, p, d = ctx.help, ctx.pointer, viui.draw
    if not help or not help.active or not help.vm_attached or #(help.categories or {}) == 0 or #(help.articles or {}) ~= help.entry_count then
        help_view.category = nil
        return false
    end
    local current
    for i, cat in ipairs(help.categories) do
        if cat.active then current = i end
    end
    if not current then return false end
    ensure_fonts()
    local L = ink_layout(ctx)
    local s = L.s
    local changed = help_view.category ~= help.primary_index or help_view.scale ~= s or help_view.tab_count ~= #help.categories
    help_view.tab_count = #help.categories
    local selected = changed or help_view.ordinal ~= help.secondary_index
    if changed then help_view.list = 0 end
    if selected then help_view.page = 0 end
    help_view.category, help_view.ordinal, help_view.scale = help.primary_index, help.secondary_index, s
    local wheel = norm_wheel(p.wheel)

    draw_backdrop(d, ctx)
    category_layout(L)
    draw_text_tabs(d, p, L, help.categories, current, help_view, function(cat)
        viui.actions.help_select(cat.source_index, 0)
    end)

    -- Left column: sectioned article list
    local rows, height = {}, 0
    local function add(label, art)
        local px_sz = math.round((art and 28 or 23) * s)
        local lines = wrap_lines(d, "sans", label, px_sz, L.list_w - 56 * s)
        local step = (art and 36 or 28) * s
        local rh = #lines * step + (art and 36 or 18) * s
        table.insert(rows, { top = height, h = rh, lines = lines, px = px_sz, step = step, art = art })
        if selected and art and art.active then
            help_view.list = clamp(help_view.list, height + rh - L.list_h, height)
        end
        height = height + rh
    end
    for _, section in ipairs(help.sections or {}) do
        if section.label ~= "" then add(string.upper(section.label), nil) end
        for _, art in ipairs(section.articles or {}) do add(art.label, art) end
    end
    local inside_list = point_in_rect(p.x, p.y, L.list_x, L.list_y, L.list_w, L.list_h)
    local list_max = math.max(0, height - L.list_h)
    help_view.list = clamp(help_view.list - (inside_list and wheel or 0) * L.row_h, 0, list_max)
    draw_scrollbar_divider(d, L.div_x, L.list_y, L.list_h, help_view.list, list_max, L.list_h, height, s)

    d.push_clip(L.list_x - 8 * s, L.list_y - 4 * s, L.list_w + 56 * s, L.list_h + 8 * s)
    for _, row in ipairs(rows) do
        local cy, art = L.list_y + row.top - help_view.list, row.art
        if cy + row.h > L.list_y and cy < L.list_y + L.list_h then
            local hov = art and inside_list and point_in_rect(p.x, p.y, L.list_x, cy, L.list_w, row.h)
            if hov and p.left_pressed then
                viui.actions.help_select(help.primary_index, art.ordinal)
            end
            if art then
                draw_row(d, L.list_x, cy, L.list_w, row.h, s, art.active, hov)
                for i, line in ipairs(row.lines) do
                    d.font_text("sans", L.list_x + 22 * s, cy + 20 * s + (i - 1) * row.step, line, row.px, art.active and INK_DARK or INK_TEXT, 0)
                end
            else
                for i, line in ipairs(row.lines) do
                    d.font_text("sans", L.list_x + 12 * s, cy + 9 * s + (i - 1) * row.step, line, row.px, INK_HEADER, 0)
                end
            end
        end
    end
    d.pop_clip()

    -- Right column: independently scrollable reader
    local title_px, body_px = math.round(43 * s), math.round(24 * s)
    local title_step, body_step = 56 * s, 34 * s
    local heading = wrap_lines(d, "serif", help.title or "", title_px, L.right_w - 16 * s)
    local body_lines, rich_lines
    if has_rich_runs(help.runs) then
        body_lines, rich_lines = layout_help_runs(d, help.runs, body_px, L.right_w - 16 * s, s)
    else
        body_lines = wrap_lines(d, "sans", help.description or "", body_px, L.right_w - 16 * s)
    end
    help_view.layout = { body = body_lines, rich = rich_lines }
    local rule_off = #heading * title_step + 14 * s
    local body_off = rule_off + 24 * s
    local reader_h = body_off + #body_lines * body_step
    local page_max = math.max(0, reader_h - L.list_h)
    local inside_page = point_in_rect(p.x, p.y, L.right_x - 16 * s, L.list_y, L.right_w + 32 * s, L.list_h)
    help_view.page = clamp(help_view.page - (inside_page and wheel or 0) * body_step * 3, 0, page_max)

    d.push_clip(L.right_x - 8 * s, L.list_y, L.right_w + 24 * s, L.list_h)
    local top = L.list_y - help_view.page
    for i, line in ipairs(heading) do
        local ly = top + (i - 1) * title_step
        if ly >= L.list_y - 0.01 and ly + title_px <= L.list_y + L.list_h then
            draw_heading(d, L, ly, line, title_px)
        end
    end
    if top + rule_off >= L.list_y and top + rule_off < L.list_y + L.list_h then
        draw_hrule(d, L.right_x, top + rule_off, L.right_w, 0.42)
    end
    for i, line in ipairs(body_lines) do
        local ly = top + body_off + (i - 1) * body_step
        if ly + (rich_lines and body_step or body_px) > L.list_y + L.list_h + 0.01 then break end
        if ly >= L.list_y - 0.01 then
            if rich_lines then
                draw_help_line(d, rich_lines[i], L.right_x, ly, body_step, body_px, s)
            else
                d.font_text("sans", L.right_x, ly, line, body_px, INK_TEXT, 0)
            end
        end
    end
    d.pop_clip()
    if page_max > 0 then
        draw_scrollbar_divider(d, L.right_x + L.right_w + 6 * s, L.list_y, L.list_h, help_view.page, page_max, L.list_h, reader_h, s)
    end

    d.font_text("sans", L.list_x, L.legend_y + 4 * s, string.format("%d / %d", (help.secondary_index or 0) + 1, help.entry_count or 0), 21 * s, INK_MUTED, 0)
    draw_legend_items(d, p, L, {
        { key = "Esc", label = "Back", on_click = viui.actions.help_back },
    })
    return true
end

--------------------------------------------------------------------------------
-- 5. SAVE / LOAD (`on_render_saveload`) — unified shell + confirmation modal
--------------------------------------------------------------------------------

local save_view = { list = 0, page = 0, confirm = nil }

function on_saveload_dismiss_confirm()
    if not save_view.confirm then return false end
    save_view.confirm = nil
    return true
end

function on_render_saveload(ctx)
    local page, p, d = ctx.saveload, ctx.pointer, viui.draw
    if not page or not page.active then
        save_view.mode = nil
        save_view.confirm = nil
        return false
    end
    ensure_fonts()
    local L = ink_layout(ctx)
    local s = L.s
    local heading = page.mode == "load" and "LOAD GAME" or "SAVE GAME"

    draw_backdrop(d, ctx)
    d.image("assets/brush_tab.png", L.nav_x - 6 * s, L.nav_y - 4 * s, 210 * s, L.nav_h + 8 * s, WHITE)
    d.font_text("sans", L.nav_x + 99 * s, L.nav_y + 10 * s, heading, 24 * s, INK_DARK, 1)
    draw_hrule(d, L.rule_x, L.rule_y, L.rule_w, 0.48)

    if not page.vm_attached then
        save_view.mode = nil
        save_view.confirm = nil
        d.font_text("serif", L.list_x, L.list_y, "LOADING...", 36 * s, INK_TEXT, 0)
        return true
    end

    local selected = page.slots[page.selected_index]
    local slot = selected and selected.physical_slot
    local reset = save_view.mode ~= page.mode or save_view.scale ~= s
    local changed = reset or save_view.slot ~= slot or save_view.index ~= page.selected_index
    if reset then save_view.list = 0; save_view.confirm = nil end
    if changed then save_view.page = 0; save_view.confirm = nil end
    if not page.ready then save_view.confirm = nil end
    save_view.mode, save_view.scale = page.mode, s
    save_view.slot, save_view.index = slot, page.selected_index

    local wheel = norm_wheel(p.wheel)
    local bg_p = save_view.confirm and { x = -1000, y = -1000, wheel = 0, left_pressed = false } or p

    -- Left column: slot list
    local rows, height = {}, 0
    local title_px, meta_px = math.round(27 * s), math.round(18 * s)
    local lstep = 34 * s
    for i, sl in ipairs(page.slots or {}) do
        local badge = sl.is_damaged and "DAMAGED" or (sl.is_autosave and "AUTOSAVE" or "")
        local stamp = (sl.date or "") .. "  " .. (sl.time or "")
        local lines = wrap_lines(d, "sans", sl.title or "", title_px, L.list_w - 220 * s)
        local rh = math.max(L.row_h, #lines * lstep + 20 * s)
        rows[i] = { top = height, h = rh, lines = lines, stamp = stamp, badge = badge }
        if changed and i == page.selected_index then
            save_view.list = clamp(save_view.list, height + rh - L.list_h, height)
        end
        height = height + rh
    end
    local inside_list = point_in_rect(bg_p.x, bg_p.y, L.list_x, L.list_y, L.list_w, L.list_h)
    local list_max = math.max(0, height - L.list_h)
    save_view.list = clamp(save_view.list - (inside_list and wheel or 0) * L.row_h, 0, list_max)
    draw_scrollbar_divider(d, L.div_x, L.list_y, L.list_h, save_view.list, list_max, L.list_h, height, s)

    d.push_clip(L.list_x - 8 * s, L.list_y - 4 * s, L.list_w + 56 * s, L.list_h + 8 * s)
    for i, row in ipairs(rows) do
        local cy = L.list_y + row.top - save_view.list
        if cy < L.list_y + L.list_h and cy + row.h > L.list_y then
            local active = i == page.selected_index
            local hov = inside_list and point_in_rect(bg_p.x, bg_p.y, L.list_x, cy, L.list_w, row.h)
            if hov and bg_p.left_pressed then viui.actions.saveload_select(page.slots[i].index) end
            draw_row(d, L.list_x, cy, L.list_w, row.h, s, active, hov)
            local fg = active and INK_DARK or INK_TEXT
            local sub = active and with_alpha(INK_DARK, 0.72) or INK_MUTED
            for j, line in ipairs(row.lines) do
                d.font_text("sans", L.list_x + 22 * s, cy + (row.h - #row.lines * lstep) * 0.5 + (j - 1) * lstep, line, title_px, fg, 0)
            end
            d.font_text("sans", L.list_x + L.list_w - 18 * s, cy + 12 * s, fit_line(d, "sans", row.stamp, meta_px, 190 * s), meta_px, sub, 2)
            if row.badge ~= "" then
                d.font_text("sans", L.list_x + L.list_w - 18 * s, cy + 36 * s, row.badge, 16 * s, active and INK_VERMILION or INK_HEADER, 2)
            end
        end
    end
    d.pop_clip()

    -- Right column: scrollable selected slot metadata + description
    if selected then
        local title_px, body_px = math.round(43 * s), math.round(23 * s)
        local title_step, body_step = 56 * s, 32 * s
        local title_lines = wrap_lines(d, "serif", selected.title or "", title_px, L.right_w)
        local stamp = (selected.date or "") .. (selected.time ~= "" and ("  •  " .. selected.time) or "")
        local desc_lines = wrap_lines(d, "sans", selected.description or "", body_px, L.right_w - 8 * s)
        save_view.layout = { body = desc_lines }
        local rule_off = #title_lines * title_step + 6 * s
        local meta_off = rule_off + 16 * s
        local body_off = meta_off + (stamp ~= "" and 30 * s or 0) + ((selected.mission_title and selected.mission_title ~= "") and 32 * s or 0) + 8 * s
        local total_detail_h = body_off + #desc_lines * body_step
        local detail_max = math.max(0, total_detail_h - L.list_h)
        local inside_detail = point_in_rect(bg_p.x, bg_p.y, L.right_x - 16 * s, L.list_y, L.right_w + 32 * s, L.list_h)
        save_view.page = clamp(save_view.page - (inside_detail and wheel or 0) * body_step * 3, 0, detail_max)

        d.push_clip(L.right_x - 4 * s, L.list_y, L.right_w + 8 * s, L.list_h)
        local top = L.list_y - save_view.page
        for i, line in ipairs(title_lines) do
            local ly = top + (i - 1) * title_step
            if ly >= L.list_y - 0.01 and ly + title_px <= L.list_y + L.list_h then
                draw_heading(d, L, ly, line, title_px)
            end
        end
        if top + rule_off >= L.list_y and top + rule_off < L.list_y + L.list_h then
            draw_hrule(d, L.right_x, top + rule_off, L.right_w, 0.42)
        end
        local my = top + meta_off
        if stamp ~= "" then
            if my >= L.list_y - 0.01 and my + 19 * s <= L.list_y + L.list_h then
                d.font_text("sans", L.right_x, my, stamp, 19 * s, INK_HEADER, 0)
            end
            my = my + 30 * s
        end
        if selected.mission_title and selected.mission_title ~= "" then
            if my >= L.list_y - 0.01 and my + 21 * s <= L.list_y + L.list_h then
                d.font_text("sans", L.right_x, my, selected.mission_title, 21 * s, INK_MUTED, 0)
            end
        end
        for i, line in ipairs(desc_lines) do
            local ly = top + body_off + (i - 1) * body_step
            if ly + body_px > L.list_y + L.list_h then break end
            if ly >= L.list_y - 0.01 then
                d.font_text("sans", L.right_x, ly, line, body_px, INK_TEXT, 0)
            end
        end
        d.pop_clip()
        if detail_max > 0 then
            draw_scrollbar_divider(d, L.right_x + L.right_w + 6 * s, L.list_y, L.list_h, save_view.page, detail_max, L.list_h, total_detail_h, s)
        end
    end

    d.font_text("sans", L.list_x, L.legend_y + 4 * s, string.format("%d / %d", page.selected_index or 0, page.slot_count or 0), 21 * s, INK_MUTED, 0)
    local act_label = selected and selected.action == "overwrite" and "OVERWRITE" or (page.mode == "load" and "LOAD" or "SAVE")
    local can_primary = page.ready and selected and selected.can_action and not save_view.confirm
    local can_delete = page.ready and selected and selected.can_delete and not save_view.confirm
    draw_legend_items(d, p, L, {
        { label = "Delete", width = 112, enabled = can_delete, on_click = function() save_view.confirm = { kind = "delete", slot = slot, title = selected.title } end },
        { label = act_label, width = 136, primary = true, enabled = can_primary, on_click = function()
            if selected.action == "save" then
                viui.actions.saveload_confirm(slot)
            else
                save_view.confirm = { kind = selected.action, slot = slot, title = selected.title }
            end
        end },
        { key = "Esc", label = "Back", on_click = function()
            if not on_saveload_dismiss_confirm() then viui.actions.saveload_back() end
        end },
    })

    if save_view.confirm then
        local cf = save_view.confirm
        d.rect(0, 0, L.sw, L.sh, with_alpha(INK_DARK, 0.72), 0)
        local cw, ch = 620 * s, 268 * s
        local cx, cy = (L.sw - cw) * 0.5, (L.sh - ch) * 0.5
        d.rect(cx, cy, cw, ch, with_alpha(INK_DARK, 0.96), 3 * s)
        d.outline(cx, cy, cw, ch, INK_VERMILION, 3 * s, 1.0)
        local ctitle = cf.kind == "delete" and "DELETE SAVE?" or (cf.kind == "overwrite" and "OVERWRITE SAVE?" or "LOAD SAVE?")
        draw_diamond(d, cx + 38 * s, cy + 54 * s, 10 * s, INK_VERMILION)
        d.font_text("serif", cx + 62 * s, cy + 32 * s, ctitle, 34 * s, INK_TEXT, 0)
        draw_hrule(d, cx + 28 * s, cy + 88 * s, cw - 56 * s)
        d.font_text("sans", cx + 34 * s, cy + 112 * s, fit_line(d, "sans", cf.title or "", 23 * s, cw - 68 * s), 23 * s, INK_MUTED, 0)
        if draw_pill_btn(d, p, cx + 64 * s, cy + ch - 78 * s, 210 * s, 48 * s, "CONFIRM", s, true, true) then
            if cf.kind == "delete" then
                viui.actions.saveload_delete(cf.slot)
            else
                viui.actions.saveload_confirm(cf.slot)
            end
            save_view.confirm = nil
        end
        if draw_pill_btn(d, p, cx + cw - 274 * s, cy + ch - 78 * s, 210 * s, 48 * s, "CANCEL", s, true, false) then
            save_view.confirm = nil
        end
    end
    return true
end

--------------------------------------------------------------------------------
-- 6. ALERT MODAL (`on_render_alert`) — centered Ink & Blade modal
--------------------------------------------------------------------------------

local alert_scroll, alert_title, alert_body = 0, nil, nil

function on_render_alert(ctx)
    local alert, p, d = ctx.alert, ctx.pointer, viui.draw
    if not alert or not alert.active then
        alert_title, alert_body = nil, nil
        return false
    end
    ensure_fonts()
    local L = ink_layout(ctx)
    local s = L.s
    local w, h = 880 * s, 500 * s
    local x, y = (L.sw - w) * 0.5, (L.sh - h) * 0.5
    local left, inner = x + 44 * s, w - 88 * s
    local top, bottom = y + 28 * s, y + h - 104 * s
    local body_w = inner - 16 * s
    local heading = wrap_lines(d, "serif", alert.title or "", 38 * s, body_w - 40 * s)
    local title_step, body_px, step = 48 * s, 24 * s, 32 * s
    local lines = wrap_lines(d, "sans", alert.body or "", body_px, body_w)
    -- Keep short headings fixed. Long headings scroll with the body at full size.
    local body_offset = #heading * title_step + 42 * s
    local scroll_top = #heading > 3 and top or top + body_offset
    local limit = math.max(0, top + body_offset + #lines * step - bottom)
    if alert_title ~= alert.title or alert_body ~= alert.body then
        alert_scroll = 0
        alert_title, alert_body = alert.title, alert.body
    end
    if point_in_rect(p.x, p.y, left, scroll_top, inner, bottom - scroll_top) then
        alert_scroll = alert_scroll - norm_wheel(p.wheel) * step * 3
    end
    alert_scroll = clamp(alert_scroll, 0, limit)

    draw_backdrop(d, ctx)
    d.rect(x, y, w, h, with_alpha(INK_DARK, 0.96), 3 * s)
    d.outline(x, y, w, h, with_alpha(INK_TEXT, 0.20), 3 * s, 1.0)
    local heading_y = top - (#heading > 3 and alert_scroll or 0)
    d.push_clip(left - 4 * s, top, inner, bottom - top)
    draw_diamond(d, left + 10 * s, heading_y + title_step * 0.5, 13 * s, INK_VERMILION)
    for i, line in ipairs(heading) do
        local ly = heading_y + (i - 1) * title_step
        if ly >= bottom then break end
        if ly + title_step > top then
            d.font_text("serif", left + 38 * s, ly, line, 38 * s, INK_TEXT, 0)
        end
    end
    draw_hrule(d, left, heading_y + body_offset - 22 * s, body_w)
    d.pop_clip()
    local body_y = top + body_offset - alert_scroll
    d.push_clip(left, scroll_top, body_w, bottom - scroll_top)
    for i = math.max(1, math.floor((scroll_top - body_y) / step) + 1), #lines do
        local ly = body_y + (i - 1) * step
        if ly >= bottom then break end
        d.font_text("sans", left, ly, lines[i], body_px, INK_TEXT, 0)
    end
    d.pop_clip()
    if limit > 0 then
        local visible = bottom - scroll_top
        draw_scrollbar_divider(d, left + inner, scroll_top, visible, alert_scroll, limit, visible, visible + limit, s)
    end

    local bw, bh, gap = 240 * s, 48 * s, 16 * s
    local right, by = x + w - 44 * s, y + h - 76 * s
    local function button_label(label, suffix)
        local width = bw - 16 * s - d.font_measure("sans", suffix, 19 * s)
        return fit_line(d, "sans", string.upper(label), 19 * s, width) .. suffix
    end
    if alert.has_cancel then
        if draw_pill_btn(d, p, right - 2 * bw - gap, by, bw, bh, button_label(alert.cancel_label, " [Esc]"), s, true, false) then
            viui.actions.alert_cancel()
        end
    end
    if draw_pill_btn(d, p, right - bw, by, bw, bh, button_label(alert.confirm_label, " [Enter]"), s, true, true) then
        viui.actions.alert_confirm()
    end
    return true
end

--------------------------------------------------------------------------------
-- 7. PHOTO STUDIO (`on_render_photo`) — Ink & Blade rail, clear camera view
--------------------------------------------------------------------------------

local PHOTO_TABS = { "Camera", "Effects", "Lighting", "Vehicle", "Overlays" }
local photo_drag, photo_hold, photo_drag_live
local photo_scroll, photo_tab, photo_selected = 0, nil, nil

local function photo_text(d, x, y, text, px, width, color, align, font)
    font = font or "sans"
    local size = px * math.min(1, width / math.max(1, d.font_measure(font, text, px)))
    d.font_text(font, x, y + (px - size) / 2, text, size, color, align)
end

local function photo_button(d, p, x, y, w, h, label, enabled, accent, within)
    local hover = enabled and within ~= false and point_in_rect(p.x, p.y, x, y, w, h)
    d.rect(x, y, w, h, (hover or accent) and INK_VERMILION or HAIRLINE, 4)
    photo_text(d, x + w / 2, y + (h - 12) / 2, label, 12, w - 6,
        enabled and INK_TEXT or with_alpha(INK_MUTED, 0.6), 1)
    return hover and p.left_pressed
end

local function photo_row(d, ui, p, row, x, y, w, list_y, list_h, dt)
    local h, right = 50, x + w - 8
    local within = point_in_rect(p.x, p.y, x, list_y, w, list_h)
    local hover = within and not row.disabled and point_in_rect(p.x, p.y, x, y, w, h)
    local ink = row.disabled and with_alpha(INK_MUTED, 0.6) or INK_TEXT
    draw_row(d, x, y, w - 6, h, 0.5, row.selected, hover)
    if row.selected then ink = INK_DARK end

    local clicked = false
    local function step_button(bx, bw, label, delta, accent)
        if photo_button(d, p, bx, y + 10, bw, 25, label, not row.disabled, accent, within)
            and hover then
            ui.photo_step(row.index, delta)
            clicked = true
            if row.kind ~= "toggle" and p.left_down then
                photo_hold = { row = row.index, delta = delta, delay = 0.32 }
            end
        elseif photo_hold and photo_hold.row == row.index and photo_hold.delta == delta
            and hover and point_in_rect(p.x, p.y, bx, y + 10, bw, 25) then
            photo_hold.delay = photo_hold.delay - dt
            if photo_hold.delay <= 0 then
                ui.photo_step(row.index, delta)
                photo_hold.delay = photo_hold.delay + 0.055
            end
            photo_hold.live = true
        end
    end

    local name_y = y + 17
    local label_width = w - 92
    if row.kind == "slider" then
        name_y, label_width = y + 14, w - 148
        step_button(right - 102, 24, "‹", -1)
        step_button(right - 24, 24, "›", 1)
        photo_text(d, right - 51, y + 15, row.value, 14, 46, ink, 1)
        local bx, bw, by = x + 12, w - 24, y + 39
        local center = row.meter_start_frac
        local start = center > 0.05 and center < 0.95 and center or 0
        local v = row.meter_frac
        if hover and p.left_pressed and point_in_rect(p.x, p.y, bx, by - 4, bw, 14) then
            photo_drag, clicked = row.index, true
        end
        if photo_drag == row.index and not row.disabled then
            v = clamp((p.x - bx) / bw, 0, 1)
            photo_drag_live = true
            ui.photo_set_frac(row.index, v)
        end
        d.rect(bx, by, bw, 3, HAIRLINE, 1)
        if v ~= start then
            d.rect(bx + bw * math.min(v, start), by, bw * math.abs(v - start), 3,
                row.disabled and INK_MUTED or INK_VERMILION, 1)
        end
        if start > 0 then d.rect(bx + bw * start - 1, by - 2, 2, 7, INK_MUTED, 1) end
        d.rect(bx + bw * v - 4, by - 3, 8, 9, ink, 4)
    elseif row.kind == "toggle" then
        step_button(right - 54, 54, row.toggle_on and "ON" or "OFF",
            row.toggle_on and -1 or 1, row.toggle_on and not row.disabled)
    elseif row.kind == "enum" then
        label_width = w - 184
        local pill_x = right - 151
        d.rect(pill_x, y + 10, 112, 25, HAIRLINE, 4)
        step_button(pill_x, 20, "‹", -1)
        step_button(pill_x + 92, 20, "›", 1)
        photo_text(d, pill_x + 56, y + 16, row.value, 14, 69, ink, 1)
        photo_text(d, right, y + 17, row.enum_index .. "/" .. row.enum_count, 12, 35, row.selected and INK_DARK or INK_MUTED, 2)
    else
        label_width = w - 135
        local status = row.value ~= "" and row.value or "+"
        d.outline(right - 106, y + 10, 106, 25, HAIRLINE, 4, 1)
        photo_text(d, right - 53, y + 16, status, 14, 94, ink, 1)
    end
    photo_text(d, x + 12, name_y, row.label, 16, label_width, ink, 0)
    if hover and p.left_pressed and not clicked then
        if row.kind == "slot" and row.selected then
            ui.photo_activate_row(row.index)
        else
            ui.photo_select_row(row.index)
        end
    end
end

local function photo_hints(d, photo, sw, sh, panel_right)
    local hints, restore = {}, nil
    for _, prompt in ipairs(photo.prompts or {}) do
        local label = string.upper(prompt.label)
        if string.find(label, "DELETE LIGHT", 1, true) then
            restore = "DELETE LIGHT"
        elseif string.find(label, "RESTORE", 1, true) then
            restore = restore or "RESTORE"
        elseif label ~= "" and label ~= "PREV TAB" and label ~= "NEXT TAB" then
            label = label:gsub("RESET CAMERA", "RESET CAM"):gsub("SAVE PHOTO", "SAVE")
            table.insert(hints, label .. (prompt.key ~= "" and "  [" .. prompt.key .. "]" or ""))
        end
    end
    local available = sw - panel_right - 40
    if #hints > 0 and available > 100 then
        local caption = table.concat(hints, "    ·    ")
        local lines = wrap_lines(d, "sans", caption, 14, available - 24)
        local bw = 0
        for _, line in ipairs(lines) do bw = math.max(bw, d.font_measure("sans", line, 14)) end
        local bh = #lines * 18 + 14
        local x, y = sw - 20 - bw - 24, sh - 20 - bh
        d.rect(x, y, bw + 24, bh, with_alpha(INK_DARK, 0.88), 4)
        d.outline(x, y, bw + 24, bh, HAIRLINE, 4, 1)
        for i, line in ipairs(lines) do
            d.font_text("sans", x + bw + 12, y + 7 + (i - 1) * 18, line, 14, INK_TEXT, 2)
        end
    end
    return restore
end

function on_render_photo(ctx)
    local photo, p, d, ui = ctx.photo, ctx.pointer, viui.draw, viui.actions
    if not photo or not photo.active or photo.ui_hidden then
        photo_scroll, photo_tab, photo_selected, photo_drag, photo_hold = 0, nil, nil, nil, nil
        return photo ~= nil and photo.active
    end
    if ctx.photo_reset then photo_scroll, photo_tab, photo_selected = 0, nil, nil end
    if not p.left_down or p.left_released or p.left_pressed or photo_tab ~= photo.active_tab then
        photo_drag, photo_hold = nil, nil
    end
    photo_drag_live = false
    if photo_hold then photo_hold.live = false end
    ensure_fonts()
    local sw, sh = ctx.screen.width, ctx.screen.height
    local x, y = 20, 20
    local w, h = math.max(336, math.min(392, math.floor(sw * 0.285))), math.min(684, sh - 40)
    local left, inner, bottom = x + 12, w - 24, y + h
    local right = left + inner
    ui.set_photo_capture_zone(x, y, w, h)

    draw_backdrop(d, ctx, x, y, w, h)
    d.outline(x, y, w, h, with_alpha(INK_TEXT, 0.16), 5, 1)
    draw_diamond(d, left + 9, y + 28, 10, INK_VERMILION)
    photo_text(d, left + 24, y + 16, "PHOTO STUDIO", 22, inner - 174, INK_TEXT, 0, "serif")
    local title = photo.tab_title ~= "" and photo.tab_title or PHOTO_TABS[photo.active_tab + 1] or ""
    d.rect(right - 134, y + 16, 75, 24, HAIRLINE, 4)
    photo_text(d, right - 96.5, y + 22, string.upper(title), 12, 67, INK_MUTED, 1)
    if photo_button(d, p, right - 54, y + 16, 25, 24, "‹ Q", true) then ui.photo_action("prev_tab") end
    if photo_button(d, p, right - 25, y + 16, 25, 24, "E ›", true) then ui.photo_action("next_tab") end

    local tab_w = inner / #PHOTO_TABS
    draw_hrule(d, left, y + 81, inner)
    for i, label in ipairs(PHOTO_TABS) do
        local tx = left + (i - 1) * tab_w
        local active = photo.active_tab == i - 1
        local hover = point_in_rect(p.x, p.y, tx, y + 49, tab_w, 31) and p.x < tx + tab_w
        if hover and p.left_pressed then ui.photo_select_tab(i - 1) end
        if active then
            d.image("assets/brush_tab.png", tx + 1, y + 48, tab_w - 2, 31, WHITE)
        elseif hover then
            d.rect(tx + 3, y + 49, tab_w - 6, 30, HAIRLINE, 3)
        end
        photo_text(d, tx + tab_w / 2, y + 57, label, 14, tab_w - 10, active and INK_DARK or (hover and INK_TEXT or INK_MUTED), 1)
    end

    local list_y, footer_y, step = y + 93, bottom - 93, 54
    local list_h = math.max(0, footer_y - list_y - 8)
    local limit = math.max(0, #(photo.rows or {}) * step - list_h)
    if photo_tab ~= photo.active_tab then photo_scroll, photo_selected = 0, nil end
    if photo_selected ~= photo.selected_row then
        for i, row in ipairs(photo.rows or {}) do
            if row.index == photo.selected_row then
                local top = (i - 1) * step
                photo_scroll = clamp(photo_scroll, top + step - list_h, top)
                break
            end
        end
    end
    photo_tab, photo_selected = photo.active_tab, photo.selected_row
    local wheel = norm_wheel(p.wheel)
    if not photo_drag and point_in_rect(p.x, p.y, left, list_y, inner, list_h) then
        photo_scroll = photo_scroll - wheel * step
    end
    photo_scroll = clamp(photo_scroll, 0, limit)
    if list_h > 0 then
        d.push_clip(left, list_y, inner, list_h)
        for i = math.floor(photo_scroll / step) + 1, #(photo.rows or {}) do
            local ry = list_y + (i - 1) * step - photo_scroll
            if ry >= list_y + list_h then break end
            photo_row(d, ui, p, photo.rows[i], left, ry, inner - 7, list_y, list_h, ctx.time.dt)
        end
        d.pop_clip()
        if limit > 0 then
            draw_scrollbar_divider(d, right - 2, list_y, list_h, photo_scroll, limit, list_h, #(photo.rows or {}) * step, 0.65)
        end
    end

    if photo_hold and not photo_hold.live and not p.left_pressed then photo_hold = nil end
    if photo_drag_live and p.left_down then
        ui.set_photo_capture_zone(0, 0, sw, sh)
    else
        photo_drag = nil
    end
    draw_hrule(d, left, footer_y, inner)
    local lines = wrap_lines(d, "sans", photo.description or "", 14, inner)
    for i = 1, math.min(2, #lines) do
        local line = lines[i]
        if i == 2 and #lines > 2 then line = line .. "…" end
        photo_text(d, left, footer_y + 9 + (i - 1) * 16, line, 14, inner, INK_MUTED, 0)
    end
    local restore = photo_hints(d, photo, sw, sh, x + w)
    local actions = { { "SAVE PHOTO", "save" }, { restore, "restore" }, { "HIDE UI", "hide_ui" }, { "BACK", "back" } }
    local button_w = (inner - 18) / #actions
    for i, action in ipairs(actions) do
        if action[1] and photo_button(d, p, left + (i - 1) * (button_w + 6), bottom - 41, button_w, 29, action[1], true, i == 1) then
            ui.photo_action(action[2])
        end
    end

    if photo.toast_visible and photo.toast_text ~= "" then
        local max_w = math.min(sw - 40, 440)
        local tw = math.min(max_w, math.max(120, d.font_measure("sans", photo.toast_text, 16) + 42))
        local tx = math.max(x + w + 12, (sw - tw) / 2)
        tw = math.min(tw, sw - tx - 20)
        if tw > 32 then
            d.rect(tx, y, tw, 36, with_alpha(INK_DARK, 0.94), 5)
            d.outline(tx, y, tw, 36, HAIRLINE, 5, 1)
            draw_diamond(d, tx + 16, y + 18, 8, INK_VERMILION)
            photo_text(d, tx + (tw + 14) / 2, y + 10, photo.toast_text, 16, tw - 36, INK_TEXT, 1)
        end
    end
    return true
end
