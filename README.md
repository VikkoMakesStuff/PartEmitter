<div align="center">
  
# PartEmitter

### A simple 3D alternative to particle emitters, centered on performance. ✨

**[Click me to go to the documentation (still WIP)](https://vikkomakesstuff.github.io/PartEmitter/)**

</div>

## Introduction

ParticleEmitters are amazing and extremely customisable, mostly with flipbooks. In many situations, they're quite optimised and work well. But they really fall near when it comes to making effects with volume.

### The problem with volumes

In these scenarios, you often have to use many particles.

In this case, you encounter a few yet not neglectable issues:

***

<details><summary>GPU overdrawing</summary>
<p>

PS: I am far from being a specialist in rendering, so this may contain mistakes.

In layman's terms, GPU overdrawing is when you do multiple, distinct calculi for a single pixel.

Generally, this happens a lot with transparent parts, but without causing any noticeable lag. However, with particle emitters, it's a different story: unlike many engines such as the Source engine, **particles are rendered out of the main engine to support many features and reduce draw calls**.

This comes with one heavy drawback: pixels must be treated one by one (unlike normally rendered tris that are directly projected, with a Z-buffer for depth), and so this means that overdrawing becomes far worse in these scenarios, as it's about dozens of thousands or even millions of extra calculi.

</p>
</details> 

<details><summary>Control over the volume</summary>
<p>

With particles, you can only draw 4 kinds of volumes: box, sphere, cylinder and disc.

This is very limited in the case of more complex shapes, such as shockwaves, and very unreliable for the amount of particles necessary for modest volumes (mostly with big shapes)!

</p>
</details> 


<details><summary>Frame-dependent emission</summary>
  
<p>

When using :Emit(), the particle(s) will be emitted next frame, and at the parent's position. This means that, to draw complex volumes, you must rely on multiple particle emitters, which is really suboptimal!

</p>

</details> 

***

### This is when PartEmitter comes to help!

Instead of using 2D particles, PartEmitter directly uses parts, allowing you to use more complex and volumetric shapes at a way cheaper price!

## Why use PartEmitter? Can't I just use tweens?

There are many reasons why you might want to use PartEmitter instead of tweens:

### Performance

For 3D effects, most people create a new part, and simply use TweenService to make the effect move.

However, this comes with multiple drawbacks:
- Update frequency: even effects that are far away get updated at your screen's frequency. These would look just as good if they updated at a lower frequency.
- Creating new instances: everytime you make a new effect, you create a part. Creating a part, and then parenting it is actually very expensive, and mostly when it's about hundreds of effects.
- Homogeneous handling: every part are handled the same way for everyone. This means that you have little to no flexibility to avoid lag on lower-end devices, without harming higher-end devices' performance.

PartEmitter proceeds in a completely different way that brings exceptional performance:
- Adaptive update frequency: PartEmitter updates effects according to how big they're on your screen. Effects far away are updated less often and shouldn't cause lag.
- Instance pooling: instead of destroying, creating and parenting parts, all PartEmitter does is moving a fixed amount of part. This is far more efficient, and offers a higher framerate.
- Not lagging is an priority: PartEmitter listens to your graphics settings, and will eat up less performance at lower levels. This should prevent it from causing lag on other devices.

To give you an idea, I did some benchmarks with two devices you can find in the Q&A.

### Customisability

PartEmitter also shines when it comes to making the effects you want:
- Use of sequences: instead of setting a start and end value, PartEmitter uses sequences to let you have full control on the color, size, and transparency of your parts.
- Most ParticleEmitter properties: shapes, drag, VelocityInheritance, acceleration, everything is there. If you know how to use ParticleEmitters, then you'll know how to use PartEmitter.
- (coming soon) options: PartEmitter's behaviours can directly be managed from an option module, which lets you have full flexibility on how it works.
- (coming soon) update frequency: PartEmitter will let you set your effect's update frequency if you want to make retro effects.

### Intuitiveness

PartEmitter is meant to be easy. It works just like particle emitters, and is also able to individually change properties for each emit: no need to create multiple PartEmitters and waste time on making new particle emitters for every use:
- Advanced :Emit() function: instead of only depending on a number, you can go further with PartEmitter: you can set a position and custom properties for EACH effect (soon™).
- Substitute to ParticleEmitters: replacing a particle emitter with a PartEmitter is just about changing Instance.new("ParticleEmitter") to PartEmitter.new(Part). Everything afterwards will work without any issue.
- Simplicity of particle emitters: instead of guessing what changing a property will do, you can test your properties directly with a PartEmitter, then directly replicate them to your script.

## Why I made this module

Most of the highest quality games on this platform stand out with their VFX by going beyond simple and flat effects. Thanks to MeshParts and parts, they can give volume to the effects, which makes them more alive.

The problem is that most people who wanted to do the same have done it, but with unoptimised methods such as:
- Running effects on the server: this is a HORRIBLE idea. The server has to replicate more data, which means increased ping, rough effects, and decreased performance due to decompression.
- Unique use: many people use a function, and send back all the effect's information to the server. If you need to fire 50 effects at once, this creates a lot of overhead.
- Useless updates: most systems, most notably the ones who use TweenService, update every single property of every effect , every frame. Even if these effects are neglectable, they will still eat up a lot of performance.

By making an optimised solution for my own use, I noticed how the above really affects the use of 3D effects in games, and so I wanted to make this a kind of love letter to 3D effects!
