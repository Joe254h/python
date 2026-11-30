import sys, numpy as np, netCDF4 as nc, shapefile
import matplotlib; matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.path import Path
from matplotlib.colors import LinearSegmentedColormap
R, out = sys.argv[1], sys.argv[2]
d = nc.Dataset(f"{R}/datasets/shared/elev.nc")
lat, lon, z = d["lat"][:], d["lon"][:], np.asarray(d["elevation"][:], dtype=float)
sf = shapefile.Reader(f"{R}/shapes/Rwanda_shapes/Rwanda_region.shp")
polys = []
for sh in sf.shapes():
    pts = sh.points; parts = list(sh.parts) + [len(pts)]
    for a, b in zip(parts[:-1], parts[1:]):
        polys.append(np.array(pts[a:b]))
LON, LAT = np.meshgrid(lon, lat)
inside = np.zeros(LON.shape, bool)
for p in polys:
    inside |= Path(p).contains_points(np.c_[LON.ravel(), LAT.ravel()]).reshape(LON.shape)
zin = z[inside]
print(f"cells inside Rwanda: {inside.sum()}, elev min {zin.min():.0f} max {zin.max():.0f} mean {zin.mean():.0f}")
m = (lat >= -3.0) & (lat <= -0.85); n = (lon >= 28.6) & (lon <= 31.1)
sl, sn, sz = lat[m], lon[n], z[np.ix_(m, n)]
cmap = LinearSegmentedColormap.from_list("terr", ["#2E8B3E", "#A3CB38", "#EEB437", "#B5651D", "#6B3E26", "#F2F2F2"])
fig, ax = plt.subplots(figsize=(6.2, 5.8), dpi=260)
dl = 0.05
pm = ax.pcolormesh(np.r_[sn - dl, sn[-1] + dl], np.r_[sl - dl, sl[-1] + dl], sz, cmap=cmap, vmin=800, vmax=3300, shading="flat",
                   edgecolors=(1, 1, 1, 0.35), linewidth=0.25)
for p in polys:
    ax.plot(p[:, 0], p[:, 1], color="#0B3A53", lw=1.6)
for name, la, lo in [("Kigali", -1.944, 30.062), ("Huye", -2.597, 29.739)]:
    ax.plot(lo, la, "o", ms=6, mfc="white", mec="#0B3A53", mew=1.6)
    ax.text(lo + 0.06, la + 0.04, name, fontsize=10, color="#0B3A53", weight="bold",
            bbox=dict(boxstyle="round,pad=0.2", fc="white", ec="none", alpha=0.85))
ax.set_xlim(28.6, 31.1); ax.set_ylim(-3.0, -0.85); ax.set_aspect("equal")
ax.tick_params(labelsize=8, colors="#33475B")
ax.set_xticks([29, 29.5, 30, 30.5, 31]); ax.set_yticks([-3, -2.5, -2, -1.5, -1])
ax.set_xticklabels([f"{x}°E" for x in [29, 29.5, 30, 30.5, 31]]); ax.set_yticklabels([f"{abs(y)}°S" for y in [-3, -2.5, -2, -1.5, -1]])
for s in ax.spines.values(): s.set_color("#C9D5DE")
cb = fig.colorbar(pm, ax=ax, fraction=0.04, pad=0.02); cb.set_label("Elevation on the cGAN grid (m)", fontsize=9, color="#33475B"); cb.ax.tick_params(labelsize=8, colors="#33475B")
cb.outline.set_edgecolor("#C9D5DE")
fig.tight_layout(); fig.savefig(out, transparent=False, facecolor="white", bbox_inches="tight", pad_inches=0.06)
