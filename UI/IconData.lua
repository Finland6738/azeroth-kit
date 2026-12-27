-- The icons: the sheets of Media/Icons/ and the place of each name in them, counted from 0 by rows of `columns`.
-- Made by tools/make_icons.py: do not edit. Lua 5.1, no function. GPL-3.0; the glyphs of Material Symbols are Apache 2.0.
local _, ns = ...
ns.Kit = ns.Kit or {}

ns.Kit.IconData = {
	columns = 20,
	-- from the smallest cell; `pitch` is from a cell to the next; `upTo` is the size on the screen, in pixels, up to which a
	-- sheet is used
	sheets = {
		{ file = "icons_24", cell = 24, pitch = 25, width = 512, height = 512, upTo = 28 },
		{ file = "icons_48", cell = 48, pitch = 50, width = 1024, height = 1024 },
	},
	places = {
		add = 0, remove = 1, check = 2, close = 3, cancel = 4, edit = 5, delete = 6, delete_sweep = 7, save = 8,
		content_copy = 9, select_all = 10, undo = 11, refresh = 12, restart_alt = 13, search = 14, manage_search = 15,
		filter_alt = 16, share = 17, link = 18, file_export = 19, upload_file = 20, download = 21, upload = 22, backup = 23,
		open_in_new = 24, close_fullscreen = 25, push_pin = 26, play_arrow = 27, pause = 28, skip_previous = 29, skip_next = 30,
		arrow_forward = 31, arrow_back = 32, done_all = 33, chevron_right = 34, chevron_left = 35, expand_more = 36,
		arrow_upward = 37, arrow_downward = 38, south_east = 39, drag_indicator = 40, more_vert = 41, view_column = 42,
		check_indeterminate_small = 43, fiber_manual_record = 44, radio_button_unchecked = 45, progress_activity = 46,
		keyboard = 47, check_circle = 48, warning = 49, error = 50, info = 51, help = 52, dangerous = 53, report = 54,
		block = 55, lock = 56, lock_open = 57, power_settings_new = 58, hourglass_top = 59, pending_actions = 60,
		notifications = 61, notifications_off = 62, volume_off = 63, schedule = 64, timer = 65, calendar_month = 66,
		calendar_add_on = 67, event = 68, event_available = 69, event_busy = 70, event_repeat = 71, history = 72, timeline = 73,
		analytics = 74, leaderboard = 75, show_chart = 76, trending_up = 77, trending_flat = 78, trending_down = 79,
		military_tech = 80, emoji_events = 81, crown = 82, workspace_premium = 83, diamond = 84, star = 85, kid_star = 86,
		person = 87, group = 88, groups = 89, person_add = 90, person_off = 91, person_check = 92, person_cancel = 93,
		person_search = 94, group_add = 95, group_remove = 96, group_eye = 97, shield_person = 98, switch_account = 99,
		contacts = 100, badge = 101, handshake = 102, hub = 103, school = 104, swap_horiz = 105, swap_vert = 106, sensors = 107,
		sports_esports = 108, mouse = 109, chat = 110, forum = 111, campaign = 112, record_voice_over = 113, ink_pen = 114,
		mood = 115, waving_hand = 116, favorite = 117, heart_broken = 118, volunteer_activism = 119, celebration = 120,
		how_to_vote = 121, ballot = 122, quiz = 123, home = 124, explore = 125, location_on = 126, flag = 127, swords = 128,
		shield = 129, medical_services = 130, skull = 131, dragon = 132, visibility = 133, visibility_off = 134, security = 135,
		privacy_tip = 136, apparel = 137, construction = 138, handyman = 139, build = 140, account_tree = 141, park = 142,
		local_cafe = 143, paid = 144, send_money = 145, account_balance = 146, savings = 147, money_bag = 148, storefront = 149,
		gavel = 150, shopping_cart = 151, add_shopping_cart = 152, remove_shopping_cart = 153, shopping_cart_off = 154,
		shopping_bag = 155, receipt_long = 156, redeem = 157, inbox = 158, inventory_2 = 159, back_hand = 160, eco = 161,
		train = 162, menu_book = 163, history_edu = 164, auto_stories = 165, library_books = 166, queue_music = 167,
		music_note = 168, list = 169, list_alt = 170, checklist = 171, assignment = 172, fact_check = 173, edit_note = 174,
		bookmark = 175, difference = 176, grid_view = 177, view_kanban = 178, psychology = 179, settings = 180, tune = 181,
		palette = 182, format_size = 183, language = 184, speed = 185, extension = 186, database = 187, key = 188,
		bug_report = 189, state_safe = 190, state_warning = 191, state_danger = 192, state_unknown = 193, near_far = 194,
		near_careful = 195, near_may = 196, near_ghost = 197, near_unknown = 198, predict = 199, stale = 200, pull = 201,
		coach = 202, school_holy = 203, school_fire = 204, school_nature = 205, school_frost = 206, school_shadow = 207,
		school_arcane = 208, school_mixed = 209, ["call-flame"] = 315, ["call-wave"] = 316, ["call-leaf"] = 317,
		["call-bolt"] = 318, ["call-bell"] = 319, ["call-key"] = 320, ["call-feather"] = 321, ["call-hammer"] = 322,
		["call-tower"] = 323, ["call-horn"] = 324, ["call-rose"] = 325, ["call-snow"] = 326,
	},
	-- the filled form, for what says "this one"
	filled = {
		refresh = 210, share = 211, push_pin = 212, warning = 213, info = 214, block = 215, hourglass_top = 216,
		pending_actions = 217, notifications = 218, schedule = 219, calendar_month = 220, event = 221, history = 222,
		timeline = 223, analytics = 224, leaderboard = 225, show_chart = 226, trending_up = 227, military_tech = 228,
		emoji_events = 229, crown = 230, workspace_premium = 231, diamond = 232, star = 233, kid_star = 234, person = 235,
		group = 236, groups = 237, person_off = 238, person_check = 239, person_cancel = 240, person_search = 241,
		group_add = 242, group_remove = 243, group_eye = 244, shield_person = 245, switch_account = 246, handshake = 247,
		hub = 248, school = 249, sensors = 250, sports_esports = 251, mouse = 252, chat = 253, forum = 254, campaign = 255,
		record_voice_over = 256, mood = 257, favorite = 258, heart_broken = 259, volunteer_activism = 260, celebration = 261,
		ballot = 262, quiz = 263, home = 264, explore = 265, location_on = 266, flag = 267, swords = 268, shield = 269,
		medical_services = 270, skull = 271, dragon = 272, visibility = 273, security = 274, privacy_tip = 275, apparel = 276,
		construction = 277, handyman = 278, build = 279, account_tree = 280, park = 281, local_cafe = 282, paid = 283,
		send_money = 284, account_balance = 285, savings = 286, money_bag = 287, storefront = 288, shopping_cart = 289,
		shopping_bag = 290, receipt_long = 291, redeem = 292, inbox = 293, inventory_2 = 294, back_hand = 295, eco = 296,
		menu_book = 297, history_edu = 298, auto_stories = 299, queue_music = 300, music_note = 301, list = 302, list_alt = 303,
		checklist = 304, assignment = 305, fact_check = 306, difference = 307, grid_view = 308, psychology = 309, settings = 310,
		tune = 311, palette = 312, extension = 313, key = 314,
	},
}
