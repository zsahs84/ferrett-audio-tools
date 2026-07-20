-- lyrics.lua
-- Reads project markers and displays the text in a floating window

local font_size = 40
local next_font_size = 20
local font_name = "Arial"

-- Initialize the GUI window
reaper.gfx.init("Lyrics Prompter", 800, 200, 0, 100, 100)

-- Find the next marker (not region) strictly after a given position
local function find_next_marker(pos)
    local num_markers, _ = reaper.CountProjectMarkers(0)
    local best_pos, best_name = nil, nil
    for i = 0, num_markers - 1 do
        local retval, isrgn, m_pos, _, name = reaper.EnumProjectMarkers(i)
        if retval > 0 and not isrgn and m_pos > pos then
            if not best_pos or m_pos < best_pos then
                best_pos, best_name = m_pos, name
            end
        end
    end
    return best_name
end

local function loop()
    -- Check if window is closed
    if reaper.gfx.getchar() >= 0 then
        reaper.gfx.set(0.1, 0.1, 0.1, 1); reaper.gfx.rect(0, 0, reaper.gfx.w, reaper.gfx.h, 1)

        -- Get current play/edit position
        local pos = reaper.GetPlayPosition()
        if reaper.GetPlayState() == 0 then
            pos = reaper.GetCursorPosition()
        end

        -- Find the last marker before the current position
        local marker_idx, _ = reaper.GetLastMarkerAndCurRegion(0, pos)
        local retval, isrgn, m_pos, rgnend, name, markrgnindexnumber = reaper.EnumProjectMarkers(marker_idx)

        -- Draw the current line (large, white)
        reaper.gfx.setfont(1, font_name, font_size)
        reaper.gfx.set(1, 1, 1, 1)
        reaper.gfx.x, reaper.gfx.y = 30, 70
        if retval > 0 and not isrgn then
            reaper.gfx.drawstr(name)
        else
            reaper.gfx.drawstr("Waiting for next lyric marker...")
        end

        -- Draw a dimmed preview of the next line below it
        local next_name = find_next_marker(pos)
        if next_name then
            reaper.gfx.setfont(2, font_name, next_font_size)
            reaper.gfx.set(0.55, 0.55, 0.55, 1)
            reaper.gfx.x, reaper.gfx.y = 30, 140
            reaper.gfx.drawstr(next_name)
        end

        reaper.gfx.update()
        reaper.defer(loop)
    end
end

loop()