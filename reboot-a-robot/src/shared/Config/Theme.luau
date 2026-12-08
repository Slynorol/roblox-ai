--!strict
--[[
	Theme
	The UI palette and type scale: soft dark navy and metal panels, a cyan
	accent and warm amber highlights. States never rely on colour alone; every
	state change also changes a label or icon.
]]

local Theme = {}

Theme.Color = {
	Backdrop = Color3.fromRGB(10, 14, 24),
	Panel = Color3.fromRGB(22, 29, 44),
	PanelHigh = Color3.fromRGB(33, 42, 62),
	PanelLow = Color3.fromRGB(15, 20, 32),
	Metal = Color3.fromRGB(88, 100, 124),
	Stroke = Color3.fromRGB(62, 76, 104),
	StrokeSoft = Color3.fromRGB(42, 52, 74),
	Text = Color3.fromRGB(236, 241, 250),
	TextMuted = Color3.fromRGB(152, 166, 190),
	TextDim = Color3.fromRGB(104, 118, 142),
	Cyan = Color3.fromRGB(64, 214, 236),
	CyanDeep = Color3.fromRGB(24, 136, 166),
	Amber = Color3.fromRGB(255, 186, 74),
	AmberDeep = Color3.fromRGB(198, 120, 26),
	Green = Color3.fromRGB(104, 222, 142),
	Red = Color3.fromRGB(238, 98, 98),
	Violet = Color3.fromRGB(172, 142, 255),
	Credits = Color3.fromRGB(255, 196, 84),
	Components = Color3.fromRGB(140, 200, 255),
	Research = Color3.fromRGB(178, 152, 255),
}

Theme.Font = {
	Display = Enum.Font.GothamBlack,
	Heading = Enum.Font.GothamBold,
	Body = Enum.Font.GothamMedium,
}

Theme.Text = { Title = 26, Heading = 19, Body = 15, Small = 13, Number = 20 }

Theme.Radius = UDim.new(0, 12)
Theme.RadiusSmall = UDim.new(0, 8)
Theme.TouchTarget = 44

Theme.Tween = {
	Fast = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
	Normal = TweenInfo.new(0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
	Pop = TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
	Slow = TweenInfo.new(0.5, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
}

return Theme
