export type PartEmitterProperties = {
	-- Appearance
	["LightInfluence"]: number,
	["LightEmission"]: number,
	["Color"]: ColorSequence,
	["Orientation"]: Enum.ParticleOrientation | string,
	["Size"]: NumberSequence | { Vector3 | vector | string } | { 
		{ number | Vector3 | vector }
	},
	["Part"]: BasePart,
	["Texture"]: string,
	["TextureContent"]: Content,
	["Transparency"]: NumberSequence,
	
	-- Data
	["Parent"]: Instance,
	
	-- Emission
	["EmissionDirection"]: Enum.NormalId | Instance | Vector3 | vector,
	["Enabled"]: boolean,
	["Lifetime"]: NumberRange,
	["Rate"]: number,
	["Rotation"]: NumberRange | {NumberRange},
	["RotSpeed"]: NumberRange | {NumberRange},
	["Speed"]: NumberRange,
	["SpreadAngle"]: Vector2,
	["VelocitySpread"]: number,
	
	-- Emitter shape
	["Shape"]: Enum.ParticleEmitterShape,
	["ShapeInOut"]: Enum.ParticleEmitterShapeInOut,
	["ShapeParial"]: number,
	["ShapeStyle"]: Enum.ParticleEmitterShapeStyle,
	
	-- No flipbooks
	-- Yes I'm very evil
	
	-- Motion
	["Acceleration"]: Vector3 | vector,
	
	-- Particles
	["Drag"]: number,
	["LockedToPart"]: boolean,
	["TimeScale"]: number,
	["VelocityInheritance"]: number,
	["WindAffectsDrag"]: boolean
}

local None = setmetatable( { None = true }, {} )
getmetatable(None).__tostring = function ()
	return "Symbol(None)"
end
getmetatable(None).__eq = function ()
	return false
end

local DefaultProperties: PartEmitterProperties = {
	LightEmission = 0,
	LightInfluence = 0,
	Color = ColorSequence.new( Color3.new(1, 1, 1) ),
	Orientation = Enum.ParticleOrientation.FacingCamera,
	Size = {
		{
			Time = 0, 
			Value = vector.one
		},

		{
			Time = 1, 
			Value = vector.one
		},
	},
	Part = Instance.new("Part"),
	Texture = "",
	TextureContent = Content.none,
	Transparency = NumberSequence.new(0),

	Parent = None,

	EmissionDirection = Enum.NormalId.Top,
	Enabled = true,
	Lifetime = NumberRange.new(5, 10),
	Rate = 20,
	RotSpeed = {
		NumberRange.new(0),
		NumberRange.new(0),
		NumberRange.new(0)
	},
	Rotation = {
		NumberRange.new(0),
		NumberRange.new(0),
		NumberRange.new(0)
	},
	Speed = NumberRange.new(5),
	SpreadAngle = Vector2.new(0, 0),
	VelocitySpread = 0,

	Shape = Enum.ParticleEmitterShape.Box,
	ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward,
	ShapePartial = 1,
	ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,

	Acceleration = Vector3.new(0, 0, 0),

	Drag = 0,
	LockedToPart = false,
	TimeScale = 1,
	VelocityInheritance = 0,
	WindAffectsDrag = false,
}

return DefaultProperties
