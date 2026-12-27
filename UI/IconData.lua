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
		school_arcane = 208, school_mixed = 209, rare = 210, pvp = 211, ruler = 212, mark_armour_more = 213,
		mark_armour_less = 214, mark_magic_more = 215, mark_magic_less = 216, mark_both_more = 217, mark_both_less = 218,
		guard_magic = 219, guard_full = 220, guard_undying = 221, guard_return = 222, loss_stunned = 223, loss_afraid = 224,
		loss_charmed = 225, loss_asleep = 226, loss_changed = 227, loss_disoriented = 228, loss_unknown = 229,
		loss_silenced = 230, loss_locked = 231, loss_disarmed = 232, loss_taunted = 233, loss_rooted = 234, loss_slowed = 235,
		loss_immune = 236, loss_rising = 237, ["call-flame"] = 345, ["call-wave"] = 346, ["call-leaf"] = 347,
		["call-bolt"] = 348, ["call-bell"] = 349, ["call-key"] = 350, ["call-feather"] = 351, ["call-hammer"] = 352,
		["call-tower"] = 353, ["call-horn"] = 354, ["call-rose"] = 355, ["call-snow"] = 356,
	},
	-- the filled form, for what says "this one"
	filled = {
		refresh = 238, share = 239, push_pin = 240, warning = 241, info = 242, block = 243, hourglass_top = 244,
		pending_actions = 245, notifications = 246, schedule = 247, calendar_month = 248, event = 249, history = 250,
		timeline = 251, analytics = 252, leaderboard = 253, show_chart = 254, trending_up = 255, military_tech = 256,
		emoji_events = 257, crown = 258, workspace_premium = 259, diamond = 260, star = 261, kid_star = 262, person = 263,
		group = 264, groups = 265, person_off = 266, person_check = 267, person_cancel = 268, person_search = 269,
		group_add = 270, group_remove = 271, group_eye = 272, shield_person = 273, switch_account = 274, handshake = 275,
		hub = 276, school = 277, sensors = 278, sports_esports = 279, mouse = 280, chat = 281, forum = 282, campaign = 283,
		record_voice_over = 284, mood = 285, favorite = 286, heart_broken = 287, volunteer_activism = 288, celebration = 289,
		ballot = 290, quiz = 291, home = 292, explore = 293, location_on = 294, flag = 295, swords = 296, shield = 297,
		medical_services = 298, skull = 299, dragon = 300, visibility = 301, security = 302, privacy_tip = 303, apparel = 304,
		construction = 305, handyman = 306, build = 307, account_tree = 308, park = 309, local_cafe = 310, paid = 311,
		send_money = 312, account_balance = 313, savings = 314, money_bag = 315, storefront = 316, shopping_cart = 317,
		shopping_bag = 318, receipt_long = 319, redeem = 320, inbox = 321, inventory_2 = 322, back_hand = 323, eco = 324,
		menu_book = 325, history_edu = 326, auto_stories = 327, queue_music = 328, music_note = 329, list = 330, list_alt = 331,
		checklist = 332, assignment = 333, fact_check = 334, difference = 335, grid_view = 336, psychology = 337, settings = 338,
		tune = 339, palette = 340, extension = 341, key = 342, guard_magic = 343, guard_full = 344,
	},
	-- the shape under a sign with no ground of its own, a little larger: drawn dark, beneath it and at the same size
	under = {
		mark_armour_more = 357, mark_armour_less = 358, mark_magic_more = 359, mark_magic_less = 360, mark_both_more = 361,
		mark_both_less = 362, ruler = 363,
	},
}
