local RunService = game:GetService("RunService")

local PartEmitterModule = require(script.Parent)
local CommonMethods = require(script.CommonMethods)
local Libraries = script.Parent.Libraries

local ClassData = require(Libraries.ClassData)

local ObjectCache = require(Libraries.ObjectCache)
local HandleDestruction = require("@self/DestructionHandler")

local CurrentRandom = Random.new()
local FarAway = CFrame.new(2^24, 2^24, 2^24)

local DummyPartEmitter = PartEmitterModule.new( Instance.new("Part"), {} )

local Events = {
	Emit = PartEmitterModule.EmitEvent,
	Changed = PartEmitterModule.HandleEmitterEvent,
	Clear = PartEmitterModule.ClearEvent,
	Once = PartEmitterModule.OnceEvent,
}

-- How likely will the property be updated less often
-- This depends on:
-- - The effect's size
-- - The graphics level
-- - The effect's distance

-- Missing items will never update
-- Items set to 0 will always update, with some exceptions
local LossMultipliers = {
	Color = 9,
	Orientation = 1,
	Size = 4,
	Transparency = 7,
	Velocity = 1,
}

local GraphicsOptimisations = {
	{
		Loss = 2,
		StressAt = 75,
		MinPixelSurface = 16
	},

	{
		Loss = 1.5,
		StressAt = 150,
		MinPixelSurface = 4
	},

	{
		Loss = 1,
		StressAt = 250,
		MinPixelSurface = 1
	},
}

local GraphicsLoss = {
	2,
	1.5,
	1,
}

-- The range is calculated via range - max size
-- This also comes with an apparent diametre check to avoid rendering small effects
local MaxRanges = {
	500,
	1600,
	1600,
	1600,
	1600,
	1600,
	3000,
	5600,
	35000,
	100000,
}

local PartEmitters = PartEmitterModule.PartEmitters
local Emitting = {}

local AmountOfEffects = 0

local EffectsData = {}

local InstancePools = table.create(10)
local PoolsToRemove = {}

local GraphicsLevel
local MaxRange

local CurrentStressThreshold = 0
local DeviceLossMultiplier = 1
local MinPixelSurface = 1

local StressAmount = 0

local TargetDeltaTime = 1 / 240
local CurrentFramerate = 60

local ConsecutiveDeltaTimes = 0

local CurrentUserSettings = UserSettings().GameSettings

local function UpdateGraphicsOptimisations()
	GraphicsLevel = CurrentUserSettings.SavedQualityLevel.Value

	if GraphicsLevel == 0 then
		GraphicsLevel = 5
	end

	local GraphicsOptimisation = 1

	if GraphicsLevel >= 8 then
		GraphicsOptimisation = 3
	elseif GraphicsLevel >= 4 then
		GraphicsOptimisation = 2
	end

	local GraphicsOptimisationData = GraphicsOptimisations[GraphicsOptimisation]

	MaxRange = MaxRanges[GraphicsLevel]

	CurrentStressThreshold = GraphicsOptimisationData.StressAt
	DeviceLossMultiplier =  GraphicsOptimisationData.Loss
	MinPixelSurface = GraphicsOptimisationData.MinPixelSurface
end

task.defer(UpdateGraphicsOptimisations)

CurrentUserSettings:GetPropertyChangedSignal("SavedQualityLevel"):Connect(UpdateGraphicsOptimisations)

local Camera = workspace.CurrentCamera
local CameraCFrame = Camera.CFrame
local RadianPerPixel = 0

local EffectsFolder = Camera:FindFirstChild("PartEmitterEffects") or Instance.new("Folder")
EffectsFolder.Name = "PartEmitterEffects"
EffectsFolder.Parent = Camera

local function UpdateRadianPerPixel()
	local DiagonalSize = math.sqrt( Camera.ViewportSize.X ^ 2 + Camera.ViewportSize.Y ^ 2 )

	RadianPerPixel = math.rad(Camera.DiagonalFieldOfView) / DiagonalSize
end

UpdateRadianPerPixel()

Camera:GetPropertyChangedSignal("DiagonalFieldOfView"):Connect(UpdateRadianPerPixel)
Camera:GetPropertyChangedSignal("ViewportSize"):Connect(UpdateRadianPerPixel)

local CFrameFunctions = {
	FacingCamera = function(self, Data, Value, Time)
		local Rotation = CFrame.new():Lerp(self.RotSpeed, Time) * self.Rotation
		
		return CFrame.lookAlong( vector.zero, CameraCFrame.ZVector ) * Rotation
	end,

	FacingCameraWorldUp = function(self, Data, Value, Time)
		local Rotation = CFrame.new():Lerp(self.RotSpeed, Time) * self.Rotation

		local FacingCameraCFrame = CFrame.lookAlong( CFrame.new(), CameraCFrame.ZVector )
		local RX, RY, RZ = FacingCameraCFrame:ToEulerAnglesXYZ()

		return CFrame.fromEulerAnglesXYZ(RX, 0, RZ) * Rotation
	end,

	VelocityParallel = function(self, Data, Value, Time)
		local Rotation = CFrame.new():Lerp(self.RotSpeed, Time) * self.Rotation

		return CFrame.lookAlong( vector.zero, Data.Velocity:Get(Data, Value, Time).Unit ) * Rotation
	end,

	VelocityPerpendicular = function(self, Data, Value, Time)
		local Rotation = CFrame.new():Lerp(self.RotSpeed, Time) * self.Rotation

		return CFrame.lookAlong( vector.zero, Data.Velocity:Get(Data, Value, Time).Unit ) 
			* CFrame.fromEulerAnglesXYZ( math.pi / 2, 0, 0 )
			* Rotation
	end,

	Random = function(self, Data, Value, Time)
		return CFrame.lookAlong( vector.zero, CurrentRandom:NextUnitVector() )
	end,
	
	None = function(self, Data, Value, Time)
		return self.Orientation
	end,
}

local PropertiesPreHandler = {
	Color = CommonMethods.PreHandlers.Sequence,
	Orientation = function(Data, Property, Value)
		local EnumToName = {
			[Enum.ParticleOrientation.FacingCamera] = "FacingCamera",
			[Enum.ParticleOrientation.FacingCameraWorldUp] = "FacingCameraWorldUp",
			[Enum.ParticleOrientation.VelocityParallel] = "VelocityParallel",
			[Enum.ParticleOrientation.VelocityPerpendicular] = "VelocityPerpendicular",
		}

		local FunctionName = EnumToName[Value] or Value

		if FunctionName ~= "None" and CFrameFunctions[FunctionName] then
			return {
				Rotation = CommonMethods.RandomizeAnglesFromRange(Data, Property, Data.Emitter.Rotation),
				RotSpeed = CommonMethods.RandomizeAnglesFromRange(Data, Property, Data.Emitter.RotSpeed),
				Get = CFrameFunctions[FunctionName],
			}
		elseif FunctionName == "None" then
			return {
				Orientation = Data.EmitAt - Data.EmitAt.Position,
				Get = CFrameFunctions.None,
			}
		else
			error("[PARTEMITTER]: There is no orientation mode dubbed " .. FunctionName .. ".")
		end
	end,
	Size = CommonMethods.PreHandlers.Sequence,
	Transparency = CommonMethods.PreHandlers.Sequence,

	Velocity = function(Data, Property, Value)
		local Emitter = Data.Emitter
		local EmitterCFrame = Data.EmitAt

		local EmissionDirection = Emitter.EmissionDirection

		local SpreadAngle = Emitter.SpreadAngle
		local Speed = CommonMethods.PreHandlers.NumberRange(Data, Property, Emitter.Speed)

		local Angle = CommonMethods.RandomizeAnglesFromVector2(Data, Property, SpreadAngle)

		local Drag = Emitter.Drag
		local Acceleration = Emitter.Acceleration

		if Drag	== 0 then
			Drag = nil
		end

		local Result

		if typeof(EmissionDirection) == "EnumItem" then

			local Rotation = CFrame.lookAlong(
				vector.zero, 
				Vector3.FromNormalId(EmissionDirection)
			)

			local VelocityCFrame = EmitterCFrame * Rotation * Angle

			Result = {
				Velocity = VelocityCFrame.LookVector * Speed,
				Acceleration = Acceleration,
				UseWind = Emitter.WindAffectsDrag and workspace.GlobalWind,
				Drag = Drag,
				Get = CommonMethods.HandleProperty.HandleVelocity,
			}
		elseif typeof(EmissionDirection) == "Instance" then
			Result = {
				Object = EmissionDirection,
				Speed = Speed,
				UseWind = Emitter.WindAffectsDrag and workspace.GlobalWind,
				Drag = Drag,
				Get = CommonMethods.HandleProperty.LookAtPart,
			}
		else
			Result = {
				Velocity = EmissionDirection.Unit * Speed,
				Acceleration = Acceleration,
				UseWind = Emitter.WindAffectsDrag and workspace.GlobalWind,
				Drag = Drag,
				Get = CommonMethods.HandleProperty.HandleVelocity,
			}
		end

		local Parent = Data.Emitter.Parent
		local VelocityInheritance = Data.Emitter.VelocityInheritance

		if Parent and VelocityInheritance ~= 0 then
			Result.Velocity += Parent.AssemblyLinearVelocity * VelocityInheritance
		end

		return Result
	end,
}

local Updated = {
	Color = 0,
	Transparency = 0,
	Size = 0,
	Velocity = 0,
	Orientation = 0
}

local UpdateCycles = {
	Color = 0,
	Transparency = 0,
	Size = 0,
	Velocity = 0,
	Orientation = 0
}

local function MakeEffect(Emitter, Position)
	local Distance = vector.magnitude(CameraCFrame.Position - Position.Position)
	
	-- If any part isn't visible beyond this range, no need to bother checking
	if Distance >= MaxRange + 2048 then
		return
	end
	
	local LockedToPart = Emitter.LockedToPart

	local NewPosition = Emitter.Parent and LockedToPart and Position:ToObjectSpace(Emitter.Parent.CFrame) or Position

	local NewData = {
		Emitter = Emitter,
		EmitAt = NewPosition,
		LockedToPart = LockedToPart,
		Position = NewPosition.Position,
		TimeScale = Emitter.TimeScale,
		UpdateCycles = table.clone(UpdateCycles),
		BeganAt = time(),
		LastUpdate = time(),
	}

	local InitialProperties = {}

	local Lifetime = CommonMethods.PreHandlers.NumberRange( NewData, nil, Emitter.Lifetime )

	NewData.Lifetime = Lifetime / Emitter.TimeScale

	for Name, Method in PropertiesPreHandler do
		local DataValue, InitialValue = Method(NewData, Name, Emitter[Name])

		if DataValue then
			NewData[Name] = DataValue
		end

		if InitialValue then
			InitialProperties[Name] = InitialValue
		end
	end

	local MaxSize = NewData.Size
	local MaxAxis = 0

	if type(MaxSize) == "table" then
		local SequenceData = MaxSize.SequenceData

		MaxSize = vector.zero

		for _, Data in SequenceData do
			local FirstMax = vector.abs( Data[1] )
			local SecondMax = vector.abs( Data[3] )

			if vector.magnitude(FirstMax) > vector.magnitude(MaxSize) then
				MaxSize = FirstMax

				MaxAxis = math.max(MaxSize.X, MaxSize.Y, MaxSize.Z)
			end

			if vector.magnitude(SecondMax) > vector.magnitude(MaxSize) then
				MaxSize = SecondMax

				MaxAxis = math.max(MaxSize.X, MaxSize.Y, MaxSize.Z)
			end
		end
	else
		MaxAxis = math.max(MaxSize.X, MaxSize.Y, MaxSize.Z)

		NewData.Size = nil
	end

	-- Make sure Roblox will render the part
	if Distance >= MaxRange + MaxAxis then
		return
	end

	-- This is approximate by the way
	local ApparentDiameter = vector.magnitude(MaxSize) / Distance

	-- Calculate the surface of the sphere determined by the object's size
	local PixelVolume = (ApparentDiameter / RadianPerPixel / 2) ^ 2 * math.pi

	if PixelVolume < MinPixelSurface then
		return
	end

	local FinalFactor = ( ( Distance / vector.magnitude(MaxSize) ) / 20 ) * DeviceLossMultiplier

	local PartEffect = InstancePools[Emitter.Part] and InstancePools[Emitter.Part]:GetPart()

	if not PartEffect then
		local NewPool = ObjectCache.new( Emitter.Part, Emitter.Lifetime.Max * (Emitter.Enabled and Emitter.Rate or 25), EffectsFolder )

		InstancePools[Emitter.Part] = NewPool

		PartEffect = InstancePools[Emitter.Part]:GetPart()
	end

	for Name, Value in InitialProperties do
		PartEffect[Name] = Value
	end

	NewData.Part = PartEffect
	
	AmountOfEffects += 1
	
	NewData.UpdateFactor = FinalFactor

	NewData.Skip = CurrentRandom:NextNumber()

	table.insert(EffectsData, NewData)
end

local function HandleScriptDestruction()
	for Index, Pool in InstancePools do
		Pool:Destroy(true)
		InstancePools[Index] = nil
	end
end

local ShapeBehaviours = {
	Box = function(Emitter, Amount, PartCFrame, PartSize)
		local InOut = Emitter.ShapeInOut
		local Style = Emitter.ShapeStyle

		local AvailableVolume = PartSize / 2
		local EmissionCenter = PartCFrame

		if Style == Enum.ParticleEmitterShapeStyle.Surface then
			local EmissionDirection = typeof(Emitter.EmissionDirection) == "EnumItem" and Emitter.EmissionDirection or Enum.NormalId.Top

			local DirectionVector = Vector3.FromNormalId(EmissionDirection)
			local InverseDirection = vector.one - DirectionVector

			AvailableVolume *= InverseDirection
			EmissionCenter *= CFrame.new( DirectionVector * PartSize / 2 )
		end

		if InOut ~= Enum.ParticleEmitterShapeInOut.Outward then

			if InOut ~= Enum.ParticleEmitterShapeInOut.InAndOut or math.random(1, 2) == 1 then
				local Rotation = (EmissionCenter - EmissionCenter.Position) * CFrame.fromEulerAnglesXYZ(math.pi / 2, math.pi / 2, math.pi / 2)

				EmissionCenter = CFrame.new(EmissionCenter.Position) * Rotation
			end
		end

		for i = 1, Amount do
			local XPosition = AvailableVolume.X * CurrentRandom:NextNumber(-1, 1)
			local YPosition = AvailableVolume.Y * CurrentRandom:NextNumber(-1, 1)
			local ZPosition = AvailableVolume.Z * CurrentRandom:NextNumber(-1, 1)

			local ParticleCFrame = EmissionCenter * CFrame.new(XPosition, YPosition, ZPosition)

			task.spawn(MakeEffect, Emitter, ParticleCFrame)
		end
	end,

	Sphere = function(Emitter, Amount, PartCFrame, PartSize)
		local InOut = Emitter.ShapeInOut
		local Style = Emitter.ShapeStyle
		local Partial = Emitter.ShapePartial

		local Radius = math.min(PartSize.X, PartSize.Y, PartSize.Z) / 2

		local MaxAngle = 360 * Partial

		local AngleVector2 = Vector2.new(-MaxAngle, MaxAngle)

		local EmissionDirection = typeof(Emitter.EmissionDirection) == "EnumItem" and Emitter.EmissionDirection or Enum.NormalId.Top

		for i = 1, Amount do
			local CurrentAngle = CommonMethods.RandomizeAnglesFromVector2(nil, nil, AngleVector2)

			local EmissionCenter = PartCFrame
			local DirectionVector = CurrentAngle * Vector3.FromNormalId(EmissionDirection)

			if Style == Enum.ParticleEmitterShapeStyle.Volume then
				DirectionVector *= CurrentRandom:NextNumber() * Radius
			else
				DirectionVector *= Radius
			end

			if InOut ~= Enum.ParticleEmitterShapeInOut.Outward then

				if InOut ~= Enum.ParticleEmitterShapeInOut.InAndOut or math.random(1, 2) == 1 then
					DirectionVector = -DirectionVector
				end
			end

			EmissionCenter *= CFrame.new(DirectionVector) * CurrentAngle

			task.spawn(MakeEffect, Emitter, EmissionCenter)
		end
	end,

	Cylinder = function(Emitter, Amount, PartCFrame, PartSize)
		local InOut = Emitter.ShapeInOut
		local Style = Emitter.ShapeStyle
		local Partial = Emitter.ShapePartial

		local EmissionDirection = typeof(Emitter.EmissionDirection) == "EnumItem" and Emitter.EmissionDirection or Enum.NormalId.Top
		local DirectionVector = CFrame.fromAxisAngle( Vector3.FromNormalId(EmissionDirection), -math.pi / 2 ).LookVector

		local InverseDirection = vector.one - DirectionVector

		local DepthAxis = PartSize * DirectionVector
		local RadialVector = PartSize * InverseDirection / 2

		local Depth = vector.magnitude(DepthAxis)
		local Radius = math.max(RadialVector.X, RadialVector.Y, RadialVector.Z) / 2

		for i = 1, Amount do
			local Angle = CurrentRandom:NextNumber(-math.pi, math.pi)

			local PositionVector = CFrame.fromAxisAngle(DirectionVector.Unit, Angle).LookVector

			local XPosition = DepthAxis * CurrentRandom:NextNumber(-1, 1) / 2
			local PositionVectorLength = math.lerp(1, Partial, math.abs( vector.magnitude(XPosition + DepthAxis / 2) ) / Depth)

			if Style == Enum.ParticleEmitterShapeStyle.Volume then
				PositionVectorLength *= CurrentRandom:NextNumber()
			end

			local EmissionCenter = PartCFrame * CFrame.new(XPosition) * CFrame.new(PositionVector * RadialVector * PositionVectorLength)

			if InOut ~= Enum.ParticleEmitterShapeInOut.Outward then

				if InOut ~= Enum.ParticleEmitterShapeInOut.InAndOut or math.random(1, 2) == 1 then
					PositionVector = -PositionVector
				end
			end

			EmissionCenter *= CFrame.lookAlong(vector.zero, PositionVector)

			task.spawn(MakeEffect, Emitter, EmissionCenter * CFrame.lookAlong( vector.zero, Vector3.FromNormalId(EmissionDirection) ):Inverse() )
		end
	end,

	Disc = function(Emitter, Amount, PartCFrame, PartSize)
		local InOut = Emitter.ShapeInOut
		local Style = Emitter.ShapeStyle
		local Partial = Emitter.ShapePartial

		local EmissionDirection = typeof(Emitter.EmissionDirection) == "EnumItem" and Emitter.EmissionDirection or Enum.NormalId.Top
		local DirectionVector = Vector3.FromNormalId(EmissionDirection)

		local InverseDirection = vector.one - DirectionVector

		local DepthAxis = PartSize * DirectionVector
		local RadialVector = PartSize * InverseDirection / 2

		local Depth = vector.magnitude(DepthAxis)
		local Radius = math.max(RadialVector.X, RadialVector.Y, RadialVector.Z) / 2

		for i = 1, Amount do
			local Angle = CurrentRandom:NextNumber(-math.pi, math.pi)

			local PositionVector = CFrame.fromAxisAngle(DirectionVector.Unit, Angle).XVector

			local XPosition = DepthAxis / 2

			if Style == Enum.ParticleEmitterShapeStyle.Volume then
				XPosition *= CurrentRandom:NextNumber(-1, 1)
			end

			local PositionVectorLength = CurrentRandom:NextNumber( math.min(1 - Partial, 1), math.max(1 - Partial, 1) )

			local EmissionCenter = PartCFrame * CFrame.new(XPosition) * CFrame.new(PositionVector * RadialVector * PositionVectorLength)

			if InOut ~= Enum.ParticleEmitterShapeInOut.Outward then

				if InOut ~= Enum.ParticleEmitterShapeInOut.InAndOut or math.random(1, 2) == 1 then
					PositionVector = -PositionVector
				end
			end

			EmissionCenter *= CFrame.lookAlong(vector.zero, PositionVector)

			task.spawn(MakeEffect, Emitter, EmissionCenter * CFrame.lookAlong( vector.zero, Vector3.FromNormalId(EmissionDirection) ):Inverse() )
		end
	end,
}

local PropertiesHandler = {
	Color = CommonMethods.Handlers.Sequence,
	Orientation = CommonMethods.Handlers.GetValue,
	Size = CommonMethods.Handlers.Sequence,
	Transparency = CommonMethods.Handlers.Sequence,
	Velocity = CommonMethods.Handlers.GetValue,
}

local SkipMode = false
local CriticalSkip = 0
local LastUpdate = {
	os.clock(),
	os.clock()
}

local LastFrame = os.clock()
local DeltaTime = 0
local UpdatesMultiplier = 1

RunService.PreRender:Connect(function()
	-- DeltaTime is WAY TOO UNRELIABLE, so we'll have to calculate it manually
	DeltaTime = os.clock() - LastFrame

	LastFrame = os.clock()

	local Framerate = 1 / DeltaTime

	if CurrentFramerate / Framerate < 1.2 then
		ConsecutiveDeltaTimes = math.max(1, ConsecutiveDeltaTimes + 1)

		if ConsecutiveDeltaTimes >= 10 then
			TargetDeltaTime = math.max(DeltaTime, 1 / 240)

			CurrentFramerate = 1 / DeltaTime
			
			UpdatesMultiplier = math.clamp(TargetDeltaTime * 240, 1, 4)
			ConsecutiveDeltaTimes = 0
		end
	else
		ConsecutiveDeltaTimes = math.min(0, ConsecutiveDeltaTimes - 1)

		if ConsecutiveDeltaTimes <= -10 then
			TargetDeltaTime = 1 / 240

			ConsecutiveDeltaTimes = 0
			UpdatesMultiplier = 1
		elseif ConsecutiveDeltaTimes <= -3 then
			CurrentFramerate = 1 / DeltaTime
		end
	end
end)

RunService:BindToSimulation(function()
	local Now = os.clock()
	
	for Part, Pool in InstancePools do
		local Last = Pool.LastUse
		
		local Delta = Now - Last
		
		if Delta >= 60 then
			PoolsToRemove[Part] = Pool
		end
	end
end)

local DefaultHandlingOrder = {
	"Color",
	"Transparency",
	"Size",
	"Velocity",
	"Orientation"
}

RunService.PostSimulation:Connect(function()
	local PartPositions = {}
	CameraCFrame = Camera.CFrame

	local PartsToMove = table.create(AmountOfEffects)
	local CFrames = table.create(AmountOfEffects)
	local Changes = {}
	
	local CurrentHandlingOrder = DefaultHandlingOrder

	SkipMode = not SkipMode
	
	local UpdatesAvailable = {}
	
	if AmountOfEffects ~= 0 then
		local tim = 0
		
		local PartToData = {}
		
		for _, Name in CurrentHandlingOrder do
			local AmountOfUpdates = CurrentStressThreshold * UpdatesMultiplier // LossMultipliers[Name]

			local Updates = Updated[Name]

			local CyclesCompleted = UpdateCycles[Name]
			local Updates = Updated[Name]
			local Remainder = 0

			local UpdatesLeft = AmountOfEffects - Updates

			if UpdatesLeft <= AmountOfUpdates then
				CyclesCompleted += 1 + AmountOfUpdates // AmountOfEffects

				Updates -= AmountOfEffects + AmountOfUpdates
				Remainder = AmountOfUpdates % AmountOfEffects
			end
			
			local ScheduledForRemoval = {}
			local CurrentChanges = table.create(AmountOfUpdates)
			
			Changes[Name] = CurrentChanges
			
			local bye = 0
			local now = os.clock()
			
			for Index, Data in EffectsData do
				local Part = Data.Part
				
				local Time = time() - Data.BeganAt

				if Time > Data.Lifetime then
					table.insert(ScheduledForRemoval, 1, Index)

					continue
				end
				
				local Value = Data[Name]
				
				if Value then
					local LastUpdateCycle = Data.UpdateCycles[Name]
					local ElapsedCycles = CyclesCompleted - LastUpdateCycle
					
					local DesiredCycle = Data.UpdateFactor

					if ElapsedCycles >= DesiredCycle then
						AmountOfUpdates -= 1
						Updates += 1
						
						Data.UpdateCycles[Name] = CyclesCompleted

						CurrentChanges[Part] = PropertiesHandler[Name]( Data, Value, Time )
						
						PartToData[Part] = Data
					end
				end

				if AmountOfUpdates == 0 then
					break
				end
			end
			
			for _, Index in ScheduledForRemoval do
				local Data = EffectsData[Index]
				local Part = Data.Part

				EffectsData[Index] = nil

				AmountOfEffects -= 1

				table.remove(EffectsData, Index)
				
				table.insert(PartsToMove, Part)
				table.insert(CFrames, FarAway)

				if Data and InstancePools[Data.Emitter.Part] then
					InstancePools[Data.Emitter.Part]:ReturnPart(Part, true)
				end
			end
			
			if AmountOfUpdates > 0 then
				UpdateCycles[Name] += 1
			end

			if AmountOfUpdates ~= 0 then
				Updated[Name] = 0
			end
		end
		
		for Part, Value in Changes.Size do
			Part.Size = Value
		end
		
		for Part, Value in Changes.Transparency do
			Part.Transparency = Value
		end
		
		for Part, Value in Changes.Color do
			Part.Color = Value
		end
		
		for Part, Value in Changes.Velocity do
			local Data = PartToData[Part]

			local FinalDeltaTime = time() - Data.LastUpdate
			
			Data.LastUpdate = time()

			Data.Position += Value * FinalDeltaTime * Data.TimeScale

			local Relative = CFrame.new()

			if Data.LockedToPart then
				local Parent = Data.Emitter.Parent
				
				Relative = PartPositions[Parent]
				
				if not Relative then
					Relative = Parent.CFrame
					
					PartPositions[Parent] = Relative
				end
			end
			
			table.insert(PartsToMove, Part)
			table.insert(CFrames, Relative * CFrame.new(Data.Position) * Changes.Orientation[Part])
		end

		workspace:BulkMoveTo(PartsToMove, CFrames, Enum.BulkMoveMode.FireCFrameChanged )
	end
	
	for Part, Pool in PoolsToRemove do
		Pool:Destroy()
		InstancePools[Part] = nil
	end
	
	for GUID, Data in Emitting do
		local TimeScale = Data.Emitter.TimeScale
		local Rate = Data.Emitter.Rate

		local EmitDelta = math.min( time() - Data.LastEmit, 1 / (Rate * TimeScale) * 4 )
		local RateDelta = math.max(1 / (Rate * TimeScale), 1 / 200 * DeviceLossMultiplier ^ 2)
		
		if EmitDelta >= RateDelta then
			local Part = Data.Part
			local Attachment = Data.Attachment

			local PartCFrame, PartSize

			if Part then
				PartCFrame = Part.CFrame
				PartSize = Part.Size
			else
				PartCFrame = Attachment.WorldCFrame
				PartSize = vector.zero
			end

			ShapeBehaviours[Data.Emitter.Shape.Name](Data.Emitter, EmitDelta // RateDelta, PartCFrame, PartSize)

			Data.LastEmit = time()
		end
	end
end)

local CustomPropertiesBehaviours = {
	Enabled = function(GUID, Emitter, Value)
		local Parent = Emitter.Parent
		
		if type(Parent) == "table" then
			Parent = nil
		end

		if Value and not Emitting[GUID] and Parent then
			Emitting[GUID] = {
				Emitter = Emitter,
				Part = Parent:IsA("BasePart") and Parent or nil,
				Attachment = Parent:IsA("Attachment") and Parent or nil,
				LastEmit = time()
			}
		elseif not Value and Emitting[GUID] then
			Emitting[GUID] = nil
		end
	end,

	Parent = function(GUID, Emitter, Value)
		local IsNil = type(Value) == "table"

		if not IsNil and Emitter.Enabled then
			if Emitting[GUID] then
				if Value:IsA("BasePart") then
					Emitting[GUID].Part = Value
				else
					Emitting[GUID].Attachment = Value
				end
			else
				Emitting[GUID] = {
					Emitter = Emitter,
					Part = Value:IsA("BasePart") and Value or nil,
					Attachment = Value:IsA("Attachment") and Value or nil,
					LastEmit = time()
				}
			end
		elseif IsNil and Emitting[GUID] then
			Emitting[GUID] = nil
		end
	end,
}

Events.Changed:Connect(function(GUID, Properties, IsReplicated)
	local Emitter = PartEmitters[GUID]
	
	if Properties == false then
		PartEmitters[GUID] = nil
	else
		if typeof(Properties) == "Instance" then
			Properties = require(Properties)
		end
		
		if not Emitter and Properties.Part then

			Emitter = PartEmitterModule.new( Properties.Part, Properties, GUID )

		--	PartEmitters[GUID] = Emitter
		elseif Emitter and IsReplicated then
			for Name, Value in Properties do
				Emitter[Name] = Value
			end
		end

		for Name, Value in Properties do
			if CustomPropertiesBehaviours[Name] then
				CustomPropertiesBehaviours[Name](GUID, Emitter, Value)
			end
		end
	end
end)

Events.Emit:Connect(function(GUID, Amount, Position, Properties)
	local Emitter = PartEmitters[GUID]

	if not Emitter then
		warn("[PARTEMITTER]: :Emit() was fired on a nonexistent PartEmitter. Skipping...")

		return
	end

	local IndexProperties = Properties and Properties[1] ~= nil

	for i = 1, Amount do
		local EmitterParent = Emitter.Parent

		if Position then
			if typeof(Position) == "Instance" then
				if Position:IsA("Attachment") then
					Position = Position.WorldCFrame
				else
					Position = Position.CFrame
				end
			end
			
			MakeEffect(Emitter, Position)
		elseif EmitterParent then
			ShapeBehaviours[Emitter.Shape.Name](Emitter, 1, EmitterParent.CFrame, EmitterParent.Size)
		end
	end
end)

Events.Once:Connect(function(Amount, Position, Properties)
	local IndexProperties = Properties and Properties[1] ~= nil
	
	local FinalProperties
	
	if not IndexProperties then
		FinalProperties = table.clone(ClassData)
		
		for Name, Value in Properties do
			FinalProperties[Name] = DummyPartEmitter:InterpretProperty(Name, Value)
		end
	end
	
	for i = 1, Amount do
		local CurrentProperties
		
		if Properties and not IndexProperties then
			CurrentProperties = FinalProperties
		else
			CurrentProperties = table.clone(ClassData)
			
			if IndexProperties then
				for Name, Value in Properties[i] do
					CurrentProperties[Name] = DummyPartEmitter:InterpretProperty(Name, Value)
				end
			end
		end
		
		local EmitterParent = CurrentProperties.Parent
		
		if Position then
			if typeof(Position) == "Instance" then
				if Position:IsA("Attachment") then
					Position = Position.WorldCFrame
				else
					Position = Position.CFrame
				end
			end
			
			MakeEffect(CurrentProperties, Position)
		elseif EmitterParent then
			ShapeBehaviours[CurrentProperties.Shape.Name](CurrentProperties, 1, EmitterParent.CFrame, EmitterParent.Size)
		end
	end
end)

HandleDestruction.ListenTo = script
HandleDestruction.Callback = HandleScriptDestruction

--script.Destroying:Connect(HandleScriptDestruction)
--script.AncestryChanged:Connect(HandleScriptDestruction)