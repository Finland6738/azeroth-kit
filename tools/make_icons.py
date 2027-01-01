"""Makes the icon atlas of Media/Icons/ and the table that gives each name its place, UI/IconData.lua.

  Media/Icons/icons_24.tga    512 x 1024, cells of 24 px every 25, for icons drawn small on the screen
  Media/Icons/icons_48.tga    1024 x 2048, cells of 48 px every 50, for larger ones
  Media/Icons/MaterialSymbols-LICENSE.txt   Apache 2.0, the licence of the glyphs from Material Symbols
Both sheets hold the same icons at the same places, 20 in a row: 32-bit uncompressed TGA, white with an alpha channel, so that
the theme tints them. BATCHES has the icons of docs/look.md: of the first batch, at rest (solid for those in SOLID), then the
filled form of those that have one; then the twelve call signs; then the shape under those in UNDER, drawn dark beneath the sign
so that it is seen on a light ground; then each later batch, at rest and filled. A glyph of Material Symbols Rounded is drawn at weight 400, grade 0, optical size 24; the drawings of the
owner come from tools/own_glyphs.py. A cell is the square of the symbol: most leave 2 units of 24 empty around them, a few reach its
edges, so an empty line of 1 unit is between two cells and no icon shows a piece of its neighbour.

To add an icon: its line in docs/look.md, its name at the end of the last batch of BATCHES (and among its filled ones when it has a
filled form that is used), run the tool. So no icon that is there changes its place.
Tests/test_media.py compares the page, the tool and the table.

Adapted from tools/make_icons.py of Azeroth Accord, same owner, GPL-3.0.
Usage: python -X utf8 tools/make_icons.py [--offline]   (needs Pillow; a network only for what is not cached)
"""
import io
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import media_sources as sources

ICONS = os.path.join("Media", "Icons")
TABLE = os.path.join("UI", "IconData.lua")
LICENCE = "MaterialSymbols-LICENSE.txt"

COLUMNS, SUPERSAMPLE = 20, 8
# file, cell, width, height, and the size in pixels of the screen up to which the sheet is used (none: the last one)
SHEETS = (("icons_24", 24, 512, 1024, 28), ("icons_48", 48, 1024, 2048, None))
WEIGHT, GRADE, OPTICAL_SIZE = 400, 0, 24

# The names of docs/look.md: one batch each time some were added, the first one before the call signs and the shapes under.
_FIRST = (
    # doing something
    "add", "remove", "check", "close", "cancel", "edit", "delete", "delete_sweep", "save", "content_copy",
    "select_all", "undo", "refresh", "restart_alt", "search", "manage_search", "filter_alt", "share", "link",
    "file_export", "upload_file", "download", "upload", "backup", "open_in_new", "close_fullscreen", "push_pin",
    "play_arrow", "pause", "skip_previous", "skip_next", "arrow_forward", "arrow_back", "done_all",
    # parts of a component
    "chevron_right", "chevron_left", "expand_more", "arrow_upward", "arrow_downward", "south_east", "drag_indicator",
    "more_vert", "view_column", "check_indeterminate_small", "fiber_manual_record", "radio_button_unchecked",
    "progress_activity", "keyboard",
    # how something went or is
    "check_circle", "warning", "error", "info", "help", "dangerous", "report", "block", "lock", "lock_open",
    "power_settings_new", "hourglass_top", "pending_actions", "notifications", "notifications_off", "volume_off",
    # time
    "schedule", "timer", "calendar_month", "calendar_add_on", "event", "event_available", "event_busy",
    "event_repeat", "history", "timeline",
    # numbers
    "analytics", "leaderboard", "show_chart", "trending_up", "trending_flat", "trending_down", "military_tech",
    "emoji_events", "crown", "workspace_premium", "diamond", "star", "kid_star",
    # people
    "person", "group", "groups", "person_add", "person_off", "person_check", "person_cancel", "person_search",
    "group_add", "group_remove", "group_eye", "shield_person", "switch_account", "contacts", "badge", "handshake",
    "hub", "school", "swap_horiz", "swap_vert", "sensors", "sports_esports", "mouse",
    # talking
    "chat", "forum", "campaign", "record_voice_over", "ink_pen", "mood", "waving_hand", "favorite", "heart_broken",
    "volunteer_activism", "celebration", "how_to_vote", "ballot", "quiz",
    # places and dangers of the game
    "home", "explore", "location_on", "flag", "swords", "shield", "medical_services", "skull", "dragon",
    "visibility", "visibility_off", "security", "privacy_tip",
    # things and work
    "apparel", "construction", "handyman", "build", "account_tree", "park", "local_cafe", "paid", "send_money",
    "account_balance", "savings", "money_bag", "storefront", "gavel", "shopping_cart", "add_shopping_cart",
    "remove_shopping_cart", "shopping_cart_off", "shopping_bag", "receipt_long", "redeem", "inbox", "inventory_2",
    "back_hand", "eco", "train",
    # pages and texts
    "menu_book", "history_edu", "auto_stories", "library_books", "queue_music", "music_note", "list", "list_alt",
    "checklist", "assignment", "fact_check", "edit_note", "bookmark", "difference", "grid_view", "view_kanban",
    "psychology",
    # settings
    "settings", "tune", "palette", "format_size", "language", "speed", "extension", "database", "key", "bug_report",
    # threat and other own drawings
    "state_safe", "state_warning", "state_danger", "state_unknown", "near_far", "near_careful", "near_may",
    "near_ghost", "near_unknown", "predict", "stale", "pull", "coach", "school_holy", "school_fire", "school_nature",
    "school_frost", "school_shadow", "school_arcane", "school_mixed",
    # who is on the screen, and what happens to them
    "rare", "pvp", "ruler", "mark_armour_more", "mark_armour_less", "mark_magic_more", "mark_magic_less", "mark_both_more", "mark_both_less",
    "guard_magic", "guard_full", "guard_undying", "guard_return",
    "loss_stunned", "loss_afraid", "loss_charmed", "loss_asleep", "loss_changed", "loss_disoriented", "loss_unknown",
    "loss_silenced", "loss_locked", "loss_disarmed", "loss_taunted", "loss_rooted", "loss_slowed", "loss_immune", "loss_rising",
)
_FIRST_FILLED = (
    "refresh", "share", "push_pin", "warning", "info", "block", "hourglass_top",
    "pending_actions", "notifications", "schedule", "calendar_month", "event", "history", "timeline", "analytics",
    "leaderboard", "show_chart", "trending_up", "military_tech", "emoji_events", "crown", "workspace_premium",
    "diamond", "star", "kid_star", "person", "group", "groups", "person_off", "person_check", "person_cancel",
    "person_search", "group_add", "group_remove", "group_eye", "shield_person", "switch_account", "handshake", "hub",
    "school", "sensors", "sports_esports", "mouse", "chat", "forum", "campaign", "record_voice_over", "mood",
    "favorite", "heart_broken", "volunteer_activism", "celebration", "ballot", "quiz", "home", "explore",
    "location_on", "flag", "swords", "shield", "medical_services", "skull", "dragon", "visibility", "security",
    "privacy_tip", "apparel", "construction", "handyman", "build", "account_tree", "park", "local_cafe", "paid",
    "send_money", "account_balance", "savings", "money_bag", "storefront", "shopping_cart", "shopping_bag",
    "receipt_long", "redeem", "inbox", "inventory_2", "back_hand", "eco", "menu_book", "history_edu", "auto_stories",
    "queue_music", "music_note", "list", "list_alt", "checklist", "assignment", "fact_check", "difference",
    "grid_view", "psychology", "settings", "tune", "palette", "extension", "key", "guard_magic", "guard_full",
)
# K3.16: the icons the owner chose on 2026-12-28 from the page of K3.15.
_SECOND = (
    # doing something
    "redo", "content_paste", "sort", "send", "reply", "sync", "stop", "fast_forward", "fast_rewind",
    # parts of a component
    "menu", "unfold_more", "unfold_less",
    # how something went or is
    "release_alert", "volume_up", "bedtime", "do_not_disturb_on", "verified", "wifi_off",
    # time, people, talking
    "alarm", "supervisor_account", "mail", "mark_chat_unread", "thumb_up", "theater_comedy",
    # places and dangers of the game
    "map", "my_location", "flight", "pets", "directions_run", "castle", "target", "front_hand",
    # things and work
    "auto_fix_high", "home_repair_service", "casino", "move_to_inbox", "outbox", "sell",
    # pages and texts, settings
    "folder", "newspaper", "accessibility_new", "contrast",
)
_SECOND_FILLED = (
    "send", "stop", "fast_forward", "fast_rewind", "release_alert", "volume_up", "bedtime", "do_not_disturb_on", "verified",
    "alarm", "supervisor_account", "mail", "mark_chat_unread", "thumb_up", "theater_comedy", "map", "castle", "front_hand",
    "home_repair_service", "casino", "move_to_inbox", "outbox", "sell", "folder",
)
# K3.22: the sign of a poison, small on its colour, so its filled form too.
_THIRD = ("water_drop",)
_THIRD_FILLED = ("water_drop", "bug_report")
# K3.32: the fifth state of the threat, an own drawing.
_FOURTH = ("state_ward",)
BATCHES = ((_FIRST, _FIRST_FILLED), (_SECOND, _SECOND_FILLED), (_THIRD, _THIRD_FILLED), (_FOURTH, ()))
NAMES = tuple(name for names, _ in BATCHES for name in names)
FILLED = tuple(name for _, filled in BATCHES for name in filled)

# Solid also at rest: its outline is an empty ring, which is what `radio_button_unchecked` says ("off").
SOLID = ("fiber_manual_record",)
# The twelve signs for calling a target: their names are those of their colours in UI/ThemeData.lua.
CALLS = ("call-flame", "call-wave", "call-leaf", "call-bolt", "call-bell", "call-key", "call-feather", "call-hammer",
         "call-tower", "call-horn", "call-rose", "call-snow")


# The signs that lie over the game with no ground of their own.
UNDER = ("mark_armour_more", "mark_armour_less", "mark_magic_more", "mark_magic_less", "mark_both_more", "mark_both_less", "ruler")


def pitch(cell):
    """From a cell to the next: the cell and the empty line, 1 unit of its 24."""
    return cell + cell // 24


def cells():
    """[(name, form)] in the order of the cells. The form is "places" (at rest), "filled" or "under", the names of the table."""
    out = []
    for i, (names, filled) in enumerate(BATCHES):
        out += [(n, "places") for n in names] + [(n, "filled") for n in filled]
        if i == 0:
            out += [(n, "places") for n in CALLS] + [(n, "under") for n in UNDER]
    return out


def code_points(text):
    return {name: int(code, 16) for name, code in (line.split() for line in text.splitlines() if line.strip())}


def symbols(data, size, filled):
    """The variable font of Material Symbols at the weight, grade and optical size of the kit, filled or not."""
    from PIL import ImageFont

    font = ImageFont.truetype(io.BytesIO(data), size)
    wanted = {b"Fill": 1 if filled else 0, b"Grade": GRADE, b"Optical Size": OPTICAL_SIZE, b"Weight": WEIGHT}
    names = [axis["name"] for axis in font.get_variation_axes()]
    unknown = [n for n in names if n not in wanted]
    if unknown:
        raise SystemExit(f"the font has axes the tool does not know: {unknown}")
    font.set_variation_by_axes([wanted[n] for n in names])
    return font


def draw_cell(name, form, cell, fonts, points):
    """One cell, `cell` px: the alpha of a white glyph."""
    from PIL import Image, ImageDraw
    import own_glyphs

    side = cell * SUPERSAMPLE
    filled = form == "filled" or name in SOLID
    if form == "under":
        mask = own_glyphs.draw_under(name, side)
    elif name in own_glyphs.NAMES:
        mask = own_glyphs.draw(name, filled, side)
    else:
        mask = Image.new("L", (side, side), 0)
        # the em square of a symbol sits on the baseline and holds its own margin
        ImageDraw.Draw(mask).text((0, side), chr(points[name]), font=fonts[filled], fill=255, anchor="ls")
    return mask.resize((cell, cell), Image.LANCZOS)


def sheet(cell, width, height, data, points):
    from PIL import Image

    todo = cells()
    step = pitch(cell)
    if COLUMNS * step > width or len(todo) > COLUMNS * (height // step):
        raise SystemExit(f"{len(todo)} cells do not fit a sheet of {width} x {height} px with cells of {cell}")
    fonts = {filled: symbols(data, cell * SUPERSAMPLE, filled) for filled in (False, True)}
    alpha = Image.new("L", (width, height), 0)
    for i, (name, form) in enumerate(todo):
        mask = draw_cell(name, form, cell, fonts, points)
        if not mask.getbbox():
            raise SystemExit(f"{name}: nothing was drawn")
        alpha.paste(mask, ((i % COLUMNS) * step, (i // COLUMNS) * step))
    picture = Image.new("RGBA", alpha.size, (255, 255, 255, 0))
    picture.putalpha(alpha)
    out = io.BytesIO()
    picture.save(out, "TGA", compression=None)   # uncompressed 32-bit
    return out.getvalue()


def lua_key(name):
    return name if name.isidentifier() else f'["{name}"]'


def lua_table(entries, indent="\t\t"):
    """`name = place,` in lines of at most 130 columns."""
    lines, line = [], ""
    for name, place in entries:
        piece = f"{lua_key(name)} = {place}, "
        if line and len(line) + len(piece) > 122:
            lines.append(indent + line.rstrip())
            line = ""
        line += piece
    lines.append(indent + line.rstrip())
    return "\n".join(lines)


def table_text():
    """UI/IconData.lua: the sheets, and the place of every name in them, counted from 0 by rows."""
    todo = cells()
    places, filled, under = ([(n, i) for i, (n, form) in enumerate(todo) if form == one] for one in ("places", "filled", "under"))
    sheets = "\n".join(f'\t\t{{ file = "{f}", cell = {c}, pitch = {pitch(c)}, width = {w}, height = {h}'
                       f'{"" if up is None else f", upTo = {up}"} }},'
                       for f, c, w, h, up in SHEETS)
    return ("-- The icons: the sheets of Media/Icons/ and the place of each name in them, counted from 0 by rows of `columns`.\n"
            "-- Made by tools/make_icons.py: do not edit. Lua 5.1, no function. GPL-3.0; the glyphs of Material Symbols are Apache 2.0.\n"
            "local _, ns = ...\n"
            "ns.Kit = ns.Kit or {}\n\n"
            "ns.Kit.IconData = {\n"
            f"\tcolumns = {COLUMNS},\n"
            "\t-- from the smallest cell; `pitch` is from a cell to the next; `upTo` is the size on the screen, in pixels, up to which a\n"
            "\t-- sheet is used\n"
            f"\tsheets = {{\n{sheets}\n\t}},\n"
            f"\tplaces = {{\n{lua_table(places)}\n\t}},\n"
            "\t-- the filled form, for what says \"this one\"\n"
            f"\tfilled = {{\n{lua_table(filled)}\n\t}},\n"
            "\t-- the shape under a sign with no ground of its own, a little larger: drawn dark, beneath it and at the same size\n"
            f"\tunder = {{\n{lua_table(under)}\n\t}},\n"
            "}\n")


def files(cache, download):
    """[(path from the root, bytes)]."""
    data = sources.fetch("symbols-font", cache, download)
    points = code_points(sources.fetch("symbols-codepoints", cache, download).decode("utf-8"))
    import own_glyphs

    unknown = [n for n in NAMES if n not in points and n not in own_glyphs.NAMES]
    if unknown:
        raise SystemExit(f"neither Material Symbols nor own drawings have: {unknown}")
    for name, cell, width, height, _ in SHEETS:
        yield os.path.join(ICONS, name + ".tga"), sheet(cell, width, height, data, points)
    yield os.path.join(ICONS, LICENCE), sources.licence_text(sources.fetch("symbols-LICENSE", cache, download))
    yield TABLE, table_text().encode("utf-8")


def main(argv=None):
    args = sources.arguments(__doc__.splitlines()[0], argv)
    if args.names:
        raise SystemExit("the atlas is made whole: no names")
    for name, data in files(args.cache, not args.offline):
        sources.write(os.path.join(args.out, name), data)
        print(f"{name.replace(os.sep, '/')}: {len(data)} bytes")
    return 0


if __name__ == "__main__":
    sys.exit(main())
