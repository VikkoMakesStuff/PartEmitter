--[[
A simple 3D alternative to particle emitters, centered on performance.

Author: Copyright (c) 2026 VikkoMakesStuff, Vikko151
License: MIT License
Github: https://github.com/VikkoMakesStuff/PartEmitter
]]

local PartEmitter = {}

local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")

-- Prevent streaming enabled issues by making sure we have the right descendant count
local DescendantsCount = 14

if RunService:IsClient() and #script:GetDescendants() < DescendantsCount then
	repeat
		script.DescendantAdded:Wait()
	until #script:GetDescendants() >= DescendantsCount
end

local PropScan = require("@self/Libraries/PropScan")
local ClassData = require("@self/Libraries/ClassData")
local PartEmitterProperties: ClassData.PartEmitterProperties = ClassData

local Signal = require("@self/Libraries/Signal")

local Events = script.Events

PartEmitter.EmitEvent = Signal.new()
PartEmitter.OnceEvent = Signal.new()
PartEmitter.ClearEvent = Signal.new()
PartEmitter.HandleEmitterEvent = Signal.new()
PartEmitter.DestroyEvent = Signal.new()

local ReplicationEmitEvent = Events:WaitForChild("Emit")
local ReplicationOnceEvent = Events:WaitForChild("Once")
local ReplicationHandleEmitterEvent = Events:WaitForChild("HandleEmitter")
local ReplicationClearEvent = Events:WaitForChild("Clear")

local PreviousPartEmitters = {}
PartEmitter.PartEmitters = setmetatable( {}, {__mode = "v"} )

RunService:BindToSimulation(function()
	for GUID, Data in PreviousPartEmitters do
		if PartEmitter.PartEmitters[GUID] == nil then
			Data:Destroy()
		end
	end

	PreviousPartEmitters = table.clone(PartEmitter.PartEmitters)
end, Enum.StepFrequency.Hz1)

if RunService:IsClient() then
	ReplicationEmitEvent.OnClientEvent:Connect(function(GUID, Amount, Position)
		PartEmitter.EmitEvent:Fire(GUID, Amount, Position)
	end)
	
	ReplicationOnceEvent.OnClientEvent:Connect(function(Amount, Position, Properties, Order)
		if Properties and Order then

			local FormerProperties = Properties

			Properties = {}

			for i = 1, Amount do

				local CurrentProperties = {}

				Properties[i] = CurrentProperties

				for Index, Name in Order do

					local Value = FormerProperties[Index][i]

					if type(Value) ~= "table" or not Value.None then
						CurrentProperties[Name] = Value
					end
				end
			end
		end
		
		PartEmitter.OnceEvent:Fire(Amount, Position, Properties)
	end)
	
	ReplicationHandleEmitterEvent.OnClientEvent:Connect(function(GUID, Properties)
		PartEmitter.HandleEmitterEvent:Fire(GUID, Properties, true)
	end)
	
	ReplicationClearEvent.OnClientEvent:Connect(function(GUID)
		PartEmitter.ClearEvent:Fire(GUID)
	end)
else
	PartEmitter.EmitEvent:Connect(function(GUID, Amount, Position, Properties, Order)
		ReplicationEmitEvent:FireAllClients(GUID, Amount, Position)
	end)
	
	PartEmitter.OnceEvent:Connect(function(Amount, Position, Properties, Order)
		ReplicationOnceEvent:FireAllClients(Amount, Position, Properties, Order)
	end)
	
	PartEmitter.HandleEmitterEvent:Connect(function(GUID, Properties)
		ReplicationHandleEmitterEvent:FireAllClients(GUID, Properties)
	end)
	
	PartEmitter.ClearEvent:Connect(function(GUID)
		ReplicationClearEvent:FireAllClients(GUID)
	end)
	
	PartEmitter.DestroyEvent:Connect(function(GUID)
		ReplicationHandleEmitterEvent:FireAllClients(GUID, false)
	end)
	
	Players.PlayerAdded:Connect(function(Player)
		for GUID, EmitterData in PartEmitter.PartEmitters do
			ReplicationHandleEmitterEvent:FireClient( Player, GUID, EmitterData:GetCustomProperties() )
		end
	end)
end

local None = setmetatable( { None = true }, {} )
getmetatable(None).__tostring = function()
	return "Symbol(None)"
end
getmetatable(None).__eq = function(Table, Value)
	return Value == nil
end

local PartEmitterClass = {}

function PartEmitter.new(Instance, Properties, GUID)
	local BaseTable = {}
	
	if not GUID then
		GUID = HttpService:GenerateGUID(false)
	end
	
	BaseTable.Properties = {}
	BaseTable.ScheduledForReplication = {}
	BaseTable.Identifier = GUID
	BaseTable.ClassName = "PartEmitter"
	
	local PartEmitterObject: ClassData.PartEmitterProperties = setmetatable(BaseTable, PartEmitterClass)
	
	if Properties then
		if typeof(Properties) == "Instance" then
			PartEmitter.HandleEmitterEvent:Fire(GUID, Properties)
			
			local PropertiesTable = BaseTable.Properties
			
			for Name, Value in require(Properties :: ModuleScript) do
				PropertiesTable[Name] = Value
			end
		else
			for Name, Value in Properties do
				PartEmitterObject:SetProperty(Name, Value)
			end
		end
	end
	
	PartEmitterObject:SetProperty("Part", Instance)
	
	PartEmitter.PartEmitters[GUID] = PartEmitterObject
	
	return PartEmitterObject
end

function PartEmitter.fromParticleEmitter(Instance, ParticleEmitter, Modifiers): ClassData.PartEmitterProperties
	local CustomProperties = PropScan.GetCustomPropertiesOfObject(ParticleEmitter)
	
	for Name, Value in Modifiers do
		CustomProperties[Name] = Value
	end
	
	return PartEmitter.new(Instance, CustomProperties)
end

function PartEmitter.once(Amount, Position, Properties, Modifiers)
	local FinalProperties = {}
	local Order
	
	if Properties then
		if type(Properties) == "table" then
			if Properties.ClassName == "PartEmitter" then
				FinalProperties = Properties:GetCustomProperties()
			else
				FinalProperties = Properties
			end
			
			if Modifiers then
				for Name, Value in Modifiers do
					FinalProperties[Name] = Value
				end
			end
		elseif type(Properties) == "function" then
			if RunService:IsServer() then
				Order = {}

				local FlippedOrder = {}

				for i = 1, Amount do

					local Data = Properties(i)

					for Name, Value in Data do

						if PartEmitterProperties[Name] == Value then
							continue
						end

						local TableIndex = FlippedOrder[Name]

						if not TableIndex then

							table.insert(Order, Name)

							TableIndex = #Order

							FinalProperties[Name] = table.create(Amount)

							FlippedOrder[Name] = TableIndex
						end

						local TableToUse = FinalProperties[TableIndex]
						
						if not TableToUse then
							FinalProperties[TableIndex] = {}
							
							TableToUse = FinalProperties[TableIndex]
						end

						TableToUse[i] = Value
					end
				end

				-- You can reuse tables, which allows better compression
				-- This is why I use one to fill blanks, as this reduces the bandwidth needed for replication
				for _, Property in FinalProperties do

					for i = 1, Amount do

						if Property[i] == nil then
							Property[i] = None
						end
					end
				end
			else
				for i = 1, Amount do
					FinalProperties[i] = Properties(i)

					for Name, Value in FinalProperties[i] do
						if PartEmitterProperties[Name] == Value then
							FinalProperties[i][Name] = nil
						end
					end
				end
			end
		elseif typeof(Properties) == "Instance" then
			FinalProperties = PropScan.GetCustomPropertiesOfObject(Properties)
			
			for Name, Value in Modifiers do
				FinalProperties[Name] = Value
			end
		end
	end
	
	PartEmitter.OnceEvent:Fire(Amount, Position, FinalProperties, Order)
end

PartEmitter.Once = PartEmitter.once

function PartEmitterClass:Emit(Amount, Position)
	PartEmitter.EmitEvent:Fire(self.Identifier, Amount, Position)
end

function PartEmitterClass:GetCustomProperties()
	return self.Properties
end

local SpecialPropertyBehaviours = {
	Size = function(self, Value)
		if RunService:IsClient() then
			local Keypoints = {}
			
			if typeof(Value) == "NumberSequence" then
				local Part = self.Part
				
				local PartSize = Part.Size
				
				for Index, Data in Value.Keypoints do
					table.insert(Keypoints, {
						Time = Data.Time,
						Value = PartSize * Data.Value,
						Envelope = Data.Envelope ~= 0 and PartSize * Data.Envelope or nil
					})
				end
			elseif typeof(Value) == "Vector3" then
				Keypoints[1] = {
					Time = 0,
					Value = Value
				}
				
				Keypoints[2] = {
					Time = 1,
					Value = Value
				}
			elseif typeof(Value[1]) == "Vector3" then
				local From, To, Easing = unpack(Value)

				local EasingStyle, EasingDirection

				if Easing then
					local EasingData = Easing:split(".")

					EasingStyle = EasingData[1] and Enum.EasingStyle:FromName( EasingData[1] )
					EasingDirection = EasingData[2] and Enum.EasingDirection:FromName( EasingData[2] )

					assert(EasingStyle and EasingDirection, "[PARTEMITTER]: The given easing settings are incorrect. Make sure to submit your easing style like this: Sine.Out")
					

					for i = 1, 10 do
						local Time = (i - 1) / 9
						
						local Value = From:Lerp( To, TweenService:GetValue(Time, EasingStyle, EasingDirection) )

						table.insert(Keypoints, {
							Time = Time,
							Value = Value
						})
					end
				else
					Keypoints[1] = {
						Time = 0,
						Value = From
					}

					Keypoints[2] = {
						Time = 1,
						Value = To
					}
				end

			elseif Value[1] and Value[1].Time then
				for Index, Keypoint in Value do
					local Time, Value, Envelope = unpack(Keypoint)

					Keypoints[Index] = {
						Time = Time,
						Value = Value,
						Envelope = Envelope
					}
				end
			else
				Keypoints = Value
			end
			
			return Keypoints
		else
			return Value
		end
	end,
	Rotation = function(self, Value)
		if typeof(Value) == "CFrame" then
			local RX, RY, RZ = Value:ToEulerAnglesXYZ()
			
			return {
				NumberRange.new( math.deg(RX) ),
				NumberRange.new( math.deg(RY) ),
				NumberRange.new( math.deg(RZ) )
			}
		elseif typeof(Value) == "NumberRange" then
			return {
				NumberRange.new(0),
				NumberRange.new(0),
				Value,
			}
		else
			return Value
		end
	end,
	Transparency = function(self, Value)
	--	print(RunService:IsClient(), type(Value) == "table")
		
		if RunService:IsClient() and type(Value) == "table" then
			local Keypoints = {}
			
			local From, To, Easing = unpack(Value)

			local EasingStyle, EasingDirection

			if Easing then
				local EasingData = Easing:split(".")

				EasingStyle = EasingData[1] and Enum.EasingStyle:FromName( EasingData[1] )
				EasingDirection = EasingData[2] and Enum.EasingDirection:FromName( EasingData[2] )

				assert(EasingStyle and EasingDirection, "[PARTEMITTER]: The given easing settings are incorrect. Make sure to submit your easing style like this: Sine.Out")

				for i = 1, 10 do
					local Time = (i - 1) / 9

					local Value = math.lerp(From, To, TweenService:GetValue(Time, EasingStyle, EasingDirection) )

					table.insert( Keypoints, NumberSequenceKeypoint.new(Time, Value) )
				end
			else
				Keypoints[1] = NumberSequenceKeypoint(0, From)

				Keypoints[2] = NumberSequenceKeypoint(1, To)
			end
			
			return NumberSequence.new(Keypoints)
		end
		
		return Value
	end,
	RotSpeed = function(self, Value)
		if typeof(Value) == "CFrame" then
			local RX, RY, RZ = Value:ToEulerAnglesXYZ()

			return {
				NumberRange.new( math.deg(RX) ),
				NumberRange.new( math.deg(RY) ),
				NumberRange.new( math.deg(RZ) )
			}
		elseif typeof(Value) == "NumberRange" then
			return {
				NumberRange.new(0),
				NumberRange.new(0),
				Value,
			}
		else
			return Value
		end
	end,
	VelocitySpread = function(self, Value)
		warn("[PARTEMITTER]: VelocitySpread is deprecated. Please use SpreadAngle in new work.")
		
		self.SpreadAngle = Vector2.new(-Value, Value)
		
		return nil
	end,
	LightEmission = function(self, Value)
		warn("[PARTEMITTER]: LightEmission is not supported by PartEmitter, but it will still be set for compatibility purposes.")

		return Value
	end,
	LightInfluence = function(self, Value)
		warn("[PARTEMITTER]: LightInfluence is not supported by PartEmitter, but it will still be set for compatibility purposes.")

		return Value
	end,
	Texture = function(self, Value)
		warn("[PARTEMITTER]: Texture is not supported by PartEmitter, but it will still be set for compatibility purposes.")
		
		return Value
	end,
	TextureContent = function(self, Value)
		warn("[PARTEMITTER]: TextureContent is not supported by PartEmitter, but it will still be set for compatibility purposes.")

		return Value
	end,
}

function PartEmitterClass:InterpretProperty(Name, Value)
	if SpecialPropertyBehaviours[Name] then
		Value = SpecialPropertyBehaviours[Name](self, Value)
	end
	
	return Value
end

function PartEmitterClass:SetProperty(Name, Value)
	if self.Properties[Name] == Value then
		return
	end
	
	Value = self:InterpretProperty(Name, Value)
	
	if type(Value) == "table" and Value.None then
		Value = nil
	elseif type(Value) == "number" 
		and ( typeof(ClassData[Name]) == "NumberSequence" or typeof(ClassData[Name]) == "NumberRange" ) then
		
		if typeof(ClassData[Name]) == "NumberSequence" then
			Value = NumberSequence.new(Value)
		else
			Value = NumberRange.new(Value)
		end
	end

	self.Properties[Name] = Value
	
	self.ScheduledForReplication[Name] = Value == nil and None or Value
	
	if not self.Replicate then
		
		self.Replicate = task.defer(function()
			
			PartEmitter.HandleEmitterEvent:Fire(self.Identifier, self.ScheduledForReplication)
			
			self.ScheduledForReplication = {}
			
			self.Replicate = nil
		end)
	end
end

function PartEmitterClass:Destroy()
	PartEmitter.PartEmitters[self.Identifier] = nil
	
	PartEmitter.DestroyEvent:Fire(self.Identifier)
end

PartEmitterClass.__index = function(Object, Index)
	if Object.Properties[Index] ~= nil then
		return Object.Properties[Index]
	elseif PartEmitterProperties[Index] ~= nil then
		return PartEmitterProperties[Index]
	else
		return PartEmitterClass[Index]
	end
end

PartEmitterClass.__newindex = function(Object, Index, Value)
	if PartEmitterProperties[Index] then
		Object:SetProperty(Index, Value)
	else
		rawset(Object, Index, Value)
	end
end


return PartEmitter
