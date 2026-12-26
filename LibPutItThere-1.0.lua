-- LibPutItThere-1.0: lets the player move an addon's frame with whatever they move the rest with: ElvUI's
-- movers, EllesmereUI's Unlock Mode, BlizzMove, or the game's Edit Mode through LibEditMode. All are optional.
--
-- But for Edit Mode, which moves the frame itself, they move a holder: an empty frame as large as the addon's,
-- which hangs from its middle. A frame with several shapes or uses has a holder and a place for each: a variant.

local MAJOR, MINOR = "LibPutItThere-1.0", 3
---@type LibPutItThere
local lib = LibStub:NewLibrary(MAJOR, MINOR)
if not lib then return end

-- Best first.
---@type LibPutItThereWay[]
local ORDER = { "elvui", "ellesmere", "blizzmove", "editmode" }

lib.names = {
    elvui = "ElvUI",
    ellesmere = "EllesmereUI",
    blizzmove = "BlizzMove",
    editmode = HUD_EDIT_MODE_MENU or "Edit Mode",
}
-- What outlives this copy of the library when a newer one takes over.
---@type LibPutItTherePlace[]
lib.places = lib.places or {}
---@type table<string, true> the hooks there are, each made once
lib.hooked = lib.hooked or {}
lib.Place = lib.Place or {}
local Place = lib.Place
Place.__index = Place

---@return LibPutItThereElvUI?
local function Elv()
    local E = type(ElvUI) == "table" and (ElvUI --[[@as LibPutItThereElvUI[] ]])[1] or nil
    return E and E.CreateMover and E.db and E or nil
end

---@return LibPutItThereEllesmere?
local function Ellesmere()
    local EUI = type(EllesmereUI) == "table" and EllesmereUI or nil
    return EUI and EUI.RegisterUnlockElements and EUI.MakeUnlockElement and EUI or nil
end

---@return LibPutItThereEditMode?
local function EditMode()
    return (LibStub("LibEditMode", true)) --[[@as LibPutItThereEditMode?]]
end

---@type table<LibPutItThereWay, fun(): table?>
local FIND = {
    elvui = Elv,
    ellesmere = Ellesmere,
    blizzmove = function()
        return BlizzMoveAPI
    end,
    editmode = EditMode,
}

---Tells the addon that its frame is being moved, or no longer.
---@param place LibPutItTherePlace
---@param on boolean
local function SetEditing(place, on)
    if place.editing == on then return end
    place.editing = on
    if place.options.onEdit then place.options.onEdit(on) end
end

---Tells the addon that its frame has been moved.
---@param place LibPutItTherePlace
local function Moved(place)
    if place.options.onMoved then place.options.onMoved() end
end

---@param frame Frame
---@param where LibPutItThereSpot
local function Put(frame, where)
    frame:ClearAllPoints()
    frame:SetPoint(where.point, UIParent, where.relPoint or where.point, where.x, where.y)
end

---Where the player left it, else the default.
---@param place LibPutItTherePlace
---@param variant LibPutItThereVariant
---@return LibPutItThereSpot
local function Where(place, variant)
    return place.options.get(place:GetSpot(variant)) or variant.default
end

-- What each way does with a variant: `use` shows it in place of `old`, the one before, and puts it there.
-- `toggle` starts or ends the moving, where the way lets an addon do that.
---@type table<LibPutItThereWay, LibPutItThereMover>
local WAYS = {}

-- ElvUI keeps the place itself, in its own profile.
WAYS.elvui = {
    ---@param place LibPutItTherePlace
    ---@param variant LibPutItThereVariant
    ---@param old LibPutItThereVariant?
    use = function(place, variant, old)
        local E = assert(Elv())
        local name, default = variant.name, variant.default
        local shown = false
        if old and old ~= variant then
            local before = E.CreatedMovers[old.name]
            shown = before ~= nil and before.mover:IsShown()
            E:DisableMover(old.name)
        end
        if variant.made then
            E:EnableMover(name)
        else
            Put(variant.holder, default)
            E:CreateMover(
                variant.holder,
                name,
                place.options.title,
                nil,
                nil,
                function()
                    Moved(place)
                end,
                nil,
                function()
                    -- Another ElvUI profile brings every mover back, but for these.
                    return place.variant ~= variant
                end
            )
        end
        local mover = E.CreatedMovers[name]
        mover.originPoint = { default.point, UIParent, default.point, default.x, default.y }
        E:SetMoverPoints(name)
        if old ~= variant then mover.mover:SetShown(shown) end
    end,
    ---@param place LibPutItTherePlace
    toggle = function(place)
        local E = assert(Elv())
        E:ToggleMoveMode(not E.ConfigurationMode and place.variant.name or nil)
    end,
}

---The variant's mover in EllesmereUI's Unlock Mode, which asks and tells the addon the place.
---@param EUI LibPutItThereEllesmere
---@param place LibPutItTherePlace
---@param variant LibPutItThereVariant
---@return table
local function UnlockElement(EUI, place, variant)
    local options, spot, holder = place.options, place:GetSpot(variant), variant.holder
    return EUI.MakeUnlockElement({
        key = variant.name,
        label = options.title,
        group = options.addon,
        order = 1,
        ---@return Frame
        getFrame = function()
            return holder
        end,
        ---@return number, number
        getSize = function()
            return holder:GetSize()
        end,
        ---@param _ string the key
        ---@param point FramePoint
        ---@param relPoint FramePoint
        ---@param x number
        ---@param y number
        savePos = function(_, point, relPoint, x, y)
            local where = { point = point, relPoint = relPoint, x = x, y = y }
            options.set(spot, where)
            Put(holder, where)
            Moved(place)
        end,
        ---@return LibPutItThereSpot?
        loadPos = function()
            return options.get(spot)
        end,
        clearPos = function()
            options.set(spot, nil)
        end,
        applyPos = function()
            Put(holder, Where(place, variant))
        end,
        ---@return boolean
        isHidden = function()
            return place.variant ~= variant
        end,
    })
end

WAYS.ellesmere = {
    ---@param place LibPutItTherePlace
    ---@param variant LibPutItThereVariant
    ---@param old LibPutItThereVariant?
    use = function(place, variant, old)
        local EUI = assert(Ellesmere())
        local anchored = EUI.IsUnlockAnchored and EUI.IsUnlockAnchored(variant.name)
        if not variant.made or not (anchored or EUI:IsUnlockModeActive()) then
            Put(variant.holder, Where(place, variant))
        end
        if old == variant then return end
        -- Again for the old one: its mover goes when the Unlock Mode is open.
        variant.element = variant.element or UnlockElement(EUI, place, variant)
        local elements = { variant.element } --[[@as table[] ]]
        if old and old.element then elements[2] = old.element end
        EUI:RegisterUnlockElements(elements, place.options.addon)
    end,
    toggle = function()
        assert(Ellesmere()):ToggleUnlockMode()
    end,
}

---Lets BlizzMove drag the holder, or no longer. The rest of the time it lets the mouse through.
---@param variant LibPutItThereVariant
---@param on boolean
local function SetDraggable(variant, on)
    variant.holder:EnableMouse(on)
    variant.box:SetShown(on)
    variant.label:SetShown(on)
end

---Keeps where the player let go of it: what BlizzMove remembers itself may end with the session.
---@param place LibPutItTherePlace
---@param variant LibPutItThereVariant
local function Keep(place, variant)
    local x, y = variant.holder:GetCenter()
    local middleX, middleY = UIParent:GetCenter()
    if not x or not y or not middleX or not middleY then return end
    place.options.set(place:GetSpot(variant), { point = "CENTER", x = x - middleX, y = y - middleY })
    Moved(place)
end

---@param place LibPutItTherePlace
---@param variant LibPutItThereVariant
local function MakeDraggable(place, variant)
    local holder = variant.holder
    holder:SetFrameStrata("DIALOG")
    variant.box = holder:CreateTexture(nil, "BACKGROUND")
    variant.box:SetAllPoints(holder)
    variant.box:SetColorTexture(0.1, 0.5, 0.9, 0.4)
    variant.label = holder:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    variant.label:SetPoint("BOTTOM", holder, "TOP", 0, 2)
    variant.label:SetText(place.options.title)
    assert(BlizzMoveAPI):RegisterAddOnFrames({
        [place.options.addon] = {
            [variant.name] = { FrameReference = holder, IgnoreMouseWheel = true, IgnoreClamping = true },
        },
    })
    holder:HookScript("OnMouseUp", function()
        -- BlizzMove lets go of it in this same click.
        RunNextFrame(function()
            Keep(place, variant)
        end)
    end)
end

WAYS.blizzmove = {
    ---@param place LibPutItTherePlace
    ---@param variant LibPutItThereVariant
    ---@param old LibPutItThereVariant?
    use = function(place, variant, old)
        Put(variant.holder, Where(place, variant))
        if not variant.made then MakeDraggable(place, variant) end
        if old and old ~= variant then SetDraggable(old, false) end
        SetDraggable(variant, place.editing)
    end,
    ---@param place LibPutItTherePlace
    toggle = function(place)
        SetDraggable(place.variant, not place.editing)
        SetEditing(place, not place.editing)
    end,
}

WAYS.editmode = {
    ---@param place LibPutItTherePlace
    ---@param variant LibPutItThereVariant
    use = function(place, variant)
        local options, default = place.options, place.default
        -- LibEditMode holds on to this table.
        default.point, default.x, default.y = variant.default.point, variant.default.x, variant.default.y
        Put(options.frame, Where(place, variant))
        if place.added then return end
        place.added = true
        local LEM = assert(EditMode())
        ---@param _ Frame
        ---@param layout string
        ---@param point FramePoint
        ---@param x number
        ---@param y number
        LEM:AddFrame(options.frame, function(_, layout, point, x, y)
            options.set(place:GetSpot(place.variant, layout), { point = point, x = x, y = y })
            Moved(place)
        end, default, options.title)
        if options.settings then LEM:AddFrameSettings(options.frame, options.settings) end
    end,
}

---Runs something for every frame a way moves. The frames are of several addons: an error in one is reported, and
---the others still get their turn.
---@param way LibPutItThereWay
---@param run fun(place: LibPutItTherePlace)
local function ForEach(way, run)
    for _, place in ipairs(lib.places) do
        if place.way == way then securecallfunction(run, place) end
    end
end

---ElvUI shows or hides its movers.
function lib.OnElvUI()
    local E = assert(Elv())
    ForEach("elvui", function(place)
        local mover = place.variant and E.CreatedMovers[place.variant.name]
        SetEditing(place, mover ~= nil and mover.mover:IsShown())
    end)
end

---A way that opens and closes for all frames at once does so.
---@param way LibPutItThereWay
---@param on boolean
function lib.OnMode(way, on)
    ForEach(way, function(place)
        SetEditing(place, on)
    end)
end

---Edit Mode loads a layout.
function lib.OnLayout()
    ForEach("editmode", function(place)
        if not place.variant then return end
        place:Use(place.variant.id)
        if place.options.onLayout then place.options.onLayout() end
    end)
end

---Combat starts: nothing hangs on the mouse then.
function lib.OnCombat()
    ForEach("blizzmove", function(place)
        if not place.editing then return end
        place.variant.holder:StopMovingOrSizing()
        SetDraggable(place.variant, false)
        SetEditing(place, false)
    end)
end

-- Listens to a way, once. The handlers are looked up when they run, so a newer copy's take over.
---@type table<LibPutItThereWay, fun()>
local LISTEN = {
    elvui = function()
        hooksecurefunc(assert(Elv()), "ToggleMovers", function()
            lib.OnElvUI()
        end)
    end,
    ellesmere = function()
        local EUI = assert(Ellesmere())
        ---@param on boolean
        EUI:RegisterUnlockModeListener(MAJOR, function(on)
            lib.OnMode("ellesmere", on)
        end)
    end,
    blizzmove = function()
        lib.events = CreateFrame("Frame")
        lib.events:RegisterEvent("PLAYER_REGEN_DISABLED")
        lib.events:SetScript("OnEvent", function()
            lib.OnCombat()
        end)
    end,
    editmode = function()
        local LEM = assert(EditMode())
        LEM:RegisterCallback("layout", function()
            lib.OnLayout()
        end)
        LEM:RegisterCallback("enter", function()
            lib.OnMode("editmode", true)
        end)
        LEM:RegisterCallback("exit", function()
            lib.OnMode("editmode", false)
        end)
    end,
}

---The ways there are for this player, best first.
---@param wanted LibPutItThereWay[]? only these
---@return LibPutItThereWay[]
function lib:GetWays(wanted)
    ---@type LibPutItThereWay[]
    local ways = {}
    for _, way in ipairs(wanted or ORDER) do
        if FIND[way]() then ways[#ways + 1] = way end
    end
    return ways
end

---Takes a frame on, once, at PLAYER_LOGIN or later. Place:Use puts it there.
---@param options LibPutItThereOptions
---@return LibPutItTherePlace
function lib:New(options)
    local ways = self:GetWays(options.ways)
    ---@type LibPutItThereWay?
    local way = ways[1]
    for _, there in ipairs(ways) do
        if there == options.way then way = there end
    end
    local place = setmetatable({ options = options, way = way, variants = {}, default = {}, editing = false }, Place) --[[@as LibPutItTherePlace]]
    self.places[#self.places + 1] = place
    if way and not self.hooked[way] then
        self.hooked[way] = true
        LISTEN[way]()
    end
    if way and way ~= "editmode" and not options.hang then
        options.frame:HookScript("OnSizeChanged", function()
            place:Fit()
        end)
    end
    return place
end

---The name a variant's place goes by in the addon's saved data: Edit Mode's layout, or the way.
---@param variant LibPutItThereVariant?
---@param layout string?
---@return string
function Place:GetSpot(variant, layout)
    variant = variant or self.variant
    ---@type string
    local spot = self.way == "editmode" and (layout or assert(EditMode()):GetActiveLayoutName() or "")
        or "\n" .. (self.way or "")
    return (not variant or variant.id == "") and spot or spot .. "\n" .. variant.id
end

---Makes the holder as large as the frame is on the screen.
function Place:Fit()
    local options, variant = self.options, self.variant
    if not variant then return end
    local width, height = options.width, options.height
    if width and height then
        variant.holder:SetSize(width, height)
        return
    end
    local scale, wide, high = options.frame:GetScale(), options.frame:GetSize()
    variant.holder:SetSize(wide * scale, high * scale)
end

---Puts the frame in its place: again after a change of its scale, of the profile or of the default. Not in
---combat for a frame with secure buttons.
---@param id string? which variant; none for a frame that has but one
---@param default LibPutItThereSpot? where it starts, if not where the options say
function Place:Use(id, default)
    id = id or ""
    local options, way, old = self.options, self.way, self.variant
    local variant = self.variants[id]
    if not variant then
        variant = {
            id = id,
            name = options.key .. id:gsub("^%l", string.upper),
            default = default or options.default,
            made = false,
        } --[[@as LibPutItThereVariant]]
        self.variants[id] = variant
    end
    variant.default = default or variant.default
    self.variant = variant
    if not way then
        if not options.hang then Put(options.frame, variant.default) end
        return
    end
    if way ~= "editmode" then
        if not variant.holder then
            variant.holder = CreateFrame("Frame", nil, UIParent)
            variant.holder:SetClampedToScreen(true)
        end
        self:Fit()
    end
    WAYS[way].use(self, variant, old)
    variant.made = true
    if way == "editmode" then return end
    if options.hang then
        options.hang(variant.holder)
    else
        options.frame:ClearAllPoints()
        options.frame:SetPoint("CENTER", variant.holder)
    end
end

---Whether Toggle does something. Edit Mode only opens from the game's own menu.
---@return boolean
function Place:CanToggle()
    return self.way ~= nil and WAYS[self.way].toggle ~= nil
end

---Starts the moving, or ends it. Not in combat.
---@return boolean done
function Place:Toggle()
    if not self:CanToggle() or InCombatLockdown() then return false end
    assert(WAYS[self.way].toggle)(self)
    return true
end
