--[[
	MoonUI - a small WindUI-style UI library for Roblox.

	Icons: Lucide (https://lucide.dev, ISC license) via the spritesheets from
	latte-soft/lucide-roblox (MIT). Lucide v0.363, 48px sheets.
]]

local Players            = game:GetService("Players")
local RunService         = game:GetService("RunService")
local TweenService       = game:GetService("TweenService")
local TeleportService    = game:GetService("TeleportService")
local UserInputService   = game:GetService("UserInputService")
local MarketplaceService = game:GetService("MarketplaceService")
local Stats              = game:GetService("Stats")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local Library = { NotificationsEnabled = true }

--==========================================================
-- ICONS   name = { spritesheetAssetId, x, y }  (48x48 cells)
--==========================================================
Library.Icons = {
	logo     = { 16898613613, 306, 918 },
	home     = { 16898613509, 820, 147 },
	sword    = { 16898613777, 967, 759 },
	compass  = { 16898613044, 514, 967 },
	crown    = { 16898613044, 404, 918 },
	trophy   = { 16898613869, 820, 147 },
	wrench   = { 16898613869, 820, 906 },
	sliders  = { 16898613777, 820, 355 },
	settings = { 16898613777, 771, 257 },
	search   = { 16898613699, 918, 857 },
	bell     = { 16898612819, 820, 257 },
	minus    = { 16898613613, 771, 196 },
	x        = { 16898613869, 869, 906 },
	users    = { 16898613869, 967, 98 },
	userplus = { 16898613869, 918, 355 },
	clock    = { 16898613044, 771, 661 },
	timer    = { 16898613869, 918, 0 },
	gauge    = { 16898613353, 771, 955 },
	wifi     = { 16898613869, 869, 808 },
	eyeoff   = { 16898613353, 820, 514 },
	user     = { 16898613869, 661, 869 },
	shield   = { 16898613777, 820, 257 },
	chat     = { 16898613613, 563, 820 },
	spark    = { 16898613777, 918, 49 },
}

-- merge your own (bigger) table: Library:AddIcons({ name = {id, x, y} })
function Library:AddIcons(list)
	for name, data in pairs(list) do self.Icons[name] = data end
end

--==========================================================
-- THEME
--==========================================================
local C = {
	bg0    = Color3.fromRGB(17, 27, 44),
	bg1    = Color3.fromRGB(9, 13, 22),
	panel  = Color3.fromRGB(16, 24, 38),
	card   = Color3.fromRGB(23, 34, 52),
	field  = Color3.fromRGB(14, 22, 36),
	btn    = Color3.fromRGB(34, 46, 66),
	btnHi  = Color3.fromRGB(48, 64, 92),
	chip   = Color3.fromRGB(28, 44, 68),
	stroke = Color3.fromRGB(42, 58, 84),
	accent = Color3.fromRGB(41, 140, 255),
	cyan   = Color3.fromRGB(56, 199, 255),
	text   = Color3.fromRGB(238, 243, 250),
	sub    = Color3.fromRGB(128, 146, 174),
	off    = Color3.fromRGB(58, 70, 92),
	amber  = Color3.fromRGB(255, 176, 28),
	green  = Color3.fromRGB(70, 214, 130),
}
Library.Theme = C -- edit before CreateWindow to recolor

local F, FB = Enum.Font.GothamMedium, Enum.Font.GothamBold
local CENTER = Vector2.new(0.5, 0.5)

--==========================================================
-- HELPERS
--==========================================================
local function make(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props or {}) do o[k] = v end
	o.Parent = parent
	return o
end

local function round(o, r)
	return make("UICorner", { CornerRadius = UDim.new(0, r) }, o)
end

local function outline(o, color, transparency, thickness)
	return make("UIStroke", {
		Color = color or C.stroke, Transparency = transparency or 0,
		Thickness = thickness or 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, o)
end

local function tween(o, props, t, style)
	TweenService:Create(o, TweenInfo.new(t or 0.15, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props):Play()
end

local function txt(parent, str, size, color, font, pos, sz, xa)
	return make("TextLabel", {
		BackgroundTransparency = 1, Text = str, TextSize = size, TextColor3 = color,
		Font = font or F, Position = pos or UDim2.new(),
		Size = sz or UDim2.new(1, 0, 0, size + 2),
		TextXAlignment = xa or Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}, parent)
end

-- accepts an icon name, an asset id number, or an "rbxassetid://" string
local function icon(parent, name, size, color, pos, anchor)
	local img = make("ImageLabel", {
		BackgroundTransparency = 1, ImageColor3 = color,
		Size = UDim2.fromOffset(size, size),
		Position = pos or UDim2.new(), AnchorPoint = anchor or Vector2.zero,
	}, parent)
	if type(name) == "number" then
		img.Image = "rbxassetid://" .. name
	elseif type(name) == "string" and name:match("^rbx") then
		img.Image = name
	else
		local d = Library.Icons[name]
		if not d then
			warn("[MoonUI] unknown icon: " .. tostring(name))
			d = Library.Icons.spark
		end
		img.Image = "rbxassetid://" .. d[1]
		img.ImageRectSize = Vector2.new(48, 48)
		img.ImageRectOffset = Vector2.new(d[2], d[3])
	end
	return img
end

local function fmtTime(s)
	s = math.floor(s)
	if s < 60 then return s .. "s" end
	if s < 3600 then return math.floor(s / 60) .. "m " .. (s % 60) .. "s" end
	return math.floor(s / 3600) .. "h " .. math.floor((s % 3600) / 60) .. "m"
end

local function isTap(i)
	return i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch
end
local function isMove(i)
	return i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch
end

-- a broken user callback must not break the UI
local function fire(cb, ...)
	if cb then task.spawn(cb, ...) end
end

local function smallButton(parent, text, cb)
	local b = make("TextButton", {
		BackgroundColor3 = C.btn, Text = text, TextColor3 = C.text, TextSize = 10,
		Font = F, AutoButtonColor = false, BorderSizePixel = 0,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}, parent)
	round(b, 6)
	outline(b, C.stroke, 0.3)
	b.MouseEnter:Connect(function() tween(b, { BackgroundColor3 = C.btnHi }) end)
	b.MouseLeave:Connect(function() tween(b, { BackgroundColor3 = C.btn }) end)
	b.MouseButton1Down:Connect(function() tween(b, { BackgroundColor3 = C.accent }, 0.08) end)
	b.MouseButton1Up:Connect(function() tween(b, { BackgroundColor3 = C.btnHi }, 0.12) end)
	b.MouseButton1Click:Connect(function() fire(cb) end)
	return b
end

local function switch(parent, pos, anchor, default, cb)
	local track = make("TextButton", {
		Text = "", AutoButtonColor = false, BorderSizePixel = 0,
		BackgroundColor3 = default and C.accent or C.off,
		Size = UDim2.fromOffset(34, 18), Position = pos, AnchorPoint = anchor,
	}, parent)
	round(track, 9)
	local knob = make("Frame", {
		BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0,
		Size = UDim2.fromOffset(14, 14), AnchorPoint = Vector2.new(0, 0.5),
		Position = default and UDim2.new(1, -16, 0.5, 0) or UDim2.new(0, 2, 0.5, 0),
	}, track)
	round(knob, 7)

	local state = default and true or false
	local function set(v, silent)
		v = v and true or false
		if v == state then return end
		state = v
		tween(track, { BackgroundColor3 = state and C.accent or C.off })
		tween(knob, { Position = state and UDim2.new(1, -16, 0.5, 0) or UDim2.new(0, 2, 0.5, 0) }, 0.18)
		if not silent then fire(cb, state) end
	end
	track.MouseButton1Click:Connect(function() set(not state) end)
	return set, function() return state end
end

local function copyRaw(str)
	local fn = setclipboard or toclipboard
	if fn then
		return (pcall(fn, str))
	end
	return false
end

--==========================================================
-- NOTIFICATIONS   Library:Notify({ Title, Content, Duration })
--==========================================================
local toastHolder

local function getToastHolder()
	if toastHolder and toastHolder.Parent and toastHolder.Parent.Parent then return toastHolder end
	local old = playerGui:FindFirstChild("MoonUI_Toasts")
	if old then old:Destroy() end
	local gui = make("ScreenGui", {
		Name = "MoonUI_Toasts", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 100,
	}, playerGui)
	toastHolder = make("Frame", {
		BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -16, 1, -16), Size = UDim2.fromOffset(250, 300),
	}, gui)
	make("UIListLayout", {
		VerticalAlignment = Enum.VerticalAlignment.Bottom,
		HorizontalAlignment = Enum.HorizontalAlignment.Right,
		Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder,
	}, toastHolder)
	return toastHolder
end

function Library:Notify(o)
	if not self.NotificationsEnabled and not o.Force then return end
	local t = make("CanvasGroup", {
		BackgroundColor3 = C.card, Size = UDim2.new(1, 0, 0, 50),
		GroupTransparency = 1, BorderSizePixel = 0,
	}, getToastHolder())
	round(t, 10)
	outline(t, C.stroke, 0)
	make("Frame", { BackgroundColor3 = C.cyan, Size = UDim2.new(0, 3, 1, 0), BorderSizePixel = 0 }, t)
	txt(t, o.Title or "Notice", 12, C.text, FB, UDim2.fromOffset(14, 8), UDim2.new(1, -20, 0, 14))
	txt(t, o.Content or "", 10, C.sub, F, UDim2.fromOffset(14, 26), UDim2.new(1, -20, 0, 14))
	tween(t, { GroupTransparency = 0 }, 0.25)
	task.delay(o.Duration or 2.6, function()
		tween(t, { GroupTransparency = 1 }, 0.3)
		task.wait(0.35)
		t:Destroy()
	end)
end

--==========================================================
-- CLASSES
--==========================================================
local Elements = {}            -- shared by tabs and sections
local Section = setmetatable({}, { __index = Elements })
local Tab = setmetatable({}, { __index = Elements })
local Window = {}
Section.__index, Tab.__index, Window.__index = Section, Tab, Window

--==========================================================
-- ELEMENT PLUMBING
--==========================================================
local function card(parent, order, padded)
	local f = make("Frame", {
		BackgroundColor3 = C.card, BackgroundTransparency = 0.12, BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order,
	}, parent)
	round(f, 10)
	outline(f, C.stroke, 0.25)
	if padded then
		make("UIPadding", {
			PaddingTop = UDim.new(0, 12), PaddingBottom = UDim.new(0, 12),
			PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14),
		}, f)
		make("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }, f)
	end
	return f
end

local function nextOrder(self)
	self._order += 1
	return self._order
end

-- returns (row, root). On a tab every element gets its own card.
local function newRow(self, height)
	local holder, order = self._holder, nextOrder(self)
	local root
	if self._boxed then
		root = card(holder, order, true)
		holder = root
	end
	local row = make("Frame", {
		BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, height), LayoutOrder = order,
	}, holder)
	return row, root or row
end

local function titled(self, o, rightWidth, height)
	local row, root = newRow(self, height or 32)
	local hasDesc = o.Desc ~= nil and o.Desc ~= ""
	local title = txt(row, o.Title or "", 12, C.text, F,
		UDim2.fromOffset(0, hasDesc and 0 or 8), UDim2.new(1, -rightWidth, 0, 15))
	local desc = txt(row, o.Desc or "", 10, C.sub, F, UDim2.fromOffset(0, 17), UDim2.new(1, -rightWidth, 0, 12))

	local entry = { root = root, text = ((o.Title or "") .. " " .. (o.Desc or "")):lower() }
	table.insert(self._tab._entries, entry)

	local element = {}
	function element:SetTitle(v) title.Text = v end
	function element:SetDesc(v)
		desc.Text = v
		title.Position = UDim2.fromOffset(0, v ~= "" and 0 or 8)
	end
	function element:Destroy() entry.dead = true; root:Destroy() end
	return row, element
end

--==========================================================
-- ELEMENTS
--==========================================================
function Elements:Toggle(o)
	local row, el = titled(self, o, 50)
	local set, get = switch(row, UDim2.new(1, 0, 0.5, 0), Vector2.new(1, 0.5), o.Value, o.Callback)
	function el:Set(v) set(v) end
	function el:Get() return get() end
	return el
end

function Elements:Button(o)
	local row, el = titled(self, o, 120)
	local b = smallButton(row, o.ButtonText or "Run", o.Callback)
	b.AnchorPoint, b.Position, b.Size = Vector2.new(1, 0.5), UDim2.new(1, 0, 0.5, 0), UDim2.fromOffset(100, 24)
	return el
end

function Elements:Slider(o)
	local v = o.Value or {}
	local min, max, step = v.Min or 0, v.Max or 100, o.Step or 1
	assert(max > min and step > 0, "[MoonUI] Slider needs Max > Min and Step > 0")

	local row, el = titled(self, { Title = o.Title, Desc = o.Desc }, 60, (o.Desc and o.Desc ~= "") and 48 or 38)
	local val = txt(row, "", 11, C.sub, F, UDim2.new(1, 0, 0, 0), UDim2.fromOffset(56, 15), Enum.TextXAlignment.Right)
	val.AnchorPoint = Vector2.new(1, 0)

	-- tall invisible hitbox around a thin bar, so it is easy to grab on mobile
	local hit = make("TextButton", {
		Text = "", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 0, 1, 0), Size = UDim2.new(1, 0, 0, 18),
	}, row)
	local bar = make("Frame", {
		BackgroundColor3 = C.off, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromScale(0, 0.5), Size = UDim2.new(1, 0, 0, 6),
	}, hit)
	round(bar, 3)
	local fill = make("Frame", { BackgroundColor3 = C.accent, BorderSizePixel = 0, Size = UDim2.fromScale(0, 1) }, bar)
	round(fill, 3)

	local current
	local function set(x, silent)
		x = math.clamp(min + math.floor((x - min) / step + 0.5) * step, min, max)
		x = math.floor(x * 1000 + 0.5) / 1000 -- trim float noise
		if x == current then return end
		current = x
		fill.Size = UDim2.fromScale((x - min) / (max - min), 1)
		val.Text = tostring(x)
		if not silent then fire(o.Callback, x) end
	end
	set(v.Default or min, true)

	local dragging = false
	local scroll, window = self._tab._scroll, self._tab._window
	local function fromX(px)
		set(min + math.clamp((px - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1) * (max - min))
	end
	hit.InputBegan:Connect(function(i)
		if isTap(i) then
			dragging, scroll.ScrollingEnabled = true, false
			fromX(i.Position.X)
		end
	end)
	window:_connect(UserInputService.InputChanged, function(i)
		if dragging and isMove(i) then fromX(i.Position.X) end
	end)
	window:_connect(UserInputService.InputEnded, function(i)
		if dragging and isTap(i) then dragging, scroll.ScrollingEnabled = false, true end
	end)

	function el:Set(x) set(x) end
	function el:Get() return current end
	return el
end

function Elements:Input(o)
	local row, el = titled(self, o, 150)
	local box = make("TextBox", {
		BackgroundColor3 = C.field, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0),
		Size = UDim2.fromOffset(136, 24), Text = o.Value or "", PlaceholderText = o.Placeholder or "Type here",
		PlaceholderColor3 = C.sub, TextColor3 = C.text, TextSize = 11, Font = F,
		ClearTextOnFocus = false, ClipsDescendants = true, BorderSizePixel = 0,
	}, row)
	round(box, 6)
	outline(box, C.stroke, 0.15)
	box.FocusLost:Connect(function() fire(o.Callback, box.Text) end)
	function el:Set(v) box.Text = v; fire(o.Callback, v) end
	function el:Get() return box.Text end
	return el
end

-- Multi = true makes Value / Callback use a list of strings
function Elements:Dropdown(o)
	local row, el = titled(self, o, 150)
	row.AutomaticSize = Enum.AutomaticSize.Y

	local selected = {}
	local initial = o.Value
	if type(initial) == "table" then
		for _, v in ipairs(initial) do selected[v] = true end
	elseif initial ~= nil then
		selected[initial] = true
	end
	local values = o.Values or {}

	local head = smallButton(row, "", nil)
	head.AnchorPoint, head.Position, head.Size = Vector2.new(1, 0), UDim2.new(1, 0, 0, 4), UDim2.fromOffset(136, 24)

	local list = make("Frame", {
		BackgroundTransparency = 1, Visible = false, Position = UDim2.fromOffset(0, 36),
		Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
	}, row)
	make("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, list)

	local function result()
		local out = {}
		for _, v in ipairs(values) do
			if selected[v] then table.insert(out, v) end
		end
		if o.Multi then return out end
		return out[1]
	end

	local buttons = {}
	local function paint()
		local r = result()
		if o.Multi then
			head.Text = #r > 0 and table.concat(r, ", ") or "Select..."
		else
			head.Text = r or "Select..."
		end
		for v, b in pairs(buttons) do b.TextColor3 = selected[v] and C.cyan or C.text end
	end

	local function rebuild()
		for _, b in pairs(buttons) do b:Destroy() end
		buttons = {}
		for i, v in ipairs(values) do
			local b = smallButton(list, v, function()
				if o.Multi then
					selected[v] = not selected[v] or nil
				else
					selected = { [v] = true }
					list.Visible = false
				end
				paint()
				fire(o.Callback, result())
			end)
			b.Size, b.LayoutOrder = UDim2.new(1, 0, 0, 22), i
			buttons[v] = b
		end
		paint()
	end
	rebuild()
	head.MouseButton1Click:Connect(function() list.Visible = not list.Visible end)

	function el:Get() return result() end
	function el:Select(v)
		selected = {}
		if type(v) == "table" then
			for _, x in ipairs(v) do selected[x] = true end
		else
			selected[v] = true
		end
		paint()
		fire(o.Callback, result())
	end
	function el:Refresh(newValues)
		values = newValues
		local keep = {}
		for _, v in ipairs(values) do keep[v] = selected[v] end
		selected = keep
		rebuild()
	end
	return el
end

function Elements:Keybind(o)
	local row, el = titled(self, o, 120)
	local key = o.Value or Enum.KeyCode.F
	local listening = false
	local b = smallButton(row, key.Name, nil)
	b.AnchorPoint, b.Position, b.Size = Vector2.new(1, 0.5), UDim2.new(1, 0, 0.5, 0), UDim2.fromOffset(100, 24)
	b.MouseButton1Click:Connect(function() listening, b.Text = true, "Press a key..." end)

	self._tab._window:_connect(UserInputService.InputBegan, function(i, processed)
		if i.UserInputType ~= Enum.UserInputType.Keyboard then return end
		if listening then
			listening = false
			if i.KeyCode ~= Enum.KeyCode.Backspace then -- Backspace cancels
				key = i.KeyCode
				fire(o.Changed, key)
			end
			b.Text = key.Name
		elseif not processed and i.KeyCode == key then
			fire(o.Callback, key)
		end
	end)

	function el:Set(k) key, b.Text = k, k.Name; fire(o.Changed, k) end
	function el:Get() return key end
	return el
end

function Elements:Paragraph(o)
	local row, root = newRow(self, 0)
	row.AutomaticSize = Enum.AutomaticSize.Y
	make("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, row)
	local title = txt(row, o.Title or "", 12, C.text, FB, nil, UDim2.new(1, 0, 0, 15))
	title.LayoutOrder = 1
	local body = txt(row, o.Desc or "", 10, C.sub, F, nil, UDim2.new(1, 0, 0, 0))
	body.LayoutOrder, body.TextWrapped, body.TextTruncate = 2, true, Enum.TextTruncate.None
	body.AutomaticSize = Enum.AutomaticSize.Y

	local entry = { root = root, text = ((o.Title or "") .. " " .. (o.Desc or "")):lower() }
	table.insert(self._tab._entries, entry)
	local el = {}
	function el:SetTitle(v) title.Text = v end
	function el:SetDesc(v) body.Text = v end
	function el:Destroy() entry.dead = true; root:Destroy() end
	return el
end

function Elements:Divider(o)
	local text = o and o.Title
	local div = make("Frame", {
		BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 22), LayoutOrder = nextOrder(self),
	}, self._holder)
	if text then
		txt(div, text, 9, C.sub, F, UDim2.new(0.5, -50, 0, 5), UDim2.fromOffset(100, 12), Enum.TextXAlignment.Center)
	end
	for _, side in ipairs({ 0, 1 }) do
		make("Frame", {
			BackgroundColor3 = C.stroke, BackgroundTransparency = 0.35, BorderSizePixel = 0,
			AnchorPoint = Vector2.new(side, 0.5), Position = UDim2.new(side, 0, 0.5, 0),
			Size = UDim2.new(0.5, text and -56 or 0, 0, 1),
		}, div)
	end
	return div
end

--==========================================================
-- TAB   (sections + home-page cards)
--==========================================================
function Tab:Section(o)
	local f = card(self._holder, nextOrder(self), true)
	txt(f, o.Title or "Section", 13, C.text, FB, nil, UDim2.new(1, 0, 0, 16)).LayoutOrder = 0
	return setmetatable({ _holder = f, _order = 0, _boxed = false, _tab = self }, Section)
end

local function fixedCard(tab, height)
	local f = card(tab._holder, nextOrder(tab), false)
	f.AutomaticSize = Enum.AutomaticSize.None
	f.Size = UDim2.new(1, 0, 0, height)
	return f
end

local function chip(parent, iconName)
	local c = make("Frame", {
		BackgroundColor3 = C.chip, Position = UDim2.fromOffset(12, 9),
		Size = UDim2.fromOffset(28, 28), BorderSizePixel = 0,
	}, parent)
	round(c, 8)
	icon(c, iconName, 15, C.cyan, UDim2.fromScale(0.5, 0.5), CENTER)
end

function Tab:Welcome(o)
	o = o or {}
	local welcome = fixedCard(self, 82)
	welcome.BackgroundColor3, welcome.BackgroundTransparency = Color3.new(1, 1, 1), 0
	make("UIGradient", {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(22, 78, 104)),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(20, 46, 70)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(19, 32, 52)),
		}),
	}, welcome)

	local ring = make("Frame", {
		BackgroundTransparency = 1, Position = UDim2.fromOffset(10, 9), Size = UDim2.fromOffset(64, 64),
	}, welcome)
	round(ring, 32)
	outline(ring, C.cyan, 0.55, 1.5)
	local avatar = make("ImageLabel", {
		BackgroundColor3 = Color3.new(0, 0, 0), Position = UDim2.fromOffset(14, 13),
		Size = UDim2.fromOffset(56, 56), BorderSizePixel = 0,
	}, welcome)
	round(avatar, 28)
	outline(avatar, C.cyan, 0.1, 2)
	task.spawn(function()
		local ok, img = pcall(function()
			return Players:GetUserThumbnailAsync(player.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)
		end)
		if ok then avatar.Image = img end
	end)

	txt(welcome, o.Greeting or "Welcome back,", 10, C.sub, F, UDim2.fromOffset(84, 20), UDim2.fromOffset(160, 12))
	local nameLabel = txt(welcome, player.DisplayName, 19, C.text, FB, UDim2.fromOffset(84, 34), UDim2.fromOffset(190, 24))

	local tag = make("Frame", {
		BackgroundColor3 = C.field, AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 10), Size = UDim2.fromOffset(76, 24), BorderSizePixel = 0,
	}, welcome)
	round(tag, 12)
	outline(tag, C.cyan, 0.6)
	icon(tag, "spark", 13, C.cyan, UDim2.new(0, 10, 0.5, 0), Vector2.new(0, 0.5))
	txt(tag, o.Tag or "HUB", 11, C.text, FB, UDim2.fromOffset(30, 0), UDim2.new(1, -34, 1, 0), Enum.TextXAlignment.Center)
	txt(welcome, self._window.Version, 9, C.sub, F, UDim2.new(1, -72, 0, 37), UDim2.fromOffset(60, 11), Enum.TextXAlignment.Right)

	local pills = make("Frame", {
		BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -12, 1, -9), Size = UDim2.fromOffset(220, 26),
	}, welcome)
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right,
		Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder,
	}, pills)
	local function pill(text, iconName, width, order, cb)
		local p = make("Frame", {
			BackgroundColor3 = C.field, Size = UDim2.fromOffset(width, 26), BorderSizePixel = 0, LayoutOrder = order,
		}, pills)
		round(p, 13)
		outline(p, C.stroke, 0.1)
		icon(p, iconName, 13, C.sub, UDim2.new(0, 9, 0.5, 0), Vector2.new(0, 0.5))
		txt(p, text, 10, C.sub, F, UDim2.fromOffset(28, 0), UDim2.new(0, 44, 1, 0))
		switch(p, UDim2.new(1, -5, 0.5, 0), Vector2.new(1, 0.5), true, cb)
	end
	pill("Name", "eyeoff", 100, 1, function(on) nameLabel.Text = on and player.DisplayName or "••••••••" end)
	pill("Profile", "user", 108, 2, function(on) avatar.Visible, ring.Visible = on, on end)
end

-- Items: built-in names, or { Title, Icon, Value = function() return ... end }
function Tab:Stats(o)
	o = o or {}
	local items = o.Items or { "Players", "Friends", "Uptime", "Session", "FPS", "Ping" }
	local window = self._window
	local start = os.clock()
	local fps, friends = 0, 0

	local builtIn = {
		Players = { Icon = "users", Value = function() return #Players:GetPlayers() .. "/" .. Players.MaxPlayers end },
		Friends = { Icon = "userplus", Value = function() return friends end },
		Uptime  = { Icon = "clock", Value = function() return fmtTime(workspace.DistributedGameTime) end },
		Session = { Icon = "timer", Value = function() return fmtTime(os.clock() - start) end },
		FPS     = { Icon = "gauge", Value = function() return fps end },
		Ping    = { Icon = "wifi", Value = function()
			return math.floor(Stats.Network.ServerStatsItem["Data Ping"]:GetValue()) .. "ms"
		end },
	}

	local row = make("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, fixedCard(self, 50))
	make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, SortOrder = Enum.SortOrder.LayoutOrder }, row)

	local live = {}
	for i, item in ipairs(items) do
		local title, def = item, builtIn[item]
		if type(item) == "table" then title, def = item.Title, item end
		assert(def, "[MoonUI] unknown stat: " .. tostring(item))

		local cell = make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1 / #items, 0, 1, 0), LayoutOrder = i }, row)
		local circ = make("Frame", {
			BackgroundColor3 = C.chip, AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 8, 0.5, 0), Size = UDim2.fromOffset(24, 24), BorderSizePixel = 0,
		}, cell)
		round(circ, 12)
		icon(circ, def.Icon or "spark", 13, C.cyan, UDim2.fromScale(0.5, 0.5), CENTER)
		txt(cell, title, 9, C.sub, F, UDim2.fromOffset(38, 9), UDim2.new(1, -40, 0, 11))
		local v = txt(cell, "-", 13, C.text, FB, UDim2.fromOffset(38, 21), UDim2.new(1, -40, 0, 18))
		if i < #items then
			make("Frame", {
				BackgroundColor3 = C.stroke, BackgroundTransparency = 0.4, BorderSizePixel = 0,
				AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.new(0, 1, 0.6, 0),
			}, cell)
		end
		table.insert(live, { label = v, get = def.Value })
	end

	local frames, lastT = 0, os.clock()
	window:_connect(RunService.RenderStepped, function()
		frames += 1
		local n = os.clock()
		if n - lastT >= 0.5 then
			fps = math.floor(frames / (n - lastT) + 0.5)
			frames, lastT = 0, n
		end
	end)

	task.spawn(function()
		while window.Gui.Parent do
			local count = 0
			for _, p in ipairs(Players:GetPlayers()) do
				if p ~= player then
					local ok, isFriend = pcall(function() return player:IsFriendsWith(p.UserId) end)
					if ok and isFriend then count += 1 end
				end
			end
			friends = count
			task.wait(8)
		end
	end)

	task.spawn(function()
		while window.Gui.Parent do
			for _, s in ipairs(live) do
				local ok, value = pcall(s.get)
				s.label.Text = ok and tostring(value) or "-"
			end
			task.wait(1)
		end
	end)
end

-- Buttons (optional): one extra { "Text", callback } pair. Tag (optional): "NEW"
function Tab:GameInfo(o)
	o = o or {}
	local jobId = game.JobId ~= "" and game.JobId or "studio-test-server"
	local shortJob = #jobId > 16 and (jobId:sub(1, 8) .. "..." .. jobId:sub(-4)) or jobId

	local f = fixedCard(self, 102)
	local thumb = make("ImageLabel", {
		BackgroundColor3 = C.chip, Position = UDim2.fromOffset(12, 12), Size = UDim2.fromOffset(60, 60),
		BorderSizePixel = 0, Image = "rbxthumb://type=GameIcon&id=" .. game.GameId .. "&w=150&h=150",
	}, f)
	round(thumb, 8)
	outline(thumb, C.stroke, 0.2)

	local title = txt(f, "Loading...", 13, C.text, FB, UDim2.fromOffset(84, 12), UDim2.new(1, -280, 0, 16))
	local by = txt(f, "by ...", 10, C.sub, F, UDim2.fromOffset(84, 30), UDim2.new(1, -280, 0, 12))
	txt(f, "Job", 10, C.sub, F, UDim2.fromOffset(84, 48), UDim2.fromOffset(24, 12))
	txt(f, shortJob, 10, C.text, F, UDim2.fromOffset(108, 48), UDim2.new(1, -300, 0, 12))
	txt(f, "Place", 10, C.sub, F, UDim2.fromOffset(12, 82), UDim2.fromOffset(30, 12))
	txt(f, tostring(game.PlaceId), 10, C.text, F, UDim2.fromOffset(44, 82), UDim2.fromOffset(90, 12))
	txt(f, "Universe", 10, C.sub, F, UDim2.fromOffset(140, 82), UDim2.fromOffset(44, 12))
	txt(f, tostring(game.GameId), 10, C.text, F, UDim2.fromOffset(186, 82), UDim2.fromOffset(90, 12))

	local grid = make("Frame", {
		BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 12), Size = UDim2.fromOffset(180, 80),
	}, f)
	make("UIGridLayout", {
		CellSize = UDim2.new(0.5, -3, 0, 24), CellPadding = UDim2.fromOffset(6, 4),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, grid)

	local window = self._window
	local actions = {
		{ "Rejoin", function()
			Library:Notify({ Title = "Rejoining", Content = "Teleporting back to this server..." })
			pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, player) end)
		end },
		{ "Server Hop", function()
			Library:Notify({ Title = "Server Hop", Content = "Looking for another server..." })
			pcall(function() TeleportService:Teleport(game.PlaceId, player) end)
		end },
		{ "Copy Job ID", function() window:Copy(jobId, "Job ID") end },
		{ "Copy Place ID", function() window:Copy(tostring(game.PlaceId), "Place ID") end },
		{ "Copy Universe", function() window:Copy(tostring(game.GameId), "Universe ID") end },
	}
	for _, extra in ipairs(o.Buttons or {}) do table.insert(actions, extra) end
	for i, a in ipairs(actions) do
		if i > 6 then warn("[MoonUI] GameInfo fits only one extra button"); break end
		smallButton(grid, a[1], a[2]).LayoutOrder = i
	end

	task.spawn(function()
		local ok, info = pcall(function() return MarketplaceService:GetProductInfo(game.PlaceId) end)
		local name = (ok and info and info.Name) or ("Place " .. game.PlaceId)
		title.Text = o.Tag and (name .. " [" .. o.Tag .. "]") or name
		by.Text = "by " .. ((ok and info and info.Creator and info.Creator.Name) or "Unknown")
		if window._autoSubtitle then window:SetSubtitle(name) end
	end)
end

-- Auto = true shows connection quality from ping
function Tab:Status(o)
	o = o or {}
	local f = fixedCard(self, 46)
	chip(f, o.Icon or "shield")
	local title = txt(f, o.Title or "Game Status", 12, C.text, FB, UDim2.fromOffset(52, 8), UDim2.new(1, -80, 0, 15))
	local desc = txt(f, o.Desc or "", 10, C.sub, F, UDim2.fromOffset(52, 25), UDim2.new(1, -80, 0, 12))
	local dot = make("Frame", {
		BackgroundColor3 = C.green, AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -14, 0.5, 0), Size = UDim2.fromOffset(8, 8), BorderSizePixel = 0,
	}, f)
	round(dot, 4)

	local el = {}
	function el:Set(t, d, good)
		if t then title.Text = t end
		if d then desc.Text = d end
		if good ~= nil then tween(dot, { BackgroundColor3 = good and C.green or C.amber }) end
	end
	if o.Auto then
		local window = self._window
		task.spawn(function()
			while window.Gui.Parent do
				local ok, ping = pcall(function() return Stats.Network.ServerStatsItem["Data Ping"]:GetValue() end)
				if ok then
					local good = ping < 150
					el:Set(nil, good and "Connection is stable and healthy." or "High latency detected.", good)
				end
				task.wait(1)
			end
		end)
	end
	return el
end

function Tab:Community(o)
	local f = fixedCard(self, 46)
	chip(f, "chat")
	txt(f, o.Title or "Join the community", 12, C.text, FB, UDim2.fromOffset(52, 8), UDim2.new(1, -180, 0, 15))
	txt(f, o.Invite, 10, C.sub, F, UDim2.fromOffset(52, 25), UDim2.new(1, -180, 0, 12))
	local window = self._window
	local b = smallButton(f, "Copy Invite", function() window:Copy(o.Invite, "Invite") end)
	b.AnchorPoint, b.Position, b.Size = Vector2.new(1, 0.5), UDim2.new(1, -12, 0.5, 0), UDim2.fromOffset(104, 26)
end

--==========================================================
-- WINDOW
--==========================================================
function Window:_connect(signal, fn)
	local c = signal:Connect(fn)
	table.insert(self._connections, c)
	return c
end

function Window:Copy(str, label)
	if copyRaw(str) then
		Library:Notify({ Title = label .. " copied", Content = "Saved to your clipboard.", Force = true })
	else
		self._clip.Text = str
		self._clip:CaptureFocus()
		task.defer(function()
			self._clip.CursorPosition = #str + 1
			self._clip.SelectionStart = 1
		end)
		Library:Notify({ Title = label .. " selected", Content = "Press Ctrl+C to copy.", Force = true })
	end
end

function Window:SetSubtitle(text) self._subtitle.Text = text end
function Window:SetToggleKey(key) self.ToggleKey = key end
function Window:SetScale(mult) self._userScale = mult; self:_refreshScale() end
function Window:Destroy() self.Gui:Destroy() end
-- use this to stop your own loops when the window is closed
function Window:OnDestroy(fn) self.Gui.Destroying:Connect(fn) end

function Window:_scale()
	local cam = workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
	return math.clamp(math.min(vp.X / 700, vp.Y / 520), 0.55, 1.25) * self._userScale
end

function Window:_refreshScale() self._uiScale.Scale = self:_scale() end

function Window:Open()
	self._orb.Visible = false
	self._main.Visible = true
	local target = self:_scale()
	self._uiScale.Scale = target * 0.92
	tween(self._uiScale, { Scale = target }, 0.25, Enum.EasingStyle.Back)
end

function Window:Hide(showOrb)
	self._main.Visible = false
	self._orb.Visible = showOrb ~= false
end

-- accepts a tab object, a title, or an index
function Window:SelectTab(which)
	local target = which
	if type(which) == "number" then
		target = self._tabs[which]
	elseif type(which) == "string" then
		for _, t in ipairs(self._tabs) do
			if t.Title == which then target = t end
		end
	end
	if type(target) ~= "table" then return end
	self._current = target
	for _, t in ipairs(self._tabs) do
		local on = t == target
		tween(t._btn, { BackgroundTransparency = on and 0 or 1 })
		t._icon.ImageColor3 = on and C.cyan or C.sub
		t._label.TextColor3 = on and C.text or C.sub
		t._group.Visible = on
		if on then
			t._group.GroupTransparency = 1
			t._scroll.Position = UDim2.fromOffset(0, 12)
			tween(t._group, { GroupTransparency = 0 }, 0.28)
			tween(t._scroll, { Position = UDim2.new() }, 0.28, Enum.EasingStyle.Cubic)
		end
	end
end

function Window:Tab(o)
	local title = o.Title or "Tab"
	local btn = make("TextButton", {
		BackgroundColor3 = Color3.fromRGB(36, 54, 82), BackgroundTransparency = 1, Text = "",
		Size = UDim2.fromOffset(60, 54), AutoButtonColor = false, LayoutOrder = #self._tabs + 1, BorderSizePixel = 0,
	}, self._tabScroll)
	round(btn, 10)
	local ic = icon(btn, o.Icon or "spark", 20, C.sub, UDim2.new(0.5, 0, 0, 8), Vector2.new(0.5, 0))
	local label = txt(btn, title, 9, C.sub, F, UDim2.fromOffset(0, 34), UDim2.new(1, 0, 0, 12), Enum.TextXAlignment.Center)

	local group = make("CanvasGroup", {
		BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false,
	}, self._content)
	local scroll = make("ScrollingFrame", {
		BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), BorderSizePixel = 0,
		ScrollBarThickness = 2, ScrollBarImageColor3 = C.stroke, CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
	}, group)
	make("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, scroll)
	make("UIPadding", { PaddingRight = UDim.new(0, 6), PaddingBottom = UDim.new(0, 8) }, scroll)

	local tab = setmetatable({
		Title = title, _window = self, _holder = scroll, _scroll = scroll, _group = group,
		_btn = btn, _icon = ic, _label = label, _order = 0, _boxed = true, _entries = {},
	}, Tab)
	tab._tab = tab

	btn.MouseEnter:Connect(function() if self._current ~= tab then tween(btn, { BackgroundTransparency = 0.7 }) end end)
	btn.MouseLeave:Connect(function() if self._current ~= tab then tween(btn, { BackgroundTransparency = 1 }) end end)
	btn.MouseButton1Click:Connect(function() self:SelectTab(tab) end)

	table.insert(self._tabs, tab)
	if not self._current then self:SelectTab(tab) end
	return tab
end

--[[
	Library:CreateWindow({
		Title, Subtitle, Version, Icon, Size = UDim2, ToggleKey = Enum.KeyCode, Name
	})
]]
function Library:CreateWindow(o)
	o = o or {}
	local self = setmetatable({
		Title = o.Title or "Moon HUB",
		Version = o.Version or "v1.0.0",
		ToggleKey = o.ToggleKey or Enum.KeyCode.RightShift,
		_autoSubtitle = o.Subtitle == nil,
		_tabs = {}, _connections = {}, _userScale = 1,
	}, Window)

	-- running the script again replaces the old window
	local guiName = "MoonUI_" .. (o.Name or self.Title)
	local old = playerGui:FindFirstChild(guiName)
	if old then old:Destroy() end

	local gui = make("ScreenGui", {
		Name = guiName, ResetOnSpawn = false, IgnoreGuiInset = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, playerGui)
	self.Gui = gui
	gui.Destroying:Connect(function()
		for _, c in ipairs(self._connections) do c:Disconnect() end
		table.clear(self._connections)
	end)

	local main = make("Frame", {
		BackgroundColor3 = Color3.new(1, 1, 1), AnchorPoint = CENTER, Visible = false,
		Position = UDim2.fromScale(0.5, 0.5), Size = o.Size or UDim2.fromOffset(616, 449), BorderSizePixel = 0,
	}, gui)
	round(main, 14)
	outline(main, C.stroke, 0.1)
	make("UIGradient", { Color = ColorSequence.new(C.bg0, C.bg1), Rotation = 70 }, main)
	self._main = main
	self._uiScale = make("UIScale", {}, main)

	local cam = workspace.CurrentCamera
	if cam then
		self:_connect(cam:GetPropertyChangedSignal("ViewportSize"), function() self:_refreshScale() end)
	end

	self._clip = make("TextBox", {
		BackgroundTransparency = 1, TextTransparency = 1, Text = "",
		Size = UDim2.fromOffset(4, 4), ClearTextOnFocus = false,
	}, gui)

	-- top bar
	local top = make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 52), Active = true }, main)
	local logo = make("Frame", {
		BackgroundColor3 = Color3.new(0, 0, 0), Position = UDim2.fromOffset(20, 7),
		Size = UDim2.fromOffset(38, 38), BorderSizePixel = 0,
	}, top)
	round(logo, 10)
	outline(logo, C.stroke, 0.4)
	icon(logo, o.Icon or "logo", 20, C.text, UDim2.fromScale(0.5, 0.5), CENTER)

	local titleRow = make("Frame", {
		BackgroundTransparency = 1, Position = UDim2.fromOffset(92, 8), Size = UDim2.fromOffset(200, 20),
	}, top)
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder,
	}, titleRow)
	make("TextLabel", {
		BackgroundTransparency = 1, Text = self.Title, TextSize = 16, Font = FB, TextColor3 = C.text,
		Size = UDim2.fromOffset(0, 20), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = 1,
	}, titleRow)
	local badge = make("TextLabel", {
		BackgroundColor3 = C.amber, Size = UDim2.fromOffset(40, 16), Text = self.Version, LayoutOrder = 2,
		TextColor3 = Color3.fromRGB(40, 26, 0), TextSize = 10, Font = FB, BorderSizePixel = 0,
	}, titleRow)
	round(badge, 8)
	self._subtitle = txt(top, o.Subtitle or "", 10, C.sub, F, UDim2.fromOffset(92, 30), UDim2.fromOffset(220, 12))

	local controls = make("Frame", {
		BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 12), Size = UDim2.fromOffset(300, 26),
	}, top)
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right,
		VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 4),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, controls)
	local search = make("Frame", {
		BackgroundColor3 = C.field, Size = UDim2.fromOffset(112, 24), LayoutOrder = 1, BorderSizePixel = 0,
	}, controls)
	round(search, 12)
	outline(search, C.stroke, 0.15)
	icon(search, "search", 13, C.sub, UDim2.new(0, 9, 0.5, 0), Vector2.new(0, 0.5))
	local searchBox = make("TextBox", {
		BackgroundTransparency = 1, Position = UDim2.fromOffset(28, 0), Size = UDim2.new(1, -34, 1, 0),
		Text = "", PlaceholderText = "Search", PlaceholderColor3 = C.sub, TextColor3 = C.text,
		TextSize = 11, Font = F, TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false,
	}, search)

	local function iconButton(iconName, order, cb)
		local b = make("TextButton", {
			BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, Text = "",
			Size = UDim2.fromOffset(26, 26), AutoButtonColor = false, BorderSizePixel = 0, LayoutOrder = order,
		}, controls)
		round(b, 7)
		local ic = icon(b, iconName, 16, C.sub, UDim2.fromScale(0.5, 0.5), CENTER)
		b.MouseEnter:Connect(function() tween(b, { BackgroundTransparency = 0.88 }); ic.ImageColor3 = C.text end)
		b.MouseLeave:Connect(function() tween(b, { BackgroundTransparency = 1 }); ic.ImageColor3 = C.sub end)
		b.MouseButton1Click:Connect(cb)
	end
	iconButton("bell", 2, function()
		Library:Notify({ Title = "Notifications", Content = "You're all caught up.", Force = true })
	end)
	iconButton("settings", 3, function() self:SelectTab("Settings") end)
	iconButton("minus", 4, function() self:Hide(true) end)
	iconButton("x", 5, function() self:Destroy() end)

	-- dragging
	local dragging, startMouse, startPos
	top.InputBegan:Connect(function(i)
		if isTap(i) then dragging, startMouse, startPos = true, i.Position, main.Position end
	end)
	self:_connect(UserInputService.InputChanged, function(i)
		if dragging and isMove(i) then
			local d = (i.Position - startMouse) / self._uiScale.Scale
			main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
		end
	end)
	self:_connect(UserInputService.InputEnded, function(i) if isTap(i) then dragging = false end end)

	-- sidebar
	local sidebar = make("Frame", {
		BackgroundColor3 = C.panel, BackgroundTransparency = 0.25,
		Position = UDim2.fromOffset(6, 54), Size = UDim2.new(0, 72, 1, -60), BorderSizePixel = 0,
	}, main)
	round(sidebar, 12)
	outline(sidebar, C.stroke, 0.3)
	self._tabScroll = make("ScrollingFrame", {
		BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 6), Size = UDim2.new(1, 0, 1, -82),
		ScrollBarThickness = 0, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y, BorderSizePixel = 0,
	}, sidebar)
	make("UIListLayout", {
		Padding = UDim.new(0, 4), HorizontalAlignment = Enum.HorizontalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, self._tabScroll)
	make("Frame", {
		BackgroundColor3 = C.stroke, BackgroundTransparency = 0.4, BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -72), Size = UDim2.new(1, -20, 0, 1),
	}, sidebar)
	local profile = make("Frame", {
		BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 0, 1, -4), Size = UDim2.new(1, 0, 0, 66),
	}, sidebar)
	local pAvatar = make("Frame", {
		BackgroundColor3 = Color3.new(0, 0, 0), AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 6), Size = UDim2.fromOffset(34, 34), BorderSizePixel = 0,
	}, profile)
	round(pAvatar, 17)
	outline(pAvatar, C.cyan, 0.5, 1.5)
	icon(pAvatar, o.Icon or "logo", 17, C.text, UDim2.fromScale(0.5, 0.5), CENTER)
	txt(profile, self.Title, 9, C.text, FB, UDim2.fromOffset(0, 43), UDim2.new(1, 0, 0, 11), Enum.TextXAlignment.Center)
	txt(profile, self.Version, 8, C.sub, F, UDim2.fromOffset(0, 54), UDim2.new(1, 0, 0, 10), Enum.TextXAlignment.Center)

	self._content = make("Frame", {
		BackgroundTransparency = 1, Position = UDim2.fromOffset(90, 58), Size = UDim2.new(1, -98, 1, -66),
	}, main)

	-- reopen orb + keybind
	local orb = make("TextButton", {
		BackgroundColor3 = Color3.new(0, 0, 0), Text = "", Visible = false, AutoButtonColor = false,
		Position = UDim2.fromOffset(20, 120), Size = UDim2.fromOffset(44, 44), BorderSizePixel = 0,
	}, gui)
	round(orb, 12)
	outline(orb, C.cyan, 0.4, 1.5)
	icon(orb, o.Icon or "logo", 22, C.text, UDim2.fromScale(0.5, 0.5), CENTER)
	orb.MouseButton1Click:Connect(function() self:Open() end)
	self._orb = orb

	self:_connect(UserInputService.InputBegan, function(i, processed)
		if processed or i.KeyCode ~= self.ToggleKey then return end
		if main.Visible then self:Hide(false) else self:Open() end
	end)

	-- search: keeps tabs that match, and filters elements inside them
	searchBox:GetPropertyChangedSignal("Text"):Connect(function()
		local q = searchBox.Text:lower()
		for _, t in ipairs(self._tabs) do
			local tabHit = q == "" or t.Title:lower():find(q, 1, true) ~= nil
			local any = tabHit
			for _, e in ipairs(t._entries) do
				if not e.dead then
					local hit = tabHit or e.text:find(q, 1, true) ~= nil
					e.root.Visible = hit
					any = any or hit
				end
			end
			t._btn.Visible = any
		end
	end)

	self:Open()
	return self
end

return Library
