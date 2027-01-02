-- The look of the family as data: colours, contrast to reach, states, sizes, shapes, fonts. Lua 5.1, no function, nothing of
-- the game. docs/look.md says what each thing is for; Tests/test_look.py checks every value of this file.
--
-- * A colour is "#RRGGBB", or { "#RRGGBB", opacity }.
-- * A token is named by its role, never by a component. A new component takes the tokens there are; only when it says something new
--   it brings a new group (see `groups`).
-- * A theme is ONE table in `themes`, with a value for every token of the groups that are not `shared` (`colours`), and one for
--   every token of the groups with `palette` in each palette but the first (`palettes`). Adding a theme is adding that table.
-- * The colour of a token: shared or not, the value of the palette in use if it has one, else that of `colours`. High contrast
--   comes first: it changes the token that is asked for (`highContrast`), once.
-- * Lists are open: a group, a state, a size, a kind of thing, a theme is added at its end, and nothing here asks how many there are.
--
-- Written for the kit from the themes of the owner's addons; docs/look.md says which value comes from where. GPL-3.0.
-- Over 500 lines: it is one table of data, read by the kit and checked by the test as one.
local _, ns = ...
ns.Kit = ns.Kit or {}

local D = {}
ns.Kit.ThemeData = D

-- --- the tokens ----------------------------------------------------------------------------------------------------------

D.palettes = { "standard", "red-green", "blue-yellow" }   -- the first is the theme as it is

-- A group is colours that say things of one kind. To add one: its line here, a value for each token in every theme (or in `shared`)
-- and, with `palette`, in every palette; a rule in `contrast` for each token, or its name in `decoration`; with `palette`, a rule in
-- `distance`, because colours that change for colour blindness are colours that must be told apart. The test names what is missing.
D.groups = {
	-- of each theme
	{ id = "surface", decoration = { "scrim" },
		tokens = { "bg", "surface-1", "surface-2", "surface-3", "raised", "scrim" } },
	{ id = "line", decoration = { "border-subtle", "border", "border-strong", "highlight" },
		tokens = { "border-subtle", "border", "border-strong", "outline", "highlight" } },
	{ id = "text", tokens = { "text-1", "text-2", "text-3" } },
	{ id = "accent", decoration = { "accent-2" },
		tokens = { "accent", "accent-hover", "accent-text", "on-accent", "accent-2" } },
	{ id = "glow", decoration = { "neon-core", "grad-1", "grad-2", "grad-3", "grad-4" },
		tokens = { "neon", "neon-core", "grad-1", "grad-2", "grad-3", "grad-4" } },
	{ id = "container", tokens = { "secondary-container", "on-secondary-container", "inverse-surface", "inverse-on-surface" } },
	{ id = "control", tokens = { "control-active" } },
	{ id = "outcome", palette = true, tokens = { "success", "warning", "danger" } },
	{ id = "outcome-ink", tokens = { "on-danger" } },
	{ id = "level", palette = true, tokens = { "level-1", "level-2", "level-3", "level-4", "level-5", "level-6" } },
	{ id = "alert", tokens = { "alert-surface", "alert-text", "alert-accent", "on-alert-accent" } },
	{ id = "graph", palette = true, tokens = { "graph-1", "graph-2", "graph-3", "graph-4", "graph-5", "graph-6", "graph-7",
		"graph-8", "graph-9" } },
	{ id = "graph-canvas", decoration = { "graph-line" },
		tokens = { "graph-bg", "graph-line", "graph-text", "graph-text-hi", "graph-accent" } },
	{ id = "series", tokens = { "series-1", "series-2", "series-3", "series-4", "series-5", "series-6" } },
	{ id = "voice", tokens = { "voice-narrator", "voice-inner", "voice-character", "voice-npc", "voice-bard", "voice-romance" } },
	{ id = "near", palette = true, tokens = { "near-careful", "near-may", "near-ghost" } },
	-- the same in every theme: they are recognised by their colour, or lie over the game and not in a window
	{ id = "state", shared = true, palette = true, tokens = { "state-safe", "state-warning", "state-danger", "state-unknown", "state-ward" } },
	{ id = "plate", shared = true, palette = true, tokens = { "plate-hostile", "plate-boss", "plate-neutral", "plate-tapped",
		"plate-unknown", "plate-cast", "plate-cast-locked", "plate-cast-cooling", "plate-cast-unknown", "plate-hostile-back", "plate-boss-back",
		"plate-neutral-back", "plate-other-back",
		"plate-level-1", "plate-level-2", "plate-level-3", "plate-level-4", "plate-level-5", "plate-level-6",
		"plate-level-1-back", "plate-level-2-back", "plate-level-3-back", "plate-level-4-back", "plate-level-5-back", "plate-level-6-back" } },
	{ id = "call", shared = true, palette = true, tokens = { "call-flame", "call-wave", "call-leaf", "call-bolt", "call-bell",
		"call-key", "call-feather", "call-hammer", "call-tower", "call-horn", "call-rose", "call-snow" } },
	{ id = "over-the-game", shared = true, tokens = { "on-state", "plate-back", "plate-disc" } },
	{ id = "vital", shared = true, palette = true, tokens = { "vital-mana", "vital-rage", "vital-energy", "vital-experience",
		"vital-shield", "vital-back", "vital-mana-text", "vital-rage-text", "vital-energy-text" } },
	{ id = "health", shared = true, tokens = { "health-self", "health-ally", "health-self-back", "health-ally-back", "health-edge",
		"health-worth", "health-absorb", "health-trough", "health-text", "health-dead" } },
	-- how a health may be coloured in place of whose it is: the class of a player, or how much of it is left
	{ id = "class", shared = true, palette = true, tokens = { "class-warrior", "class-paladin", "class-hunter", "class-rogue", "class-priest",
		"class-shaman", "class-mage", "class-warlock", "class-druid" } },
	{ id = "wound", shared = true, palette = true, tokens = { "wound-none", "wound-light", "wound-serious", "wound-grave" } },
	-- the four kinds of what harms and can be taken away
	{ id = "harm", shared = true, palette = true, tokens = { "harm-magic", "harm-curse", "harm-poison", "harm-disease" } },
	{ id = "loss", shared = true, palette = true, tokens = { "loss-control", "loss-action", "loss-move", "loss-none", "loss-disc" } },
	{ id = "guard", shared = true, palette = true, tokens = { "guard-magic", "guard-full", "guard-return" } },
	{ id = "mark", shared = true, tokens = { "mark-armour", "mark-magic", "mark-less" } },
	{ id = "role", shared = true, tokens = { "role-tank", "role-healer", "role-damage", "on-role" } },
	{ id = "family", shared = true, tokens = { "family-forge", "family-noble", "family-crystal", "family-myth",
		"family-ascension", "family-outline" } },
	{ id = "celebration", shared = true, decoration = { "cel-scrim", "cel-flash", "cel-legend-1", "cel-legend-2", "cel-legend-3",
		"cel-legend-4", "cel-demote", "cel-spark", "cel-ember", "cel-heat", "cel-steam", "cel-rune", "cel-shard", "cel-refract-1",
		"cel-refract-2", "cel-refract-3", "cel-star", "cel-dust" },
		tokens = { "cel-scrim", "cel-surface", "cel-text", "cel-text-2", "cel-gold",
		"cel-flash", "cel-legend-1", "cel-legend-2", "cel-legend-3", "cel-legend-4", "cel-demote", "cel-spark", "cel-ember",
		"cel-heat", "cel-steam", "cel-rune", "cel-shard", "cel-refract-1", "cel-refract-2", "cel-refract-3", "cel-star",
		"cel-dust" } },
}

-- --- the themes ----------------------------------------------------------------------------------------------------------

-- In the order the player sees them. The first is the default. Themes with `extra = true` come after the others, are listed apart and are
-- never the default. A theme has colours; it may also have `shape`, `frame`, `font` and `ambient` (see `themeMay`), and these
-- three do not.
D.themes = {
	{
		id = "nebula", name = "Nebula", dark = true,
		colours = {
			bg = "#0B0612", ["surface-1"] = "#110A1A", ["surface-2"] = "#170F22", ["surface-3"] = "#1E142C", raised = "#2A1D3B",
			scrim = { "#05020A", .72 },
			["border-subtle"] = { "#F3EEF7", .08 }, border = { "#F3EEF7", .14 }, ["border-strong"] = { "#F3EEF7", .26 },
			outline = "#6D637D", highlight = { "#FFFFFF", .06 },
			["text-1"] = "#F3EEF7", ["text-2"] = "#C3B8D1", ["text-3"] = "#9A8FAB",
			accent = "#FC7E46", ["accent-hover"] = "#FDA877", ["accent-text"] = "#FC8C46", ["on-accent"] = "#1A0710",
			["accent-2"] = "#EE4662",
			neon = "#C45BC4", ["neon-core"] = "#9A2A9A",
			["grad-1"] = "#FC8C46", ["grad-2"] = "#EE4662", ["grad-3"] = "#9A2A9A", ["grad-4"] = "#702AA8",
			["secondary-container"] = "#3B2A52", ["on-secondary-container"] = "#EBDDF8",
			["inverse-surface"] = "#E9E2F0", ["inverse-on-surface"] = "#251B30",
			["control-active"] = "#36B7AE",
			success = "#46C28F", warning = "#F2B33D", danger = "#FF6369", ["on-danger"] = "#3D0509",
			["level-1"] = "#A59BB4", ["level-2"] = "#4FD08F", ["level-3"] = "#F7E34F", ["level-4"] = "#FF9A3D",
			["level-5"] = "#FF737A", ["level-6"] = "#D36FFF",
			["alert-surface"] = "#251735", ["alert-text"] = "#F8F2FC", ["alert-accent"] = "#FC8C46",
			["on-alert-accent"] = "#1A0710",
			["graph-1"] = "#E0676B", ["graph-2"] = "#D4A857", ["graph-3"] = "#A6D46A", ["graph-4"] = "#5CC45F",
			["graph-5"] = "#55D0AE", ["graph-6"] = "#5AAEDB", ["graph-7"] = "#7D74E6", ["graph-8"] = "#A55DE0",
			["graph-9"] = "#DB5DA7",
			["graph-bg"] = "#1E1E1E", ["graph-line"] = { "#FFFFFF", .13 }, ["graph-text"] = "#A0A0A0",
			["graph-text-hi"] = "#EDEDED", ["graph-accent"] = "#9B7BF7",
			["series-1"] = "#4CD7F6", ["series-2"] = "#B79CFF", ["series-3"] = "#FF79C6", ["series-4"] = "#D4E157",
			["series-5"] = "#4A6CFF", ["series-6"] = "#F1F1F1",
			["voice-narrator"] = "#C4B0FF", ["voice-inner"] = "#7FD4FF", ["voice-character"] = "#FFE08A",
			["voice-npc"] = "#5BBF66", ["voice-bard"] = "#FF8FB8", ["voice-romance"] = "#FF7F6E",
			["near-careful"] = "#C7A6FF", ["near-may"] = "#FF7CC4", ["near-ghost"] = "#8FD3FF",
		},
		palettes = {
			["red-green"] = {
				success = "#268AF5", warning = "#FBC837", danger = "#CA765F",
				["level-1"] = "#9D9C8E", ["level-2"] = "#5E99FD", ["level-3"] = "#FBF51B", ["level-4"] = "#FEBB71",
				["level-5"] = "#F67621", ["level-6"] = "#CD7FCB",
				["graph-1"] = "#1E74AF", ["graph-2"] = "#ECA204", ["graph-3"] = "#D4651C", ["graph-4"] = "#1EE2D6",
				["graph-5"] = "#239382", ["graph-6"] = "#5EA8F9", ["graph-7"] = "#9ED79C", ["graph-8"] = "#C2455E",
				["graph-9"] = "#E87DA7",
				["near-careful"] = "#95A4F6", ["near-may"] = "#F5B5CE", ["near-ghost"] = "#8FD3FF",
			},
			["blue-yellow"] = {
				success = "#19EBBF", warning = "#FAA7DE", danger = "#FE431E",
				["level-1"] = "#9D9C8E", ["level-2"] = "#19EBBF", ["level-3"] = "#F2BCE3", ["level-4"] = "#FC809C",
				["level-5"] = "#FB6F49", ["level-6"] = "#D66DFF",
				["graph-1"] = "#279C94", ["graph-2"] = "#D78CB0", ["graph-3"] = "#D9353C", ["graph-4"] = "#F1BE27",
				["graph-5"] = "#3367E6", ["graph-6"] = "#38EB6E", ["graph-7"] = "#797120", ["graph-8"] = "#85C8F9",
				["graph-9"] = "#EE7924",
				["near-careful"] = "#D9A0FF", ["near-may"] = "#FF6FA0", ["near-ghost"] = "#7FDCD6",
			},
		},
	},
	{
		id = "aurora", name = "Aurora", dark = false,
		colours = {
			bg = "#F5F8FA", ["surface-1"] = "#FFFFFF", ["surface-2"] = "#EAF0F4", ["surface-3"] = "#E1E9EF", raised = "#FFFFFF",
			scrim = { "#0B1B2B", .45 },
			["border-subtle"] = { "#0B1B2B", .07 }, border = { "#0B1B2B", .13 }, ["border-strong"] = { "#0B1B2B", .24 },
			outline = "#748493", highlight = { "#FFFFFF", .6 },
			["text-1"] = "#0B1B2B", ["text-2"] = "#3C4E60", ["text-3"] = "#526476",
			accent = "#0054B6", ["accent-hover"] = "#003F8A", ["accent-text"] = "#0054B6", ["on-accent"] = "#FFFFFF",
			["accent-2"] = "#00766C",
			neon = "#008F84", ["neon-core"] = "#009A9A",
			["grad-1"] = "#0054B6", ["grad-2"] = "#007EA8", ["grad-3"] = "#00A89A", ["grad-4"] = "#70C446",
			["secondary-container"] = "#C8DAF0", ["on-secondary-container"] = "#0A2A4F",
			["inverse-surface"] = "#24303D", ["inverse-on-surface"] = "#EEF3F7",
			["control-active"] = "#00695F",
			success = "#156A44", warning = "#835300", danger = "#B02329", ["on-danger"] = "#FFFFFF",
			["level-1"] = "#4F5D6B", ["level-2"] = "#146440", ["level-3"] = "#665800", ["level-4"] = "#973B00",
			["level-5"] = "#B01F26", ["level-6"] = "#8B0F9E",
			["alert-surface"] = "#182636", ["alert-text"] = "#F2F7FB", ["alert-accent"] = "#FF9A3D",
			["on-alert-accent"] = "#1F0E00",
			["graph-1"] = "#C9474C", ["graph-2"] = "#A97E22", ["graph-3"] = "#729D30", ["graph-4"] = "#159B36",
			["graph-5"] = "#1E9C7D", ["graph-6"] = "#2A7FB0", ["graph-7"] = "#4A40C4", ["graph-8"] = "#8737C3",
			["graph-9"] = "#B83A84",
			["graph-bg"] = "#FAFAFA", ["graph-line"] = { "#000000", .16 }, ["graph-text"] = "#5C5C5C",
			["graph-text-hi"] = "#111111", ["graph-accent"] = "#7A55E8",
			["series-1"] = "#007EC7", ["series-2"] = "#7C2BD9", ["series-3"] = "#B61A7B", ["series-4"] = "#5C6B00",
			["series-5"] = "#1B2F90", ["series-6"] = "#0F1720",
			["voice-narrator"] = "#4B2BB3", ["voice-inner"] = "#005F8F", ["voice-character"] = "#935E00",
			["voice-npc"] = "#0E5A28", ["voice-bard"] = "#9C1F5E", ["voice-romance"] = "#A3301F",
			["near-careful"] = "#6B35C9", ["near-may"] = "#B0106F", ["near-ghost"] = "#0B6290",
		},
		palettes = {
			["red-green"] = {
				success = "#065BB5", warning = "#7D4D05", danger = "#845144",
				["level-1"] = "#3F3E32", ["level-2"] = "#044CB6", ["level-3"] = "#676004", ["level-4"] = "#5F4307",
				["level-5"] = "#804839", ["level-6"] = "#6F3473",
				["graph-1"] = "#1870AA", ["graph-2"] = "#3A95B9", ["graph-3"] = "#D26707", ["graph-4"] = "#9E4454",
				["graph-5"] = "#209890", ["graph-6"] = "#6178EF", ["graph-7"] = "#AD3A00", ["graph-8"] = "#EA4980",
				["graph-9"] = "#A72B7F",
				["near-careful"] = "#3D4FD0", ["near-may"] = "#8A0A5C", ["near-ghost"] = "#0B6290",
			},
			["blue-yellow"] = {
				success = "#0C4C38", warning = "#9F0F80", danger = "#B12307",
				["level-1"] = "#423C31", ["level-2"] = "#045B48", ["level-3"] = "#AB0C94", ["level-4"] = "#642D39",
				["level-5"] = "#B9050E", ["level-6"] = "#591173",
				["graph-1"] = "#308877", ["graph-2"] = "#D769A2", ["graph-3"] = "#DB173D", ["graph-4"] = "#AF832B",
				["graph-5"] = "#8685C9", ["graph-6"] = "#52721A", ["graph-7"] = "#79519A", ["graph-8"] = "#AD5010",
				["graph-9"] = "#0B9CC8",
				["near-careful"] = "#7A2BC0", ["near-may"] = "#B01250", ["near-ghost"] = "#00696A",
			},
		},
	},
	{
		id = "comet", name = "Comet", dark = true,
		colours = {
			bg = "#030F0F", ["surface-1"] = "#0E1E1E", ["surface-2"] = "#142928", ["surface-3"] = "#193231", raised = "#1F3B39",
			scrim = { "#020908", .72 },
			["border-subtle"] = { "#EFE8D8", .08 }, border = { "#EFE8D8", .14 }, ["border-strong"] = { "#EFE8D8", .26 },
			outline = "#86806C", highlight = { "#FFFFFF", .06 },
			["text-1"] = "#EFE8D8", ["text-2"] = "#CFC5AE", ["text-3"] = "#A8A18D",
			accent = "#C89B58", ["accent-hover"] = "#DDB676", ["accent-text"] = "#D8B67D", ["on-accent"] = "#221605",
			["accent-2"] = "#5FAE86",
			neon = "#9BEBC0", ["neon-core"] = "#4FA37C",
			["grad-1"] = "#D9B57A", ["grad-2"] = "#A8D9A0", ["grad-3"] = "#5FAE86", ["grad-4"] = "#1F6B5C",
			["secondary-container"] = "#4A3D24", ["on-secondary-container"] = "#F3E4C3",
			["inverse-surface"] = "#EDE6D3", ["inverse-on-surface"] = "#13241F",
			["control-active"] = "#39B8AA",
			success = "#5CCB8D", warning = "#F2B33D", danger = "#FC7C6B", ["on-danger"] = "#3D0702",
			["level-1"] = "#B3AC98", ["level-2"] = "#62D694", ["level-3"] = "#F7E34F", ["level-4"] = "#FF9A3D",
			["level-5"] = "#FF9189", ["level-6"] = "#D98BFF",
			["alert-surface"] = "#133833", ["alert-text"] = "#F4F1E6", ["alert-accent"] = "#FF9A3D",
			["on-alert-accent"] = "#231000",
			["graph-1"] = "#E0676B", ["graph-2"] = "#D4A857", ["graph-3"] = "#A6D46A", ["graph-4"] = "#5CC45F",
			["graph-5"] = "#55D0AE", ["graph-6"] = "#5AAEDB", ["graph-7"] = "#7D74E6", ["graph-8"] = "#A55DE0",
			["graph-9"] = "#DB5DA7",
			["graph-bg"] = "#1E1E1E", ["graph-line"] = { "#FFFFFF", .13 }, ["graph-text"] = "#A0A0A0",
			["graph-text-hi"] = "#EDEDED", ["graph-accent"] = "#9B7BF7",
			["series-1"] = "#4CD7F6", ["series-2"] = "#B79CFF", ["series-3"] = "#FF79C6", ["series-4"] = "#D4E157",
			["series-5"] = "#4A6CFF", ["series-6"] = "#F1F1F1",
			["voice-narrator"] = "#C4B0FF", ["voice-inner"] = "#7FD4FF", ["voice-character"] = "#FFE08A",
			["voice-npc"] = "#5BBF66", ["voice-bard"] = "#FF8FB8", ["voice-romance"] = "#FF7F6E",
			["near-careful"] = "#C7A6FF", ["near-may"] = "#FF7CC4", ["near-ghost"] = "#8FD3FF",
		},
		palettes = {
			["red-green"] = {
				success = "#6DABDF", warning = "#FFD404", danger = "#D58F89",
				["level-1"] = "#B8B9AA", ["level-2"] = "#4AB8FD", ["level-3"] = "#B8B40B", ["level-4"] = "#FECB74",
				["level-5"] = "#F4967D", ["level-6"] = "#E091CC",
				["graph-1"] = "#1E74AF", ["graph-2"] = "#ECA204", ["graph-3"] = "#D4651C", ["graph-4"] = "#1EE2D6",
				["graph-5"] = "#239382", ["graph-6"] = "#5EA8F9", ["graph-7"] = "#9ED79C", ["graph-8"] = "#C2455E",
				["graph-9"] = "#E87DA7",
				["near-careful"] = "#95A4F6", ["near-may"] = "#F5B5CE", ["near-ghost"] = "#8FD3FF",
			},
			["blue-yellow"] = {
				success = "#45E7CE", warning = "#FDC9F5", danger = "#F87962",
				["level-1"] = "#B8B9AA", ["level-2"] = "#1BEDC2", ["level-3"] = "#FCC6ED", ["level-4"] = "#FF9CB2",
				["level-5"] = "#FF8A67", ["level-6"] = "#B59CFF",
				["graph-1"] = "#279C94", ["graph-2"] = "#D78CB0", ["graph-3"] = "#D9353C", ["graph-4"] = "#F1BE27",
				["graph-5"] = "#3367E6", ["graph-6"] = "#38EB6E", ["graph-7"] = "#797120", ["graph-8"] = "#85C8F9",
				["graph-9"] = "#EE7924",
				["near-careful"] = "#D9A0FF", ["near-may"] = "#FF6FA0", ["near-ghost"] = "#7FDCD6",
			},
		},
	},
}

-- The groups that are the same in every theme. No theme can change them.
D.shared = {
	colours = {
		["state-safe"] = "#299159", ["state-warning"] = "#B07309", ["state-danger"] = "#E5473C", ["state-unknown"] = "#6F819A", ["state-ward"] = "#9474A3",
		["on-state"] = "#0A0F14", ["plate-back"] = { "#0A0F14", .80 }, ["plate-disc"] = { "#0A0F14", .92 },
		["plate-hostile"] = "#E8483C", ["plate-boss"] = "#9D60F2", ["plate-neutral"] = "#FF9A3C", ["plate-tapped"] = "#9E9E9E",
		["plate-unknown"] = "#6F819A",
		["plate-cast"] = "#6FA8FF", ["plate-cast-locked"] = "#9E9E9E", ["plate-cast-cooling"] = "#FFD84D",
		["plate-cast-unknown"] = "#B79CFF",
		["plate-hostile-back"] = "#2C0A06", ["plate-boss-back"] = "#170A24", ["plate-neutral-back"] = "#2A1706", ["plate-other-back"] = "#14171B",
		["plate-level-1"] = "#A59BB4", ["plate-level-2"] = "#4FD08F", ["plate-level-3"] = "#F7E34F",
		["plate-level-4"] = "#FF9A3D", ["plate-level-5"] = "#FF737A", ["plate-level-6"] = "#D36FFF",
		["plate-level-1-back"] = "#2C2E37", ["plate-level-2-back"] = "#19392F", ["plate-level-3-back"] = "#3E3E21",
		["plate-level-4-back"] = "#402E1D", ["plate-level-5-back"] = "#40252A", ["plate-level-6-back"] = "#362448",
		["call-flame"] = "#DC5F00", ["call-wave"] = "#0069F5", ["call-leaf"] = "#009B00", ["call-bolt"] = "#789100",
		["call-bell"] = "#787332", ["call-key"] = "#C837EB", ["call-feather"] = "#009696", ["call-hammer"] = "#786E64",
		["call-tower"] = "#C37364", ["call-horn"] = "#A55582", ["call-rose"] = "#FF009B", ["call-snow"] = "#0091D2",
		["vital-mana"] = "#3C86F6", ["vital-rage"] = "#E8483C", ["vital-energy"] = "#F5D13B", ["vital-experience"] = "#B062E6",
		["vital-shield"] = "#DDE6EE", ["vital-back"] = "#0A0F14",
		["vital-mana-text"] = "#94BCFA", ["vital-rage-text"] = "#F29A94", ["vital-energy-text"] = "#FAE693",
		["health-self"] = "#F5D13B", ["health-ally"] = "#3C86F6", ["health-self-back"] = "#1F1D06", ["health-ally-back"] = "#06182C",
		["health-edge"] = "#7F7F7E", ["health-worth"] = "#C6D2DC", ["health-absorb"] = "#FFFFFF",
		["health-trough"] = "#1A2026", ["health-text"] = "#FFFFFF", ["health-dead"] = "#6B6B6B",
		["class-warrior"] = "#C69B6D", ["class-paladin"] = "#F48CBA", ["class-hunter"] = "#AAD372", ["class-rogue"] = "#FFF468",
		["class-priest"] = "#B9C1CC", ["class-shaman"] = "#0070DD", ["class-mage"] = "#3FC7EB", ["class-warlock"] = "#8788EE",
		["class-druid"] = "#FF7C0A",
		["wound-none"] = "#3FB950", ["wound-light"] = "#F5D13B", ["wound-serious"] = "#FF9A3C", ["wound-grave"] = "#E8483C",
		["harm-magic"] = "#63C7FF", ["harm-curse"] = "#A873F5", ["harm-poison"] = "#3FBF5B", ["harm-disease"] = "#F5D13B",
		["loss-control"] = "#F06BFF", ["loss-action"] = "#FFA98A", ["loss-move"] = "#3FE8A0", ["loss-none"] = "#F2F6FA",
		["loss-disc"] = "#0F1520",
		["guard-magic"] = "#CDB8FF", ["guard-full"] = "#F2C14E", ["guard-return"] = "#F2F6FA",
		["mark-armour"] = "#F2C14E", ["mark-magic"] = "#6FB0FF", ["mark-less"] = "#FF6F63",
		["role-tank"] = "#337AEB", ["role-healer"] = "#2CA94B", ["role-damage"] = "#DB3833", ["on-role"] = "#FFFFFF",
		["family-forge"] = "#F4F4F4", ["family-noble"] = "#3DBE4E", ["family-crystal"] = "#2F7BE0", ["family-myth"] = "#9B4FE0",
		["family-ascension"] = "#F58A1F", ["family-outline"] = "#101418",
		["cel-scrim"] = "#02060A", ["cel-surface"] = "#0B1518", ["cel-text"] = "#F6F1E4", ["cel-text-2"] = "#CFC6AE",
		["cel-gold"] = "#E8C46A", ["cel-flash"] = "#FFFFFF", ["cel-legend-1"] = "#FF7AD9", ["cel-legend-2"] = "#7AD7FF",
		["cel-legend-3"] = "#9BFFB0", ["cel-legend-4"] = "#FFE27A", ["cel-demote"] = "#7D8A90", ["cel-spark"] = "#FFD27A",
		["cel-ember"] = "#FF6A1A", ["cel-heat"] = "#FF8A2A", ["cel-steam"] = "#E8EEF0", ["cel-rune"] = "#7FE3B4",
		["cel-shard"] = "#BFE3FF", ["cel-refract-1"] = "#FF6B9A", ["cel-refract-2"] = "#7CFFB2", ["cel-refract-3"] = "#7AB8FF",
		["cel-star"] = "#FFF6D8", ["cel-dust"] = "#C9C2B0",
	},
	palettes = {
		["red-green"] = {
			["state-safe"] = "#0D7FF2", ["state-warning"] = "#A67B00", ["state-danger"] = "#D35B4E", ["state-unknown"] = "#828282", ["state-ward"] = "#DB4B78",
			["plate-hostile"] = "#E8483C", ["plate-boss"] = "#C0599F", ["plate-neutral"] = "#E6E2D0", ["plate-tapped"] = "#9E9E9E",
			["plate-unknown"] = "#828282", ["plate-cast"] = "#6FA8FF", ["plate-cast-locked"] = "#9E9E9E",
			["plate-cast-cooling"] = "#D8B448", ["plate-cast-unknown"] = "#A884CC",
			["plate-hostile-back"] = "#2C0A06", ["plate-boss-back"] = "#170A24", ["plate-neutral-back"] = "#22211B", ["plate-other-back"] = "#14171B",
			["plate-level-1"] = "#9D9C8E", ["plate-level-2"] = "#5E99FD", ["plate-level-3"] = "#FBF51B",
			["plate-level-4"] = "#FEBB71", ["plate-level-5"] = "#F67621", ["plate-level-6"] = "#CD7FCB",
			["plate-level-1-back"] = "#2A2E2F", ["plate-level-2-back"] = "#1C2D47", ["plate-level-3-back"] = "#3F4216",
			["plate-level-4-back"] = "#403528", ["plate-level-5-back"] = "#3E2617", ["plate-level-6-back"] = "#35283C",
			["call-flame"] = "#DC5F00", ["call-wave"] = "#7850FA", ["call-leaf"] = "#009B00", ["call-bolt"] = "#789100",
			["call-bell"] = "#787332", ["call-key"] = "#C837EB", ["call-feather"] = "#009696", ["call-hammer"] = "#417891",
			["call-tower"] = "#9B6450", ["call-horn"] = "#A55582", ["call-rose"] = "#FF009B", ["call-snow"] = "#0091D2",
			["vital-mana"] = "#3C86F6", ["vital-rage"] = "#E8483C", ["vital-energy"] = "#F5D13B", ["vital-experience"] = "#A766B6",
			["vital-shield"] = "#DDE6EE", ["vital-back"] = "#0A0F14",
			["vital-mana-text"] = "#94BCFA", ["vital-rage-text"] = "#F29A94", ["vital-energy-text"] = "#FAE693",
			["loss-control"] = "#D8B8EA", ["loss-action"] = "#D89579", ["loss-move"] = "#93F3AB", ["loss-none"] = "#F2F6FA",
			["loss-disc"] = "#0F1520",
			["guard-magic"] = "#C39FF3", ["guard-full"] = "#F2C14E", ["guard-return"] = "#F2F6FA",
			["class-warrior"] = "#C69B6D", ["class-paladin"] = "#F48CBA", ["class-hunter"] = "#AAD372", ["class-rogue"] = "#FFF468",
			["class-priest"] = "#D0D8E1", ["class-shaman"] = "#0070DD", ["class-mage"] = "#3FC7EB", ["class-warlock"] = "#8788EE",
			["class-druid"] = "#FF7C0A",
			["wound-none"] = "#3C86F6", ["wound-light"] = "#F5D13B", ["wound-serious"] = "#F28A3A", ["wound-grave"] = "#D8362C",
			["harm-magic"] = "#63C7FF", ["harm-curse"] = "#A873F5", ["harm-poison"] = "#3FBF5B", ["harm-disease"] = "#F5D13B",
		},
		["blue-yellow"] = {
			["state-safe"] = "#00908B", ["state-warning"] = "#D24DA6", ["state-danger"] = "#F43427", ["state-unknown"] = "#828282", ["state-ward"] = "#9474A3",
			["plate-hostile"] = "#E8483C", ["plate-boss"] = "#9D60F2", ["plate-neutral"] = "#FF9A3C", ["plate-tapped"] = "#9E9E9E",
			["plate-unknown"] = "#828282", ["plate-cast"] = "#6FA8FF", ["plate-cast-locked"] = "#9E9E9E",
			["plate-cast-cooling"] = "#FCE43C", ["plate-cast-unknown"] = "#B79CFF",
			["plate-hostile-back"] = "#2C0A06", ["plate-boss-back"] = "#170A24", ["plate-neutral-back"] = "#2A1706", ["plate-other-back"] = "#14171B",
			["plate-level-1"] = "#9D9C8E", ["plate-level-2"] = "#19EBBF", ["plate-level-3"] = "#F2BCE3",
			["plate-level-4"] = "#FC809C", ["plate-level-5"] = "#FB6F49", ["plate-level-6"] = "#D66DFF",
			["plate-level-1-back"] = "#2A2E2F", ["plate-level-2-back"] = "#0D3F3A", ["plate-level-3-back"] = "#3D3542",
			["plate-level-4-back"] = "#3F2832", ["plate-level-5-back"] = "#3F2420", ["plate-level-6-back"] = "#372448",
			["call-flame"] = "#DC5F00", ["call-wave"] = "#0069F5", ["call-leaf"] = "#009B00", ["call-bolt"] = "#789100",
			["call-bell"] = "#787332", ["call-key"] = "#C837EB", ["call-feather"] = "#009B69", ["call-hammer"] = "#417891",
			["call-tower"] = "#C37364", ["call-horn"] = "#A55582", ["call-rose"] = "#FF009B", ["call-snow"] = "#0091D2",
			["vital-mana"] = "#3C86F6", ["vital-rage"] = "#E8483C", ["vital-energy"] = "#F5D13B", ["vital-experience"] = "#B062E6",
			["vital-shield"] = "#DDE6EE", ["vital-back"] = "#0A0F14",
			["vital-mana-text"] = "#94BCFA", ["vital-rage-text"] = "#F29A94", ["vital-energy-text"] = "#FAE693",
			["loss-control"] = "#C566FF", ["loss-action"] = "#E7AB9F", ["loss-move"] = "#2BF070", ["loss-none"] = "#F2F6FA",
			["loss-disc"] = "#0F1520",
			["guard-magic"] = "#CDB8FF", ["guard-full"] = "#F2C14E", ["guard-return"] = "#F2F6FA",
			["class-warrior"] = "#C69B6D", ["class-paladin"] = "#F48CBA", ["class-hunter"] = "#AAD372", ["class-rogue"] = "#FFF468",
			["class-priest"] = "#B9C1CC", ["class-shaman"] = "#0070DD", ["class-mage"] = "#3FC7EB", ["class-warlock"] = "#8788EE",
			["class-druid"] = "#FF7C0A",
			["wound-none"] = "#3FB950", ["wound-light"] = "#F5D13B", ["wound-serious"] = "#FF9A3C", ["wound-grave"] = "#E8483C",
			["harm-magic"] = "#63C7FF", ["harm-curse"] = "#A873F5", ["harm-poison"] = "#3FBF5B", ["harm-disease"] = "#F5D13B",
		},
	},
}

-- High contrast, in every theme and palette: these tokens show another one. One step only.
D.highContrast = {
	["text-2"] = "text-1", ["text-3"] = "text-2",
	["border-subtle"] = "border", border = "border-strong", ["border-strong"] = "outline", outline = "text-2",
}

-- --- the rules a theme has to keep -----------------------------------------------------------------------------------------

local SURFACES = { "bg", "surface-1", "surface-2", "surface-3", "raised" }
local ROWS = { "bg", "surface-1", "surface-2" }
local LEVELS = { "level-1", "level-2", "level-3", "level-4", "level-5", "level-6" }
local PLATE_LEVELS = { "plate-level-1", "plate-level-2", "plate-level-3", "plate-level-4", "plate-level-5", "plate-level-6" }
local SQUARE_LEVELS = { "plate-level-1", "plate-level-2", "plate-level-3", "plate-level-4", "plate-level-5", "plate-level-6", "health-worth" }
local CASTS = { "plate-cast", "plate-cast-cooling", "plate-cast-locked", "plate-cast-unknown" }
local STATES = { "state-safe", "state-warning", "state-danger", "state-unknown", "state-ward" }
local ROLES = { "role-tank", "role-healer", "role-damage" }
local VITALS = { "vital-mana", "vital-rage", "vital-energy", "vital-experience", "vital-shield" }
local VITAL_TEXTS = { "vital-mana-text", "vital-rage-text", "vital-energy-text" }   -- a resource as a number
local RELATIONS = { "health-self", "health-ally", "plate-hostile", "plate-boss", "plate-neutral" }   -- whose bar it is
local BARS = { "health-self", "health-ally", "plate-hostile", "plate-boss", "plate-neutral", "plate-tapped", "plate-unknown" }
local CLASSES = { "class-warrior", "class-paladin", "class-hunter", "class-rogue", "class-priest", "class-shaman", "class-mage", "class-warlock",
	"class-druid" }
local WOUNDS = { "wound-none", "wound-light", "wound-serious", "wound-grave" }
local HARMS = { "harm-magic", "harm-curse", "harm-poison", "harm-disease" }
local LOSSES = { "loss-control", "loss-action", "loss-move", "loss-none" }

-- --- the colour of what is on --------------------------------------------------------------------------------------------

-- The player's choice `activeColour`: for each value but the first, the tokens that take the colour of another one. Everything that
-- is on is painted with `control-active`, and the veils made from it, so this is the one place that knows about the choice: no
-- component does. Every rule of `control-active` below holds for both colours; a pair that cannot is named in `exceptOn` of its rule.
D.activeColours = { theme = { ["control-active"] = "accent" } }

-- The least contrast (WCAG 2) of each kind of thing. A rule without `kind` is about a text.
D.leastContrast = { text = 4.5, sign = 3, disabled = 3, fill = 1.3 }

-- What may be drawn on what, with the least contrast: no rule goes under its kind. A pair that is not here is not allowed. `veil`
-- is a second colour laid over the surface at the opacity `at` ("self": the colour of the text itself); `opacity` is that of the text;
-- `high` is the least contrast with high contrast on.
D.contrast = {
	-- texts of every window
	{ text = { "text-1", "text-2" }, on = SURFACES, least = 4.5, high = 7 },
	{ text = { "text-3" }, on = SURFACES, least = 4.5, high = 6.5 },
	{ text = { "accent-text", "success", "warning", "danger" }, on = SURFACES, least = 4.5 },
	-- a row under the pointer, a chosen row, a chosen line of a menu, a text selected in a field, something disabled
	{ text = { "text-1", "text-2", "text-3", "accent-text" }, on = ROWS, veil = "text-1", at = .08, least = 4.5 },
	{ text = { "success", "warning", "danger" }, on = { "bg", "surface-1" }, veil = "text-1", at = .08, least = 4.5 },
	{ text = { "on-secondary-container", "text-1", "text-2" }, on = { "secondary-container" }, least = 4.5 },
	{ text = { "text-1" }, on = { "surface-3" }, veil = "control-active", at = .24, least = 4.5 },
	{ text = { "text-1" }, on = { "surface-1", "surface-2" }, veil = "control-active", at = .40, least = 4.5 },
	{ text = { "text-1" }, on = { "bg", "surface-1", "surface-2", "surface-3" }, veil = "text-1", at = .12,
		opacity = .55, kind = "disabled", least = 3 },
	-- texts on a fill
	{ text = { "on-accent" }, on = { "accent", "accent-hover" }, least = 4.5 },
	{ text = { "on-danger" }, on = { "danger" }, least = 4.5 },
	{ text = { "surface-1" }, on = { "control-active" }, least = 4.5 },
	{ text = { "success", "warning", "danger", "accent-text", "text-2" }, on = { "surface-1" }, veil = "self", at = .16, least = 4.5 },
	{ text = { "inverse-on-surface" }, on = { "inverse-surface" }, least = 4.5 },
	{ text = { "alert-text", "alert-accent" }, on = { "alert-surface" }, least = 4.5 },
	{ text = { "on-alert-accent" }, on = { "alert-accent" }, least = 4.5 },
	-- controls, edges, bars
	{ text = { "control-active" }, on = SURFACES, least = 4.5 },
	{ text = { "control-active" }, on = { "secondary-container" }, kind = "sign", least = 3 },   -- the line under the chosen tab
	{ text = { "outline" }, on = { "bg", "surface-1", "surface-2", "surface-3" }, kind = "sign", least = 3, high = 6.5 },
	{ text = { "accent" }, on = { "bg", "surface-1", "surface-2", "surface-3" }, kind = "sign", least = 3 },
	{ text = { "neon" }, on = { "bg", "surface-1" }, kind = "sign", least = 3 },
	{ text = { "inverse-surface" }, on = { "bg" }, kind = "sign", least = 3 },
	{ text = { "secondary-container" }, on = { "surface-1" }, kind = "fill", least = 1.3 },   -- a fill beside another, not an edge
	-- groups of colours
	{ text = LEVELS, on = { "bg", "surface-1", "surface-2", "surface-3", "raised", "secondary-container" }, least = 4.5 },
	{ text = { "graph-text", "graph-text-hi" }, on = { "graph-bg" }, least = 4.5 },
	{ text = { "graph-1", "graph-2", "graph-3", "graph-4", "graph-5", "graph-6", "graph-7", "graph-8", "graph-9",
		"graph-accent" }, on = { "graph-bg" }, kind = "sign", least = 3 },
	{ text = { "series-1", "series-2", "series-3", "series-4", "series-5", "series-6" }, on = { "bg", "surface-1" }, kind = "sign", least = 3 },
	{ text = { "voice-narrator", "voice-inner", "voice-character", "voice-npc", "voice-bard", "voice-romance" }, on = ROWS,
		least = 4.5 },
	{ text = { "near-careful", "near-may", "near-ghost" }, on = ROWS, least = 4.5 },
	{ text = { "on-state" }, on = STATES, least = 4.5 },
	{ text = STATES, on = SURFACES, kind = "sign", least = 3 },
	{ text = { "plate-hostile", "plate-boss", "plate-neutral", "plate-tapped", "plate-unknown", "plate-cast", "plate-cast-locked",
		"plate-cast-cooling", "plate-cast-unknown" }, on = { "plate-back", "plate-disc" }, kind = "sign", least = 3 },
	-- the sign at the end of the bar of a cast, and that bar on its ground
	{ text = { "on-state" }, on = CASTS, kind = "sign", least = 3 },
	{ text = CASTS, on = { "vital-back" }, kind = "sign", least = 3 },
	{ text = { "call-flame", "call-wave", "call-leaf", "call-bolt", "call-bell", "call-key", "call-feather", "call-hammer",
		"call-tower", "call-horn", "call-rose", "call-snow" }, on = { "bg", "surface-1", "surface-2", "plate-back" }, kind = "sign", least = 3 },
	{ text = { "on-role" }, on = ROLES, kind = "sign", least = 3 },
	{ text = ROLES, on = { "plate-disc" }, kind = "sign", least = 3 },
	-- the bars of a player, on their own dark trough in every theme
	{ text = VITALS, on = { "vital-back" }, kind = "sign", least = 3 },
	-- the bars of who is on the screen: fill, edge, signs with a dark line around them, the level in its square, the sign of a control
	{ text = BARS, on = { "vital-back" }, kind = "sign", least = 3 },
	{ text = { "health-absorb" }, on = { "vital-back" }, kind = "sign", least = 3 },   -- the marks are drawn on it
	{ text = { "health-edge", "guard-magic", "guard-full", "guard-return", "mark-armour", "mark-magic", "mark-less" }, on = { "vital-back" },
		kind = "sign", least = 3 },
	{ text = { "health-worth" }, on = { "vital-back" }, least = 4.5 },
	{ text = VITAL_TEXTS, on = { "vital-back" }, least = 4.5 },
	{ text = { "health-self" }, on = { "health-self-back" }, least = 4.5 },
	{ text = { "health-ally" }, on = { "health-ally-back" }, least = 4.5 },
	{ text = { "plate-hostile" }, on = { "plate-hostile-back" }, least = 4.5 },
	{ text = { "plate-boss" }, on = { "plate-boss-back" }, least = 4.5 },
	{ text = { "plate-neutral" }, on = { "plate-neutral-back" }, least = 4.5 },
	{ text = { "plate-tapped", "plate-unknown" }, on = { "plate-other-back" }, least = 4.5 },
	-- the frame of a unit: its health, also on the empty part of it, its words over a dark line around them, who it is and the level on the ground
	-- of the square, which is the colour of who it is laid over the dark one
	{ text = CLASSES, on = { "vital-back", "health-trough" }, kind = "sign", least = 3 },
	{ text = WOUNDS, on = { "vital-back", "health-trough" }, kind = "sign", least = 3 },
	{ text = BARS, on = { "health-trough" }, kind = "sign", least = 3 },
	{ text = { "health-dead" }, on = { "vital-back", "health-trough" }, kind = "sign", least = 3 },
	{ text = { "health-text" }, on = { "vital-back", "health-trough" }, least = 4.5 },
	{ text = { "health-text" }, on = { "vital-back" }, opacity = .45, kind = "disabled", least = 3 },   -- who is far
	{ text = BARS, on = { "vital-back" }, veil = "self", at = .16, kind = "sign", least = 3 },
	{ text = { "health-self" }, on = { "vital-back" }, veil = "self", at = .16, least = 4.5 },
	{ text = SQUARE_LEVELS, on = { "vital-back" }, veil = "health-ally", at = .16, least = 4.5 },
	{ text = SQUARE_LEVELS, on = { "vital-back" }, veil = "plate-hostile", at = .16, least = 4.5 },
	{ text = SQUARE_LEVELS, on = { "vital-back" }, veil = "plate-boss", at = .16, least = 4.5 },
	{ text = SQUARE_LEVELS, on = { "vital-back" }, veil = "plate-neutral", at = .16, least = 4.5 },
	{ text = SQUARE_LEVELS, on = { "vital-back" }, veil = "plate-tapped", at = .16, least = 4.5 },
	{ text = SQUARE_LEVELS, on = { "vital-back" }, veil = "plate-unknown", at = .16, least = 4.5 },
	-- the sign of what harms, dark on its colour, and that colour beside the dark strip it is on
	{ text = { "on-state" }, on = HARMS, kind = "sign", least = 3 },
	{ text = HARMS, on = { "vital-back" }, kind = "sign", least = 3 },
	-- the heals on their way, half as strong as the health they follow, beside it
	{ text = BARS, on = { "health-trough" }, veil = "self", at = .50, kind = "fill", least = 1.6 },
	{ text = CLASSES, on = { "health-trough" }, veil = "self", at = .50, kind = "fill", least = 1.6 },
	{ text = WOUNDS, on = { "health-trough" }, veil = "self", at = .50, kind = "fill", least = 1.6 },
	-- the number of a level on the ground of its own step
	{ text = { "plate-level-1" }, on = { "plate-level-1-back" }, least = 4.5 },
	{ text = { "plate-level-2" }, on = { "plate-level-2-back" }, least = 4.5 },
	{ text = { "plate-level-3" }, on = { "plate-level-3-back" }, least = 4.5 },
	{ text = { "plate-level-4" }, on = { "plate-level-4-back" }, least = 4.5 },
	{ text = { "plate-level-5" }, on = { "plate-level-5-back" }, least = 4.5 },
	{ text = { "plate-level-6" }, on = { "plate-level-6-back" }, least = 4.5 },
	{ text = LOSSES, on = { "loss-disc" }, least = 4.5 },
	{ text = { "family-forge", "family-noble", "family-crystal", "family-myth", "family-ascension" }, on = { "family-outline" },
		kind = "sign", least = 3 },
	{ text = { "cel-text", "cel-text-2", "cel-gold" }, on = { "cel-surface" }, least = 4.5 },
}

-- How far apart two colours have to be (CIEDE2000), seen with normal eyes and, in a palette for colour blindness, with the
-- eyes that palette is for. 10 is "clearly different". Without `from`, every pair of `tokens`; with it, each of `tokens` from
-- each of `from`. `normal`: with normal eyes only. A rule may have `except`, a value of its own for one theme and palette, with its
-- reason in docs/adr/0004-the-rules-of-the-look.md: none has one today. `exceptOn` is the same for one value of the player's
-- `activeColour` only, so that the exception of one colour does not loosen the other.
D.distance = {
	{ tokens = { "success", "warning", "danger" }, least = 10 },
	{ tokens = { "accent" }, from = { "warning", "danger" }, least = 10 },
	{ tokens = { "accent-text" }, from = { "warning" }, least = 9 },
	{ tokens = { "control-active" }, from = { "success" }, least = 10, exceptOn = { theme = { aurora = { ["red-green"] = 1.7 } } } },
	{ tokens = { "control-active" }, from = { "state-safe" }, least = 10 },
	{ tokens = LEVELS, least = 7 },
	{ tokens = { "graph-1", "graph-2", "graph-3", "graph-4", "graph-5", "graph-6", "graph-7", "graph-8", "graph-9" }, least = 10 },
	{ tokens = { "series-1", "series-2", "series-3", "series-4", "series-5", "series-6" }, least = 10, normal = true },
	{ tokens = { "series-1", "series-2", "series-3", "series-4", "series-5", "series-6" }, least = 7 },
	{ tokens = { "voice-narrator", "voice-inner", "voice-character", "voice-npc", "voice-bard", "voice-romance" }, least = 10,
		normal = true },
	{ tokens = { "near-careful", "near-may", "near-ghost" }, least = 7 },
	{ tokens = { "near-careful", "near-may" }, from = { "state-warning", "state-danger" }, least = 7 },
	{ tokens = { "near-careful" }, from = { "level-6" }, least = 7 },
	{ tokens = { "state-safe", "state-warning", "state-danger", "state-ward" }, least = 7 },
	{ tokens = RELATIONS, least = 10 },
	{ tokens = BARS, least = 7 },
	{ tokens = { "plate-neutral" }, from = { "plate-cast", "plate-cast-cooling", "plate-cast-locked", "plate-cast-unknown", "state-safe",
		"state-warning", "state-danger", "state-unknown", "state-ward" }, least = 10 },
	{ tokens = { "plate-hostile" }, from = { "plate-cast", "plate-cast-cooling", "plate-cast-locked", "plate-cast-unknown" }, least = 10 },
	{ tokens = { "plate-boss" }, from = { "plate-cast", "plate-cast-cooling", "plate-cast-locked", "plate-cast-unknown" }, least = 7 },
	{ tokens = { "plate-cast", "plate-cast-cooling", "plate-cast-locked", "plate-cast-unknown" }, least = 7 },
	{ tokens = PLATE_LEVELS, least = 7 },
	{ tokens = PLATE_LEVELS, from = { "plate-unknown" }, least = 7 },
	{ tokens = { "call-flame", "call-wave", "call-leaf", "call-bolt", "call-bell", "call-key", "call-feather", "call-hammer",
		"call-tower", "call-horn", "call-rose", "call-snow" }, least = 10, normal = true },
	{ tokens = ROLES, least = 10, normal = true },
	{ tokens = VITALS, least = 10 },
	{ tokens = LOSSES, least = 10 },
	{ tokens = LOSSES, from = BARS, least = 7 },
	{ tokens = { "guard-magic" }, from = { "health-self", "health-ally", "plate-hostile", "plate-boss", "plate-neutral", "plate-tapped", "plate-unknown",
		"health-edge", "guard-full", "loss-control", "loss-action", "loss-move", "loss-none" }, least = 7 },
	{ tokens = { "health-absorb" }, from = BARS, least = 7 },
	{ tokens = CLASSES, least = 10, normal = true },
	{ tokens = CLASSES, least = 7 },
	{ tokens = { "health-absorb" }, from = CLASSES, least = 7 },
	{ tokens = WOUNDS, least = 10 },
	{ tokens = { "health-absorb" }, from = WOUNDS, least = 10 },
	{ tokens = HARMS, least = 10 },
	{ tokens = { "mark-armour", "mark-magic", "mark-less" }, least = 10 },
	{ tokens = { "mark-less" }, from = { "plate-hostile" }, least = 7 },
	{ tokens = { "family-forge", "family-noble", "family-crystal", "family-myth", "family-ascension" }, least = 10, normal = true },
}

-- --- states and sizes ------------------------------------------------------------------------------------------------------

-- The states there are. When two would give two grounds, the first of the list wins; the ring of `focus` and the line of `error` are added to
-- any of them. A component names the states it has, and does not need to have them all.
D.stateOrder = { "disabled", "loading", "error", "focus", "dragged", "pressed", "hover", "on", "indeterminate", "selected", "readonly",
	"normal" }

-- Opacities of the layer a state lays over a component, in `text-1`; and what else a state changes.
D.states = {
	normal = {},
	hover = { layer = .08 },
	focus = { layer = .10, ring = "control-active", ringWidth = 2, ringGap = 2 },   -- keyboard only; the ring is outside
	pressed = { layer = .10, shrink = .97 },
	dragged = { layer = .16 },
	selected = { fill = "secondary-container", text = "on-secondary-container" },
	on = { fill = "control-active", text = "surface-1" },
	disabled = { fill = "text-1", fillOpacity = .12, text = "text-1", textOpacity = .55, click = false },
	loading = { icon = "progress_activity", click = false },   -- the same width as before
	error = { line = "danger", lineWidth = 2, icon = "error" },   -- always with a message
	readonly = { fill = "surface-2", line = "border" },
	indeterminate = { icon = "check_indeterminate_small", fill = "control-active", text = "surface-1" },
}

-- Opacities that are not a state. `handle`: the halo of a range. `square`: the colour of who it is over the dark ground of its square. `far` and
-- `dead`: the whole frame of a unit that is out of range, or dead. `incoming`: the heals on their way, in the colour of the health. `gone`: the dark
-- over the part of the time of an effect that has passed. `faint`: the other series of a chart while the pointer is over one name of its legend.
-- `off`: the name of a series that the player hid, which is also struck through. `join`: the dots over a hole of a line, weaker than the line.
-- `area`: what a line of a chart fills, `pile`: what each of some lines one on the other adds; `areaStart` and `areaEnd`: an area that fades, at its
-- upper edge and at its lower one. `polar`: a part of a polar area, over the lines of its rings. `bubble`: a bubble of a chart, and its ring; `halo`:
-- the light under the point that is pointed at; `zone`, `zoneStrong`: the four zones of a chart of points, two weaker and two stronger;
-- `heatLeast`, `heatMost`: a cell of a heatmap at the least of its scale and at the most.
D.veils = { badge = .16, menuChosen = .24, textSelected = .40, handle = .24, square = .16, far = .45, dead = .50, incoming = .50, gone = .66,
	faint = .20, off = .55, join = .70, area = .16, pile = .45, areaStart = .75, areaEnd = .05, polar = .88,
	bubble = .80, halo = .35, zone = .03, zoneStrong = .09, heatLeast = .12, heatMost = .95 }

-- How large the bubbles of a chart are, as radii in points: that of the greatest size, and the least one is drawn at.
D.bubbles = { most = 18, least = 4 }

-- How strong the glow is behind a thing, and behind the letters of a title. Only with `effects` on; the one of the letters in dark themes only.
-- 45 % is on the page the owner approved; 55 % is what the addons in use have today (docs/look.md), and was not on that page.
D.glow = { behind = .45, letters = .55 }

-- The sizes there are, from the smallest: `sm` is for the compact windows over the game, `md` is the normal one, `lg` for the one
-- main action of a page. A component names the sizes it has.
D.sizeOrder = { "sm", "md", "lg" }

-- What a kind of thing measures in each size, in points of the interface. These are measures more than one component shares, and those of
-- the first components. A component that is not here writes its own in its description, and adds nothing to this file.
D.sizes = {
	control = {   -- button, field, select
		sm = { height = 24, click = 24, padding = 12, paddingIcon = 8, gap = 4, icon = 14, font = "label-medium" },
		md = { height = 32, click = 32, padding = 16, paddingIcon = 12, gap = 8, icon = 18, font = "label-large" },
		lg = { height = 40, click = 40, padding = 24, paddingIcon = 16, gap = 8, icon = 20, font = "body-large" },
	},
	iconButton = { sm = { height = 24, click = 24, icon = 16 }, md = { height = 32, click = 32, icon = 20 } },
	checkbox = { sm = { height = 14, click = 24, icon = 12 }, md = { height = 18, click = 32, icon = 16 } },   -- radio too
	switch = {
		sm = { width = 28, height = 16, clickWidth = 32, click = 24, handle = 10, handleOn = 12 },
		md = { width = 40, height = 20, clickWidth = 40, click = 32, handle = 12, handleOn = 14 },
	},
	range = {
		sm = { height = 24, click = 24, track = 2, filled = 4, handle = 12 },
		md = { height = 32, click = 32, track = 2, filled = 6, handle = 16 },
	},
	row = {   -- a row of a list or of a table
		sm = { height = 20, click = 20, padding = 8, icon = 14, font = "body-medium" },
		md = { height = 32, click = 32, padding = 12, icon = 18, font = "body-medium", withButton = 36, twoLines = 44 },
	},
	menuRow = {
		sm = { height = 24, click = 24, padding = 8, icon = 14, font = "body-medium" },
		md = { height = 32, click = 32, padding = 12, icon = 18, font = "body-medium" },
	},
	tab = {
		sm = { height = 24, click = 24, padding = 8, icon = 14, indicator = 2, font = "tab" },
		md = { height = 48, click = 48, padding = 16, icon = 18, indicator = 3, font = "tab", secondLevel = 36 },
	},
	tableHeader = { sm = { height = 24, click = 24, font = "label-small" }, md = { height = 32, click = 32, font = "label-medium" } },
	badge = {
		sm = { height = 16, padding = 4, icon = 12, dot = 6, font = "label-small" },
		md = { height = 20, padding = 8, icon = 14, dot = 6, font = "label-small" },
	},
	progress = { sm = { height = 3 }, md = { height = 4 } },   -- 2 more with high contrast
	progressRing = { sm = { width = 96 }, md = { width = 180 } },   -- the half ring towards a goal, when nobody says how wide
	statusBar = { sm = { height = 10 }, md = { height = 16, font = "number-small" } },   -- in `sm` the text is beside it
	-- The bar of who is on the screen. `square`: the one of the level. `who`: the sign on its bottom edge, `above`: on its top edge, `mark`:
	-- above it, `guard`: the drawing that takes its place, larger because it has lines around it. `loss`: the disc of a control, with `lossIcon` in
	-- it and a `ring` as thick as this at its edge. `percent`: from the bar to the percentage beside it.
	healthBar = {
		sm = { height = 10, resource = 3, width = 120, square = 20, who = 10.5, above = 11, mark = 10.5, guard = 25, loss = 20,
			lossIcon = 15, ring = 1.5, ruler = 12, percent = 14, font = "level-number" },
		md = { height = 16, resource = 5, width = 150, square = 28, who = 13, above = 14, mark = 13, guard = 35, loss = 28,
			lossIcon = 21, ring = 2, ruler = 14, percent = 18, font = "level-number" },
	},
	iconSlot = { sm = { height = 24, icon = 22 }, md = { height = 36, icon = 34 } },
	spinner = { sm = { height = 16 }, md = { height = 24 } },
	titleBar = { sm = { height = 28, logo = 18, font = "title-small" }, md = { height = 52, logo = 32, font = "display" } },
	window = { sm = { padding = 8 }, md = { padding = 16 } },
	dialog = { sm = { width = 280, padding = 16 }, md = { width = 420, padding = 24 } },   -- as wide as its text needs: 280 to 560
}

-- Measures with one value only.
D.measures = { toastWidth = 360, panelWidth = 400, tooltipWidth = 280, tooltipPadding = 12, focusRing = 2, highContrastBar = 2,
	scrollbarWidth = 6 }

-- --- motion -----------------------------------------------------------------------------------------------------------------

-- How long a movement takes, in seconds: `fast` for states and buttons, `base` for tabs and chips, `slow` for panels. `rise`: how many
-- points below its place a panel begins. `turn`: the seconds of one turn of what waits. `pulse`: the seconds from strong to weak, and how weak, of the opacity of the thing. `easing`: the
-- curve of the client. How small a pressed thing is: `states.pressed.shrink`. The values are those of the addons in use.
D.motion = {
	seconds = { fast = .12, base = .20, slow = .32 },
	rise = 12,
	turn = 1,
	pulse = { seconds = .9, low = .35 },
	grow = { apart = .06, most = .5 },   -- the columns of a chart at its entry: each so long after the one before, the last at most this late
	wipe = .70,   -- the seconds a line of a chart takes to draw itself from the left, at its entry
	pop = .50,    -- the seconds a round chart takes to grow from its centre, at its entry
	easing = "OUT",
}

-- --- spaces and shapes -----------------------------------------------------------------------------------------------------

-- Every distance is one of these. `page` is the margin of a page, `cards` between two cards, `card` inside a card.
D.space = { xs = 4, sm = 8, md = 12, lg = 16, xl = 24, xxl = 32, page = 16, cards = 12, card = 16 }

-- The radii there are; "full" is half the height. `radius` says which one each kind of thing has.
D.radii = { 0, 4, 8, 12, 16, 28, "full" }
D.radius = {
	field = 0, select = 0, menu = 0, choiceChip = 0, checkbox = 0, row = 0, bar = 0,
	snackbar = 4, chosenRow = 4, column = 4, tableHeader = 8, tooltip = 8, compactWindow = 8, card = 12, window = 12,
	panel = 16, toast = 16, dialog = 28,
	button = "full", iconButton = "full", segment = "full", badge = "full", switch = "full", radio = "full", scrollbar = "full", bubble = "full",
}

-- The window: `line` is the token of its edge, `lineWidth` in real pixels, `inner` the token of a second line inside, `highlight` the light on
-- the top edge. `corner` and `band` are drawings: false, or { file = name in Media/Frames, size = points, colour = token }. A compact
-- window shows the lines only.
D.frame = { line = "border", lineWidth = 1, inner = false, highlight = true, corner = false, band = false }

-- What moves slowly behind a window: a list of layers, none here. A layer is { file = name in Media/Frames, size = points,
-- colour = token, opacity = how strong, up to 1, move = one of `ambientMoves`, seconds = how long one movement takes, count = how
-- many of it }. It does not move with `animations` off, in a fight or when the window is closed; a compact window has none.
D.ambient = { layers = {} }
-- `drift`: from side to side and back. `rise`: upwards, then again from below. `pulse`: stronger and weaker where it is.
D.ambientMoves = { "drift", "rise", "pulse" }

-- Widths of lines, in real pixels of the screen, but for the ring of the focus, which is in points.
D.line = { edge = 1, error = 2, chosen = 2 }

-- The shapes on the points of a line, which tell series apart without colour: the picture of each in Media/Shapes (none: a plain square), and
-- how wide it is, in points. A diamond, a triangle and a star are wider, to look as large as a square.
D.marks = { circle = { file = "circle", side = 8 }, square = { side = 8 }, diamond = { file = "mark_diamond", side = 11 },
	triangle = { file = "mark_triangle", side = 10 }, star = { file = "mark_star", side = 12 } }

-- --- fonts -----------------------------------------------------------------------------------------------------------------

-- `file` is the name in Media/Fonts, without the end (K2.4). `game` is the font object of the client that takes its place when
-- the player chooses the font of the game, or when the file is not there.
D.fonts = {
	text = { file = "Outfit-Regular", game = "GameFontNormal" },
	["text-medium"] = { file = "Outfit-Medium", game = "GameFontNormal" },
	["text-strong"] = { file = "Outfit-SemiBold", game = "GameFontNormal" },
	number = { file = "JetBrainsMono-Regular", game = "NumberFontNormal" },
	["number-medium"] = { file = "JetBrainsMono-Medium", game = "NumberFontNormal" },
	title = { file = "Orbitron-Bold", game = "GameFontNormal" },
}

-- The fonts that take the place of some of those above, also of a theme's own. A text with a letter they lack is written whole in the
-- usual font (ThemeText.lua). `readableFonts`: with the player's choice `readable`, a font that is easier to read, for texts, labels
-- and titles; numbers keep theirs, whose digits have one width. `narrowFonts`: in a table in the size `sm`, with the kit's own fonts,
-- so that more fits in a column.
D.readableFonts = {
	text = { file = "AtkinsonHyperlegibleNext-Regular", game = "GameFontNormal" },
	["text-medium"] = { file = "AtkinsonHyperlegibleNext-Medium", game = "GameFontNormal" },
	["text-strong"] = { file = "AtkinsonHyperlegibleNext-SemiBold", game = "GameFontNormal" },
	title = { file = "AtkinsonHyperlegibleNext-SemiBold", game = "GameFontNormal" },
}
D.narrowFonts = {
	text = { file = "RobotoCondensed-Regular", game = "GameFontNormal" },
	["text-medium"] = { file = "RobotoCondensed-Medium", game = "GameFontNormal" },
	number = { file = "RobotoCondensed-Regular", game = "NumberFontNormal" },
	["number-medium"] = { file = "RobotoCondensed-Medium", game = "NumberFontNormal" },
}

-- The least size of a text, and the least that is drawn after the scale of the window and the size of the text are counted. The
-- drawn one holds from the scale `from` up: under it a text shrinks with its window, whose size the player chose.
D.leastText = { md = 12, sm = 10, drawn = 10, from = 80 }
-- A text at a size of its own (a number given to Theme.Font, the option `fontSize`) is held from `leastText.md` to this, the size of
-- the largest kind. With it the round things stay round.
D.mostText = 34

-- Each kind of text: its font and its size in points; `sm` where a compact window writes it smaller. `capitals`: only for
-- languages that have them.
D.type = {
	["big-word"] = { font = "title", size = 34, sm = 28, capitals = true },
	["display-large"] = { font = "title", size = 28, capitals = true },
	display = { font = "title", size = 22, sm = 12, capitals = true },
	["display-medium"] = { font = "title", size = 18, capitals = true },
	["display-small"] = { font = "title", size = 15, capitals = true },
	["title-large"] = { font = "text-strong", size = 18 },
	["title-medium"] = { font = "text-strong", size = 16 },
	["title-small"] = { font = "text-strong", size = 14, sm = 12 },
	tab = { font = "text-medium", size = 14, sm = 11 },
	["body-large"] = { font = "text", size = 14 },
	["body-medium"] = { font = "text", size = 13, sm = 11 },
	["body-small"] = { font = "text", size = 12, sm = 10 },
	["label-large"] = { font = "text-medium", size = 13, sm = 11 },
	["label-medium"] = { font = "text-medium", size = 12, sm = 10 },
	["label-small"] = { font = "text-medium", size = 12, sm = 10 },
	number = { font = "number-medium", size = 13, sm = 11 },
	["number-small"] = { font = "number", size = 12, sm = 10 },
	["level-number"] = { font = "text-strong", size = 14, sm = 10 },   -- in the square of the level: three digits stay inside it
	["worth-number"] = { font = "text-strong", size = 12, sm = 10 },   -- what a mark of a bar is worth
	["bar-number"] = { font = "number", size = 11, sm = 10, flags = "OUTLINE" },   -- health and resource under your bar and your target's
	["unit-name"] = { font = "text-medium", size = 12, sm = 10, flags = "OUTLINE" },   -- the words over the health in the frame of a unit
	["unit-level"] = { font = "text-strong", size = 22, sm = 14 },   -- in the square as high as that frame
}

-- What a theme may set besides its colours, and the table with the value it has when it does not. It sets only the keys that differ, and
-- no key that is not in that table: shape = { button = 4 }, frame = { line = "accent" }, font = { title = { file = , game = } },
-- ambient = { layers = { ... } }.
-- Everything else (sizes, spaces, states, signs, sizes of the texts) is the same in every theme.
D.themeMay = { shape = "radius", frame = "frame", font = "fonts", ambient = "ambient" }

-- --- signs -----------------------------------------------------------------------------------------------------------------

-- A colour never says something alone: the icon that goes with it, in every palette.
D.signs = {
	success = "check_circle", warning = "warning", danger = "error",
	["state-safe"] = "state_safe", ["state-warning"] = "state_warning", ["state-danger"] = "state_danger",
	["state-unknown"] = "state_unknown", ["state-ward"] = "state_ward",
	["near-careful"] = "near_careful", ["near-may"] = "near_may", ["near-ghost"] = "near_ghost",
	["role-tank"] = "shield", ["role-healer"] = "medical_services", ["role-damage"] = "swords",
}

-- --- the bars of who is on the screen -----------------------------------------------------------------------------------------

-- The colour of a health by whose it is.
D.healthColours = { self = "health-self", ally = "health-ally", neutral = "plate-neutral", hostile = "plate-hostile", boss = "plate-boss",
	tapped = "plate-tapped", unknown = "plate-unknown" }

-- The marks along the health: a short one every `short`, and every `longEvery` of them a long one. The scale goes by the greatest health:
-- up to `little.upTo` a short one every `little.short`; over it every `short`, up to `upTo`; over that, both the amount and the limit are
-- `times` as much, again and again. So there are never more than 9 long and 40 short. `shortUpTo`: in that size short marks only up to
-- this greatest health. `nearest`: no two marks of a bar are nearer than this, in points. `width` and `shortHeight` are what is drawn, in
-- points and as a part of the height of the bar. What the smallest mark drawn is worth is written under the square.
D.healthMarks = { short = 200, longEvery = 5, upTo = 10000, times = 10, little = { short = 20, upTo = 100 },
	shortUpTo = { sm = 1000 }, nearest = 2.9, width = { short = 1, long = 2 }, shortHeight = .5, colour = "vital-back" }

-- What each sign is. `who`: on the bottom edge of the square, in the colour of the bar; `pvp`, a player flagged for PvP, in place of
-- `player`; `rare` also for a rare elite, `boss` also in a raid; a normal enemy and one not known have none. `above`: on
-- its top edge. `shape`: instead of the square. `mark`: over it, `less` at the left and `more` at the right. `loss`: at the right end of
-- the bar, on `loss-disc`.
D.healthSigns = {
	who = { player = "person", pvp = "pvp", rare = "rare", elite = "star", boss = "skull" },
	above = { undying = { "guard_undying", "guard-full" }, returns = { "guard_return", "guard-return" } },
	shape = { magic = { "guard_magic", "guard-magic" }, full = { "guard_full", "guard-full" } },
	mark = {
		armour = { more = { "mark_armour_more", "mark-armour" }, less = { "mark_armour_less", "mark-less" } },
		magic = { more = { "mark_magic_more", "mark-magic" }, less = { "mark_magic_less", "mark-less" } },
		both = { more = { "mark_both_more", "mark-armour" }, less = { "mark_both_less", "mark-less" } },
	},
	loss = {
		stunned = { "loss_stunned", "loss-control" }, afraid = { "loss_afraid", "loss-control" }, charmed = { "loss_charmed", "loss-control" },
		asleep = { "loss_asleep", "loss-control" }, changed = { "loss_changed", "loss-control" },
		disoriented = { "loss_disoriented", "loss-control" }, unknown = { "loss_unknown", "loss-control" },
		silenced = { "loss_silenced", "loss-action" }, locked = { "loss_locked", "loss-action" }, disarmed = { "loss_disarmed", "loss-action" },
		taunted = { "loss_taunted", "loss-action" },
		rooted = { "loss_rooted", "loss-move" }, slowed = { "loss_slowed", "loss-move" },
		immune = { "loss_immune", "loss-none" }, rising = { "loss_rising", "loss-none" },
	},
	worth = { "ruler", "health-worth" },
}

-- What harms and can be taken away, by its kind: its colour, and its sign, filled and dark on it.
D.harms = {
	magic = { "harm-magic", "school_arcane" }, curse = { "harm-curse", "visibility" }, poison = { "harm-poison", "water_drop" },
	disease = { "harm-disease", "bug_report" },
}

-- The level in the square beside the player's own: the number and the inside of the square say how many levels are between them, and not who it is.
-- `upTo`: the last difference (the level less the player's) of each step but the last, which has no end; a level the game says is unknown is
-- there, and so is a boss, whatever its level. `steps`: the number and the ground of each. `hidden`: those of a level that cannot be read, or beside a player's that cannot. `own`: those
-- of the player's own level, yellow whatever the steps say.
-- The limits are the owner's, 2027-01-02, for every addon: grey to -7, green -6 to -3, yellow -2 to +2, orange +3 and +4, red +5 and +6, violet
-- from +7, and for a boss always. Read them with Kit.LevelScale (UI/Game/LevelScale.lua).
D.levelScale = {
	upTo = { -7, -3, 2, 4, 6 },
	steps = {
		{ "plate-level-1", "plate-level-1-back" }, { "plate-level-2", "plate-level-2-back" }, { "plate-level-3", "plate-level-3-back" },
		{ "plate-level-4", "plate-level-4-back" }, { "plate-level-5", "plate-level-5-back" }, { "plate-level-6", "plate-level-6-back" },
	},
	hidden = { "plate-unknown", "plate-other-back" },
	own = { "health-self", "health-self-back" },
}

-- The colour of a health by how much of it is left, for who chooses it in place of whose it is: the token at each part of the whole, from the
-- least; between two of them the colour is blended, and before the first and after the last it is theirs. Read it with Kit.WoundScale.
D.woundScale = { { .20, "wound-grave" }, { .40, "wound-serious" }, { .65, "wound-light" }, { .90, "wound-none" } }

-- The rows over a bar, from the bar upwards: the name, the advice of an addon, the icon of its call. Each is centred on the health bar
-- (the middle of the nameplate: the square is not counted), one line, cut with "…" by the game. `gap`: the points under a row, from the
-- bar or from the row below; a row with nothing takes no room, so what is above comes down. `clear`: the points left free at each end of
-- the bar, so that a long name does not reach the signs of armour and magic resistance over the square. `mark` and `tool`: the sides of
-- the two icons of an advice, `space` what parts them from its words.
D.healthRows = {
	{ id = "name", gap = 2, height = 12, clear = 4 },
	{ id = "advice", gap = 1, height = 12, clear = 4, mark = 10, tool = 12, space = 2 },
	{ id = "call", gap = 2, height = 14, clear = 4 },
}

-- What goes away when two bars would cover each other, the first of the list first. What is not here is always drawn: the bar, the square with
-- the level, who it is, a control, what protects it, and a call. `advice` and `name` are rows over the bar (their places are proposed).
D.healthCrowded = { "numbers", "advice", "worth", "shortMarks", "mark", "resource", "name" }

-- --- what the player can choose ----------------------------------------------------------------------------------------------

-- The keys an addon keeps for the kit (`ns.KitSettings.get` and `set`), with the first value and those allowed. `themes`: the
-- id of any theme of this file. The limits of `scale` are those of an addon that gives none of its own (`ns.KitSettings.scale`,
-- held inside `scaleLimits`; Settings.lua puts them here).
D.scaleLimits = { least = 50, most = 200 }
D.choices = {
	theme = { default = "nebula", values = "themes" },
	palette = { default = "standard", values = "palettes" },
	highContrast = { default = false, values = { false, true } },
	effects = { default = true, values = { true, false } },   -- glow and gradients
	animations = { default = true, values = { true, false } },
	font = { default = "kit", values = { "kit", "game", "readable" } },
	textSize = { default = 100, values = { 100, 115, 130 } },   -- per cent
	activeColour = { default = "teal", values = { "teal", "theme" } },   -- what is on: teal, or the colour of the theme
	harmIcons = { default = "signs", values = { "signs", "spells" } },   -- what harms on a unit: its sign, or the picture of the spell
	scale = { default = 100, least = 80, most = 150, step = 10 },   -- per cent
}
