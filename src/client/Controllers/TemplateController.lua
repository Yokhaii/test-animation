-- Services
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")
local UserInputService = game:GetService("UserInputService")
-- Knit packages
local Packages = ReplicatedStorage.Packages
local Knit = require(Packages.Knit)

-- Player
local player = Players.LocalPlayer

-- Module

-- TemplateController
local TemplateController = Knit.CreateController({
	Name = "TemplateController",
})

--|| Local Functions ||--

--|| Functions ||--

function TemplateController:KnitStart() end

return TemplateController
