from PIL import Image, ImageDraw, ImageFont
import os

def create_icon(size, output_path):
    img = Image.new('RGBA', (size, size), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)
    
    # Draw rounded background with gradient simulation
    radius = int(size * 0.22) # iOS squircle radius
    # Deep indigo background
    draw.rounded_rectangle([0, 0, size - 1, size - 1], radius=radius, fill=(46, 51, 97, 255))
    
    # Inner subtle glow circle
    margin = int(size * 0.12)
    draw.ellipse([margin, margin, size - margin, size - margin], fill=(59, 130, 246, 35))
    
    # Draw Taka / Hishab stylized symbol
    # Let's draw a sleek currency badge & '৳' symbol
    # Center circle
    center_r = int(size * 0.30)
    cx, cy = size // 2, size // 2
    draw.ellipse([cx - center_r, cy - center_r, cx + center_r, cy + center_r], fill=(245, 158, 11, 240))
    
    # Inner cutout ring
    inner_r = int(size * 0.23)
    draw.ellipse([cx - inner_r, cy - inner_r, cx + inner_r, cy + inner_r], fill=(46, 51, 97, 255))
    
    # Taka horizontal bars
    bar_h = max(2, int(size * 0.035))
    bar_w = int(size * 0.32)
    draw.rounded_rectangle([cx - bar_w//2, cy - int(size * 0.08), cx + bar_w//2, cy - int(size * 0.08) + bar_h], radius=bar_h//2, fill=(245, 158, 11, 255))
    draw.rounded_rectangle([cx - bar_w//2, cy + int(size * 0.04), cx + bar_w//2, cy + int(size * 0.04) + bar_h], radius=bar_h//2, fill=(245, 158, 11, 255))
    
    # Vertical stem
    stem_w = max(3, int(size * 0.045))
    stem_h = int(size * 0.36)
    draw.rounded_rectangle([cx - stem_w//2, cy - stem_h//2, cx + stem_w//2, cy + stem_h//2], radius=stem_w//2, fill=(245, 158, 11, 255))

    img.save(output_path, 'PNG')
    print(f"Created icon: {output_path} ({size}x{size})")

out_dir = r"d:\Hisab\web-preview"
create_icon(192, os.path.join(out_dir, "icon-192.png"))
create_icon(512, os.path.join(out_dir, "icon-512.png"))
create_icon(180, os.path.join(out_dir, "apple-touch-icon.png"))

