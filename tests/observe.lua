-- Logs what mpv does with ani-skip's flags, for tests/run.
-- observe-log: file to write to
-- observe-rewind: after the first skip, seek back to this second once
-- observe-key: key to press before seeking back
-- Times are whole seconds, because time-pos has moved on a little by
-- the time the event arrives.
local options = { log = "", rewind = 0, key = "" }
require("mp.options").read_options(options, "observe")

local log = io.open(options.log, "wb")
local rewound = false

local function write(line)
    log:write(line .. "\n")
    log:flush()
end

local function rewind()
    if options.key == "" then
        mp.commandv("seek", options.rewind, "absolute")
        return
    end
    mp.set_property_bool("pause", true)
    mp.commandv("keypress", options.key)
    mp.add_timeout(0.5, function()
        mp.commandv("seek", options.rewind, "absolute")
        mp.set_property_bool("pause", false)
    end)
end

mp.register_event("file-loaded", function()
    write("chapters " .. mp.get_property_number("chapter-list/count", 0))
end)

mp.register_event("playback-restart", function()
    local pos = mp.get_property_number("time-pos", -1)
    write("restart " .. math.floor(pos))
    if options.rewind > 0 and not rewound and pos > options.rewind then
        rewound = true
        rewind()
    end
end)

mp.register_event("end-file", function()
    write("end")
end)
