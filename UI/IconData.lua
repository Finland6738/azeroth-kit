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
		school_arcane = 208, school_mixed = 209, rare = 210, ruler = 211, mark_armour_more = 212, mark_armour_less = 213,
		mark_magic_more = 214, mark_magic_less = 215, mark_both_more = 216, mark_both_less = 217, guard_magic = 218,
		guard_full = 219, guard_undying = 220, guard_return = 221, loss_stunned = 222, loss_afraid = 223, loss_charmed = 224,
		loss_asleep = 225, loss_changed = 226, loss_disoriented = 227, loss_unknown = 228, loss_silenced = 229,
		loss_locked = 230, loss_disarmed = 231, loss_taunted = 232, loss_rooted = 233, loss_slowed = 234, loss_immune = 235,
		loss_rising = 236, ["call-flame"] = 344, ["call-wave"] = 345, ["call-leaf"] = 346, ["call-bolt"] = 347,
		["call-bell"] = 348, ["call-key"] = 349, ["call-feather"] = 350, ["call-hammer"] = 351, ["call-tower"] = 352,
		["call-horn"] = 353, ["call-rose"] = 354, ["call-snow"] = 355,
	},
	-- the filled form, for what says "this one"
	filled = {
		refresh = 237, share = 238, push_pin = 239, warning = 240, info = 241, block = 242, hourglass_top = 243,
		pending_actions = 244, notifications = 245, schedule = 246, calendar_month = 247, event = 248, history = 249,
		timeline = 250, analytics = 251, leaderboard = 252, show_chart = 253, trending_up = 254, military_tech = 255,
		emoji_events = 256, crown = 257, workspace_premium = 258, diamond = 259, star = 260, kid_star = 261, person = 262,
		group = 263, groups = 264, person_off = 265, person_check = 266, person_cancel = 267, person_search = 268,
		group_add = 269, group_remove = 270, group_eye = 271, shield_person = 272, switch_account = 273, handshake = 274,
		hub = 275, school = 276, sensors = 277, sports_esports = 278, mouse = 279, chat = 280, forum = 281, campaign = 282,
		record_voice_over = 283, mood = 284, favorite = 285, heart_broken = 286, volunteer_activism = 287, celebration = 288,
		ballot = 289, quiz = 290, home = 291, explore = 292, location_on = 293, flag = 294, swords = 295, shield = 296,
		medical_services = 297, skull = 298, dragon = 299, visibility = 300, security = 301, privacy_tip = 302, apparel = 303,
		construction = 304, handyman = 305, build = 306, account_tree = 307, park = 308, local_cafe = 309, paid = 310,
		send_money = 311, account_balance = 312, savings = 313, money_bag = 314, storefront = 315, shopping_cart = 316,
		shopping_bag = 317, receipt_long = 318, redeem = 319, inbox = 320, inventory_2 = 321, back_hand = 322, eco = 323,
		menu_book = 324, history_edu = 325, auto_stories = 326, queue_music = 327, music_note = 328, list = 329, list_alt = 330,
		checklist = 331, assignment = 332, fact_check = 333, difference = 334, grid_view = 335, psychology = 336, settings = 337,
		tune = 338, palette = 339, extension = 340, key = 341, guard_magic = 342, guard_full = 343,
	},
	-- the shape under a sign with no ground of its own, a little larger: drawn dark, beneath it and at the same size
	under = {
		mark_armour_more = 356, mark_armour_less = 357, mark_magic_more = 358, mark_magic_less = 359, mark_both_more = 360,
		mark_both_less = 361, ruler = 362,
	},
}
