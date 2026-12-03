-- p6s terminal preset for CMD, loaded by Clink (https://chrisant996.github.io/clink/).
-- windows\install.ps1 registers this folder with `clink installscripts`.

local here = debug.getinfo(1, "S").source:gsub("^@", ""):match("^(.*)[\\/]") or "."
local repo = here .. "\\..\\.."

os.setenv("STARSHIP_CONFIG", repo .. "\\.config\\starship.toml")

-- Starship prompt
local init = io.popen("starship init cmd 2>nul")
if init then
    local code = init:read("*a")
    init:close()
    local fn = code and code ~= "" and load(code)
    if fn then fn() end
end

-- Welcome screen: once per CMD window, before the first prompt
local shown = os.getenv("P6S_QUIET") ~= nil
clink.onbeginedit(function()
    if shown then return end
    shown = true
    os.execute('fastfetch -c "' .. repo .. '\\.config\\fastfetch\\config.jsonc"'
        .. ' --logo "' .. repo .. '\\.config\\neofetch\\P6sAscii.txt" --logo-type file 2>nul')
    local f = io.open((os.getenv("USERPROFILE") or "") .. "\\.config\\p6s\\banner.ans", "rb")
    if f then
        io.write(f:read("*a"))
        f:close()
    end
end)
