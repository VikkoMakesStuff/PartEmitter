local DestructionHandler = {}

DestructionHandler.ListenTo = nil
DestructionHandler.Callback = function() end

local ParentedToNil = false

task.spawn(function()
	repeat
		task.wait(0.1)
	until DestructionHandler.ListenTo
	
	local CurrentRuntime = coroutine.running()
	
	local ContinueRuntime = function()
		if not game:IsAncestorOf( DestructionHandler.ListenTo ) then
			coroutine.resume( CurrentRuntime )
		end
	end
	
	DestructionHandler.ListenTo.AncestryChanged:Connect(ContinueRuntime)
	DestructionHandler.ListenTo.Destroying:Connect(ContinueRuntime)
	
	coroutine.yield()
	
	DestructionHandler.Callback()
end)

return DestructionHandler
