-- My discord: firstvortexx, my roblox username: Will1am74

-- This script handles the logic for all placed blenders and tables.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Collectables = require(game.ServerScriptService.Services.Collectables)
local DataService = require(game.ServerScriptService.PlayerData.DataService)

local UpdateToolValue = ReplicatedStorage.Remotes:WaitForChild("UpdateToolValue")

local NPCModule = require(game.ServerScriptService.Npc.NPCModule)

-- Function to collect a blend from a blender
local function CollectBlend(player, Blender)
	local Data = DataService.Get(player)
	if not Data then return end
	
	local BlenderData = Data.PlacedBlenders[Blender.Name]
	if not BlenderData then return end
	
	if not BlenderData.Blending then return end
	
	for i, value in pairs(BlenderData.Blending) do
		
		local Tool = ReplicatedStorage.Assets.ProductTools:FindFirstChild(value.Product)
		if not Tool then print("Could'nt find tool") return end
		
		if player.Character:FindFirstChild(Tool.Name) or player.Backpack:FindFirstChild(Tool.Name) then 
			local Tool = player.Character:FindFirstChild(Tool.Name) or player.Backpack:FindFirstChild(Tool.Name)
	
			Tool:SetAttribute("Amount", Tool:GetAttribute("Amount") + 1)	
		else
			local ToolClone = Tool:Clone() 
			ToolClone.Parent = player.Backpack
		
			ToolClone:SetAttribute("Amount", 1)
		end
		
		Data.InventoryProducts[value.Product] += 1
		
		BlenderData.IsBlending = false
		
		for i, value in pairs(BlenderData.Blending) do
			BlenderData.Blending[i] = nil
		end
		
		local Plot = workspace.Plots:FindFirstChild(player:FindFirstChild("PlotNumber").Value)
		local Built = Plot:FindFirstChild("Built")
		local BlenderModel = Built:FindFirstChild("Blenders"):FindFirstChild(Blender.Name)
		
		BlenderModel.PrimaryPart.HingeConstraint.TargetAngle = 90 --Open
		BlenderModel.IsBlending.Value = false
		BlenderModel.PrimaryPart:FindFirstChild("BillboardGui").Enabled = false
		
		BlenderModel.PrimaryPart:FindFirstChild("CollectPrompt").Enabled = false
		
	end
	
	Blender:SetAttribute("HasBlend", false)
	
end

--Function to start blending an item
local function BlendItem(player, Item, Blender)
	local Data = DataService.Get(player)
	if not Data then return end
	if not Item then return end
	
	if Data.InventoryBlendables[Item] then
		if Data.InventoryBlendables[Item] <= 0 then
			print("Not enough Items") return 
		end
	end
	local ItemData = Collectables.Blendables[Item]
	if not ItemData then print("Unknown Item") return end
	 
	local Product = Collectables.GetProduct(Item)
	if not Product then print("Error loading Product") return end

	local Tool = player.character:FindFirstChild(Item)
	if not Tool then print("No tool") return end
	
	Tool:SetAttribute("Amount", Tool:GetAttribute("Amount") - 1)
	
	
	Data.PlacedBlenders[Blender.Name].Blending = {
		[Product.Name] = {
			StartTime = os.time(),
			TimeToBlend = Product.TimeToBlend,
			Product = Product.Name
		}
	}
	Data.InventoryBlendables[Item] -= 1
	
	Data.PlacedBlenders[Blender.Name].IsBlending = true
	Blender.IsBlending.Value = true	
	Blender.PrimaryPart.HingeConstraint.TargetAngle = -80
	
	local ProximityPrompt = Blender.PrimaryPart:FindFirstChild("ProximityPrompt")
	
	if ProximityPrompt then
		ProximityPrompt.Enabled = true
		ProximityPrompt.Enabled = false
	else
		print("Couldnt find proximiity prompt")
	end
	Data.PlacedBlenders[Blender.Name].Blending[Product.Name].StartTime = os.time()
	
end

-- Function to place a product on a table
local function PlaceProduct(player, Product, Destination)
	--Check if player has item in data
	local Data = DataService.Get(player)
	if not Data then print("No Data") return end

	if not Data.InventoryProducts[Product.Name] then print("No Product") return end
	if Data.InventoryProducts[Product.Name] <= 0 then print("No Product") return end
	
	if not Destination then print("No Destination") return end
	local Table = Destination.Parent.Parent
	
	local Tool = player.Character:FindFirstChildOfClass("Tool")
	if Tool.Name ~= Product.Name then print("Wrong Tool") return end
	
	Tool:SetAttribute("Amount", Tool:GetAttribute("Amount") - 1)
	
	Data.InventoryProducts[Product.Name] -= 1
	Data.PlacedObjects.Tables[Table.Name].ProductDestinations[Destination.Name].HasProduct = true
	Data.PlacedObjects.Tables[Table.Name].ProductDestinations[Destination.Name].Product = Product.Name
	
	Destination:SetAttribute("Product", Product.Name)
	Destination:SetAttribute("HasProduct", true)
	Destination:FindFirstChildOfClass("ProximityPrompt").Enabled = false
	
	local ProductClone = ReplicatedStorage.Assets.Products:FindFirstChild(Product.Name):Clone()
	ProductClone.Parent = Destination
	ProductClone:PivotTo(Destination.CFrame)

end

-- Function to handle prompt triggers
local function hookPrompt(prompt)
	if not prompt:IsA("ProximityPrompt") then return end
	
	prompt.Triggered:Connect(function(player)
		local Blender = prompt.Parent.Parent
		
		--Placement
		if prompt.Name == "CollectPrompt" then
			CollectBlend(player, Blender)
		end
		
		if prompt.Name == "PlacePrompt" then
			print("Place")
			
			local Tool = player.Character:FindFirstChildOfClass("Tool")
			if not Tool then print("No Tool") return end
			
			local Destination = prompt.Parent
			
			PlaceProduct(player, Tool, Destination)
			return
		end
		
		-- If its not placement then it can only be blending. so it defaults to that function
		if Blender:FindFirstChild("IsBlending") and Blender:FindFirstChild("IsBlending").Value == true then print("Already Blending") return end
		if not player.Character:FindFirstChildOfClass("Tool") then print("No Tool") return end
		
		BlendItem(player, player.Character:FindFirstChildOfClass("Tool").Name, Blender)
	end)
end

-- This searches for all the proximityprompts and connects them to their respective functions
for _, obj in ipairs(workspace.Plots:GetDescendants()) do
	if obj:IsA("ProximityPrompt") then
		hookPrompt(obj)
	end
end

-- hook future prompts
workspace.Plots.DescendantAdded:Connect(function(obj)
	if obj:IsA("ProximityPrompt") then
		hookPrompt(obj)
	end
end)

-- Handles Placing Blenders
local function PlaceBlender(player, Blender, Pivot)

	local Data = DataService.Get(player)
	if not Data then return end
	
	local Tool = player.Character:FindFirstChildOfClass("Tool")
	if not Tool then print("No Tool") return end

	if Data.InventoryBlenders[Blender] <= 0 then return end
	
	local RayOrigin = Vector3.new(Pivot.Position.X, Pivot.Position.Y, Pivot.Position.Z)
	local result = workspace:Raycast(
		RayOrigin,
		Vector3.new(0, -5, 0)
	)
	
	local PlotNumber = player:FindFirstChild("PlotNumber").Value
	local BlendersFolder = workspace.Plots:FindFirstChild(PlotNumber):FindFirstChild("Built"):FindFirstChild("Blenders")
	
	if not result then print("Not Placeable") return end
	if result.Instance ~= workspace:FindFirstChild("Plots"):FindFirstChild(PlotNumber):FindFirstChild("PlacePart") then print("Not Placeable") return end

	local BlenderClone = ReplicatedStorage.Assets.Blenders:FindFirstChild(Blender):Clone()
	BlenderClone.Parent = BlendersFolder
	local PrimaryPart = BlenderClone.PrimaryPart
	local PlacePart = workspace.Plots:FindFirstChild(PlotNumber):FindFirstChild("PlacePart")
	local position = Vector3.new()
	BlenderClone:PivotTo(Pivot)
	
	local hitbox = BlenderClone:FindFirstChild("Hitbox")
	if not hitbox then
		warn("No hitbox found")
		BlenderClone:Destroy()
		return
	end

	local overlapParams = OverlapParams.new()
	overlapParams.FilterType = Enum.RaycastFilterType.Exclude
	overlapParams.FilterDescendantsInstances = {
		BlenderClone,
		workspace.Map.Baseplate,
		workspace.Plots:FindFirstChild(PlotNumber).PlacePart
	}

	local touchingParts = workspace:GetPartsInPart(hitbox, overlapParams)

	if #touchingParts > 0 then
		print("Cannot place here")

		-- If this is the actual placement function:
		BlenderClone:Destroy()
		return false
	end
	
	Data.InventoryBlenders[Blender] -= 1
	
	local _, y, _ = BlenderClone:GetPivot():ToOrientation()
	
	local Id = 1
	for i, Blender in pairs(BlendersFolder:GetChildren()) do
		Id += 1
	end
	BlenderClone.Name = (Blender .. Id)
	Data.PlacedBlenders[Blender .. Id] = {
		Name = Blender .. Id,
		Model = "TestBlender",
		Owner = player.UserId,
		IsBlending = false,
		Blending = {},
		RelativePosition = {
			X = BlenderClone.PrimaryPart.Position.X - PlacePart.Position.X,
			Y = BlenderClone.PrimaryPart.Position.Y - PlacePart.Position.Y,
			Z = BlenderClone.PrimaryPart.Position.Z - PlacePart.Position.Z,
		},
		RotationY = math.deg(y)
	}
	return true
end

-- Handles placing other objects such as tables
local function PlaceObject(player, Object, Pivot)
	local Data = DataService.Get(player)
	if not Data then return end

	local Tool = player.Character:FindFirstChildOfClass("Tool")
	if not Tool then print("No Tool") return end

	local Class = Tool:GetAttribute("Class")
	print(Class)
	if not Class then print("Unknown class") return end
	
	if Data.InventoryObjects[Object] <= 0 then print("Not enough Items") return end

	local RayOrigin = Vector3.new(Pivot.Position.X, Pivot.Position.Y, Pivot.Position.Z)
	local result = workspace:Raycast(
		RayOrigin,
		Vector3.new(0, -5, 0)
	)

	local PlotNumber = player:FindFirstChild("PlotNumber").Value
	local ObjectsFolder = workspace.Plots:FindFirstChild(PlotNumber):FindFirstChild("Built"):FindFirstChild("Objects")

	if not result then print("Not Placeable") return end
	if result.Instance ~= workspace:FindFirstChild("Plots"):FindFirstChild(PlotNumber):FindFirstChild("PlacePart") then print("Not Placeable") return end

	local ObjectClone = ReplicatedStorage.Assets.Objects.Tables:FindFirstChild(Object)
	if ObjectClone then 
		ObjectClone = ObjectClone:Clone()
	else
		print("Did not find object in replicated storage")
	end
	
	if Class then
		ObjectClone.Parent = ObjectsFolder:FindFirstChild(Class .. "s")
	end
	local PrimaryPart = ObjectClone.PrimaryPart
	local PlacePart = workspace.Plots:FindFirstChild(PlotNumber):FindFirstChild("PlacePart")
	local position = Vector3.new()
	ObjectClone:PivotTo(Pivot)

	local hitbox = ObjectClone:FindFirstChild("Hitbox")
	if not hitbox then
		warn("No hitbox found")
		ObjectClone:Destroy()
		return
	end

	local overlapParams = OverlapParams.new()
	overlapParams.FilterType = Enum.RaycastFilterType.Exclude
	overlapParams.FilterDescendantsInstances = {
		ObjectClone,
		workspace.Map.Baseplate,
		workspace.Plots:FindFirstChild(PlotNumber).PlacePart
	}

	local touchingParts = workspace:GetPartsInPart(hitbox, overlapParams)

	if #touchingParts > 0 then
		print("Cannot place here")

		-- If this is the actual placement function:
		ObjectClone:Destroy()
		return false
	end

	Data.InventoryObjects[Object] -= 1

	local _, y, _ = ObjectClone:GetPivot():ToOrientation()

	local Id = 1
	
	print(Class)
	
	if Class == "Table" then
		
		local ProductDestinations = {}

		for _, destinationName in ipairs(Collectables.Objects.Tables[Object].Destinations) do
			ProductDestinations[destinationName] = {
				HasProduct = false,
				Product = "",
				HasNPC = false,
			}
		end
		
		for i, Object in pairs(ObjectsFolder.Tables:GetChildren()) do
			Id += 1
		end
		
		Data.PlacedObjects.Tables[Object .. Id] = {
			Name = Object .. Id,
			Model = Object,
			Owner = player.UserId,
			ProductDestinations = ProductDestinations,
			RelativePosition = {
				X = ObjectClone.PrimaryPart.Position.X - PlacePart.Position.X,
				Y = ObjectClone.PrimaryPart.Position.Y - PlacePart.Position.Y,
				Z = ObjectClone.PrimaryPart.Position.Z - PlacePart.Position.Z,
			},
			RotationY = math.deg(y)
		}
		
	end
	
	ObjectClone.Name = (Object .. Id)

	return true
end

ReplicatedStorage.Remotes.PlaceObject.OnServerInvoke = PlaceObject
ReplicatedStorage.Remotes.PlaceBlender.OnServerInvoke = PlaceBlender

-- I have separate functions for placing blenders and objects, which is unfortunately required for my game, otherwise i would only have 1 function.
