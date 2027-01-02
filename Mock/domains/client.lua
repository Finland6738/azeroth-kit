-- Domain "client": what the client says of itself, and the reload of the interface. Facts Z1 to Z3 of docs/client-facts.md.
--
-- Gives the tests:
--   Mock.Client{ locale=, version=, build=, date=, interface=, localizedVersion=, buildInfo=, framerate= }   what it answers
--               from now on; without it an English client of the build of docs/client-facts.md (Z1), at 60 frames a second
--   Mock.reloads    how many times the interface was asked to reload. Nothing reloads
local Mock, G, H = ...
local lua = H.lua
local type, error, pairs, tostring = lua.type, lua.error, lua.pairs, lua.tostring

-- Z1
local client = { locale = "enUS", version = "1.60.1", build = "70170", date = "Oct  1 2026", interface = 16001,
	localizedVersion = "", buildInfo = " ", framerate = 60 }

Mock.reloads = 0

function Mock.Client(fields)
	for field, value in pairs(fields) do
		if client[field] == nil then error("Mock.Client: no field '" .. tostring(field) .. "'", 2) end
		if type(value) ~= type(client[field]) then error("Mock.Client: " .. field .. " is a " .. type(client[field]), 2) end
		client[field] = value
	end
end

function G.GetLocale() return client.locale end
function G.GetBuildInfo()
	return client.version, client.build, client.date, client.interface, client.localizedVersion, client.buildInfo
end
function G.GetFramerate() return client.framerate end

-- Z2: an addon asks whether the two are the same, which they are in this client. The numbers are ours.
G.WOW_PROJECT_ID, G.WOW_PROJECT_CAMELOT = 99, 99

-- Z3
local function reload() Mock.reloads = Mock.reloads + 1 end
G.ReloadUI = reload
Mock.Into("C_UI", { Reload = reload })
