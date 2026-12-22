"""Pack the approved hero animation PNGs for Godot; takes the rig folder as argument.
Fixed crop/pivot across all tracks; 2x source supersampling at normal play scale.
No artist/source machine paths are embedded in the resulting project.
"""
from pathlib import Path
import argparse, json
from PIL import Image

CLIPS = (("idle", 8), ("run", 16), ("jump", 12), ("attack", 12), ("hook", 14))
CROP = (64, 96, 472, 464)
CELL, PAD, GRID = (212, 192), 4, 8


def pack(root, output):
    rig = json.loads((root / "rig.json").read_text())
    assert rig["frame_counts"] == dict(CLIPS) and rig["pivot_px"] == [226,448]
    atlas = Image.new("RGBA", (CELL[0] * GRID, CELL[1] * GRID))
    i = 0
    for name, count in CLIPS:
        for index in range(count):
            frame = Image.open(root / name / f"{index:02}.png").convert("RGBA")
            assert frame.size == (512, 512)
            bbox = frame.getchannel("A").getbbox()
            assert bbox and bbox[0] >= CROP[0] and bbox[1] >= CROP[1] and bbox[2] <= CROP[2] and bbox[3] <= CROP[3], (name,index,bbox)
            region = frame.crop(CROP).resize((204,184), Image.Resampling.LANCZOS)
            atlas.paste(region, (CELL[0]*(i%GRID)+PAD, CELL[1]*(i//GRID)+PAD))
            i += 1
    assert i==62
    atlas.save(output, optimize=True)

if __name__ == "__main__":
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("rig",type=Path)
    p.add_argument("--out",type=Path,default=Path(__file__).resolve().parents[1]/"assets"/"hero_motion"/"butcher_player.png")
    args=p.parse_args()
    pack(args.rig,args.out)
