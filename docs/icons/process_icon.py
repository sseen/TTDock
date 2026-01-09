
import os
import json
from PIL import Image, ImageDraw

def process_icon(source_path, output_dir):
    # Load image
    img = Image.open(source_path).convert("RGBA")
    
    # Floodfill to remove white background
    # We assume the top-left corner is background
    # Using a small tolerance for "white"
    
    # Image.floodfill isn't directly available in standard PIL for transparency replacement in one go easily,
    # but we can use ImageDraw.floodfill to create a mask or modify the image.
    # Actually, let's try a simple approach: if pixel is close to white AND connected to edge.
    
    # Better approach with PIL:
    # 1. Create a seed at (0,0)
    # 2. Use a floodfill algorithm to find all connected background pixels
    # 3. Set them to transparent
    
    # Custom floodfill since PIL's ImageDraw.floodfill fills with color, not transparency easily on existing image without mode issues.
    # But valid tactic: Floodfill with a distinct color (e.g. magenta), then switch that color to transparent.
    
    ImageDraw.floodfill(img, (0, 0), (0, 0, 0, 0), thresh=20) # thresh handles near-whites
    ImageDraw.floodfill(img, (1023, 0), (0, 0, 0, 0), thresh=20)
    ImageDraw.floodfill(img, (0, 1023), (0, 0, 0, 0), thresh=20)
    ImageDraw.floodfill(img, (1023, 1023), (0, 0, 0, 0), thresh=20)

    # Ensure output directory exists
    if not os.path.exists(output_dir):
        os.makedirs(output_dir)

    # Sizes to generate
    sizes = [16, 32, 64, 128, 256, 512, 1024]
    
    # Generate images
    for size in sizes:
        resized_img = img.resize((size, size), Image.Resampling.LANCZOS)
        
        # Save standard size
        resized_img.save(os.path.join(output_dir, f"icon_{size}x{size}.png"))
        
        # Save 2x size (if not 1024, as 1024 is the max)
        if size < 512:
            doubled = size * 2
            resized_2x = img.resize((doubled, doubled), Image.Resampling.LANCZOS)
            resized_2x.save(os.path.join(output_dir, f"icon_{size}x{size}@2x.png"))
            
    # 512@2x is 1024
    if 512 in sizes:
        img.resize((1024, 1024), Image.Resampling.LANCZOS).save(os.path.join(output_dir, "icon_512x512@2x.png"))

    print("Icons generated successfully.")

    # Generate Contents.json
    contents = {
        "images": [],
        "info": {
            "version": 1,
            "author": "xcode"
        }
    }
    
    def add_entry(size, scale):
        filename = f"icon_{size}x{size}"
        if scale == "2x":
            filename += "@2x.png"
        else:
            filename += ".png"
            
        contents["images"].append({
            "size": f"{size}x{size}",
            "idiom": "mac",
            "filename": filename,
            "scale": scale
        })

    # Add entries
    add_entry(16, "1x")
    add_entry(16, "2x")
    add_entry(32, "1x")
    add_entry(32, "2x")
    add_entry(128, "1x")
    add_entry(128, "2x")
    add_entry(256, "1x")
    add_entry(256, "2x")
    add_entry(512, "1x")
    add_entry(512, "2x")
    
    # 1024
    contents["images"].append({
        "size": "1024x1024",
        "idiom": "mac",
        "filename": "icon_1024x1024.png",
        "scale": "1x"
    })

    with open(os.path.join(output_dir, "Contents.json"), "w") as f:
        json.dump(contents, f, indent=2)
    
    print("Contents.json updated.")

if __name__ == "__main__":
    source = "/Users/bestskip/.gemini/antigravity/brain/7f58c5cd-3bcf-4849-8b1d-ad9e72e5b550/mac_clip_flow_aqua_icon_1767926379139.png"
    output = "/Users/bestskip/Downloads/source/MacClipFlow/MacClipFlow/Assets.xcassets/AppIcon.appiconset"
    process_icon(source, output)
