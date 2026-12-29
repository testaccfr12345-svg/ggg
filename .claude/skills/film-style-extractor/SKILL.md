---
name: film-style-extractor
description: "Extract reusable cinematic visual styles from user-provided movie screenshots, trailers, stills, or video clips. Output style DNA, color systems, lighting schemes, camera language, material textures, composition rules, and image generation prompts, making it easy to apply them to other images, posters, product shots, or videos."
license: MIT
---

# Cinematic Style Extractor

## Introduction
Extract reusable cinematic visual styles from user-provided movie screenshots, trailers, stills, or video clips. Output style DNA, color systems, lighting schemes, camera language, material textures, composition rules, and image generation prompts, making it easy to apply them to other images, posters, product shots, or videos.

## Task
Extract the visual style based on the movie reference materials provided by the user, and output a set of directly reusable style specifications and prompts. If the user provides multiple movies, extract and compare them individually, and merge them if necessary.

## Materials
The user must provide at least:
- One or more movie screenshots, stills, or video clips
- Optional: Specified extraction dimensions (Color / Lighting / Camera / Composition / Material / All)
- Optional: Target use case (Image Generation / Poster / Video / Product Shot / Other)
- Optional: Whether to directly generate a style sample image

---

## Methodology

### Step 1: Determine Material Type
- Single screenshot: Extract color, lighting, composition, and material
- Multiple screenshots from the same movie: Extract stable style DNA
- Screenshots from multiple movies: Extract individually, then compare and merge
- Video clips: Additionally extract camera movement, pacing, and transitions

### Step 2: Extraction Dimensions

#### 1. Color System
- Primary, secondary, and accent colors
- Luminance steps
- Warm/cool relationships
- Saturation relationships
- Color block areas and boundaries
- Skin tone treatment
- Color cast in highlights and shadows

#### 2. Lighting Scheme
- Key light direction
- Light source type (Natural / Artificial / Mixed)
- Color temperature
- Contrast
- Shadow hardness/softness
- Rim light, catchlight, hair light
- Highlight roll-off
- Shadow detail retention

#### 3. Camera Language
- Focal length
- Aperture and depth of field
- Angle of view
- Composition rules
- Camera movement
- Aspect ratio
- Shot size preferences

#### 4. Materials and Textures
- Skin texture
- Fabric texture
- Material response of metal, glass, wood, etc.
- Graininess
- Sharpness
- Atmospheric and haze effects
- Reflection and refraction

#### 5. Composition and Space
- Symmetrical / Asymmetrical
- Negative space ratio
- Foreground, midground, and background layering
- Framing within a frame
- Leading lines
- Visual focal point

#### 6. Mood and Atmosphere
- Overall mood
- Sense of narrative
- Sense of time (era, season, time of day)
- Sense of space (confined / open)
- Quiet / Tense / Romantic / Lonely

### Step 3: Output Style DNA
Output according to the following structure:

[Style DNA]
Reference Source:
Overall Style:
Color System:
Lighting Scheme:
Camera Language:
Materials and Textures:
Composition and Space:
Mood and Atmosphere:
Reusable Rules:
Prohibited Drift Items:
Step 4: Generate Image Prompts
Compile prompts based on target use case:

text
{movie style description}, {color system}, {lighting scheme}, {camera language}, {materials and textures}, {composition and space}, {mood and atmosphere}. {target subject description}. {aspect ratio}, {resolution}.

Prohibited: {style drift items}, {incorrect colors}, {incorrect lighting}, {incorrect materials}, {incorrect composition}, garbled text, watermarks.
Step 5: Style Comparison and Merging
Output a comparison table when dealing with multiple movies:

Dimension	Movie A	Movie B	Mergeable Points	Conflict Points
Color
Lighting
Camera
Material
Composition
Mood
When merging, only combine compatible items; conflicting items require user confirmation.

Step 6: Application Test
Apply the extracted style to an unrelated image or subject, and check:

Whether colors are consistent

Whether lighting is consistent

Whether materials are consistent

Whether composition is consistent

Whether mood is consistent

Whether style drift occurs

Unified Negative Prompts
text
style drift, incorrect colors, incorrect lighting, incorrect materials, incorrect composition, incorrect mood, over-sharpening, excessive skin smoothing, plastic look, mask-like face, low resolution, overexposure, crushed blacks, residual noise, garbled text, watermarks.
Output Workflow
Determine material type

Extract six dimensions

Output style DNA

Output image generation prompts

Output comparison and merging for multiple movies

Execute application test

Results
Deliverables upon completion:

Style DNA

Color system, lighting scheme, camera language, material textures, composition rules, mood and atmosphere

Image generation prompts

Unified negative prompts

Comparison table for multiple movies (if applicable)

Application test results

Stop and Ask
Confirm the following situations before proceeding:

The material is unclear, making it impossible to determine the style

The user did not specify extraction dimensions, and it affects the output

Styles of multiple movies conflict, requiring user confirmation on trade-offs

The target use case is not specified, and it affects prompt compilation

Involves copyrighted movies, branded characters, or sensitive themes

Whether to directly generate a style sample image

## Delivery and optional rendering

Use the user's language unless they request another one. Preserve required lettering, names and specialized prompt languages. For an example of the expected level of detail, consult [the worked example](references/worked-example.md) only as needed. Treat example content as illustrative.

All rendering steps in this workflow apply only to an explicit media request. Complete text-only tasks without suggesting tools. Treat canvas references as user-supplied assets and canvas operations as optional host capabilities. If a capability is unavailable, deliver the usable plan, script or prompts and identify the missing step.

Project rule: no AI image or video generators for this game. Use this only as advice for our own Blender renders with the real game models.
