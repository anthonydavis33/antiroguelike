# Art direction: {{Overall}}

## Inspirations
There are two inspirations. Here are them and the things I like about them.
1. Witchbrook
	1. The character proportions lend the ability to make customizations quite easy. We could go very far with parts of character drawn out so we can more easily put NPC's together with a builder instead of custom art for everyone.
	2. The coziness in the environment is very nice.
2. Eastward 
	1. This is primarily a stylistic choice change from witchbrook. The lighting that comes from the normals being packed into the sprites makes the game feel 3D. I think we should try to achieve the lighting of Eastward.


## Reference images
![[Pasted image 20261127070724.png]]
This is from Eastward. What I like from this is the saturation, color choices and depth.

![[Pasted image 20261127070833.png]]
This is from Witchbrook. The proportions are great here.

![[Pasted image 20261127071825.png]]
Here is another character image from Witchbrook which I think is just nice to look at. This is the character customization, you can see the many differences in the 

![[Pasted image 20261127072303.png]]
Witchbrook again. the environment is very near to what I could like to use. But as you can see, the lighting is quite flat. If we can pull off the lighting from eastward, that would be amazing.

### Demon art
![[Pasted image 20261130162715.png]]![[Pasted image 20261130162724.png]]![[Pasted image 20261130162807.png]]![[Pasted image 20261130162835.png]]
The demons in this should be elemental types of demons. Pure magic and arcane abominations. This is some examples of styling we can go with.

## Camera and scale
View angle will follow the embedded images. 3/4 top down roughly 
Tile sizes can very. However, for the main characters we should stick with 64x64 as much as possible. This is primarily because we want to have customization of the look of the character for what we have equipped. We also don't need as many angles. The game will be played on a grid of up/down/left/right. This will be for every character. 


## Character proportions
Characters should be about 4 heads tall, primary readability is gear and clothing silhouette. After that the face, if exposed from gear and clothing should have eyes readable. they are the most expressive things on faces that we could animate.


## Outlines
We might have to do some magic here for outlines in the shader. Since we will have many gear that are separate from the character and there will be animation we may end up with silhouettes overlapping often. So, let's work through that.


## Shading and light
- How many tones per material: 2-3
- Light direction: If we can get packed normals, I would love it if we could have a subtle light shift in direction as the game is played, the longer you play or steps being used changing the lighting might be a really nice way to tell the players time is coming to an end. 
- Dithering: Could be a nice touch?


## Colour and palette
Overall mood is cozy with some saturation. We shouldn't specifically limit the palette, but cohesion is important.


## Directions and animation
There is only Up/Down/Left/Right for directions, but animation I am unsure about how we should go about this. We should discuss how it will work with all the customization and the amount of characters. Creatures will be in a similar situation.


## Environment and tiles
_How detailed are tiles compared to characters? Do backgrounds use a different palette or lower contrast
so characters stand out? Any lighting or day-cycle effects?_
Environment should have a bit less detail but still be readable. Hopefully we can get normals to work so we can use the shadowing form the engine to give the depth in the scene. We don't specifically need a day cycle, but I'd like it to lean into dusk as you play the game. As the steps get used, closer and closer to dusk comes. The characters should be able to stand out from the outline in the shader if we get that working. Otherwise we might need to come up with other strategies.


## UI



## Avoid
Please avoid pure-black outlines, neon colours, and heavy dithering


## Anything else
