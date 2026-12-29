---
name: social-cover-design
description: "Design a cover for short videos, podcasts, articles, or social media content that remains clear even at thumbnail size, with a well-defined subject, title hierarchy, and visual focus."
license: MIT
---

# Content Cover Design

## Task

Transform the content theme into a cover that provides a compelling reason to click without misleading the audience. Deliver a single final image by default, rather than a poster series.

## Input

- Content theme and target platform.
- The exact text for the main cover title; if not provided, suggest two to three short titles for selection first.
- Essential characters, products, brands, and reference images to be used.

## Workflow

1. Select a visible core conflict, outcome, or object from the content as the focal point.
2. Condense the title to a length that remains readable even on a thumbnail, and clarify the spatial relationship between the title and the subject.
3. Determine the aspect ratio, contrasting colors, character or object cropping, and background complexity, then write the image prompt.
4. When the user requests the final image, generate it using the canvas image tool. Check the subject recognition and title readability at a reduced size; if necessary, convert the text into a subsequent typesetting plan.

## Output

- Cover angle and a one-sentence rationale
- Main title and alternative titles
- Composition and color scheme description
- A cover image when requested by the user

## Constraints

- The title must align with the facts of the body text or video, without fabricating non-existent outcomes.
- Reference images are used to understand the visual language; do not copy others' complete compositions or logos.
- Do not design the cover as a movie poster; prioritize small-size readability and platform cropping.

## Delivery and optional rendering

Use the user's language unless they request another one. Preserve required lettering, names and specialized prompt languages. For an example of the expected level of detail, consult [the worked example](references/worked-example.md) only as needed. Treat example content as illustrative.

All rendering steps in this workflow apply only to an explicit media request. Complete text-only tasks without suggesting tools. Treat canvas references as user-supplied assets and canvas operations as optional host capabilities. If a capability is unavailable, deliver the usable plan, script or prompts and identify the missing step.

Project rule: no AI image or video generators for this game. Use this only as advice for our own Blender renders with the real game models.
