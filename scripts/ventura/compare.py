"""Compares scenes drawn as macOS 13 draws them with the same scenes drawn natively, and prints the largest differences.

Usage: compare.py <native directory> <ventura directory>
"""
import base64, io, pathlib, sys
from PIL import Image, ImageChops

native, ventura = map(pathlib.Path, sys.argv[1:])
results = []
for path in sorted(native.glob("*.png")):
    other = ventura / path.name
    if not other.exists():
        print("MISSING", path.name)
        continue
    a, b = Image.open(path).convert("RGB"), Image.open(other).convert("RGB")
    if a.size != b.size:
        results.append((1.0, path.name, a, b))
        print("SIZE", path.name, a.size, b.size)
        continue
    changed = ImageChops.difference(a, b).convert("L").point(lambda v: 255 if v > 24 else 0)
    share = changed.histogram()[255] / (a.width * a.height)
    if share:
        results.append((share, path.name, a, b))
results.sort(key=lambda r: -r[0])
print("COMPARED", len(list(native.glob("*.png"))), "DIFFERENT", len(results))
for share, name, _, _ in results:
    print(f"DIFF {share:.5f} {name}")
for share, name, a, b in results[:30]:
    if share < 0.0005:
        break
    both = Image.new("RGB", (max(a.width, b.width), a.height + b.height + 8), "red")
    both.paste(a, (0, 0))
    both.paste(b, (0, a.height + 8))
    both.thumbnail((1000, 1000))
    data = io.BytesIO()
    both.save(data, "JPEG", quality=70)
    print("IMAGE", name.replace(".png", ".jpg"), base64.b64encode(data.getvalue()).decode())
