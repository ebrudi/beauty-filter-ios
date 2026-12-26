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
    if os.path.isdir(icon_dir):
        return
    os.makedirs(icon_dir, exist_ok=True)
    with open(f"{icon_dir}/icon-1024.png", "wb") as f:
        f.write(make_png(1024, 1024, (235, 110, 155, 255)))
    with open(f"{icon_dir}/icon-152.png", "wb") as f:
        f.write(make_png(152, 152, (235, 110, 155, 255)))
    contents = """{
  "images": [
    {"idiom": "iphone", "size": "60x60", "scale": "2x"},
    {"idiom": "iphone", "size": "60x60", "scale": "3x"},
    {"idiom": "ipad", "size": "76x76", "scale": "2x", "filename": "icon-152.png"},
    {"idiom": "ios-marketing", "size": "1024x1024", "scale": "1x", "filename": "icon-1024.png"}
  ],
  "info": {"version": 1, "author": "xcode"}
}"""
    with open(f"{icon_dir}/Contents.json", "w", encoding="utf-8") as f:
        f.write(contents)

if __name__ == "__main__":
    main()
