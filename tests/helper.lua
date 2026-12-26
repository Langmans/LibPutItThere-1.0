-- Loaded once by busted before the spec files (see .busted), from the repository root: the test client,
-- with stand-ins for the addons that move frames, after their own code.

---A frame, as far as the library uses one.
---@param name string?
---@return table
local function NewFrame(name)
    local frame = { name = name, shown = true, scripts = {}, scale = 1, width = 0, height = 0, regions = {} }
    function frame:SetPoint(...)
        self.point = { ... }
    end
    function frame:GetPoint()
        return unpack(self.point)
    end
    function frame:ClearAllPoints()
        self.point = nil
    end
    function frame:SetAllPoints(to)
        self.over = to
    end
    function frame:GetSize()
        return self.width, self.height
    end
    function frame:GetScale()
        return self.scale
    end
    function frame:SetSize(width, height)
        self.width, self.height = width, height
        if self.scripts.OnSizeChanged then self.scripts.OnSizeChanged(self, width, height) end
    end
    function frame:HookScript(script, handler)
        assert(not self.scripts[script], "hooked twice")
        self.scripts[script] = handler
    end
    frame.SetScript = frame.HookScript
    function frame:SetShown(on)
        self.shown = on
    end
    function frame:Show()
        self.shown = true
    end
    function frame:Hide()
        self.shown = false
    end
    function frame:IsShown()
        return self.shown
    end
    function frame:EnableMouse(on)
        self.mouse = on
    end
    function frame:GetCenter()
        return self.center[1], self.center[2]
    end
    function frame:StopMovingOrSizing()
        self.moving = false
    end
    function frame:RegisterEvent(event)
        self.event = event
    end
    for _, method in ipairs({ "SetClampedToScreen", "SetFrameStrata", "SetColorTexture", "SetTextColor" }) do
        frame[method] = function() end
    end
    function frame:SetText(text)
        self.text = text
    end
    function frame:CreateTexture()
        local region = NewFrame()
        self.regions[#self.regions + 1] = region
        return region
    end
    frame.CreateFontString = frame.CreateTexture
    return frame
end

---@param from table
---@return table
local function Copy(from)
    local copy = {}
    for key, value in pairs(from) do
        copy[key] = value
    end
    return copy
end

local function ElvUIStandIn()
    local E = { db = {}, CreatedMovers = {}, DisabledMovers = {} }
    function E:SetMoverPoints(name, parent)
        local holder = self.CreatedMovers[name]
        holder.mover.point = self.db.movers and self.db.movers[name] or holder.originPoint
        if parent then parent.point = { holder.originPoint[1], holder.mover } end
    end
    function E:CreateMover(parent, name, text, _, _, postdrag, _, shouldDisable)
        assert(not self.CreatedMovers[name] and not self.DisabledMovers[name], "a mover twice")
        local mover = NewFrame(name)
        mover.text, mover.shown = text, false
        mover:SetSize(parent:GetSize())
        self.CreatedMovers[name] = {
            mover = mover,
            parent = parent,
            postdrag = postdrag,
            shouldDisable = shouldDisable,
            originPoint = { parent:GetPoint() },
        }
        self:SetMoverPoints(name, parent)
    end
    function E:DisableMover(name)
        if self.DisabledMovers[name] then return end
        local holder = assert(self.CreatedMovers[name], "no such mover")
        self.DisabledMovers[name], self.CreatedMovers[name] = Copy(holder), nil
        if self.configMode then holder.mover:Hide() end
    end
    function E:EnableMover(name)
        if self.CreatedMovers[name] then return end
        local holder = assert(self.DisabledMovers[name], "no such mover")
        self.CreatedMovers[name], self.DisabledMovers[name] = Copy(holder), nil
        if self.configMode then holder.mover:Show() end
    end
    function E:ToggleMovers(show, which)
        self.configMode = show
        for name, holder in pairs(self.CreatedMovers) do
            holder.mover:SetShown(show and (which == "all" or which == name))
        end
    end
    -- With a mover's name: on, for that one. Without: on or off, for all.
    function E:ToggleMoveMode(which)
        self.ConfigurationMode = which ~= nil or not self.ConfigurationMode
        self:ToggleMovers(self.ConfigurationMode, which or "all")
    end
    ---Another profile: every mover back on, but for those that say otherwise, and in place.
    function E:SetMoversPositions()
        for name, holder in pairs(Copy(self.DisabledMovers)) do
            if not (holder.shouldDisable and holder.shouldDisable()) then self:EnableMover(name) end
        end
        for name in pairs(self.CreatedMovers) do
            self:SetMoverPoints(name)
        end
    end
    return E
end

local function EllesmereStandIn()
    local EUI = { elements = {}, anchored = {}, listeners = {}, open = false }
    function EUI.MakeUnlockElement(options)
        return options
    end
    function EUI:RegisterUnlockElements(elements, folder)
        for _, element in ipairs(elements) do
            element.folder = folder
            self.elements[element.key] = element
        end
    end
    function EUI:RegisterUnlockModeListener(owner, listener)
        self.listeners[owner] = listener
    end
    function EUI:IsUnlockModeActive()
        return self.open
    end
    function EUI.IsUnlockAnchored(key)
        return EUI.anchored[key] == true
    end
    function EUI:ToggleUnlockMode()
        self.open = not self.open
        for _, listener in pairs(self.listeners) do
            listener(self.open, not self.open and "save" or nil)
        end
    end
    return EUI
end

local function EditModeStandIn()
    local LEM = LibStub:NewLibrary("LibEditMode", 1)
    LEM.frames, LEM.callbacks = {}, {}
    function LEM:AddFrame(frame, callback, default, name)
        self.frames[frame] = { callback = callback, default = default, name = name }
    end
    function LEM:AddFrameSettings(frame, settings)
        self.frames[frame].settings = settings
    end
    -- With a layout loaded already, it calls back at once.
    function LEM:RegisterCallback(event, callback)
        if event == "layout" and self:GetActiveLayoutName() then callback() end
        assert(not self.callbacks[event], "registered twice")
        self.callbacks[event] = callback
    end
    function LEM:GetActiveLayoutName()
        return self.active
    end
    ---The game loads a layout.
    function LEM:Load(name)
        self.active = name
        self.callbacks.layout(name)
    end
    return LEM
end

---Runs the library's file, as an addon that embeds it does.
function LoadLibrary()
    assert(loadfile("LibPutItThere-1.0.lua"))("LibPutItThere-1.0", {})
end

---A fresh client with the library loaded, and the ways asked for.
---@param ways { elvui: boolean?, ellesmere: boolean?, blizzmove: boolean?, editmode: boolean? }?
---@return LibPutItThere
function NewClient(ways)
    ways = ways or {}
    LibStub, combat, later, errors = nil, false, {}, {}
    -- As in the game: an error goes to the error handler, and the caller goes on.
    securecallfunction = function(run, ...)
        local ok, message = pcall(run, ...)
        if not ok then errors[#errors + 1] = message end
    end
    dofile("Libs/LibStub/LibStub.lua")
    UIParent = NewFrame("UIParent")
    UIParent.center = { 960, 540 }
    CreateFrame = function(_, name)
        return NewFrame(name)
    end
    InCombatLockdown = function()
        return combat
    end
    RunNextFrame = function(run)
        later[#later + 1] = run
    end
    hooksecurefunc = function(object, method, hook)
        local original = object[method]
        object[method] = function(...)
            original(...)
            hook(...)
        end
    end
    HUD_EDIT_MODE_MENU = nil
    ElvUI = ways.elvui and { ElvUIStandIn() } or nil
    EllesmereUI = ways.ellesmere and EllesmereStandIn() or nil
    BlizzMoveAPI = ways.blizzmove
            and {
                frames = {},
                RegisterAddOnFrames = function(self, addons)
                    for addon, frames in pairs(addons) do
                        for name, data in pairs(frames) do
                            assert(not self.frames[name], "registered twice")
                            self.frames[name] = data
                            data.addon = addon
                            data.FrameReference:EnableMouse(true)
                        end
                    end
                end,
            }
        or nil
    if ways.editmode then EditModeStandIn() end
    LoadLibrary()
    return LibStub("LibPutItThere-1.0") --[[@as LibPutItThere]]
end
