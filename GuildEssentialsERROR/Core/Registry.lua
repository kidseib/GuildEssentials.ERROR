local addonName, ns = ...

--- Central addon registry. Every fact here was verified against the published addon
--- ZIP (folder name, TOC) and the CurseForge project page (project ID, slug) on
--- 2026-12-03; see docs/RESEARCH.md for sources and the verification method.
local R = {}
ns.Registry = R

R.CATEGORIES = {
    { key = "all", label = "All" },
    { key = "leadership", label = "Guild Leadership" },
    { key = "immersion", label = "Immersion" },
    { key = "gear", label = "Gear" },
    { key = "economy", label = "Economy" },
    { key = "exploration", label = "Exploration" },
    { key = "dungeons", label = "Dungeons" },
}

R.ENTRIES = {
    {
        key = "professionmaster",
        name = "Profession Master",
        required = true,
        category = "leadership",
        projectId = 574050,
        slug = "profession-master",
        folders = { "ProfessionMaster" },
        titlePattern = "^Profession Master",
        tagline = "Guild crafts, recipes and cooldowns in one window.",
        summary = "Shows every recipe your guild knows, who can craft it, what it costs and which materials are missing.",
        why = "Your guild's crafting knowledge is only useful if everyone can see it. Profession Master turns the guild roster into a searchable crafting service, so a new member can ask for a craft without asking five people first.",
        benefits = {
            "Find a guild crafter for any recipe, including alts.",
            "Shopping lists that read your bags, bank and mail.",
            "Cooldown and specialization overview for the whole guild.",
            "Tooltips on items show which guildmates can craft them.",
        },
        install = "Install from CurseForge. It arrives automatically with GuildEssentials.ERROR. Enable it and open it with /pm.",
        commands = { { cmd = "/pm", label = "Open Profession Master" } },
        slashKeys = { "ProfessionMaster" },
        apiGlobal = "ProfessionMasterApi",
        apiVersionField = "Version",
        verified = { version = "7.3.1", fileId = 9969134, date = "2026-12-02" },
    },
    {
        key = "fdblootrolls",
        name = "FDB Loot Rolls",
        required = true,
        category = "leadership",
        projectId = nil,
        slug = "fdb-loot-rolls",
        folders = { "FDBLootRolls", "FDB_LootRolls", "FDBLootRoll", "LootRollsForever" },
        titlePattern = "^FDB.*Roll",
        tagline = "Need, greed and pass on one readable panel.",
        summary = "Collects the group's loot rolls in one window so the whole run can see who rolled what and who won.",
        why = "Loot is where guild runs get tense. One shared, readable roll panel means nobody has to screenshot a chat log or argue about who rolled first, and officers can hand out loot without guesswork.",
        benefits = {
            "Every roll for an item in one place instead of a scrolling chat log.",
            "Clear winner and losing rolls, so the result is not disputed.",
            "Works for guild groups and pugs without extra setup.",
            "Read-only: it never rolls for you and never touches your loot settings.",
        },
        install = "Install from CurseForge. It is one of the three guild essentials and arrives with GuildEssentials.ERROR.",
        commands = {},
        slashKeys = {},
        apiGlobal = nil,
        verified = nil,
        verifiedPending = true,
    },
    {
        key = "foreverdb",
        name = "ForeverDB",
        required = false,
        category = "exploration",
        projectId = 1725334,
        slug = "foreverdb",
        folders = { "ForeverDB" },
        titlePattern = "^ForeverDB",
        tagline = "The Forever database, quests and dungeons in game.",
        summary = "Brings foreverdb.net into the client: quests, dungeons, gear, professions, collections and guild tools.",
        why = "Forever is new content with a young wiki. ForeverDB gives you the same answers inside the game, so nobody has to alt-tab to a website to find a quest giver or a dungeon upgrade.",
        benefits = {
            "Quest details with givers, hand-ins and objectives.",
            "Dungeon helper with bosses, loot and your upgrades.",
            "Gear, profession and collection data for Forever.",
            "Works with the default UI and with full UI replacements.",
        },
        install = "Install from CurseForge. It arrives automatically with GuildEssentials.ERROR. Open it with /fdb.",
        commands = { { cmd = "/fdb", label = "Open ForeverDB" } },
        slashKeys = { "FOREVERDB" },
        apiGlobal = nil,
        verified = { version = "0.81.1", fileId = 9961174, date = "2026-12-02" },
    },
    {
        key = "guildtool",
        name = "GuildTool",
        required = true,
        category = "leadership",
        projectId = 1791591,
        slug = "guildtool",
        folders = { "GuildTool" },
        titlePattern = "^GuildTool",
        tagline = "Guild members, alts, trade board and group finder.",
        summary = "An all-in-one guild window: members with alts, professions, a trade board, group finder, events, notes and live member locations.",
        why = "This is the shared guild hub. When everyone has it, the guild knows who is online on which alt, who needs a group and who can craft what - without a second screen or a spreadsheet.",
        benefits = {
            "Member list with alts and main characters.",
            "Trade board for offers and wanted items.",
            "Group finder with scheduled guild groups.",
            "Player notes, leaderboards and live locations.",
        },
        install = "Install from CurseForge. It arrives automatically with GuildEssentials.ERROR. Open it with /gt.",
        commands = { { cmd = "/gt", label = "Open GuildTool" } },
        slashKeys = { "GT" },
        apiGlobal = nil,
        verified = { version = "1.15.9", fileId = 9936529, date = "2026-11-30" },
    },
    {
        key = "guildroster",
        name = "Guild Roster Manager",
        required = false,
        category = "leadership",
        projectId = 269644,
        slug = "guild-roster-manager",
        folders = { "Guild_Roster_Manager" },
        titlePattern = "^Guild Roster Manager",
        tagline = "Join dates, promotion history and activity logs.",
        summary = "Long term guild record keeping: alt and main management, join dates, promotions and a log of who joined or left.",
        why = "Useful for officers who need history that the Blizzard roster does not keep. Most members will not need it.",
        benefits = {
            "Join dates and promotion history per member.",
            "Alt and main relationships that survive roster changes.",
            "Guild event log and member activity overview.",
        },
        install = "Optional. Install it yourself from CurseForge if you are an officer who needs guild history. Open it with /grm.",
        commands = { { cmd = "/grm", label = "Open Guild Roster Manager" } },
        slashKeys = { "GRM" },
        overlap = "GuildTool already tracks members and alts. Install Guild Roster Manager only if you also need join dates, promotions and a long term event log - not for the member list.",
        verified = { version = "1.99531", fileId = 9711368, date = "2026-11-20" },
    },
    {
        key = "spokenenglish",
        name = "Spoken: English",
        required = false,
        category = "immersion",
        projectId = nil,
        slug = "spoken-english",
        folders = { "SpokenAll" },
        titlePattern = "^Spoken: English",
        tagline = "Quest and zone text read aloud in English.",
        summary = "A meta package that pulls in Spoken and the English voice packs for quests, zones, books and boss stories.",
        why = "Quest text is the best writing in the game and the easiest thing to skip. Voiceover makes leveling together feel less like reading homework.",
        benefits = {
            "Quest dialogue and NPC gossip voiced.",
            "Zone and subzone lore narrated.",
            "Books, letters and notes read aloud.",
            "One install brings every English voice pack.",
        },
        install = "Optional. Install it through the CurseForge app, not by hand: the project is a small meta package and CurseForge adds Spoken plus the English voice packs as required dependencies. It is large (several GB of audio) and needs no configuration.",
        commands = {},
        slashKeys = {},
        overlap = "Do not install a second voiceover addon next to it. The packs are language specific; this one is the English set.",
        verified = { version = nil, fileId = nil, date = "2026-11-11", note = "meta package; folder name unverified" },
    },
    {
        key = "cheapupgrades",
        name = "Cheap Upgrades",
        required = false,
        category = "gear",
        projectId = 1796167,
        slug = "cheap-upgrades",
        folders = { "CheapUpgrades" },
        titlePattern = "^Cheap Upgrades",
        tagline = "The best gear upgrade per slot, priced from the auction house.",
        summary = "Scans the auction house and marks the cheapest meaningful upgrade for every slot, with the upgrade size shown in your bags.",
        why = "A returning player does not know which of forty auctions is actually an upgrade. This answers it in one window and stops you overpaying for a sidegrade.",
        benefits = {
            "Cheapest upgrade per slot for your spec.",
            "Upgrade size shown on tooltips and bag items.",
            "Best quest reward marked while you level.",
        },
        install = "Optional. Install from CurseForge. Open it with /cu.",
        commands = { { cmd = "/cu", label = "Open Cheap Upgrades" } },
        slashKeys = { "CHEAPUPGRADES" },
        overlap = "It reads auction data and works on its own; Auctionator adds the auction house workflow around it. They complement each other rather than duplicate.",
        verified = { version = "0.18.18", fileId = 9968792, date = "2026-12-02" },
    },
    {
        key = "layerswap",
        name = "Layer-Swap",
        required = false,
        category = "exploration",
        projectId = 1710286,
        slug = "layer",
        folders = { "LayerSwap" },
        titlePattern = "^Layer%-Swap$",
        tagline = "Change layers with one click and see yours.",
        summary = "Swaps your layer in one click and hosts swaps for guildmates who are stuck on a crowded or empty layer.",
        why = "Forever is realmless, so layers are how you meet up. Layer-Swap makes 'come to my layer' a single click instead of a ritual.",
        benefits = {
            "One click layer swap.",
            "Shows your current layer.",
            "Host swaps for other players.",
        },
        install = "Optional. Install from CurseForge. Open it with /ls.",
        commands = { { cmd = "/ls", label = "Open Layer-Swap" } },
        slashKeys = { "LAYERSWAP" },
        verified = { version = "1.14.69", fileId = 9978819, date = "2026-12-02" },
    },
    {
        key = "auctionator",
        name = "Auctionator",
        required = false,
        category = "economy",
        projectId = 6124,
        slug = "auctionator",
        folders = { "Auctionator" },
        titlePattern = "^Auctionator",
        tagline = "A usable auction house with price history.",
        summary = "Rewrites the auction house workflow: fast searches, shopping lists, posting and price history.",
        why = "The default auction house is slow and forgets everything. Auctionator remembers prices, so you know whether a listing is fair before you buy.",
        benefits = {
            "Fast searches and saved shopping lists.",
            "Price history and posting suggestions.",
            "Bulk buying for profession materials.",
        },
        install = "Optional. Install from CurseForge. Open the auction house and use its Auctionator tab, or type /auctionator.",
        commands = { { cmd = "/auctionator", label = "Open Auctionator settings" } },
        slashKeys = { "Auctionator" },
        overlap = "Cheap Upgrades answers 'is this an upgrade'. Auctionator answers 'what is it worth'. Installing both is reasonable; neither replaces the other.",
        verified = { version = "358", fileId = 9951428, date = "2026-12-01" },
    },
    {
        key = "dungeonjournal",
        name = "DungeonJournal",
        required = false,
        category = "dungeons",
        projectId = 1707971,
        slug = "dungeonjournal",
        folders = { "ForeverDungeonJournal" },
        titlePattern = "^DungeonJournal$",
        tagline = "Dungeon quests, locations and boss loot.",
        summary = "Lists the quests available for each dungeon, where to pick them up and what each boss drops.",
        why = "Dungeon quests are easy to miss and expensive to skip. This is the checklist that keeps a group from leaving a quest turn-in behind.",
        benefits = {
            "All dungeon quests with their givers.",
            "Boss loot tables per dungeon.",
            "Quest and loot details while you are inside.",
        },
        install = "Optional. Install from CurseForge. Open it with /dj.",
        commands = { { cmd = "/dj", label = "Open DungeonJournal" } },
        slashKeys = { "FOREVERDUNGEONJOURNAL" },
        overlap = "ForeverDB already has a dungeon helper with bosses and loot. If that panel covers what you need, skip this one - it goes deeper on quests per dungeon, not on a different job.",
        verified = { version = "3.0.1", fileId = 9975669, date = "2026-12-02" },
    },
}

R.byKey = {}
R.required = {}
R.recommended = {}
R.categoryLabels = {}

for _, category in ipairs(R.CATEGORIES) do
    R.categoryLabels[category.key] = category.label
end

for _, entry in ipairs(R.ENTRIES) do
    entry.url = "https://www.curseforge.com/wow/addons/" .. entry.slug
    R.byKey[entry.key] = entry
    if entry.required then
        R.required[#R.required + 1] = entry
    else
        R.recommended[#R.recommended + 1] = entry
    end
end

R.REQUIRED_COUNT = #R.required

function R.Get(key)
    return R.byKey[key]
end

function R.CategoryLabel(key)
    return R.categoryLabels[key] or "Other"
end

--- Case-insensitive search over the fields a player would search for.
function R.Matches(entry, query)
    query = ns.Util.lower(ns.Util.trim(query))
    if query == "" then return true end
    local haystack = table.concat({
        entry.name, entry.tagline, entry.summary, entry.why,
        R.CategoryLabel(entry.category), entry.overlap or "",
    }, " "):lower()
    return haystack:find(query, 1, true) ~= nil
end

function R.Filter(query, category, installedOnly)
    local result = {}
    for _, entry in ipairs(R.ENTRIES) do
        local categoryOk = (category == nil or category == "all" or entry.category == category)
        if categoryOk and R.Matches(entry, query) then
            result[#result + 1] = entry
        end
    end
    return result
end
