import os
import struct
import zlib

def make_png(w, h, rgba):
    def chunk(tag, data):
        return (
            struct.pack("!I", len(data))
            + tag
            + data
            + struct.pack("!I", zlib.crc32(tag + data) & 0xFFFFFFFF)
        )
    raw = b"".join(b"\x00" + bytes(rgba) * w for _ in range(h))
    return (
        b"\x89PNG\r\n\x1a\n"
        + chunk(b"IHDR", struct.pack("!IIBBBBB", w, h, 8, 6, 0, 0, 0))
        + chunk(b"IDAT", zlib.compress(raw, 9))
        + chunk(b"IEND", b"")
    )

def main():
    icon_dir = "Assets.xcassets/AppIcon.appiconset"
    os.makedirs(icon_dir, exist_ok=True)

    sizes = {
        "icon-120.png": 120,
        "icon-180.png": 180,
        "icon-152.png": 152,
        "icon-1024.png": 1024,
    }
    for filename, size in sizes.items():
        with open(f"{icon_dir}/{filename}", "wb") as f:
            f.write(make_png(size, size, (235, 110, 155, 255)))

    contents = """{
  "images": [
    {"idiom": "iphone", "size": "60x60", "scale": "2x", "filename": "icon-120.png"},
    {"idiom": "iphone", "size": "60x60", "scale": "3x", "filename": "icon-180.png"},
    {"idiom": "ipad", "size": "76x76", "scale": "2x", "filename": "icon-152.png"},
    {"idiom": "ios-marketing", "size": "1024x1024", "scale": "1x", "filename": "icon-1024.png"}
  ],
  "info": {"version": 1, "author": "xcode"}
}"""
    with open(f"{icon_dir}/Contents.json", "w", encoding="utf-8") as f:
        f.write(contents)

if __name__ == "__main__":
    main()
