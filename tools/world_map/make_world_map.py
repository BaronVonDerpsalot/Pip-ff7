"""Builds the world-map test's terrain from real data (Later: Creatures and world, "Fully 3D world map").

Run by hand, not by the game. Needs numpy, Pillow, tifffile and imagecodecs (pip install tifffile imagecodecs).
Download the four tiles into one folder first (all free, no account):

  B=https://copernicus-dem-30m.s3.amazonaws.com
  curl -o dem_w004.tif $B/Copernicus_DSM_COG_10_N54_00_W004_00_DEM/Copernicus_DSM_COG_10_N54_00_W004_00_DEM.tif
  curl -o dem_w003.tif $B/Copernicus_DSM_COG_10_N54_00_W003_00_DEM/Copernicus_DSM_COG_10_N54_00_W003_00_DEM.tif
  W=https://esa-worldcover.s3.eu-central-1.amazonaws.com/v200/2021/map
  curl -o wc_w006.tif $W/ESA_WorldCover_10m_2021_v200_N54W006_Map.tif
  curl -o wc_w003.tif $W/ESA_WorldCover_10m_2021_v200_N54W003_Map.tif

then:  python make_world_map.py <that folder> <repo>/assets/world_map

The area is the Lake District from the Cumbrian coast to Ullswater and Windermere (54.2-54.8 N, 3.6-2.6 W,
about 65 x 67 km), cut square.
Writes:
  height.png  513 x 513. Height in metres above the area's lowest point, as 16 bits: red is the high byte, green the
              low byte, over the range printed at the end (copy it into world_map_test.gd). Blue is 255 on water.
  biome.png   2048 x 2048 colours, one per ESA WorldCover class, roughly painted (the map's ground colours).

Data: Copernicus DEM GLO-30 (c) DLR e.V. 2010-2014 and (c) Airbus Defence and Space GmbH 2014-2018, provided under
COPERNICUS by the European Union and ESA; ESA WorldCover 2021 v200 (c) ESA, CC BY 4.0.
"""
import sys
from pathlib import Path

import numpy as np
import tifffile
from PIL import Image, ImageFilter

NORTH, SOUTH = 54.8, 54.2
WEST, EAST = -3.6, -2.6
HEIGHT_SIZE = 513
BIOME_SIZE = 2048

# ESA WorldCover classes, as map colours (bright, a little storybook).
CLASS_COLOURS = {
    10: (46, 110, 52),    # tree cover
    20: (122, 140, 70),   # shrubland
    30: (128, 178, 82),   # grassland
    40: (196, 190, 96),   # cropland
    50: (168, 150, 140),  # built-up
    60: (150, 140, 120),  # bare / sparse
    70: (240, 244, 250),  # snow and ice
    80: (54, 110, 170),   # water
    90: (90, 130, 100),   # wetland
    95: (60, 110, 80),    # mangroves
    100: (150, 160, 110), # moss and lichen
    0: (54, 110, 170),    # no data: the sea off the tile
}


def resample(a: np.ndarray, size: int, mode) -> np.ndarray:
    img = Image.fromarray(a)
    return np.asarray(img.resize((size, size), mode))


def main(tiles: str, out_dir: str) -> None:
    src = Path(tiles)
    out = Path(out_dir)
    out.mkdir(parents=True, exist_ok=True)

    # Two DEM tiles side by side make 55-54 N, 4-2 W: 3600 rows, 2400 columns a degree at this latitude.
    dem = np.hstack([tifffile.imread(src / "dem_w004.tif"), tifffile.imread(src / "dem_w003.tif")]).astype(np.float32)
    rows, per_deg_x = dem.shape[0], dem.shape[1] / 2.0
    dem = dem[int(round((55.0 - NORTH) * rows)):int(round((55.0 - SOUTH) * rows)),
              int(round((WEST + 4.0) * per_deg_x)):int(round((EAST + 4.0) * per_deg_x))]
    dem = np.maximum(dem, 0.0)

    # WorldCover's two 3-degree tiles side by side make 57-54 N, 6-0 W; read from their 3000-per-degree overview.
    def overview(name: str) -> np.ndarray:
        tif = tifffile.TiffFile(src / name)
        return next(p for p in tif.pages if p.shape[0] == 9000).asarray()
    wc = np.hstack([overview("wc_w006.tif"), overview("wc_w003.tif")])
    per_deg = wc.shape[0] / 3.0
    r0, r1 = int((57.0 - NORTH) * per_deg), int((57.0 - SOUTH) * per_deg)
    c0, c1 = int((WEST + 6.0) * per_deg), int((EAST + 6.0) * per_deg)
    wc = wc[r0:r1, c0:c1]

    h = resample(dem, HEIGHT_SIZE, Image.BILINEAR)
    water = resample(wc, HEIGHT_SIZE, Image.NEAREST) == 80
    water |= h <= 0.5
    lo, hi = float(h.min()), float(h.max())
    q = np.round((h - lo) / (hi - lo) * 65535.0).astype(np.uint32)
    rgb = np.zeros((HEIGHT_SIZE, HEIGHT_SIZE, 3), np.uint8)
    rgb[..., 0] = q >> 8
    rgb[..., 1] = q & 255
    rgb[..., 2] = np.where(water, 255, 0)
    Image.fromarray(rgb).save(out / "height.png")

    classes = resample(wc, BIOME_SIZE, Image.NEAREST)
    colours = np.zeros((BIOME_SIZE, BIOME_SIZE, 3), np.uint8)
    for cls, col in CLASS_COLOURS.items():
        colours[classes == cls] = col
    # Softened a little, so the land-cover pixels read as painted patches rather than squares.
    Image.fromarray(colours).filter(ImageFilter.GaussianBlur(1.6)).save(out / "biome.png")

    print("height range: %.1f to %.1f m" % (lo, hi))
    print("water: %.0f%% of the map" % (100.0 * water.mean()))


if __name__ == "__main__":
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    main(*sys.argv[1:])
