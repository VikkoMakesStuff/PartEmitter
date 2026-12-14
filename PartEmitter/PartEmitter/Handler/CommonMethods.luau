local RandomSeed = Random.new()

local CommonMethods

local LerpMethods = {
	number = math.lerp,
	CFrame = CFrame.new().Lerp,
	Color3 = Color3.new().Lerp,
	Vector3 = vector.lerp,
	vector = vector.lerp
}

CommonMethods = {
	Lerp = function(From, To, Alpha)
		return LerpMethods[ typeof(From) ](From, To, Alpha)
	end,
	RandomizeAnglesFromRange = function(Data, Property, Range)
		if typeof(Range) == "NumberRange" then
			return CFrame.fromEulerAnglesXYZ(
				math.rad( CommonMethods.PreHandlers.NumberRange(Data, Property, Range) ),
				math.rad( CommonMethods.PreHandlers.NumberRange(Data, Property, Range) ),
				math.rad( CommonMethods.PreHandlers.NumberRange(Data, Property, Range) )
			)
		else
			return CFrame.fromEulerAnglesXYZ(
				math.rad( CommonMethods.PreHandlers.NumberRange(Data, Property, Range[1]) ),
				math.rad( CommonMethods.PreHandlers.NumberRange(Data, Property, Range[2]) ),
				math.rad( CommonMethods.PreHandlers.NumberRange(Data, Property, Range[3]) )
			)
		end
	end,
	RandomizeAnglesFromVector2 = function(Data, Property, Vector)
		return CFrame.fromEulerAnglesXYZ(
			math.rad( CommonMethods.PreHandlers.Vector2(Data, Property, Vector) ),
			math.rad( CommonMethods.PreHandlers.Vector2(Data, Property, Vector) ),
			math.rad( CommonMethods.PreHandlers.Vector2(Data, Property, Vector) )
		)
	end,
	HandleProperty = {
		GetSequenceValue = function(self, Time)
			if Time >= self.TimeBeforeNext and self.SequenceData[self.CurrentIndex + 1] then
				repeat
					self.CurrentIndex += 1

					self.CurrentData = self.SequenceData[self.CurrentIndex]
					
					self.MaxDelta = self.CurrentData[4] - self.CurrentData[2]
					
					self.TimeBeforeNext = self.CurrentData[4]
				until Time < self.TimeBeforeNext
			end

			return self.CurrentData[1], self.CurrentData[2], self.CurrentData[3], self.CurrentData[4]
		end,
		
		LookAtPart = function(self, Data, Value, Time)
			local LookAt = CFrame.lookAt( Data.Position, self.Object.Position )
			
			local Speed = self.Speed
			
			if self.Drag then
				Speed /= 2 ^ (self.Drag * Time)
			end
			
			return LookAt.LookVector * Speed
		end,

		HandleVelocity = function(self, Data, Value, Time)
			local Velocity = self.Velocity

			if self.Drag then
				local DragAmount = 2 ^ (self.Drag * Time)
				
				Velocity /= 2 ^ (self.Drag * Time)
				
				if self.UseWind then
					Velocity += self.UseWind * ( 1 - 1 / 2 ^ (self.Drag * Time) )
				end
			end
			
			return Velocity + self.Acceleration * Time
		end,
	},
	PreHandlers = {
		Sequence = function(Data, Property, Value)
			local Keypoints = Value.Keypoints or Value
			local HasEnvelope = typeof(Keypoints[1]) ~= "ColorSequenceKeypoint"

			local SequenceData = table.create(#Keypoints)
			
			local OnlyOneValue = true
			
			local CurrentValue = Keypoints[1].Value
			
			local PreviousKeypoint

			for Index, Keypoint in Keypoints do
				local CurrentKeypoint = {
					Time = Keypoint.Time,
					Value = Keypoint.Value
				}

				if HasEnvelope and Keypoint.Envelope and Keypoint.Envelope ~= 0 then
					CurrentKeypoint.Value += RandomSeed:NextNumber(-1, 1) * Keypoint.Envelope
				end
				
				if CurrentKeypoint.Value ~= CurrentValue then
					OnlyOneValue = false
				end

				if PreviousKeypoint then
					local Data = { 
						PreviousKeypoint.Value,
						PreviousKeypoint.Time,
						CurrentKeypoint.Value,
						CurrentKeypoint.Time
					}

					table.insert(SequenceData, Data)
				end

				PreviousKeypoint = CurrentKeypoint
			end

			local CurrentIndex = 1
			local CurrentData = SequenceData[1]
			local TimeBeforeNext = CurrentData[4]

			if not OnlyOneValue then
				return {
					CurrentIndex = CurrentIndex,
					CurrentData = CurrentData,
					TimeBeforeNext = TimeBeforeNext,
					SequenceData = SequenceData,
					Lerp = LerpMethods[ typeof(CurrentData[1]) ],
					MaxDelta = CurrentData[4] - CurrentData[2],
					Get = CommonMethods.HandleProperty.GetSequenceValue,
				}, CurrentData[1]
			elseif Property == "Size" then
				return CurrentValue, CurrentData[1]
			else
				return nil, CurrentData[1]
			end
		end,
		NumberRange = function(Data, Property, Value)
			local Min, Max = Value.Min, Value.Max

			local Delta = Max - Min

			return Min + RandomSeed:NextNumber() * Delta
		end,
		Vector2 = function(Data, Property, Value)
			local X, Y = Value.X, Value.Y
			
			local Max = X >= Y and X or Y
			local Min = X < Y and X or Y
			
			local Delta = Max - Min
			local Average = Min + Delta / 2
			
			return Average + RandomSeed:NextNumber(-1, 1) * Delta / 2
		end,
	},
	Handlers = {
		Sequence = function(Data, Value, Time)
			local FromValue, FromTime,
			ToValue, ToTime = Value:Get(Time / Data.Lifetime)

			local Delta = (Time / Data.Lifetime) - FromTime
			local MaxDelta = Value.MaxDelta

			local Alpha = Delta / MaxDelta

			return Value.Lerp(FromValue, ToValue, Alpha)
		end,
		GetValue = function(Data, Value, Time)
			return Value:Get(Data, Value, Time)
		end,
	}
}

return CommonMethods
