-- Clear Water: a clearer, brighter view under water. Version 1.0 (20-12-2026)
-- https://github.com/nilszh/clear-water - MIT license
--
-- While the camera is under water, this holds three of the game's water values (how fast water swallows light, how
-- much haze it scatters, how bright that haze is) at a share of what the game wants. Above water nothing is held.
-- Menu page: VISE Menu > Lua mods > Clear Water. Tested with GTA VI 1.0.2.1 and VISE 0.9.0.

local CONFIG = {
	key = "U", -- next level: off -> farther view -> full view -> off. Can also be changed in the VISE Menu.
	start_level = 0, -- level when the script loads: 0 = off, 1 = farther view, 2 = full view
	language = "auto", -- "auto" = the game's language if the script has it, else English; or "en", "de"

	-- The short message. Place: its centre as a share of the screen's width and height.
	-- Size: text size on a 1080-line screen; it grows with the resolution like the game's own HUD.
	notice_x = 0.5,
	notice_y = 0.09,
	notice_size = 26,

	-- visibility: how many times farther you see than in the game (1 = as in the game).
	-- brightness: how bright the water's haze is (1 = as in the game).
	levels = {
		{ name = "farther", visibility = 2.5, brightness = 1.5 },
		{ name = "full", visibility = 10, brightness = 1.5 },
	},
}

-- To add a language, copy "en", translate it and add the game's code for it to LANGUAGES.
local LANGUAGES = { "de" }
local STRINGS: { [string]: { [string]: string } } = {
	en = {
		title = "Clear Water",
		about = "A clear view under water",
		off = "off",
		farther = "farther view",
		full = "full view",
		level = "Level: %s",
		level_help = "Switches to the next level: off, farther view, full view",
		key = "Key: %s",
		key_help = "Click, then press the new key (A-Z, 0-9, F1-F12). Esc cancels.",
		press = "Press the new key (Esc cancels)",
		key_set = "Key: %s",
		cancelled = "Key not changed",
	},
	de = {
		title = "Klares Wasser",
		about = "Klare Sicht unter Wasser",
		off = "aus",
		farther = "weitere Sicht",
		full = "volle Sicht",
		level = "Stufe: %s",
		level_help = "Schaltet zur nächsten Stufe: aus, weitere Sicht, volle Sicht",
		key = "Taste: %s",
		key_help = "Anklicken, dann die neue Taste drücken (A-Z, 0-9, F1-F12). Esc bricht ab.",
		press = "Neue Taste drücken (Esc bricht ab)",
		key_set = "Taste: %s",
		cancelled = "Taste nicht geändert",
	},
}

local LOG = "clear-water: "
local CHECK_S = 0.1 -- how often the camera is checked
local FOLLOW_S = 0.5 -- how often the game's own values are read again under water
local LOG_DIVES = 20 -- dives to report in vise.log

-- The game's timecycle variables, and the share of the game's value to hold.
type Level = { name: string, visibility: number, brightness: number }
type Var = { name: string, hash: number, share: (Level) -> number, held: number? }
local function var(name: string, share: (Level) -> number): Var
	return { name = name, hash = vise.joaat(name), share = share, held = nil }
end
local VARS: { Var } = {
	-- Light lost and haze gained per metre: both down by the same factor, so the water keeps its colour.
	var("water_clip_extinction_scale", function(m) return 1 / m.visibility end),
	var("water_clip_scattering_scale", function(m) return 1 / m.visibility end),
	var("water_clip_fog_brightness", function(m) return m.brightness end),
}

local level_index = CONFIG.start_level
local under = false
local checked = false
local failed = false
local next_check, next_follow, dive_start = 0, 0, 0
local height_out = buffer.create(16)

local language = "en"
local function T(id: string, ...): string
	local text = STRINGS[language][id] or STRINGS.en[id] or id
	return if select("#", ...) > 0 then string.format(text, ...) else text
end

local function log(text: string)
	vise.log(LOG .. text)
end

-- Short message: small dark pill, green dot = on, grey dot = off -------------------------------------------
-- Drawn with VISE's UI kit (scripts/lib/ui_kit.luau): the game's own font, 1080 units high on every screen.

local NOTICE_S = 2.0
local FADE_S = 0.3
local WARM_UP_S = 3 -- the kit loads its font in the first ticks
local notice_text, notice_on, notice_until = "", false, 0
local warm_until = vise.time.clock() + WARM_UP_S

local has_kit, UI = pcall(require, "ui_kit")
if not has_kit then
	log("no messages on screen: " .. tostring(UI))
end

local function notice(text: string, on: boolean, seconds: number?)
	notice_text, notice_on = text, on
	notice_until = vise.time.clock() + (seconds or NOTICE_S)
end

local function draw_notice()
	local left = notice_until - vise.time.clock()
	if left <= 0 then
		return
	end
	local Draw = UI.draw
	local size = CONFIG.notice_size
	local tw, th = Draw.text(notice_text, 0, 0, { size = size, measure = true })
	local h, dot, gap = size * 1.7, size * 0.45, size * 0.45
	local pad = h * 0.5
	local w = pad + dot + gap + tw + pad
	local x = Draw.width() * CONFIG.notice_x - w / 2
	local y = Draw.height() * CONFIG.notice_y - h / 2
	Draw.set_alpha(math.min(left / FADE_S, 1))
	Draw.round_rect(x, y, w, h, h / 2, { 13, 18, 36, 0.8 })
	Draw.shape("circle", x + pad, y + (h - dot) / 2, dot, dot, if notice_on then { 45, 212, 191, 1 } else { 140, 153, 178, 1 })
	Draw.text(notice_text, x + pad + dot + gap, y + (h - th) / 2, { size = size, color = { 242, 242, 255, 1 } })
	Draw.set_alpha(1)
end

if has_kit then
	UI.hud(draw_notice)
end

-- The kit only runs while there is something to show.
local function tick_notice(dt: number)
	local now = vise.time.clock()
	if has_kit and (now < notice_until or now < warm_until) then
		UI.tick(dt)
	end
end

-- Water -----------------------------------------------------------------------------------------------------

local function get(v: Var): number
	return vise.native.call("VISE::_GET_TIMECYCLE_VAR", "u32->f32", v.hash)
end

local function release()
	for _, v in VARS do
		if v.held ~= nil then
			vise.native.call("VISE::_CLEAR_TIMECYCLE_VAR_OVERRIDE", "u32->b", v.hash)
			v.held = nil
		end
	end
end

-- Holds the level's share of the game's current values. Called every FOLLOW_S, which also sets them again after a
-- reload, when the old version's cleanup runs after this one has loaded.
local function hold(level: Level)
	for _, v in VARS do
		local game = get(v)
		if game == game then
			local want = game * v.share(level)
			if vise.native.call("VISE::_SET_TIMECYCLE_VAR_OVERRIDE", "u32,f32->b", v.hash, want) then
				v.held = want
			end
		end
	end
end

-- Camera depth below the water surface in metres, or nil where the game knows no water.
local function camera_depth(): number?
	local x, y, z = vise.native.call("CAMERA::GET_FINAL_RENDERED_CAM_COORD", "->v3")
	if vise.native.call("WATER::GET_WATER_HEIGHT", "v3,buf->b", x, y, z, height_out) then
		return buffer.readf32(height_out, 0) - z
	end
	return nil
end

local function describe(): string
	local parts = {}
	for _, v in VARS do
		table.insert(parts, string.format("%s %.3f>%s", (string.gsub(v.name, "^water_clip_", "")), get(v),
			if v.held then string.format("%.3f", v.held) else "-"))
	end
	return table.concat(parts, ", ")
end

-- Key and menu ----------------------------------------------------------------------------------------------

local KEYS: { string } = {}
for c in string.gmatch("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789", ".") do
	table.insert(KEYS, c)
end
for i = 1, 12 do
	table.insert(KEYS, "F" .. i)
end

-- A key chosen in the menu is kept until CONFIG.key is changed.
local key = CONFIG.key
local saved = vise.storage.get("key")
if type(saved) == "table" and saved.default == CONFIG.key and table.find(KEYS, saved.key) then
	key = saved.key
end
local key_was_down = true
local capture_from: number? = nil -- waiting for a new key since then

local bridge: any = nil
local page: any = nil

local function level_name(): string
	local level = CONFIG.levels[level_index]
	return if level then T(level.name) else T("off")
end

local function update_menu()
	if page then
		page:set_label("level", T("level", level_name()))
		page:set_label("key", T("key", key))
		bridge:sync()
	end
end

local function next_level()
	level_index = (level_index + 1) % (#CONFIG.levels + 1)
	release()
	next_check, next_follow = 0, 0
	log("level " .. level_index)
	notice(T("title") .. ": " .. level_name(), level_index > 0)
	update_menu()
end

local function build_menu()
	local ok, err = pcall(function()
		bridge = require("menu_bridge").new()
		page = bridge:add_menu("clear_water", T("title"), T("about"))
		page:add_action("level", T("level", level_name()), T("level_help"), next_level)
		page:add_action("key", T("key", key), T("key_help"), function()
			capture_from = vise.time.clock()
			notice(T("press"), true, 6)
		end)
		bridge:sync(true)
	end)
	if not ok then
		bridge, page = nil, nil
		log("no menu page: " .. tostring(err))
	end
end

-- Takes the next key as the new one; stops after 6 s or with Esc.
local function capture(now: number)
	local since = now - (capture_from :: number)
	if since < 0.3 then
		return
	end
	if since > 6 or vise.input.is_down("ESC") then
		capture_from = nil
		notice(T("cancelled"), false)
		return
	end
	for _, name in KEYS do
		if vise.input.is_down(name) then
			capture_from = nil
			key, key_was_down = name, true
			vise.storage.set("key", { key = key, default = CONFIG.key })
			log("key " .. key)
			notice(T("key_set", key), true)
			update_menu()
			return
		end
	end
end

local function tick()
	local now = vise.time.clock()

	if not checked then
		checked = true
		if CONFIG.language ~= "auto" then
			language = if STRINGS[CONFIG.language] then CONFIG.language else "en"
		else
			-- The game returns the joaat hash of its language code.
			local ok, id = pcall(vise.native.call, "LOCALIZATION::GET_CURRENT_LANGUAGE", "->u32")
			for _, code in LANGUAGES do
				if ok and id == vise.joaat(code) then
					language = code
				end
			end
		end
		build_menu()
		for _, v in VARS do
			local game = get(v)
			if game ~= game then
				log("the game has no variable " .. v.name)
			end
		end
		log("game values: " .. describe())
	end

	if capture_from then
		capture(now)
	else
		local down = vise.input.is_down(key)
		if down and not key_was_down then
			next_level()
		end
		key_was_down = down
	end

	if now < next_check then
		return
	end
	next_check = now + CHECK_S
	if bridge then
		bridge:poll()
	end

	local level: Level? = CONFIG.levels[level_index]
	local depth = camera_depth()
	local is_under
	if depth then
		is_under = depth > 0
	else
		local ped = vise.native.call("PLAYER::PLAYER_PED_ID", "->h")
		is_under = vise.native.handle_valid(ped)
			and vise.native.call("PED::IS_PED_SWIMMING_UNDER_WATER", "h->b", ped)
	end

	if is_under ~= under then
		under = is_under
		if under then
			dive_start, next_follow = now, 0
		else
			release()
		end
		if LOG_DIVES > 0 then
			if under then
				log(string.format("camera under water (%s), level %d",
					if depth then string.format("%.1f m", depth) else "no water height", level_index))
			else
				LOG_DIVES -= 1
				log(string.format("camera out of the water after %.1f s", now - dive_start))
			end
		end
	end

	if under and level and now >= next_follow then
		local first = next_follow == 0
		next_follow = now + FOLLOW_S
		hold(level)
		if first and LOG_DIVES > 0 then
			log("game>held: " .. describe())
		end
	end
end

vise.on_tick(function(dt: number)
	if failed or not vise.native.available() then
		return
	end
	local ok, err = pcall(function()
		tick()
		tick_notice(dt)
	end)
	if not ok then
		failed = true
		pcall(release)
		log("off, " .. tostring(err))
	end
end)

vise.on_unload(function(reason: string)
	if reason ~= "shutdown" then
		pcall(release)
	end
end)

log("loaded 1.0, level " .. level_index .. ", key " .. key)
