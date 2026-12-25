C="A small cartoon creature with a big round head, large round ears, big dark navy eyes, a small smile, peach-orange skin and a cream belly walks confidently straight towards the camera, the camera moving back in front of it at the same pace."
NEG="blurry, low quality, text, watermark, static, extra limbs, deformed, human"
def w(l,style,place): return (l,f"{style} {C} {place}")
W={
"neon":w("street","Photorealistic cinematic film still, shallow depth of field, anamorphic.","It walks down a rain-soaked Tokyo alley at night, glowing pink and blue neon signs, wet asphalt with reflections, steam, umbrellas and shopfronts passing on both sides. Realistic soft skin lit by the neon."),
"ghibli":w("forest","Hand-painted 1980s Japanese animated film, cel animation, gouache background.","It walks along a path through a lush green summer forest, huge mossy trunks, ferns, shafts of sunlight, drifting pollen."),
"clay":w("street","Stop-motion claymation, everything made of modelling clay with visible fingerprints, miniature set, soft studio light.","It walks down the high street of a colourful clay village with wonky clay houses, striped awnings and clay flower pots."),
"mars":w("open","Epic photorealistic science fiction film, IMAX, golden dust haze.","It walks across the red desert of Mars, rocky ground, distant domes and a landed rocket behind, two moons in a pink sky, dust kicked up by its feet."),
"rubber":w("street","1930s black and white rubber hose cartoon, thick ink lines, film grain, scratches, monochrome.","It walks down a bouncy old-time city street with leaning buildings and lamp posts with faces."),
"aurora":w("forest","Photorealistic nature documentary, crisp cold night.","It walks through a deep snowy pine forest at night, snow falling, a brilliant green and violet aurora in the sky, blue moonlight on the snow."),
"gogh":w("street","Thick impasto oil painting in the style of Vincent van Gogh, swirling visible brush strokes, vivid blue and yellow.","It walks down a village street at night under a swirling starry sky, warm yellow windows and a cafe terrace."),
"reef":w("open","Bright cinematic 3D animated feature film render, underwater caustic light.","It walks along the sandy sea floor through a vivid coral reef, sunbeams from the surface, shoals of tropical fish swimming past, bubbles rising."),
"blocks":w("street","Voxel video game, everything built of chunky cubes, bright daylight, crisp pixel textures.","The creature is built of small cubes too. It walks down a street in a sunny voxel city with blocky trees and square clouds."),
"mushroom":w("forest","Dark fantasy concept art, luminous, richly detailed.","It walks through a night forest of gigantic glowing mushrooms, turquoise and violet bioluminescence, floating spores, mist on the ground."),
"sketch":w("open","Rough graphite pencil sketch on cream paper, cross-hatching, unfinished edges, black and white, hand-drawn line boil.","It walks across a windy meadow with hills and a few birds, all in loose pencil lines."),
"carnival":w("street","Vibrant live-action film, bright midday sun, saturated colours.","It walks at the head of a street carnival in Rio, confetti filling the air, dancers in feather costumes and cheering crowds on both sides, colourful buildings."),
"wool":w("forest","Macro photograph of a handmade felt and knitted wool diorama, soft fuzzy fibres.","The creature is made of needle-felted wool. It walks through a felt woodland with knitted trees, button flowers and cotton-wool clouds."),
"blast":w("street","Blockbuster action film, slow motion, teal and orange grading, lens flares.","It walks calmly away from a gigantic fiery explosion behind it in a ruined city street, sparks, burning debris and smoke, orange rim light, not looking back."),
"paper":w("open","Layered paper cut-out diorama, coloured card with crisp shadows, pop-up book.","It walks across paper hills with paper waves, a paper sun on a string and paper clouds."),
"cyber":w("street","1980s synthwave retro computer graphics, glowing wireframe grid, magenta and cyan, VHS look.","It walks down a neon grid street between glowing wireframe towers with a huge striped setting sun behind."),
}
KEEP=" Keep the character's exact pose, size, position in the frame, face, big round ears and proportions; the feet stay on the ground."
_k={
"neon":"Place this character in a photorealistic cinematic film still: a rain-soaked Tokyo alley at night, dense glowing neon signs, wet asphalt reflections, steam, umbrellas and small shops. Make the character look like a real, physical creature with soft skin, lit by pink and blue neon.",
"ghibli":"Place this character on a path in a lush green summer forest, painted as a hand-painted 1980s Japanese animated film frame with a gouache background: huge mossy trunks, ferns, shafts of sunlight.",
"clay":"Turn this into a stop-motion claymation scene: the character is made of modelling clay with visible fingerprints, on the high street of a colourful wonky clay village with striped awnings and clay flower pots.",
"mars":"Place this character in an epic photorealistic science fiction film still on the red desert of Mars: rocky ground, a tall silver landed rocket standing in the distance behind on the right, distant mountains, two moons in a dusty pink sky, golden sunlight. The character looks like a real physical creature.",
"rubber":"Turn this into a 1930s black and white rubber hose cartoon frame, thick ink lines, film grain and scratches, monochrome. The character walks on an old-time city street with leaning buildings and lamp posts with smiling faces.",
"aurora":"Place this character in a photorealistic snowy pine forest at night under a brilliant green and violet aurora, snow falling, blue moonlight, footprints in the snow. The character looks like a real furry creature.",
"gogh":"Turn this into a thick impasto oil painting in the style of Vincent van Gogh, swirling brush strokes, vivid blue and yellow: the character walks on a cobbled village street at night with a cafe terrace under a swirling starry sky.",
"reef":"Place this character on the sandy sea floor in a vivid coral reef, as a polished 3D animated feature film frame: sunbeams from the surface, shoals of tropical fish, bubbles.",
"blocks":"Turn this into a voxel video game: the character and everything else are built from small chunky cubes. A sunny city street with blocky trees, blocky houses and square clouds.",
"mushroom":"Place this character in a night forest of gigantic glowing mushrooms, luminous dark fantasy concept art, turquoise and violet bioluminescence, floating spores, ground mist, the character rim-lit by the glow.",
"sketch":"Turn this into a rough graphite pencil sketch on cream paper, cross-hatching, black and white, unfinished edges: the character walks across a windy meadow with hills, a crooked tree and a few birds.",
"carnival":"Place this character at the head of a street carnival in Rio in bright midday sun, vibrant live-action film still: confetti filling the air, dancers in feather costumes and cheering crowds on both sides, colourful buildings. The character looks like a real physical creature.",
"wool":"Turn this into a macro photograph of a handmade needle-felted wool diorama: the character is made of fuzzy felted wool, walking through a woodland of knitted trees, button flowers and cotton-wool clouds.",
"blast":"Place this character in a blockbuster action film still: walking calmly away from a gigantic fiery explosion behind it in a ruined city street, sparks, burning debris, smoke, teal and orange grading, orange rim light on the character.",
"paper":"Turn this into a layered paper cut-out diorama in a pop-up book: the character is cut from coloured card with crisp shadows, walking over paper hills, with a paper sun on a string and paper clouds.",
"cyber":"Turn this into 1980s synthwave retro computer graphics: the character glows with magenta and cyan rim light on a neon wireframe grid road between glowing wireframe towers, a huge striped setting sun behind.",
}
K={k:v+KEEP for k,v in _k.items()}
MOVE=" The character walks steadily towards the viewer with bouncy steps while the camera glides backwards in front of it, so the ground slides away beneath its feet and the surroundings recede into the distance on both sides with strong parallax. Smooth continuous motion."
T={k:W[k][1]+MOVE for k in W}
