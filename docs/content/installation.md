# Installation

This page explains how to install and set up PartEmitter for your game. A tutorial to use PartEmitters can be found here.

## Getting the module

Due to Roblox enforcing age checks to publish free models, PartEmitter isn't and will never be available on the creator store. However, you can use the GitHub to do so.

### 1. Finding the release you want

The best release is always the first one you see when you open [the main page](https://github.com/VikkoMakesStuff/PartEmitter):

<img src="../../images/releases.png" width=600><font size="0"><br /></font><sup>You can find the latest release in the panel on the right: it should have a "Latest" label!</sup>

Click on it, and you'll be greeted with the latest version!

### 2. Installing the file

If you just started using GitHub, the release may indeed look weird. Like, what's that weird text next to the version's tag? Why are there source code files at the bottom? Where is the download button?

So many questions left unanswered... But that's okay, because all you have to do is click the blue <i>PartEmitter.rbxm</i> text at the bottom. :<b></b>>

<img src="../../images/download.png" width=800><font size="0"><br /></font><sup>Don't bother with the other files. Just click this one and you should be all good!</sup>

### 3. Opening the file you downloaded

Great, we have the file. But what are we supposed to do with it? Well, don't worry, I got your back!

First, open Roblox Studio, and open the place in which you'll use PartEmitter.

At the top of the window, there is a "File" button. Click it, and then press "Import Roblox Model":

<img src="../../images/dropdown.png" width=250><font size="0"><br /></font><sup>And let's make no mistake. [Fork3X](https://github.com/VikkoMakesStuff/Fork3X) should've been featured instead of F3X.</sup>

The file explorer should open, and you can find the file you just downloaded in the "Downloads" folder. Click Open, and then PartEmitter should be in your game!

<img src="../../images/file.png"><font size="0"><br /></font><sup>There it is!!!</sup>

## Setting up PartEmitter

The next step before having sparkles everywhere is to make PartEmitter be able to be used by your script. ✨

PartEmitter is a ModuleScript. It can be required by another script, which can interact with it and so create and handle PartEmitters.

### 1. Placing the ModuleScript

I really don't recommend leaving PartEmitter in the workspace. It's unclean, and it's in contact with the 3D world, which can create interferences in some scenarios (such as deleting everything in the game).

Instead, I'd recommend this:
- **If multiple scripts are going to use PartEmitter:** create a "Modules" folder in ReplicatedStorage (hover it, press the + button, and look for the Folder type), and drag the module into it. This makes it reachable easily by every module, and avoids performance losses.
- **If you'll need it once, or are going to use it for standalone use:** just put in inside your script, or ideally in a Libraries/Modules folder.

### 2. Requiring the ModuleScript

Compared to most other 3D effects modules, PartEmitter does all the replication work for you. So you don't have to worry about requiring it on the server: everything will be handled and replicated for you, and in fact very well.

<details><summary>What's requiring? What kind of sorcery is this?</summary>
<br />

> <br />
> See your module script like a toolbox. It has a lot of tools inside that will come handy for our effects.
>
> In layman's terms, requiring a module script is opening that toolbox. Once you opened it, you can now access the tools inside, and so be able to make effects!
>
> Now, to do so, Roblox has a built-in require method that's explained [here](https://create.roblox.com/docs/reference/engine/globals/LuaGlobals#require).
>
> If you inserted PartEmitter into ReplicatedStorage, you can simply use this code sheet to require the module:
>```lua
>local PartEmitter = require( game:GetService("ReplicatedStorage").PartEmitter )
>```
> However, if you simply put the module into your script, this code sheet should do it:
>```lua
>local PartEmitter = require( script.PartEmitter )
>```
> Now, you can use functions from PartEmitter by doing `PartEmitter.NameOfTheFunction(...)`!
> <br />

</details>

### 3. Getting started with PartEmitter!

Congrats, you're now able to use PartEmitter and make fancy effects!

To make your very first effects, you can head [here](howto.md).