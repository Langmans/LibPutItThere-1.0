-- A frame's place, by whatever the player moves frames with.

describe("LibPutItThere", function()
    local lib, frame, saved, edits, layouts, place

    ---@param ways table?
    ---@param options table?
    local function start(ways, options)
        lib = NewClient(ways)
        frame, saved, edits, layouts = CreateFrame("Frame"), {}, {}, 0
        frame:SetSize(180, 16)
        local all = {
            frame = frame,
            key = "TesterMover",
            addon = "Tester",
            title = "Tester's bar",
            default = { point = "CENTER", x = 0, y = -235 },
            get = function(spot)
                return saved[spot]
            end,
            set = function(spot, where)
                saved[spot] = where
            end,
            onEdit = function(on)
                edits[#edits + 1] = on
            end,
            onLayout = function()
                layouts = layouts + 1
            end,
        }
        for key, value in pairs(options or {}) do
            all[key] = value
        end
        place = lib:New(all)
        place:Use()
    end

    it("takes the player's own addon first, and Edit Mode without one", function()
        local all = { elvui = true, ellesmere = true, blizzmove = true, editmode = true }
        for _, way in ipairs({ "elvui", "ellesmere", "blizzmove", "editmode" }) do
            start(all)
            assert.are.equal(way, place.way)
            assert.are.equal(way, lib:GetWays()[1])
            all[way] = nil
        end
        assert.are.equal("Edit Mode", lib.names.editmode)
        start({ elvui = true, editmode = true }, { way = "editmode" })
        assert.are.equal("editmode", place.way, "or what the player chose")
        start({ elvui = true }, { way = "blizzmove" })
        assert.are.equal("elvui", place.way, "if that is there")
        start({ editmode = true }, { ways = { "elvui", "ellesmere" } })
        assert.is_nil(place.way, "never what the addon does not want")
    end)

    it("without any just puts the frame there", function()
        start()
        assert.is_nil(place.way)
        assert.are.same({ "CENTER", UIParent, "CENTER", 0, -235 }, frame.point)
        assert.is_false(place:CanToggle())
        assert.is_false(place:Toggle())
        frame:SetSize(1, 1)
    end)

    it("knows its spot before it is used", function()
        start({ elvui = true })
        local early = lib:New({ frame = CreateFrame("Frame"), key = "Early", addon = "Tester", title = "Early" })
        assert.are.equal("\nelvui", early:GetSpot())
    end)

    it("tells of a layout only once the frame has its place", function()
        lib = NewClient({ editmode = true })
        LibStub("LibEditMode").active = "Modern"
        local told = 0
        local early = lib:New({
            frame = CreateFrame("Frame"),
            key = "Early",
            addon = "Tester",
            title = "Early",
            default = { point = "CENTER", x = 0, y = 0 },
            get = function() end,
            set = function() end,
            onLayout = function()
                told = told + 1
            end,
        })
        assert.are.equal(0, told)
        early:Use()
        lib.OnLayout()
        assert.are.equal(1, told)
    end)

    it("leaves a frame the addon hangs itself alone", function()
        local hung
        start({ elvui = true }, {
            width = 120,
            height = 40,
            hang = function(holder)
                hung = holder
            end,
        })
        assert.is_nil(frame.point)
        assert.are.same({ 120, 40 }, { hung:GetSize() })
        hung = nil
        start({}, {
            hang = function(holder)
                hung = holder
            end,
        })
        assert.is_nil(frame.point)
        assert.is_nil(hung)
    end)

    describe("with ElvUI", function()
        local E

        before_each(function()
            start({ elvui = true })
            E = ElvUI[1]
        end)

        it("has a mover carry the frame", function()
            local mover = E.CreatedMovers.TesterMover
            assert.are.equal("Tester's bar", mover.mover.text)
            assert.are.same({ "CENTER", UIParent, "CENTER", 0, -235 }, mover.mover.point)
            assert.are.equal(mover.parent, frame.point[2])
            assert.are.same({ 180, 16 }, { mover.parent:GetSize() })
            frame.scale = 2
            frame:SetSize(200, 20)
            assert.are.same({ 400, 40 }, { mover.parent:GetSize() }, "as large as it is on the screen")
        end)

        it("has one per variant, one at a time", function()
            place:Use("arc", { point = "CENTER", x = 100, y = 0 })
            assert.is_nil(E.CreatedMovers.TesterMover)
            local arc = E.CreatedMovers.TesterMoverArc
            assert.are.equal(100, arc.mover.point[4])
            assert.are.equal(arc.parent, frame.point[2])
            place:Use("arc", { point = "CENTER", x = 150, y = 0 })
            assert.are.equal(150, arc.mover.point[4], "another default")
            E.db.movers = { TesterMoverArc = { "TOP", UIParent, "TOP", 5, -40 } }
            E:SetMoversPositions()
            assert.is_nil(E.CreatedMovers.TesterMover, "in another profile too")
            assert.are.equal(-40, arc.mover.point[5])
            place:Use()
            assert.is_table(E.CreatedMovers.TesterMover)
            assert.is_nil(E.CreatedMovers.TesterMoverArc)
        end)

        it("tells when it is being moved", function()
            assert.is_true(place:CanToggle())
            assert.is_true(place:Toggle())
            assert.are.same({ true }, edits)
            place:Use("arc")
            assert.is_true(E.CreatedMovers.TesterMoverArc.mover.shown, "the other one too")
            place:Toggle()
            assert.are.same({ true, false }, edits)
            place:Use()
            assert.is_false(E.CreatedMovers.TesterMover.mover.shown)
            _G.combat = true
            assert.is_false(place:Toggle())
        end)

        it("tells when it was moved", function()
            local moved = 0
            start({ elvui = true }, {
                onMoved = function()
                    moved = moved + 1
                end,
            })
            ElvUI[1].CreatedMovers.TesterMover.postdrag()
            assert.are.equal(1, moved)
        end)
    end)

    describe("with EllesmereUI", function()
        local element

        before_each(function()
            start({ ellesmere = true })
            element = EllesmereUI.elements.TesterMover
        end)

        it("joins its Unlock Mode", function()
            assert.are.equal("Tester", element.folder)
            assert.are.equal("Tester's bar", element.label)
            local holder = element.getFrame()
            assert.are.equal(holder, frame.point[2])
            assert.are.same({ "CENTER", UIParent, "CENTER", 0, -235 }, holder.point)
            assert.are.same({ 180, 16 }, { element.getSize() })
            assert.is_nil(element.loadPos("TesterMover"))
            element.savePos("TesterMover", "TOP", "TOP", 5, -40)
            assert.are.same({ "TOP", UIParent, "TOP", 5, -40 }, holder.point)
            assert.are.same({ point = "TOP", relPoint = "TOP", x = 5, y = -40 }, element.loadPos("TesterMover"))
            assert.are.equal(element.loadPos("TesterMover"), saved["\nellesmere"])
            element.clearPos("TesterMover")
            element.applyPos("TesterMover")
            assert.are.equal(-235, holder.point[5])
        end)

        it("leaves it to EllesmereUI while that moves it, or has it anchored to another", function()
            local holder = element.getFrame()
            holder.point = nil
            EllesmereUI.anchored.TesterMover = true
            place:Use()
            assert.is_nil(holder.point)
            EllesmereUI.anchored.TesterMover = nil
            EllesmereUI.open = true
            place:Use()
            assert.is_nil(holder.point)
            EllesmereUI.open = false
            place:Use()
            assert.is_table(holder.point)
        end)

        it("shows only the variant in use", function()
            assert.is_false(element.isHidden())
            place:Use("arc")
            assert.is_true(element.isHidden())
            assert.is_false(EllesmereUI.elements.TesterMoverArc.isHidden())
        end)

        it("tells when it is being moved", function()
            place:Toggle()
            place:Toggle()
            assert.are.same({ true, false }, edits)
        end)
    end)

    describe("with BlizzMove", function()
        local data

        before_each(function()
            start({ blizzmove = true })
            data = BlizzMoveAPI.frames.TesterMover
        end)

        it("can be dragged only when you ask for it", function()
            local holder = data.FrameReference
            assert.are.equal("Tester", data.addon)
            assert.are.equal(holder, frame.point[2])
            assert.is_false(holder.mouse)
            assert.is_false(holder.regions[1].shown)
            place:Toggle()
            assert.is_true(holder.mouse)
            assert.is_true(holder.regions[1].shown)
            assert.are.equal("Tester's bar", holder.regions[2].text)
            place:Toggle()
            assert.is_false(holder.mouse)
            assert.are.same({ true, false }, edits)
        end)

        it("stays where you leave it", function()
            local holder = data.FrameReference
            place:Toggle()
            holder.center = { 1000, 500 }
            holder.scripts.OnMouseUp(holder)
            assert.is_nil(saved["\nblizzmove"], "BlizzMove lets go of it first")
            later[1]()
            assert.are.same({ point = "CENTER", x = 40, y = -40 }, saved["\nblizzmove"])
            place:Use()
            assert.are.same({ "CENTER", UIParent, "CENTER", 40, -40 }, holder.point)
        end)

        it("stops at once when combat starts", function()
            local holder = data.FrameReference
            place:Toggle()
            holder.moving = true
            lib.events.scripts.OnEvent()
            assert.is_false(holder.mouse)
            assert.is_false(holder.moving)
            assert.are.same({ true, false }, edits)
        end)

        it("goes on with another variant", function()
            place:Toggle()
            place:Use("arc")
            assert.is_false(data.FrameReference.mouse)
            assert.is_true(BlizzMoveAPI.frames.TesterMoverArc.FrameReference.mouse)
            assert.are.same({ true }, edits)
        end)
    end)

    describe("in Edit Mode", function()
        local LEM, added

        before_each(function()
            start({ editmode = true }, { settings = { { name = "Width" } } })
            LEM = LibStub("LibEditMode")
            added = LEM.frames[frame]
        end)

        it("has a place per layout and variant", function()
            LEM:Load("Modern")
            assert.are.equal(1, layouts)
            assert.are.equal("Modern", place:GetSpot())
            added.callback(frame, "Modern", "TOP", 5, -40)
            assert.are.same({ point = "TOP", x = 5, y = -40 }, saved.Modern)
            place:Use()
            assert.are.same({ "TOP", UIParent, "TOP", 5, -40 }, frame.point)
            LEM:Load("Classic")
            assert.are.equal(-235, frame.point[5])
            place:Use("arc", { point = "LEFT", x = 1, y = 2 })
            assert.are.equal("LEFT", frame.point[1])
            assert.are.same({ point = "LEFT", x = 1, y = 2 }, added.default, "what Edit Mode resets it to")
            assert.are.equal("Classic\narc", place:GetSpot())
        end)

        it("has the addon's settings, and tells when it is open", function()
            assert.are.equal("Tester's bar", added.name)
            assert.are.equal("Width", added.settings[1].name)
            LEM.callbacks.enter()
            LEM.callbacks.enter()
            LEM.callbacks.exit()
            assert.are.same({ true, false }, edits)
            assert.is_false(place:CanToggle())
            assert.is_false(place:Toggle())
        end)
    end)

    it("tells the other addons too when one of them breaks, and leaves the error to be seen", function()
        for _, way in ipairs({ "elvui", "editmode" }) do
            start({ [way] = true }, {
                onEdit = function()
                    error("a broken example")
                end,
                onLayout = function()
                    error("a broken layout")
                end,
            })
            local told, laid = {}, 0
            lib:New({
                frame = CreateFrame("Frame"),
                key = "Other",
                addon = "Other",
                title = "Other",
                default = { point = "TOP", x = 0, y = 0 },
                get = function() end,
                set = function() end,
                onEdit = function(on)
                    told[#told + 1] = on
                end,
                onLayout = function()
                    laid = laid + 1
                end,
            }):Use()
            if way == "elvui" then
                ElvUI[1]:ToggleMoveMode()
                ElvUI[1]:ToggleMoveMode()
            else
                LibStub("LibEditMode").callbacks.enter()
                LibStub("LibEditMode").callbacks.exit()
                LibStub("LibEditMode"):Load("Modern")
                assert.are.equal(1, laid)
                assert.is_truthy(errors[3]:find("a broken layout", 1, true))
            end
            assert.are.same({ true, false }, told, way)
            assert.is_truthy(errors[1]:find("a broken example", 1, true))
        end
    end)

    it("goes on with its frames when a newer copy loads", function()
        start({ elvui = true })
        local other = CreateFrame("Frame")
        LibStub.minors["LibPutItThere-1.0"] = 0
        LoadLibrary()
        lib:New({
            frame = other,
            key = "Other",
            addon = "Other",
            title = "Other",
            default = { point = "TOP", x = 0, y = 0 },
        }):Use()
        place:Toggle()
        assert.are.same({ true }, edits)
        LoadLibrary()
    end)
end)
