--[[
	LightCore 1.0
	A compact, dependency-free UI library for Roblox experiences you own.

	Design notes:
	  * Everything is built from plain Instance.new objects, so it drops into any place.
	  * No third-party loader, no HttpGet, no executor APIs. It is an ordinary
	    LocalScript library: if you can put a ModuleScript in your own place,
	    it runs; if you cannot, then that place is not yours to script.
	  * Controls expose Get/Set/OnChanged so a panel can be saved and restored.

	Layout on disk:
		src/LightCore.lua            -> ModuleScript named "LightCore"
		src/DemoPanel.client.lua     -> LocalScript that builds a panel
]]

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local LightCore = {}
LightCore.__index = LightCore

-- Theme ---------------------------------------------------------------------

LightCore.Theme = {
	Background = Color3.fromRGB(18, 18, 22),
	Surface = Color3.fromRGB(26, 26, 32),
	SurfaceAlt = Color3.fromRGB(36, 36, 44),
	Accent = Color3.fromRGB(122, 140, 255),
	AccentSoft = Color3.fromRGB(62, 72, 142),
	Text = Color3.fromRGB(236, 237, 245),
	Subtext = Color3.fromRGB(142, 144, 160),
	Stroke = Color3.fromRGB(48, 49, 60),
	Danger = Color3.fromRGB(226, 92, 92),
	Font = Enum.Font.GothamMedium,
	FontBold = Enum.Font.GothamBold,
}

local Theme = LightCore.Theme

-- Class tables are declared up front so methods can reference each other.
local Window = {}
Window.__index = Window
LightCore.Window = Window

local Tab = {}
Tab.__index = Tab

-- Small helpers --------------------------------------------------------------

local function new(class, props)
	local instance = Instance.new(class)
	local parent
	if props then
		parent = props.Parent
		for key, value in pairs(props) do
			if key ~= "Parent" then
				instance[key] = value
			end
		end
	end
	if parent then
		instance.Parent = parent
	end
	return instance
end

local function corner(instance, radius)
	new("UICorner", {
		CornerRadius = UDim.new(0, radius or 8),
		Parent = instance,
	})
	return instance
end

local function stroke(instance, color, thickness)
	new("UIStroke", {
		Color = color or Theme.Stroke,
		Thickness = thickness or 1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Parent = instance,
	})
	return instance
end

local function padding(instance, top, right, bottom, left)
	new("UIPadding", {
		PaddingTop = UDim.new(0, top or 0),
		PaddingRight = UDim.new(0, right or 0),
		PaddingBottom = UDim.new(0, bottom or 0),
		PaddingLeft = UDim.new(0, left or 0),
		Parent = instance,
	})
	return instance
end

local function tween(instance, props, duration)
	TweenService:Create(
		instance,
		TweenInfo.new(duration or 0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		props
	):Play()
end

local function label(props)
	local defaults = {
		BackgroundTransparency = 1,
		Font = Theme.Font,
		TextSize = 13,
		TextColor3 = Theme.Text,
		TextXAlignment = Enum.TextXAlignment.Left,
	}
	for key, value in pairs(defaults) do
		if props[key] == nil then
			props[key] = value
		end
	end
	return new("TextLabel", props)
end

local function Signal()
	local signal = { _handlers = {} }

	function signal:Connect(handler)
		table.insert(self._handlers, handler)
		local connection = {}
		function connection:Disconnect()
			for index = #signal._handlers, 1, -1 do
				if signal._handlers[index] == handler then
					table.remove(signal._handlers, index)
				end
			end
		end
		return connection
	end

	function signal:Fire(...)
		local count = select("#", ...)
		local args = { ... }
		for _, handler in ipairs(self._handlers) do
			task.spawn(handler, table.unpack(args, 1, count))
		end
	end

	return signal
end

-- Window --------------------------------------------------------------------

function LightCore.newWindow(options)
	options = options or {}

	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

	local self = setmetatable({}, Window)
	self.Tabs = {}
	self.TabOrder = {}
	self.IsOpen = true
	self.IsMinimized = false
	self.Title = options.Title or "LightCore"
	self.Subtitle = options.Subtitle or "v1.0"
	self.WindowSize = options.Size or UDim2.fromOffset(580, 400)
	self.ToggleKey = nil

	-- ScreenGui / root frame
	local screenGui = new("ScreenGui", {
		Name = "LightCore",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = 50,
		Parent = playerGui,
	})
	self.ScreenGui = screenGui

	local root = new("Frame", {
		Name = "Window",
		Size = self.WindowSize,
		Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = Theme.Background,
		BorderSizePixel = 0,
		Parent = screenGui,
	})
	corner(root, 14)
	stroke(root, Theme.Stroke)
	self.Root = root

	-- Title bar
	local titleBar = new("Frame", {
		Name = "TitleBar",
		Size = UDim2.new(1, 0, 0, 46),
		BackgroundColor3 = Theme.Surface,
		BorderSizePixel = 0,
		Parent = root,
	})
	corner(titleBar, 14)
	new("Frame", {
		Name = "CornerPatch",
		Size = UDim2.new(1, 0, 0, 14),
		Position = UDim2.new(0, 0, 1, -14),
		BackgroundColor3 = Theme.Surface,
		BorderSizePixel = 0,
		Parent = titleBar,
	})
	self.TitleBar = titleBar

	local dot = new("Frame", {
		Size = UDim2.fromOffset(8, 8),
		Position = UDim2.new(0, 16, 0.5, 0),
		AnchorPoint = Vector2.new(0, 0.5),
		BackgroundColor3 = Theme.Accent,
		BorderSizePixel = 0,
		Parent = titleBar,
	})
	corner(dot, 4)

	label({
		Name = "Title",
		Position = UDim2.new(0, 34, 0, 0),
		Size = UDim2.new(1, -160, 1, 0),
		Font = Theme.FontBold,
		Text = self.Title,
		TextSize = 15,
		Parent = titleBar,
	})

	label({
		Name = "Subtitle",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -86, 0.5, 0),
		Size = UDim2.fromOffset(110, 16),
		Text = self.Subtitle,
		TextSize = 11,
		TextColor3 = Theme.Subtext,
		TextXAlignment = Enum.TextXAlignment.Right,
		Parent = titleBar,
	})

	-- Title bar buttons
	local function windowButton(glyph, offsetX, hoverColor)
		local button = new("TextButton", {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, offsetX, 0.5, 0),
			Size = UDim2.fromOffset(22, 22),
			BackgroundColor3 = Theme.SurfaceAlt,
			BorderSizePixel = 0,
			AutoButtonColor = false,
			Font = Theme.FontBold,
			Text = glyph,
			TextSize = 12,
			TextColor3 = Theme.Subtext,
			Parent = titleBar,
		})
		corner(button, 6)
		button.MouseEnter:Connect(function()
			tween(button, { BackgroundColor3 = hoverColor, TextColor3 = Theme.Text }, 0.12)
		end)
		button.MouseLeave:Connect(function()
			tween(button, { BackgroundColor3 = Theme.SurfaceAlt, TextColor3 = Theme.Subtext }, 0.12)
		end)
		return button
	end

	local closeButton = windowButton("\u{00D7}", -14, Theme.Danger)
	closeButton.MouseButton1Click:Connect(function()
		self:Destroy()
	end)

	local minimizeButton = windowButton("\u{2013}", -42, Theme.AccentSoft)
	minimizeButton.MouseButton1Click:Connect(function()
		self:SetMinimized(not self.IsMinimized)
	end)

	-- Body: tab rail + content
	local body = new("Frame", {
		Name = "Body",
		Position = UDim2.new(0, 0, 0, 46),
		Size = UDim2.new(1, 0, 1, -46),
		BackgroundTransparency = 1,
		Parent = root,
	})
	self.Body = body

	local tabBar = new("Frame", {
		Name = "TabBar",
		Size = UDim2.new(0, 154, 1, 0),
		BackgroundColor3 = Theme.Surface,
		BorderSizePixel = 0,
		Parent = body,
	})
	corner(tabBar, 14)

	local tabList = new("Frame", {
		Name = "TabList",
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundTransparency = 1,
		Parent = tabBar,
	})
	new("UIListLayout", {
		Padding = UDim.new(0, 4),
		SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		Parent = tabList,
	})
	padding(tabList, 12, 8, 12, 8)
	self.TabList = tabList

	local content = new("Frame", {
		Name = "Content",
		Position = UDim2.new(0, 162, 0, 0),
		Size = UDim2.new(1, -170, 1, 0),
		BackgroundTransparency = 1,
		Parent = body,
	})
	self.Content = content

	-- Dragging
	local dragging = false
	local dragStart = Vector2.zero
	local dragOrigin = UDim2.new()

	titleBar.InputBegan:Connect(function(input)
		local isMouse = input.UserInputType == Enum.UserInputType.MouseButton1
		local isTouch = input.UserInputType == Enum.UserInputType.Touch
		if isMouse or isTouch then
			dragging = true
			dragStart = UserInputService:GetMouseLocation()
			dragOrigin = root.Position
		end
	end)

	UserInputService.InputChanged:Connect(function(input)
		if not dragging then
			return
		end
		local isMove = input.UserInputType == Enum.UserInputType.MouseMovement
		local isTouch = input.UserInputType == Enum.UserInputType.Touch
		if isMove or isTouch then
			local delta = UserInputService:GetMouseLocation() - dragStart
			root.Position = UDim2.new(
				dragOrigin.X.Scale,
				dragOrigin.X.Offset + delta.X,
				dragOrigin.Y.Scale,
				dragOrigin.Y.Offset + delta.Y
			)
		end
	end)

	UserInputService.InputEnded:Connect(function(input)
		local isMouse = input.UserInputType == Enum.UserInputType.MouseButton1
		local isTouch = input.UserInputType == Enum.UserInputType.Touch
		if isMouse or isTouch then
			dragging = false
		end
	end)

	self:SetToggleKey(options.ToggleKey or Enum.KeyCode.RightShift)

	return self
end

function Window:SetToggleKey(keyCode)
	if self._toggleConnection then
		self._toggleConnection:Disconnect()
	end
	self.ToggleKey = keyCode
	self._toggleConnection = UserInputService.InputBegan:Connect(function(input, processed)
		if processed or not keyCode then
			return
		end
		if input.KeyCode == keyCode then
			self:SetVisible(not self.IsOpen)
		end
	end)
end

function Window:SetVisible(visible)
	self.IsOpen = visible
	self.Root.Visible = visible
end

function Window:SetMinimized(minimized)
	self.IsMinimized = minimized
	self.Body.Visible = not minimized
	tween(self.Root, {
		Size = minimized and UDim2.fromOffset(self.Root.AbsoluteSize.X, 46) or self.WindowSize,
	}, 0.18)
end

function Window:Notify(text, duration)
	local toast = new("Frame", {
		Size = UDim2.fromOffset(240, 42),
		Position = UDim2.new(0.5, 0, 1, -22),
		AnchorPoint = Vector2.new(0.5, 1),
		BackgroundColor3 = Theme.Surface,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Parent = self.ScreenGui,
	})
	corner(toast, 8)
	stroke(toast, Theme.Accent, 1)

	local toastLabel = label({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, -20, 1, 0),
		Text = text,
		TextSize = 12,
		TextTransparency = 1,
		TextXAlignment = Enum.TextXAlignment.Center,
		Parent = toast,
	})

	tween(toast, { BackgroundTransparency = 0.05 }, 0.15)
	tween(toastLabel, { TextTransparency = 0 }, 0.15)

	task.delay(duration or 2.5, function()
		if not toast.Parent then
			return
		end
		tween(toast, { BackgroundTransparency = 1 }, 0.25)
		tween(toastLabel, { TextTransparency = 1 }, 0.25)
		task.wait(0.3)
		if toast.Parent then
			toast:Destroy()
		end
	end)
end

function Window:Tab(name)
	if self.Tabs[name] then
		return self.Tabs[name]
	end

	local tab = setmetatable({}, Tab)
	tab.Window = self
	tab.Name = name
	tab.Controls = {}
	tab.ControlOrder = {}

	local button = new("TextButton", {
		Name = name .. "Tab",
		Size = UDim2.new(1, 0, 0, 32),
		BackgroundColor3 = Theme.Surface,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Font = Theme.Font,
		Text = name,
		TextSize = 13,
		TextColor3 = Theme.Subtext,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = self.TabList,
	})
	corner(button, 8)
	padding(button, 0, 0, 0, 12)
	tab.TabButton = button

	local indicator = new("Frame", {
		Size = UDim2.fromOffset(3, 16),
		Position = UDim2.new(0, 0, 0.5, 0),
		AnchorPoint = Vector2.new(0, 0.5),
		BackgroundColor3 = Theme.Accent,
		BorderSizePixel = 0,
		Visible = false,
		Parent = button,
	})
	corner(indicator, 2)
	tab.Indicator = indicator

	local page = new("ScrollingFrame", {
		Name = name .. "Page",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		CanvasSize = UDim2.new(),
		ScrollBarThickness = 4,
		ScrollBarImageColor3 = Theme.Stroke,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		Visible = false,
		Parent = self.Content,
	})
	local layout = new("UIListLayout", {
		Padding = UDim.new(0, 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = page,
	})
	padding(page, 0, 6, 8, 0)
	tab.Page = page

	layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		page.CanvasSize = UDim2.new(0, 0, 0, layout.AbsoluteContentSize.Y + 8)
	end)

	button.MouseButton1Click:Connect(function()
		self:SelectTab(name)
	end)
	button.MouseEnter:Connect(function()
		if self.CurrentTab ~= name then
			tween(button, { TextColor3 = Theme.Text }, 0.12)
		end
	end)
	button.MouseLeave:Connect(function()
		if self.CurrentTab ~= name then
			tween(button, { TextColor3 = Theme.Subtext }, 0.12)
		end
	end)

	table.insert(self.TabOrder, name)
	self.Tabs[name] = tab

	if #self.TabOrder == 1 then
		self:SelectTab(name)
	end

	return tab
end

function Window:SelectTab(name)
	local tab = self.Tabs[name]
	if not tab then
		return nil
	end

	for _, other in pairs(self.Tabs) do
		other.Page.Visible = false
		other.Indicator.Visible = false
		other.TabButton.BackgroundTransparency = 1
		tween(other.TabButton, { TextColor3 = Theme.Subtext }, 0.12)
	end

	tab.Page.Visible = true
	tab.Indicator.Visible = true
	tab.TabButton.BackgroundTransparency = 0.55
	tween(tab.TabButton, { TextColor3 = Theme.Text }, 0.12)

	self.CurrentTab = name
	return tab
end

function Window:SaveConfig()
	local data = {}
	for _, tabName in ipairs(self.TabOrder) do
		local tab = self.Tabs[tabName]
		local values = {}
		for key, control in pairs(tab.Controls) do
			local ok, value = pcall(function()
				return control:Get()
			end)
			if ok then
				values[key] = value
			end
		end
		data[tabName] = values
	end
	return data
end

function Window:LoadConfig(data)
	for tabName, values in pairs(data or {}) do
		local tab = self.Tabs[tabName]
		if tab then
			for key, value in pairs(values) do
				local control = tab.Controls[key]
				if control then
					pcall(function()
						control:Set(value)
					end)
				end
			end
		end
	end
end

function Window:Destroy()
	if self._toggleConnection then
		self._toggleConnection:Disconnect()
	end
	self.ScreenGui:Destroy()
end

-- Tab / controls ------------------------------------------------------------

local function row(page, height)
	local frame = new("Frame", {
		Size = UDim2.new(1, 0, 0, height or 40),
		BackgroundColor3 = Theme.Surface,
		BorderSizePixel = 0,
		Parent = page,
	})
	corner(frame, 8)
	return frame
end

local function register(tab, control, name)
	local base = name or ("Control" .. tostring(#tab.ControlOrder + 1))
	local key = base
	local suffix = 2
	while tab.Controls[key] do
		key = base .. "_" .. tostring(suffix)
		suffix = suffix + 1
	end
	control.Key = key
	table.insert(tab.ControlOrder, key)
	tab.Controls[key] = control
	return key
end

function Tab:Section(title)
	label({
		Name = "Section",
		Size = UDim2.new(1, 0, 0, 24),
		Font = Theme.FontBold,
		Text = string.upper(title),
		TextSize = 11,
		TextColor3 = Theme.Subtext,
		Parent = self.Page,
	})
	return self
end

function Tab:Label(text)
	label({
		Name = "Note",
		Size = UDim2.new(1, 0, 0, 22),
		Text = text,
		TextSize = 12,
		TextColor3 = Theme.Subtext,
		Parent = self.Page,
	})
	return self
end

function Tab:Toggle(options)
	options = options or {}
	local frame = row(self.Page, 40)

	label({
		Position = UDim2.new(0, 12, 0, 0),
		Size = UDim2.new(1, -70, 1, 0),
		Text = options.Name or "Toggle",
		Parent = frame,
	})

	local track = new("Frame", {
		Size = UDim2.fromOffset(36, 20),
		Position = UDim2.new(1, -48, 0.5, 0),
		AnchorPoint = Vector2.new(0, 0.5),
		BackgroundColor3 = Theme.SurfaceAlt,
		BorderSizePixel = 0,
		Parent = frame,
	})
	corner(track, 10)

	local knob = new("Frame", {
		Size = UDim2.fromOffset(16, 16),
		Position = UDim2.fromOffset(2, 2),
		BackgroundColor3 = Theme.Subtext,
		BorderSizePixel = 0,
		Parent = track,
	})
	corner(knob, 8)

	local control = { Value = false, Changed = Signal() }

	function control:Get()
		return self.Value
	end

	function control:Set(value)
		value = value and true or false
		if value == self.Value then
			return
		end
		self.Value = value
		tween(track, { BackgroundColor3 = value and Theme.Accent or Theme.SurfaceAlt }, 0.15)
		tween(knob, {
			Position = value and UDim2.fromOffset(18, 2) or UDim2.fromOffset(2, 2),
			BackgroundColor3 = value and Theme.Text or Theme.Subtext,
		}, 0.15)
		self.Changed:Fire(value)
		if options.Callback then
			options.Callback(value)
		end
	end

	function control:OnChanged(handler)
		return self.Changed:Connect(handler)
	end

	local clicker = new("TextButton", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		AutoButtonColor = false,
		Text = "",
		Parent = frame,
	})
	clicker.MouseButton1Click:Connect(function()
		control:Set(not control.Value)
	end)

	register(self, control, options.Name)
	control:Set(options.Default == true)
	return control
end

function Tab:Slider(options)
	options = options or {}
	local minimum = options.Min or 0
	local maximum = options.Max or 100
	local step = options.Step

	local frame = row(self.Page, 54)

	label({
		Position = UDim2.new(0, 12, 0, 8),
		Size = UDim2.new(1, -80, 0, 18),
		Text = options.Name or "Slider",
		Parent = frame,
	})

	local valueLabel = label({
		Position = UDim2.new(1, -72, 0, 8),
		Size = UDim2.fromOffset(60, 18),
		Text = "",
		TextSize = 12,
		TextColor3 = Theme.Subtext,
		TextXAlignment = Enum.TextXAlignment.Right,
		Parent = frame,
	})

	local track = new("Frame", {
		Position = UDim2.fromOffset(12, 38),
		Size = UDim2.new(1, -24, 0, 6),
		BackgroundColor3 = Theme.SurfaceAlt,
		BorderSizePixel = 0,
		Parent = frame,
	})
	corner(track, 3)

	local fill = new("Frame", {
		Size = UDim2.new(0, 0, 1, 0),
		BackgroundColor3 = Theme.Accent,
		BorderSizePixel = 0,
		Parent = track,
	})
	corner(fill, 3)

	local knob = new("Frame", {
		Size = UDim2.fromOffset(12, 12),
		Position = UDim2.new(0, 0, 0.5, 0),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = Theme.Text,
		BorderSizePixel = 0,
		Parent = track,
	})
	corner(knob, 6)

	local control = { Value = minimum, Changed = Signal() }

	local function format(value)
		local text
		if step and step < 1 then
			text = string.format("%.2f", value)
		else
			text = tostring(math.floor(value + 0.5))
		end
		return text .. (options.Suffix or "")
	end

	local function apply(value, fire)
		value = math.clamp(value, minimum, maximum)
		if step and step > 0 then
			value = math.clamp(math.floor(value / step + 0.5) * step, minimum, maximum)
		end
		control.Value = value

		local alpha = 0
		if maximum > minimum then
			alpha = (value - minimum) / (maximum - minimum)
		end

		tween(fill, { Size = UDim2.new(alpha, 0, 1, 0) }, 0.08)
		tween(knob, { Position = UDim2.new(alpha, 0, 0.5, 0) }, 0.08)
		valueLabel.Text = format(value)

		if fire then
			control.Changed:Fire(value)
			if options.Callback then
				options.Callback(value)
			end
		end
	end

	function control:Get()
		return self.Value
	end

	function control:Set(value)
		apply(value, true)
	end

	function control:OnChanged(handler)
		return self.Changed:Connect(handler)
	end

	local dragging = false

	local function updateFrom(position)
		local width = math.max(track.AbsoluteSize.X, 1)
		local ratio = math.clamp((position.X - track.AbsolutePosition.X) / width, 0, 1)
		apply(minimum + (maximum - minimum) * ratio, true)
	end

	local clicker = new("TextButton", {
		Position = UDim2.fromOffset(0, 26),
		Size = UDim2.new(1, 0, 0, 28),
		BackgroundTransparency = 1,
		AutoButtonColor = false,
		Text = "",
		Parent = frame,
	})

	clicker.InputBegan:Connect(function(input)
		local isMouse = input.UserInputType == Enum.UserInputType.MouseButton1
		local isTouch = input.UserInputType == Enum.UserInputType.Touch
		if isMouse or isTouch then
			dragging = true
			updateFrom(input.Position)
		end
	end)

	UserInputService.InputChanged:Connect(function(input)
		if not dragging then
			return
		end
		local isMove = input.UserInputType == Enum.UserInputType.MouseMovement
		local isTouch = input.UserInputType == Enum.UserInputType.Touch
		if isMove or isTouch then
			updateFrom(input.Position)
		end
	end)

	UserInputService.InputEnded:Connect(function(input)
		local isMouse = input.UserInputType == Enum.UserInputType.MouseButton1
		local isTouch = input.UserInputType == Enum.UserInputType.Touch
		if isMouse or isTouch then
			dragging = false
		end
	end)

	register(self, control, options.Name)
	apply(options.Default or minimum, true)
	return control
end

function Tab:Button(options)
	options = options or {}
	local frame = row(self.Page, 38)

	label({
		Position = UDim2.new(0, 12, 0, 0),
		Size = UDim2.new(1, -24, 1, 0),
		Text = options.Name or "Button",
		Parent = frame,
	})

	local clicker = new("TextButton", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		AutoButtonColor = false,
		Text = "",
		Parent = frame,
	})

	clicker.MouseEnter:Connect(function()
		tween(frame, { BackgroundColor3 = Theme.SurfaceAlt }, 0.12)
	end)
	clicker.MouseLeave:Connect(function()
		tween(frame, { BackgroundColor3 = Theme.Surface }, 0.12)
	end)
	clicker.MouseButton1Click:Connect(function()
		tween(frame, { BackgroundColor3 = Theme.AccentSoft }, 0.06)
		task.delay(0.08, function()
			tween(frame, { BackgroundColor3 = Theme.SurfaceAlt }, 0.12)
		end)
		if options.Callback then
			task.spawn(options.Callback)
		end
	end)

	local control = { Changed = Signal() }

	function control:Get()
		return nil
	end

	function control:Set()
		-- Buttons hold no value; present so SaveConfig/LoadConfig stay uniform.
	end

	return control
end

function Tab:Dropdown(options)
	options = options or {}
	local choices = options.Options or {}

	local frame = new("Frame", {
		Size = UDim2.new(1, 0, 0, 40),
		BackgroundColor3 = Theme.Surface,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Parent = self.Page,
	})
	corner(frame, 8)

	label({
		Position = UDim2.new(0, 12, 0, 0),
		Size = UDim2.new(1, -120, 0, 40),
		Text = options.Name or "Dropdown",
		Parent = frame,
	})

	local currentLabel = label({
		Position = UDim2.new(1, -116, 0, 0),
		Size = UDim2.fromOffset(96, 40),
		Text = options.Default or (choices[1] or "None"),
		TextSize = 12,
		TextColor3 = Theme.Subtext,
		TextXAlignment = Enum.TextXAlignment.Right,
		Parent = frame,
	})

	local list = new("Frame", {
		Position = UDim2.fromOffset(0, 40),
		Size = UDim2.new(1, 0, 0, 0),
		BackgroundTransparency = 1,
		Parent = frame,
	})
	new("UIListLayout", {
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = list,
	})

	local control = { Value = options.Default or choices[1], Changed = Signal() }
	local expanded = false
	local itemHeight = 30

	local function collapse()
		expanded = false
		tween(frame, { Size = UDim2.new(1, 0, 0, 40) }, 0.15)
		tween(list, { Size = UDim2.new(1, 0, 0, 0) }, 0.15)
	end

	local function expand()
		expanded = true
		local height = math.max(#choices, 1) * itemHeight
		tween(frame, { Size = UDim2.new(1, 0, 0, 40 + height) }, 0.15)
		tween(list, { Size = UDim2.new(1, 0, 0, height) }, 0.15)
	end

	for index, choice in ipairs(choices) do
		local item = new("TextButton", {
			Name = tostring(choice),
			LayoutOrder = index,
			Size = UDim2.new(1, 0, 0, itemHeight),
			BackgroundColor3 = Theme.SurfaceAlt,
			BackgroundTransparency = 1,
			AutoButtonColor = false,
			Font = Theme.Font,
			Text = "  " .. tostring(choice),
			TextSize = 12,
			TextColor3 = Theme.Subtext,
			TextXAlignment = Enum.TextXAlignment.Left,
			Parent = list,
		})
		item.MouseEnter:Connect(function()
			tween(item, { BackgroundTransparency = 0.4, TextColor3 = Theme.Text }, 0.1)
		end)
		item.MouseLeave:Connect(function()
			tween(item, { BackgroundTransparency = 1, TextColor3 = Theme.Subtext }, 0.1)
		end)
		item.MouseButton1Click:Connect(function()
			control:Set(choice)
			collapse()
		end)
	end

	function control:Get()
		return self.Value
	end

	function control:Set(value)
		if value == self.Value then
			return
		end
		self.Value = value
		currentLabel.Text = tostring(value)
		self.Changed:Fire(value)
		if options.Callback then
			options.Callback(value)
		end
	end

	function control:OnChanged(handler)
		return self.Changed:Connect(handler)
	end

	local header = new("TextButton", {
		Size = UDim2.new(1, 0, 0, 40),
		BackgroundTransparency = 1,
		AutoButtonColor = false,
		Text = "",
		Parent = frame,
	})
	header.MouseButton1Click:Connect(function()
		if expanded then
			collapse()
		else
			expand()
		end
	end)

	register(self, control, options.Name)
	return control
end

function Tab:Keybind(options)
	options = options or {}
	local frame = row(self.Page, 40)

	label({
		Position = UDim2.new(0, 12, 0, 0),
		Size = UDim2.new(1, -120, 1, 0),
		Text = options.Name or "Keybind",
		Parent = frame,
	})

	local keyBox = new("TextButton", {
		Position = UDim2.new(1, -104, 0.5, 0),
		AnchorPoint = Vector2.new(0, 0.5),
		Size = UDim2.fromOffset(92, 24),
		BackgroundColor3 = Theme.SurfaceAlt,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Font = Theme.Font,
		Text = options.Default and options.Default.Name or "None",
		TextSize = 12,
		TextColor3 = Theme.Text,
		Parent = frame,
	})
	corner(keyBox, 6)

	local control = { Value = options.Default, Changed = Signal() }
	local listening = false

	local function assign(keyCode)
		control.Value = keyCode
		keyBox.Text = keyCode and keyCode.Name or "None"
		control.Changed:Fire(keyCode)
		if options.Callback then
			options.Callback(keyCode)
		end
	end

	function control:Get()
		return self.Value and self.Value.Name or nil
	end

	function control:Set(value)
		if type(value) == "string" then
			value = Enum.KeyCode[value]
		end
		if value == self.Value then
			return
		end
		assign(value)
	end

	function control:OnChanged(handler)
		return self.Changed:Connect(handler)
	end

	keyBox.MouseButton1Click:Connect(function()
		listening = true
		keyBox.Text = "press a key"
	end)

	UserInputService.InputBegan:Connect(function(input)
		if not listening then
			return
		end
		if input.UserInputType ~= Enum.UserInputType.Keyboard then
			return
		end
		listening = false
		assign(input.KeyCode)
	end)

	register(self, control, options.Name)
	return control
end

return LightCore
