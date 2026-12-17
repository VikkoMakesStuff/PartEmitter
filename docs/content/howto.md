# Let there be particles!

Now that PartEmitter is locked and loaded, it's time to understand a few things beforehand, and then make our first effects!

## A few goodies about PartEmitter

- As mentioned earlier, PartEmitter won't handle effects according to where you require them. It will always happen on the client, so if you need to trigger effects from the server, just require PartEmitter and use its functions, as it will replicate everything with minimal overhead.
- PartEmitter is designed for standalone use. So you can totally put the module in a tool and use it. Once the module gets destroyed, every other effect gets destroyed as well. So you don't need to worry about that part.
- **PartEmitter is not designed to be used with StreamingEnabled!!!** This technology must only be used in enormous maps, and when this causes a performance issue, a scenario in which you might want to avoid to overwhelm other people's devices. In other cases, don't enable this, as it will just worsen performance and cause issues.
- On the server, PartEmitter has a system to automatically destroy PartEmitters that cannot be accessed anymore, to avoid memory leaks and other issues. If you create a PartEmitter out of the blue and don't store it in a variable/table, it will be destroyed, so make sure that it can always be accessed in your script!

## Making a PartEmitter

The first thing that will be important to understand is how you make a PartEmitter.

To get started with 3D effects design, emitters are really handy, as they continuously emit particles. This allows us to easily have a preview on what's going on.

For this, we'll use the `PartEmitter.new()` method. It allows us to create a new PartEmitter from the given properties. So let's first make a PartEmitter, only with the essential properties - Parent and Enabled.

To start off, we'll create a new Script, set its RunContext on "Client", and put it into a part. This will allow the script to directly run on your computer: we don't really need to make a server script here.

We'll also make sure to create a part, put it outside of Workspace (in ReplicatedStorage e. g.), and make sure it's anchored and has CanCollide, CanQuery, CanTouch and AudioCanCollide off.

Now, paste the following, read the comments, and make the necessary changes before playtesting:
***

```lua
-- Require the PartEmitter module
-- Make sure to replicate Path.To.Module with the module's location
local PartEmitter = require(Path.To.Module)

-- Make the PartEmitter
-- We'll also make sure to replace Path.To.Part with the part we just created
local Effect = PartEmitter.new(Path.To.Part, {
    Parent = script.Parent,
    Enabled = true
})
```

***

If everything worked correctly, you should see this:

<img src="../../images/partemitter.webp" width=400>

## Customising a PartEmitter

Now, for the cooler part! Let's make our PartEmitters look better!

This next part of the tutorial will focus on introducing some essential properties and real-time editing.

Like in the name, a PartEmitter can directly replace a ParticleEmitter, and often vice-versa. That means that you can change your properties the same way. Try to paste the following at the end of your code:
```lua
Effect.Color = ColorSequence.new( Color3.new(1, 0, 0) )
```

And you'll notice the parts will have turned red!

<img src="../../images/newpe.webp" width=400>

Another option is to directly add the color property upon creation, which should give this:
```lua
-- Require the PartEmitter module
-- Make sure to replicate Path.To.Module with the module's location
local PartEmitter = require(Path.To.Module)

-- Make the PartEmitter
-- We'll also make sure to replace Path.To.Part with the part we just created
local Effect = PartEmitter.new(Path.To.Part, {
    Parent = script.Parent,
    Enabled = true
    Color = ColorSequence.new( Color3.new(1, 0, 0) )
})
```

## Wait, this is all through scripts... do I *really* have to restart everytime I want to make changes?

Don't worry about this part! Here is a small function that lets you sync the properties you modified to attributes on the part that has the effects. You can then edit these attributes in real-time, and the new value will be printed afterwards:

<details><summary>Extend me to get the function!</summary>

```lua
-- Applies editable attributes on a PartEmitter's parent for real-time editing
local function MakeAttributesOffProperties(PartEmitterObject)
    -- Get the PartEmitter's custom properties
    local CustomProperties = PartEmitterObject:GetCustomProperties()

    -- Get the object's Parent
    local Parent = PartEmitterObject.Parent

    -- Make sure the part has a parent
    if not Parent then
        error("Attempt to call MakeAttributesOffProperties on a PartEmitter without a parent.")
    end

    -- Go through each custom property and see if we can make an attribute off it
    for Name, Value in CustomProperties do
        -- Make sure the property isn't a table, as they aren't valid attributes
        if type(Value) ~= "table" then
            -- If it isn't a table, set up the attribute
            Parent:SetAttribute(Name, Value)

            -- Listen to whenever the attribute gets changed
            Parent:GetAttributeChangedSignal(Name):Connect(function()
                -- Fetch the new value
                local NewValue = Parent:GetAttribute(Name)

                -- Set that new value to the PartEmitter
                PartEmitterObject[Name] = NewValue
            end)
        end
    end

    -- Print the new properties when the session ends
    game:BindToClose(function()
        -- Go through each custom property to print its value
        for Name, Value in CustomProperties do
            -- Make sure the property isn't a table, as they aren't valid attributes
            if type(Value) ~= "table" then
                -- Print the value
                print(Name .. ": " .. Value)
            end
        end
    end)
end
```

</details><br/>

Do note some properties aren't supported by this method, but in most cases, this can already spare you a fair amount of time restarting playtests.

## So, what properties does PartEmitter have?

PartEmitter's documentation is still a work-in-progress. For now, only properties that have some differences from the original ParticleEmitters will have a documentation page. The gaps will be filled over time, with original content and explanations.

Even with these differences, most ParticleEmitter properties are supported as-is, so feel free to check Roblox's documentation to see most properties explained.

<details><summary>Extend me to see every supported property from ParticleEmitters!</summary>

- Color
- Orientation (see this)
- Size (see this)
- Transparency (see this)
<br />
- Parent
<br />
- EmissionDirection
- Enabled
- Lifetime
- Rate
- RotSpeed (see this)
- Rotation (see this)
- Speed
- SpreadAngle
- VelocitySpread (deprecated, avoid using it)
<br />
- Shape
- ShapeInOut
- ShapePartial
- ShapeStyle
<br />
- Acceleration
<br />
- Drag
- LockedToPart
- TimeScale
- VelocityInheritance
- WindAffectsDrag

</details>
<br />
Feel free to play a bit with these properties before continuing, as this will help you work more efficiently with PartEmitter! Some other properties will be introduced later.

## Application + introducing indiviual emission

Now, emitters are only a very small portion of 3D effects' use cases. Most of the time, what's interesting is to use them once. This can be really handy for explosions, sword slash, or other kinds of attacks.

The best example that will cover up everything you'll need to know is making a simple gun. We'll take it easy, and program it solely on the client side to prevent replication to be a problem.

You can install the gun's .rbxm [here](../../attachments/PistolExample.rbxm), so we don't need to bother with making the weapon and coding parts that aren't important today. Please make sure to read the comments I added, so you know what you're doing.

### Emitting the same particle once

At line 20, there should be a "MuzzleEffect" variable.

This is a perfect occassion to familiarise yourself with some particularities with PartEmitter!

***

<details><summary>More about the Size property</summary>
<br />
Using a NumberSequence is an option you can use to scale your part, but what if you wanted to deform its aspect ratio?

That's why size has three other derives:

**Fixed Vector3 size**

If you need a precise size that won't change, no need to write an essay. just set this as your size value:
```lua
Size = vector.create(1, 2, 3)
```

**Quick interpolation**

You can use a table with 2 Vector3s (the type used for size, expressed with XYZ coordinates), and an optional string that lets you tell the easing style.

If you just want your first size to be a 1x1x1 part, and your final size to be of 0x0x0, you can just do this:

```lua
Size = { vector.create(1, 1, 1), vector.create(0, 0, 0) }
```

And if we want to do it with style, we can also add some easing by adding a string (text) with the following structure: "EASINGSTYLE.EASINGDIRECTION":

```lua
Size = { vector.create(1, 1, 1), vector.create(0, 0, 0), "Exponential.Out" }
```

Using the exponential easing style ( f(n) = aⁿ ), the part will shrink very quickly at the end, which allows us to give some character  to the effect! You can find every easing style [here](https://create.roblox.com/docs/reference/engine/enums/EasingStyle), and every easing direction [here](https://create.roblox.com/docs/reference/engine/enums/EasingDirection).

**"Vector3Sequences"**

Most other 3D effects libraries often allow you to use a table with three number sequences. I personally don't really like it, as it's easy to mix up each axis, and it takes a lot of space if you like clean paragraphing like me.

Instead, with PartEmitter, you just use tables with a NumberSequence-esque design to design your "Vector3Sequence".

What, with NumberSequences, would be:

```lua
Size = NumberSequence.new({
    -- N. B. : a NumberSequence is defined by Time, Value, Envelope (size variation)
    NumberSequenceKeypoint.new(0, 0),
    NumberSequenceKeypoint.new(0.5, 1, 0.1),
    NumberSequenceKeypoint.new(1, 0),
})
```

Becomes:

```lua
Size = {
    {0, vector.zero},
    {0.5, vector.one, vector.one * 0.1},
    {1, vector.zero}
}
```

Thus, you end up with a compact and intuitive value that can easily be modified!

<br />
</details>

<details><summary>More about the Transparency property</summary>
<br />

The transparency is, by default, just like the original transparency property: it's defined by a NumberSequence.

However, if you want to ease this property, you can use the same method as for size, and do:

```lua
Transparency = {0, 1, "Sine.InOut"}
```

See the previous dropdown for more information.

<br />
</details>

<details><summary>More about the Orientation property</summary>
<br />

Orientation can use Enum.ParticleOrientation, and also supports two extra types (that are strings): "Random" and "None".

<br />
</details>

<details><summary>More about the Rotation and RotSpeed properties</summary>
<br />

Rotation and RotSpeed support NumberRanges as their ParticleEmitter counterparts. These will only rotate the Z axis though.

They also support the two following derives:

**Using a CFrame**

If you want to make your particle have a final rotation, you can use a rotated CFrame as a rotation.

For RotSpeed, the setting defines the rotation per second, so if you want to use this property to interpolate the rotation, be sure to use CFrame:Lerp() to "reduce" the rotation:

```lua
-- From is the initial CFrame (position included), To is the final CFrame, and Lifetime is a number that describes how long the effect lasts
RotSpeed = From:Inverse() * From:Lerp(To, 1 / Lifetime)
```

**Using a table**

You can also define a NumberRange for each axis like this:
```lua
Rotation = {
    NumberRange.new(-10, 10),
    NumberRange.new(-20, 10),
    NumberRange.new(-10, 20),
}
```

<br />
</details>

<details><summary>More about the EmissionDirection property</summary>
<br />

EmissionDirection supports Enum.NormalId as it originally does. It also supports the two following derives:

**Using a vector**

> [!WARNING]
> When using a vector, you're setting the EmissionDirection according to a global direction. Said direction won't be influenced by the emission position.
> 
> If this is an issue, prefer using an attachment (or, with the methods that will follow, by setting the desired position), and set EmissionDirection to Enum.NormalId.Front, so the effects will follow where the position looks.

You can simply set the direction with a vector like this:

```lua
EmissionDirection = vector.create(0, 1, 1)
```

This will make the part go diagonally.

**Using a PVInstance (part, attachment, model, etc...)**

By submitting such an instance, the particles will follow it. This can be useful for charging effects.

<br />
</details>

***

Now that we're locked and loaded, try to change the "..." with your own effect for the muzzle, with everything you've learned so far!

Remember, you're following this tutorial because you knew first hand you **can** use that module. So you can do it! ;>

Once you're done with making the effect (if you couldn't, don't worry. just take the part effect you first made, remove the Parent property, and put it instead), you may have realised enabling and then disabling the effect is a stupid way to emit the effect.

This is where Effect:Emit() comes to help! Just like with ParticleEmitters, this method allows you to emit an effect once.

ParticleEmitters only accept a number for how many particles you want to emit. Along this parameter, PartEmitter also accepts a Position parameter. Said position can be a CFrame, or simply a part/attachment if you want to prevent the effect to be offset on the server.

That being said, to emit our effect, we'll have to do this instead of the comments at the end:

```lua
-- Now, it's time to make the effects!
-- Come back to the documentation, and read the next instructions
-- to finalise our pistol!
MuzzleEffect:Emit(1, Muzzle)
```

Now, playtest and see how it looks like! Here is mine:
<img src="../../images/pewww.webp">

For the bullet, we can do the same, and use Emit for...

Wait a second... how are we going for the bullet's size? Like, yeah, we can change the size property, but can't we just change this when emitting?

### Emitting particles with unique properties

In lieu of messing with a property each time we want to emit particles, PartEmitter has a PartEmitter.once method for these scenarios.

At a first peek, PartEmitter.once looks like Effect:Emit(). It requires a number for the amount of particles, along a CFrame for where you want to emit your effect. However, it also includes two extra parameters that are especially useful: **Properties and Modifiers**.

***

**Properties**

Properties defines the properties of the effects that are going to be emitted. Said properties can come in diverse ways:

- **A table:** just like with normal PartEmitters, you can use a table with the properties inside
- **A ModuleScript:** ModuleScripts are valid, and can be a great choice to reduce bandwidth when replicating: if the content is static, the data will already be loaded by the client, and so PartEmitter will just have to send a mere 4 bytes (?) to tell what module it is. You can use Modifiers to apply changes.
- **Another PartEmitter:** if you just need to modify your emitter's properties once, pass it as the Properties argument, and then add your custom properties with Modifiers.
- **A ParticleEmitter:** doing so will work just like the PartEmitter.fromParticleEmitter method, and with behave just like submitting a PartEmitter as the Properties argument
- **A function:** in rare cases, you want each particle to have their own properties. For this, you can use a function that will pass the effect's index (so which effect among the ones you're emitting), that will be called to generate the properties for each particle.

**Modifier**

In some cases, you might need to apply extra modifications to the Properties argument. For this, you can use this extra argument, which is a table. In this table, put the properties you want to edit in the same way as you do when you create a PartEmitter.

***

Now, it's time to put this in practice for the bullet!

You can now work on your bullet effect! Below your muzzle effect, there should be a BulletEffect variable. Design your effect just like you did with the muzzle!

Make sure to set the Orientation property to `"None"`, so the CFrame we give will be respected.

Emitting said effect will now be a little different, since we use a different method. We'll use the PartEmitter we just created as the Properties, and we'll use the Modifier argument to set the size with the desired one:

```lua
-- Now, it's time to make the effects!
-- Come back to the documentation, and read the next instructions
-- to finalise our pistol!
MuzzleEffect:Emit(1, Muzzle)

-- Emit the bullet (change the thickness with whatever you want)
-- The bullet's length is the BulletLength variable. It must be set as the size's Z property
PartEmitter.once(
    1, 
    BulletPosition, 
    BulletEffect, 
    { 
        Size = { vector.create(0.3, 0.3, BulletLength), vector.create(0, 0, BulletLength) } 
    }
)
```

Start a playtest, and... look at that:<br />
<img src="../../images/maninventedgun.webp" width = 400>

An actual gun! Oh my god!!! 🥹

Through all these efforts to make a firearm, you actually had to use most things you need to know about PartEmitter for your own projects. You should now have enough skills to go ahead and make your own stuff.

## Some tips to work well on your projects

- **Functions are your best friends!** PartEmitter is designed for parity with ParticleEmitters, but choices have also been done to support other ways to make your effects! For this, feel free to make your own functions to create effects, so you can make PartEmitter yours.
    **→ For instance,** if you want to make an effect start at a certain position, and end at another one, you can make a proper function that uses PartEmitter and changes Speed, EmissionDirection, and RotSpeed for you.
- **Keep performance for later:** when writing your code, don't think too much about whether your effects are going to lag. Make them however you want them to be, and determine via testing if changes need to be done. PartEmitter can handle many effects at great framerates, so don't worry about that part.
- **Instead of working blind, work with ParticleEmitters:** PartEmitter has a PartEmitter.fromParticleEmitter function that lets you use a particle emitter to set most properties. Feel free to design your effects via ParticleEmitters, and apply some last touches with the method's Modifiers parameter to save time.
- **Help is always available:** whenever you run into an issue, don't stay stuck for too long. Join my open-source projects' community server, or drop a post in Discussions to ask for a hand. It's never a problem for me, and it even helps me improve my work.