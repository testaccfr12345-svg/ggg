#!/usr/bin/env python3
"""ground.py: five wet grounds of the hill and the garden out of Poly Haven photos (CC0), made cold and dark for a night in the rain. Writes tex/M6G_*_C/_N/_R.jpg and puts them into this computer's asset table."""
import io, json, sys, urllib.request
from pathlib import Path
import numpy as np
from PIL import Image

HERE = Path(__file__).parent
LIST = {  # our name: photo, mean brightness, how much of the colour stays, tint
    "M6G_Grass": ("grass_ground", 74, .55, (.86, 1.02, .96)), "M6G_Forest": ("forrest_ground_01", 78, .5, (.96, 1, 1.02)), "M6G_Gravel": ("gravel_ground_01", 116, .3, (.96, 1, 1.05)),
    "M6G_Mud": ("brown_mud_leaves_01", 78, .45, (.98, 1, 1.02)), "M6G_Rock": ("rock_wall_02", 96, .3, (.95, 1, 1.05)),
}


def get(url):
    return urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "texture-fetch/1.0"}), timeout=40).read()


def main():
    (HERE / "tex").mkdir(exist_ok=True)
    out = []
    for name, (photo, mean, keep, tint) in LIST.items():
        files = json.loads(get("https://api.polyhaven.com/files/" + photo))
        for key, letter, size in (("Diffuse", "C", 1024), ("nor_gl", "N", 512), ("Rough", "R", 512)):
            im = Image.open(io.BytesIO(get(files[key]["1k"]["jpg"]["url"]))).convert("RGB").resize((size, size), Image.LANCZOS)
            a = np.asarray(im).astype(float)
            if letter == "C":
                g = a.mean(2, keepdims=True)
                a = (g + (a - g) * keep) * np.array(tint)
                a = (a - a.mean()) * .92 + mean
            elif letter == "R":  # rain: smoother, most of all in the hollows
                a = 40 + a * .55
            f = HERE / "tex" / f"{name}_{letter}.jpg"
            Image.fromarray(a.clip(0, 255).astype("uint8")).save(f, quality=86)
            out.append(f)
        print(name, photo)
    sys.path.insert(0, str(HERE.parents[1] / "tools"))
    import assets
    print("\n".join(assets.add(out)))


if __name__ == "__main__":
    main()
