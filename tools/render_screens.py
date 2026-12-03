#!/usr/bin/env python3
"""Renders the addon's tabs to PNG for the CurseForge gallery.

Every offset below is copied from the Lua: MainWindow (14px gutters, 42px header, rule at 58,
tab bar at 62, content to bottom 30, 158x28 tabs) and TabOverview (card 92 + 3*54 + 10, rows at
76, segments at 36 stopping 250px short of the right edge, teaser 64 + n*42 + 48, rows at 64).
Colours come from Theme.lua.

These are layout renders, not in-game screenshots. docs/screenshots/README.md says so.
"""
import os
import re
import subprocess
import sys

from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PREVIEW = os.path.join(ROOT, "docs", "preview")
OUT = os.path.join(ROOT, "docs", "screenshots")
REGISTRY = os.path.join(ROOT, "GuildEssentialsERROR", "Core", "Registry.lua")
ICON = os.path.join(ROOT, "docs", "icon-512.png")
CHROME = "/usr/bin/chromium"

SCALE = 2
MARGIN = 32

C = {
    "panel": "#1b1b1e", "panelAlt": "#222226", "border": "#524733",
    "gold": "#d6ab54", "goldBright": "#f5d17a", "text": "#edeae3", "muted": "#9e9c94",
    "dim": "#6b6b70", "ok": "#6bc278", "warn": "#edba4f", "bad": "#db6960", "info": "#8cb3eb",
}

STATUS_COLOR = {
    "loaded": "ok", "enabled": "info", "disabled": "warn", "missing": "bad",
    "incompatible": "bad", "unknown": "muted", "ready": "ok", "incomplete": "warn",
    "offline": "muted", "stale": "muted", "unverified": "info", "nodata": "dim",
}

MAGNIFIER = ('<svg width="14" height="14" viewBox="0 0 16 16">'
             '<circle cx="7" cy="7" r="4.4" fill="none" stroke="#9e9c94" stroke-width="1.6"/>'
             '<path d="M10.4 10.4 L14 14" stroke="#9e9c94" stroke-width="1.6"/></svg>')


def esc(text):
    return text.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")


def registry():
    src = open(REGISTRY, encoding="utf-8").read()
    entries = {}
    for match in re.finditer(r'key = "([a-z0-9_]+)",(.*?)\n    \},', src, re.S):
        key, body = match.group(1), match.group(2)
        row = {"key": key}
        for field in ("name", "tagline", "summary", "why", "install", "overlap", "category"):
            found = re.search(r'\n        %s = "(.*?)",' % field, body, re.S)
            if found:
                row[field] = found.group(1)
        entries[key] = row
    return entries


def pill(status, text):
    color = C[STATUS_COLOR[status]]
    return ('<span class="pill"><i style="background:%s"></i><b style="color:%s">%s</b></span>'
            % (color, color, esc(text)))


def button(text, width, height=20):
    return ('<span class="btn" style="width:%dpx;height:%dpx">%s</span>'
            % (width, height, esc(text)))


def check(label, on, size=12):
    box = '<span class="box">%s</span>' % ("<i></i>" if on else "")
    return ('<span class="chk">%s<span style="font-size:%dpx">%s</span></span>'
            % (box, size, esc(label)))


CSS = """
*{box-sizing:border-box}
html,body{margin:0;padding:0;background:#0b0b0d}
body{font-family:"DejaVu Sans",sans-serif;-webkit-font-smoothing:antialiased}
.win{position:relative;overflow:hidden;background:linear-gradient(180deg,#121216 0%%,#0c0c0f 100%%);
  border:1px solid %(border)s;box-shadow:inset 0 0 0 1px rgba(255,255,255,.035)}
.hdr{position:absolute;left:14px;top:12px;right:14px;height:42px}
.icon{position:absolute;left:0;top:5px;width:32px;height:32px;border:1px solid %(border)s}
.title{position:absolute;left:41px;top:0;font-family:"DejaVu Serif",serif;font-weight:bold;
  font-size:17px;color:%(goldBright)s}
.sub{position:absolute;left:41px;top:23px;font-size:11px;color:%(muted)s}
.x{position:absolute;right:0;top:0;width:26px;height:22px;border:1px solid %(border)s;
  background:%(panelAlt)s;color:%(text)s;font-size:11px;text-align:center;line-height:20px}
.rule{position:absolute;left:14px;right:14px;top:58px;height:1px;
  background:linear-gradient(90deg,rgba(214,171,84,.05),rgba(214,171,84,.42),rgba(214,171,84,.05))}
.tabs{position:absolute;left:14px;top:62px;height:30px;display:flex;gap:6px}
.tab{width:158px;height:28px;position:relative;font-size:12px;color:%(muted)s;
  display:flex;align-items:center;justify-content:center}
.tab.on{color:%(goldBright)s}
.tab.on:after{content:"";position:absolute;left:0;right:0;bottom:-1px;height:2px;background:%(gold)s}
.content{position:absolute;left:14px;overflow:hidden}
.footer{position:absolute;left:16px;bottom:10px;right:104px;font-size:11px;color:%(dim)s}
.card{background:%(panel)s;border:1px solid %(border)s;position:absolute;left:0;right:0}
.pill{display:inline-flex;align-items:center;gap:5px;height:20px;padding:0 6px;
  background:%(panelAlt)s;border:1px solid %(border)s;font-size:11px;white-space:nowrap}
.pill i{width:7px;height:7px;display:block}
.pill b{font-weight:normal}
.btn{display:inline-flex;align-items:center;justify-content:center;
  background:%(panelAlt)s;border:1px solid %(border)s;font-size:11px;color:%(text)s}
.chk{display:inline-flex;align-items:center;gap:6px;color:%(text)s}
.chk .box{width:18px;height:18px;background:#08080a;border:1px solid %(border)s;
  display:inline-flex;align-items:center;justify-content:center}
.chk .box i{width:10px;height:10px;background:%(goldBright)s;display:block}
.sec{font-size:13px;color:%(goldBright)s;font-family:"DejaVu Serif",serif;font-weight:bold}
.search{display:flex;align-items:center;gap:6px;height:26px;padding:0 7px;background:#08080a;
  border:1px solid %(border)s;font-size:11px;color:%(dim)s}
""" % C


def shell(size, active, content, footer, score=None, score_status="incomplete"):
    width, height = size
    tabs = ""
    for key, label in (("overview", "Overview"), ("readiness", "Guild Readiness"),
                       ("catalog", "Recommended Addons"), ("settings", "Settings")):
        tabs += '<div class="tab%s">%s</div>' % (" on" if key == active else "", label)
    score_html = ""
    if score:
        score_html = '<div style="position:absolute;left:337px;top:1px">%s</div>' % pill(score_status, score)
    return """<!doctype html><meta charset="utf-8"><style>%s</style>
<div class="win" style="width:%dpx;height:%dpx">
  <div class="hdr">
    <img class="icon" src="file://%s">
    <div class="title">GuildEssentials.ERROR</div>
    <div class="sub">Guild companion for World of Warcraft: Forever</div>
    %s
    <div class="x">X</div>
  </div>
  <div class="rule"></div>
  <div class="tabs">%s</div>
  <div class="content" style="top:94px;width:%dpx;height:%dpx">%s</div>
  <div class="footer">%s</div>
</div>""" % (CSS, width, height, ICON, score_html, tabs,
             width - 28, height - 124, content, footer)


FOOTER = "Optional addons installed: 5/24  |  Sharing: on  |  /ge help"


def overview(entries, score, rows_data, onboarding=False, score_status="incomplete",
             word="Ready", size=(760, 700), below_fold=False):
    width, height = size
    inner = width - 28 - 8
    seg_width = max(40, (inner - 250) / 3 - 6)

    onboard = ""
    top = 0
    if onboarding:
        onboard = """<div class="card" style="top:0;height:170px;background:%(panelAlt)s">
  <div style="position:absolute;left:0;top:0;bottom:0;width:3px;background:%(gold)s"></div>
  <div style="position:absolute;left:16px;top:12px;font-size:15px;color:%(goldBright)s;
    font-family:'DejaVu Serif',serif;font-weight:bold">Welcome to GuildEssentials.ERROR</div>
  <div style="position:absolute;left:16px;top:34px;font-size:12px;color:%(gold)s">Glory to the guild.</div>
  <div style="position:absolute;left:16px;top:52px;width:%(bodyw)dpx;font-size:12px;color:%(text)s;line-height:1.35">
    This window checks the three addons our guild runs and explains the optional extras.
    Nothing is installed for you and nothing is enforced - it is a compass, not a rulebook.</div>
  <div style="position:absolute;left:16px;top:86px;font-size:11px;color:%(muted)s">Signed in as Seib of Error.</div>
  <div style="position:absolute;left:16px;top:106px;font-size:11px;color:%(muted)s">1&nbsp;&nbsp; Essentials: the three addons we use together.</div>
  <div style="position:absolute;left:16px;top:120px;font-size:11px;color:%(muted)s">2&nbsp;&nbsp; Optional: extras you may like, never required.</div>
  <div style="position:absolute;left:16px;top:134px;font-size:11px;color:%(muted)s">3&nbsp;&nbsp; Sharing: readiness only, and only if you allow it.</div>
  <div style="position:absolute;left:16px;top:150px">%(share)s</div>
  <div style="position:absolute;right:16px;bottom:12px;display:flex;gap:6px">%(b1)s%(b2)s</div>
</div>""" % dict(C, bodyw=width - 60, share=check("Share my addon readiness with guildmates", True),
                 b1=button("How it works", 110), b2=button("Start here", 92))
        top = 180

    rows = ""
    for name, meta, status, label in rows_data:
        rows += """<div style="position:absolute;left:8px;right:8px;top:%(top)dpx;height:54px">
  <div style="position:absolute;left:4px;top:6px;right:170px;font-size:13px;color:%(text)s">%(name)s</div>
  <div style="position:absolute;left:4px;top:25px;right:170px;font-size:11px;color:%(muted)s">%(meta)s</div>
  <div style="position:absolute;right:4px;top:-2px">%(pill)s</div>
  <div style="position:absolute;right:4px;top:22px;display:flex;gap:6px">%(copy)s%(open)s</div>
</div>""" % dict(C, top=76 + rows_data.index((name, meta, status, label)) * 54,
                 name=esc(name), meta=esc(meta), pill=pill(status, label),
                 copy=button("Copy link", 76), open=button("Open", 70))

    segs = ""
    for index, item in enumerate(rows_data):
        color = C["ok"] if item[2] == "loaded" else C["warn"] if item[2] in ("enabled", "disabled") else C["bad"]
        segs += ('<i style="position:absolute;left:%dpx;top:36px;width:%dpx;height:5px;background:%s"></i>'
                 % (16 + index * (seg_width + 6), seg_width, color))

    picks = [("spokenenglish", "enabled", "Enabled, not loaded"),
             ("cheapupgrades", "missing", "Not installed"),
             ("auctionator", "loaded", "Loaded")]
    teaser_rows = ""
    for index, (key, status, label) in enumerate(picks):
        entry = entries.get(key, {})
        teaser_rows += """<div style="position:absolute;left:16px;right:16px;top:%(top)dpx;height:42px">
  <div style="position:absolute;left:0;top:2px;right:210px;font-size:12px;color:%(text)s">%(name)s</div>
  <div style="position:absolute;left:0;top:20px;right:210px;font-size:11px;color:%(muted)s">%(tag)s</div>
  <div style="position:absolute;right:92px;top:2px">%(pill)s</div>
  <div style="position:absolute;right:0;top:0">%(btn)s</div>
</div>""" % dict(C, top=64 + index * 42, name=esc(entry.get("name", key)),
                 tag=esc(entry.get("tagline", "")), pill=pill(status, label), btn=button("Details", 84, 22))

    card_top = top
    note_top = card_top + 264 + 8
    teaser_top = note_top + 42
    tail = "" if below_fold else """<div style="position:absolute;left:0;right:10px;top:%(notetop)dpx;font-size:12px;color:%(muted)s;line-height:1.35">
  Sharing: GuildEssentials.ERROR can tell your guildmates which of these three addons you have loaded and
  which version. No gear, locations, notes or play times are sent. Turn it off any time in Settings.</div>
<div class="card" style="top:%(teasertop)dpx;height:238px">
  <div class="sec" style="position:absolute;left:14px;top:12px">Worth a look</div>
  <div style="position:absolute;left:16px;top:36px;font-size:11px;color:%(muted)s">Optional extras. Never installed for you, never counted against you.</div>
  %(teaser)s
</div>""" % dict(C, notetop=note_top, teasertop=teaser_top, teaser=teaser_rows)

    content = """%(onboard)s
<div class="card" style="top:%(cardtop)dpx;height:264px">
  <div style="position:absolute;left:14px;top:12px;font-size:13px;color:%(goldBright)s;font-weight:bold">Your essentials</div>
  <div style="position:absolute;right:16px;top:6px;font-size:30px;color:%(goldBright)s;
    font-family:'DejaVu Serif',serif;font-weight:bold">%(score)s</div>
  <div style="position:absolute;right:16px;top:46px;font-size:11px;color:%(wcolor)s">%(word)s</div>
  %(segs)s
  %(rows)s
</div>%(tail)s""" % dict(C, onboard=onboard, cardtop=card_top, score=score, word=word,
                 wcolor=C["ok"] if score == "3/3" else C["warn"] if score != "0/3" else C["bad"],
                 segs=segs, rows=rows, tail=tail)
    return shell(size, "overview", content, FOOTER, score="Essentials " + score,
                 score_status=score_status)


def readiness(size=(760, 700)):
    width, height = size
    people = [
        ("Seib", "You - 3 of 3 essentials, all loaded", "ready", "Ready", "3/3", True),
        ("Aurelia", "Profession Master 7.3.1, FDB 1.4.0, GuildTool 1.15.9", "ready", "Ready", "3/3", True),
        ("Bromm", "Profession Master 7.3.1, GuildTool 1.15.9 - FDB missing", "incomplete", "Incomplete", "2/3", True),
        ("Kestrel", "GuildTool 1.15.9 only - two essentials missing", "incomplete", "Incomplete", "1/3", True),
        ("Nyx", "Seen 9 days ago - reported 3 of 3", "stale", "Stale", "3/3", False),
        ("Orla", "Offline - reported 2 of 3 four days ago", "offline", "Offline", "2/3", False),
        ("Vayne", "Joined after the last report - no data yet", "unverified", "Unverified", "-", False),
        ("Halvard", "Profession Master 7.3.1, FDB 1.4.0, GuildTool 1.15.9", "ready", "Ready", "3/3", True),
    ]
    rows = ""
    for index, (name, meta, status, label, score, online) in enumerate(people):
        dot = '<i style="display:inline-block;width:6px;height:6px;background:%s;margin-right:6px"></i>' % (
            C["ok"] if online else C["dim"])
        rows += """<div style="position:absolute;left:0;right:0;top:%(top)dpx;height:42px;
  border-bottom:1px solid rgba(255,255,255,.035)">
  <div style="position:absolute;left:6px;top:7px;font-size:12px;color:%(text)s">%(dot)s%(name)s</div>
  <div style="position:absolute;left:6px;top:25px;right:250px;font-size:10px;color:%(muted)s">%(meta)s</div>
  <div style="position:absolute;right:64px;top:6px">%(pill)s</div>
  <div style="position:absolute;right:8px;top:9px;width:50px;text-align:right;font-size:13px;color:%(goldBright)s">%(score)s</div>
</div>""" % dict(C, top=index * 42, dot=dot, name=esc(name), meta=esc(meta),
                 pill=pill(status, label), score=score)

    content = """<div class="sec" style="position:absolute;left:2px;top:0">Guild readiness</div>
<div style="position:absolute;left:2px;top:22px;font-size:11px;color:%(muted)s">Participants: 8&nbsp;&nbsp;|&nbsp;&nbsp;Ready: 3&nbsp;&nbsp;|&nbsp;&nbsp;Incomplete: 2&nbsp;&nbsp;|&nbsp;&nbsp;Stale: 1&nbsp;&nbsp;|&nbsp;&nbsp;Offline: 1&nbsp;&nbsp;|&nbsp;&nbsp;Unverified: 1</div>
<div style="position:absolute;left:2px;top:38px;font-size:11px;color:%(info)s">Officer view: you see every guildmate who opted in. No action is automated.</div>
<div style="position:absolute;right:110px;top:2px">%(share)s</div>
<div style="position:absolute;right:0;top:2px">%(refresh)s</div>
<div class="search" style="position:absolute;left:0;top:64px;width:260px">%(mag)s Search guildmates</div>
<div style="position:absolute;left:274px;top:70px;font-size:11px;color:%(gold)s">Asking the guild... 5 answered so far.</div>
<div style="position:absolute;left:0;right:10px;top:98px;font-size:11px;color:%(dim)s;line-height:1.35">
  Guildmates without this addon are not listed here, and nobody is ever marked as missing addons for not taking part.
  Sharing is opt-out in Settings and sends a fixed record only: three statuses and three version numbers.</div>
<div style="position:absolute;left:0;right:10px;top:150px;bottom:0">%(rows)s</div>""" % dict(
        C, share=check("Share mine", True), refresh=button("Refresh", 96, 24), mag=MAGNIFIER, rows=rows)
    return shell(size, "readiness", content, FOOTER, score="Essentials 3/3", score_status="loaded")



def audit(size=(760, 700)):
    """The whole-guild audit: answered members keep their state, silence is one neutral row."""
    width, height = size
    people = [
        ("Seib", "Profession Master 7.3.1, FDB 1.4.0, GuildTool 1.15.9", "ready", "Ready", "3/3", True),
        ("Aurelia", "Profession Master 7.3.1, FDB 1.4.0, GuildTool 1.15.9", "ready", "Ready", "3/3", True),
        ("Bromm", "Profession Master 7.3.1, GuildTool 1.15.9 - FDB missing", "incomplete", "Incomplete", "2/3", True),
        ("Kestrel", "GuildTool 1.15.9 only - two essentials missing", "incomplete", "Incomplete", "1/3", True),
        ("Nyx", "Seen 9 days ago - reported 3 of 3", "stale", "Stale", "3/3", False),
        ("Orla", "Offline - reported 2 of 3 four days ago", "offline", "Offline", "2/3", False),
        ("Vayne", "Online now  |  no reply yet", "nodata", "No data", "-", True),
        ("Halvard", "Online now  |  no reply yet", "nodata", "No data", "-", True),
        ("Wren", "Offline when last seen  |  no reply yet", "nodata", "No data", "-", False),
        ("Tomas", "Offline when last seen  |  no reply yet", "nodata", "No data", "-", False),
    ]
    rows = ""
    for index, (name, meta, status, label, score, online) in enumerate(people):
        dot = '<i style="display:inline-block;width:6px;height:6px;background:%s;margin-right:6px"></i>' % (
            C["ok"] if online else C["dim"])
        score_color = C["dim"] if status == "nodata" else C["goldBright"]
        rows += """<div style="position:absolute;left:0;right:0;top:%(top)dpx;height:42px;
  border-bottom:1px solid rgba(255,255,255,.035)">
  <div style="position:absolute;left:6px;top:7px;font-size:12px;color:%(text)s">%(dot)s%(name)s</div>
  <div style="position:absolute;left:6px;top:25px;right:250px;font-size:10px;color:%(muted)s">%(meta)s</div>
  <div style="position:absolute;right:64px;top:6px">%(pill)s</div>
  <div style="position:absolute;right:8px;top:9px;width:50px;text-align:right;font-size:13px;color:%(scoreColor)s">%(score)s</div>
</div>""" % dict(C, top=index * 42, dot=dot, name=esc(name), meta=esc(meta),
                 pill=pill(status, label), score=score, scoreColor=score_color)

    content = """<div class="sec" style="position:absolute;left:2px;top:0">Guild readiness</div>
<div style="position:absolute;left:2px;top:22px;font-size:11px;color:%(muted)s">Guild: 47&nbsp;&nbsp;|&nbsp;&nbsp;Answered: 26&nbsp;&nbsp;|&nbsp;&nbsp;No data: 21&nbsp;&nbsp;|&nbsp;&nbsp;Online now: 4</div>
<div style="position:absolute;left:2px;top:38px;font-size:11px;color:%(info)s">Officer view: you see every guildmate who opted in. No action is automated.</div>
<div style="position:absolute;right:110px;top:2px">%(share)s</div>
<div style="position:absolute;right:0;top:2px">%(refresh)s</div>
<div class="search" style="position:absolute;left:0;top:64px;width:260px">%(mag)s Search guildmates</div>
<div style="position:absolute;right:110px;top:66px">%(whole)s</div>
<div style="position:absolute;left:0;right:10px;top:98px;font-size:11px;color:%(dim)s;line-height:1.35">
  No data means the addon is not installed, sharing is off, or that member has not logged in since the last request.
  The client cannot tell those apart, so nobody is marked as missing addons.</div>
<div style="position:absolute;left:0;right:10px;top:150px;bottom:0">%(rows)s</div>""" % dict(
        C, share=check("Share mine", True), refresh=button("Refresh", 96, 24), mag=MAGNIFIER,
        whole=check("Whole guild", True), rows=rows)
    return shell(size, "readiness", content, FOOTER, score="Essentials 3/3", score_status="loaded")


def catalog(entries, size=(760, 700)):
    width, height = size
    cats = ["All", "Guild Leadership", "Immersion", "Gear", "Economy", "Exploration", "Dungeons"]
    chips = ""
    x = 0
    for cat in cats:
        on = cat == "Economy"
        chip_width = 26 + len(cat) * 7
        chips += ('<span class="btn" style="position:absolute;left:%dpx;top:0;width:%dpx;height:22px;'
                  'color:%s;border-color:%s">%s</span>'
                  % (x, chip_width, C["goldBright"] if on else C["text"],
                     C["gold"] if on else C["border"], cat))
        x += chip_width + 6

    listing = [
        ("Auctionator", "Prices in tooltips, scans and shopping lists.", "loaded", "Loaded"),
        ("Cheap Upgrades", "The cheapest real upgrade per slot.", "missing", "Not installed"),
        ("Trade Board", "Trade skill orders without the trade window.", "loaded", "Loaded"),
        ("Posty", "Mail and parcels in one window.", "enabled", "Enabled, not loaded"),
        ("Goblin Pawn Stars", "Pawn-style item scoring with Forever data.", "missing", "Not installed"),
        ("OneForAll", "Craft orders, auctions and mail in one frame.", "missing", "Not installed"),
        ("Profession Master", "Recipe and profession knowledge at a glance.", "loaded", "Loaded"),
    ]
    rows = ""
    for index, (name, tag, status, label) in enumerate(listing):
        sel = name == "Auctionator"
        rows += """<div style="position:absolute;left:0;right:0;top:%(top)dpx;height:46px;
  border-bottom:1px solid rgba(255,255,255,.035);%(bg)s">
  <div style="position:absolute;left:8px;top:5px;right:110px;font-size:12px;color:%(color)s;white-space:nowrap;overflow:hidden;text-overflow:ellipsis">%(name)s</div>
  <div style="position:absolute;left:8px;top:24px;right:8px;font-size:10px;color:%(muted)s;
    white-space:nowrap;overflow:hidden;text-overflow:ellipsis">%(tag)s</div>
  <div style="position:absolute;right:8px;top:3px">%(pill)s</div>
</div>""" % dict(C, top=index * 46, bg="background:rgba(214,171,84,.07);border-left:2px solid %s" % C["gold"] if sel else "",
                 color=C["goldBright"] if sel else C["text"], name=esc(name), tag=esc(tag),
                 pill=pill(status, label))

    entry = entries["auctionator"]
    content = """<div class="sec" style="position:absolute;left:2px;top:0">Recommended addons</div>
<div style="position:absolute;left:2px;top:22px;font-size:11px;color:%(muted)s">Optional. Install what you like, ignore the rest - it never affects your readiness score.</div>
<div class="search" style="position:absolute;right:0;top:2px;width:240px">%(mag)s Search addons</div>
<div style="position:absolute;left:0;top:44px;height:22px;width:%(contentw)dpx">%(chips)s</div>
<div class="card" style="top:76px;left:0;width:300px;bottom:0;overflow:hidden">%(rows)s</div>
<div style="position:absolute;left:310px;top:64px;right:2px;font-size:10px;color:%(dim)s;text-align:right">Showing 7 of 24</div>
<div class="card" style="top:76px;left:310px;right:0;bottom:0">
  <div style="position:absolute;left:12px;top:10px;right:24px;bottom:44px;overflow:hidden">
    <div style="font-size:16px;color:%(goldBright)s;font-family:'DejaVu Serif',serif;font-weight:bold">%(name)s</div>
    <div style="font-size:11px;color:%(muted)s;margin-top:2px">Economy&nbsp;&nbsp;|&nbsp;&nbsp;Loaded - version 3.2.7</div>
    <div style="font-size:12px;color:%(text)s;margin-top:8px;line-height:1.35">%(summary)s</div>
    <div style="font-size:12px;color:%(gold)s;margin-top:10px">Why it helps</div>
    <div style="font-size:12px;color:%(muted)s;margin-top:2px;line-height:1.35">%(why)s</div>
    <div style="font-size:12px;color:%(gold)s;margin-top:10px">What you get</div>
    <div style="font-size:12px;color:%(muted)s;margin-top:2px;line-height:1.45">- Auction prices in every item tooltip.<br>- A full scan you can run once a day.<br>- Shopping lists and an undercut scan.</div>
    <div style="font-size:12px;color:%(warn)s;margin-top:10px">Do not double up</div>
    <div style="font-size:12px;color:%(muted)s;margin-top:2px;line-height:1.35">%(overlap)s</div>
    <div style="font-size:10px;color:%(dim)s;margin-top:10px">CurseForge project 6124&nbsp;&nbsp;|&nbsp;&nbsp;verified file 3.2.7&nbsp;&nbsp;|&nbsp;&nbsp;checked 2026-12-03</div>
    <div style="font-size:10px;color:%(dim)s;margin-top:2px">install folder checked against the published package</div>
  </div>
  <div style="position:absolute;left:12px;bottom:10px;display:flex;gap:6px">%(copy)s%(open)s</div>
  <div style="position:absolute;right:12px;bottom:10px">%(ignore)s</div>
</div>""" % dict(C, contentw=width - 28, chips=chips, rows=rows, mag=MAGNIFIER,
                 name=esc(entry["name"]), summary=esc(entry["summary"]), why=esc(entry["why"]),
                 overlap=esc(entry["overlap"]), copy=button("Copy CurseForge link", 152),
                 open=button("Open", 70), ignore=button("Ignore", 80))
    return shell(size, "catalog", content, FOOTER, score="Essentials 3/3", score_status="loaded")


def settings(size=(760, 700)):
    content = """<div style="position:absolute;left:0;top:0;font-size:11px;color:%(ok)s">Sharing on - your readiness is sent to guildmates on login.</div>
<div class="sec" style="position:absolute;left:0;top:24px">Display</div>
<div style="position:absolute;left:0;top:48px">%(minimap)s</div>
<div style="position:absolute;left:0;top:74px">%(notify)s</div>
<div style="position:absolute;left:0;top:96px;font-size:10px;color:%(dim)s">Off by default. When on, one short chat line on login if something is missing or disabled.</div>
<div style="position:absolute;left:0;top:118px">%(simple)s</div>
<div style="position:absolute;left:0;top:140px;font-size:10px;color:%(dim)s">A single scrolling page with the same facts. Use it if the tabbed window draws badly on your client.</div>
<div style="position:absolute;left:0;top:162px">%(reset)s</div>
<div class="sec" style="position:absolute;left:0;top:200px">Guild</div>
<div style="position:absolute;left:0;top:224px;font-size:11px;color:%(muted)s">Pinning is optional - switch to your current guild to use readiness wherever you are.</div>
<div style="position:absolute;left:0;top:246px;display:flex;gap:8px">%(pin)s%(unpin)s</div>
<div class="sec" style="position:absolute;left:0;top:288px">Guild sharing</div>
<div style="position:absolute;left:0;top:312px">%(share)s</div>
<div style="position:absolute;left:0;top:334px;font-size:11px;color:%(muted)s">Sends which of the three essentials you have loaded, and their versions. Nothing else leaves your client.</div>
<div style="position:absolute;left:0;top:356px">%(clear)s</div>
<div style="position:absolute;left:0;top:392px;font-size:10px;color:%(dim)s">Essentials: 3/3&nbsp;&nbsp;|&nbsp;&nbsp;Installed required: 3&nbsp;&nbsp;|&nbsp;&nbsp;Participants cached: 8&nbsp;&nbsp;|&nbsp;&nbsp;Messages sent: 12&nbsp;&nbsp;|&nbsp;&nbsp;Protocol: 1&nbsp;&nbsp;|&nbsp;&nbsp;Interface: 16001</div>
<div style="position:absolute;left:0;top:410px;display:flex;gap:8px">%(diag)s%(welcome)s</div>""" % dict(
        C, minimap=check("Show the minimap button", True),
        notify=check("Notify me when an essential addon needs attention", False),
        simple=check("Use the plain window instead of tabs", False),
        reset=button("Reset window position", 170, 24),
        pin=button("Pin to this guild", 140, 24), unpin=button("Follow any guild", 130, 24),
        share=check("Share my addon readiness with my guild", True),
        clear=button("Clear shared guild data", 168, 24),
        diag=button("Copy diagnostics", 140, 24), welcome=button("Show the welcome card again", 190, 24))
    return shell(size, "settings", content, FOOTER, score="Essentials 3/3", score_status="loaded")


def render(name, html, size):
    os.makedirs(PREVIEW, exist_ok=True)
    os.makedirs(OUT, exist_ok=True)
    page = os.path.join(PREVIEW, name + ".html")
    with open(page, "w", encoding="utf-8") as handle:
        handle.write(html)
    raw = os.path.join(PREVIEW, name + ".png")
    subprocess.run([CHROME, "--headless", "--no-sandbox", "--disable-gpu", "--hide-scrollbars",
                    "--default-background-color=00000000",
                    "--force-device-scale-factor=%d" % SCALE,
                    "--window-size=%d,%d" % size,
                    "--screenshot=" + raw, "file://" + page],
                   check=True, capture_output=True)

    width, height = size
    shot = Image.open(raw).convert("RGBA")
    shot = shot.crop((0, 0, width * SCALE, height * SCALE)).resize((width, height), Image.LANCZOS)

    canvas_size = (width + 2 * MARGIN, height + 2 * MARGIN)
    canvas = Image.new("RGBA", canvas_size, (10, 10, 12, 255))
    glow = Image.new("L", canvas_size, 0)
    ImageDraw.Draw(glow).ellipse((canvas_size[0] * 0.08, -canvas_size[1] * 0.4,
                                  canvas_size[0] * 0.92, canvas_size[1] * 1.25), fill=30)
    canvas.paste(Image.new("RGBA", canvas_size, (214, 171, 84, 255)), (0, 0),
                 glow.filter(ImageFilter.GaussianBlur(170)))

    shadow = Image.new("RGBA", canvas_size, (0, 0, 0, 0))
    ImageDraw.Draw(shadow).rectangle((MARGIN - 8, MARGIN + 8, MARGIN + width + 8, MARGIN + height + 16),
                                     fill=(0, 0, 0, 160))
    canvas.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(16)))
    canvas.alpha_composite(shot, (MARGIN, MARGIN))

    target = os.path.join(OUT, name + ".png")
    canvas.convert("RGB").save(target, optimize=True)
    os.remove(raw)
    os.remove(page)
    print("%s  %dx%d  %d KB" % (os.path.relpath(target, ROOT), canvas_size[0], canvas_size[1],
                                os.path.getsize(target) // 1024))


def main():
    entries = registry()
    full = [("Profession Master", "Loaded - version 7.3.1 - API available", "loaded", "Loaded"),
            ("FDB Loot Rolls", "Loaded - version 1.4.0", "loaded", "Loaded"),
            ("GuildTool", "Loaded - version 1.15.9", "loaded", "Loaded")]
    partial = [("Profession Master", "Loaded - version 7.3.1 - API available", "loaded", "Loaded"),
               ("FDB Loot Rolls", "Install it from CurseForge, then /reload. Its page opens with Open.",
                "missing", "Not installed"),
               ("GuildTool", "Installed but switched off in the AddOns list. Tick its checkbox and reload the UI.",
                "disabled", "Enabled, not loaded")]

    render("01-overview-3of3", overview(entries, "3/3", full, score_status="loaded"), (760, 700))
    render("02-first-launch", overview(entries, "1/3", partial, onboarding=True,
                                       score_status="incomplete", word="Needs setup", below_fold=True), (760, 578))
    render("03-recommended-addons", catalog(entries), (760, 700))
    render("04-guild-readiness", readiness(), (760, 700))
    render("05-settings", settings(), (760, 700))
    render("06-whole-guild-audit", audit(), (760, 700))


if __name__ == "__main__":
    sys.exit(main())
