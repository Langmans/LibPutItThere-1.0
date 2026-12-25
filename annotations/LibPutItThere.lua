---@meta
-- Editor-only types for the library and for the parts of the addons it calls, as their own code defines
-- them. Not listed in the .toc, not in releases.

---@alias LibPutItThereWay "elvui"|"ellesmere"|"blizzmove"|"editmode"

---@class LibPutItThere
---@field names table<LibPutItThereWay, string> to show the player
---@field places LibPutItTherePlace[]
---@field hooked table<string, true>
---@field Place LibPutItTherePlace the places' methods
---@field events? Frame
---@field OnElvUI fun()
---@field OnMode fun(way: LibPutItThereWay, on: boolean)
---@field OnLayout fun()
---@field OnCombat fun()
---@field GetWays fun(self: LibPutItThere, wanted: LibPutItThereWay[]?): LibPutItThereWay[]
---@field New fun(self: LibPutItThere, options: LibPutItThereOptions): LibPutItTherePlace

---@class LibPutItThereSpot
---@field point FramePoint
---@field relPoint? FramePoint of the screen; the same without
---@field x number
---@field y number

---@class LibPutItThereOptions
---@field frame Frame
---@field key string a global name of the addon's own, for the mover
---@field addon string its folder
---@field title string what the player sees on the mover
---@field default LibPutItThereSpot
---@field get fun(spot: string): LibPutItThereSpot? from the saved data
---@field set fun(spot: string, where: LibPutItThereSpot?) to the saved data
---@field way? LibPutItThereWay the player's choice, used if it is there
---@field ways? LibPutItThereWay[] the only ones to use, best first
---@field settings? table[] for LibEditMode's dialog
---@field onEdit? fun(on: boolean) the player starts or stops moving frames
---@field onMoved? fun()
---@field onLayout? fun() Edit Mode loaded a layout
---@field hang? fun(holder: Frame) the addon hangs its frame from the holder itself
---@field width? number the holder's own size, for a frame that is not to be measured
---@field height? number

---@class LibPutItThereVariant
---@field id string
---@field name string
---@field default LibPutItThereSpot
---@field made boolean
---@field holder Frame
---@field element? table EllesmereUI's
---@field box Texture BlizzMove's
---@field label FontString BlizzMove's

---@class LibPutItTherePlace
---@field __index table
---@field options LibPutItThereOptions
---@field way? LibPutItThereWay
---@field variants table<string, LibPutItThereVariant>
---@field variant LibPutItThereVariant the one in use, once Use was called
---@field default LibPutItThereSpot
---@field editing boolean
---@field added? boolean
---@field GetSpot fun(self: LibPutItTherePlace, variant: LibPutItThereVariant?, layout: string?): string
---@field Fit fun(self: LibPutItTherePlace)
---@field Use fun(self: LibPutItTherePlace, id: string?, default: LibPutItThereSpot?)
---@field CanToggle fun(self: LibPutItTherePlace): boolean
---@field Toggle fun(self: LibPutItTherePlace): boolean

---@class LibPutItThereMover
---@field use fun(place: LibPutItTherePlace, variant: LibPutItThereVariant, old: LibPutItThereVariant?)
---@field toggle? fun(place: LibPutItTherePlace)

---@class LibPutItThereElvMover
---@field mover Frame
---@field originPoint table

---@class LibPutItThereElvUI
---@field db table
---@field ConfigurationMode? boolean
---@field CreatedMovers table<string, LibPutItThereElvMover>
---@field CreateMover fun(self: LibPutItThereElvUI, parent: Frame, name: string, text: string, overlay: boolean?, snapOffset: number?, postdrag: fun()?, types: string?, shouldDisable: nil|fun(): boolean)
---@field DisableMover fun(self: LibPutItThereElvUI, name: string)
---@field EnableMover fun(self: LibPutItThereElvUI, name: string)
---@field SetMoverPoints fun(self: LibPutItThereElvUI, name: string)
---@field ToggleMoveMode fun(self: LibPutItThereElvUI, which: string?)

---@class LibPutItThereEllesmere
---@field MakeUnlockElement fun(options: table): table
---@field RegisterUnlockElements fun(self: LibPutItThereEllesmere, elements: table[], folder: string)
---@field RegisterUnlockModeListener fun(self: LibPutItThereEllesmere, owner: string, listener: fun(on: boolean))
---@field IsUnlockModeActive fun(self: LibPutItThereEllesmere): boolean
---@field IsUnlockAnchored? fun(key: string): boolean
---@field ToggleUnlockMode fun(self: LibPutItThereEllesmere)

---@class LibPutItThereEditMode
---@field AddFrame fun(self: LibPutItThereEditMode, frame: Frame, callback: fun(frame: Frame, layout: string, point: FramePoint, x: number, y: number), default: LibPutItThereSpot, name: string)
---@field AddFrameSettings fun(self: LibPutItThereEditMode, frame: Frame, settings: table[])
---@field RegisterCallback fun(self: LibPutItThereEditMode, event: string, callback: fun())
---@field GetActiveLayoutName fun(self: LibPutItThereEditMode): string?

---@type LibPutItThereElvUI[]?
ElvUI = nil
---@type LibPutItThereEllesmere?
EllesmereUI = nil
---@type { RegisterAddOnFrames: fun(self: table, frames: table) }?
BlizzMoveAPI = nil
