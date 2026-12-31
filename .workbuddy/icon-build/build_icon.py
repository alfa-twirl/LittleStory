# -*- coding: utf-8 -*-
"""
Twirl Story App 图标生成
基于 family.png（Twirlywoos 一家）二次构图：
  天空渐变 + 阳光光晕 + 草地缓坡 + 落影 + 大尺寸家庭角色（保留原图不重绘）
构建于 2048 超采样画布，降采样到 1024 保证边缘平滑。
"""
from PIL import Image, ImageDraw, ImageFilter, ImageEnhance

SRC = r"E:/project/LittleStory/ios/TwirlStory/Resources/Assets.xcassets/family.imageset/family.png"
OUT = r"E:/project/LittleStory/ios/TwirlStory/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png"
PREVIEW = r"E:/project/LittleStory/docs/icon-preview.png"

S = 2048            # 超采样画布
FINAL = 1024        # 输出尺寸

# ---------- 1. 角色：裁切 + 高质量放大 ----------
src = Image.open(SRC).convert("RGBA")
bbox = src.getchannel("A").getbbox()          # (43, 89, 333, 306)
pad = 3
l, t, r, b = bbox[0]-pad, bbox[1]-pad, bbox[2]+pad, bbox[3]+pad
l, t = max(l, 0), max(t, 0)
r, b = min(r, src.width), min(b, src.height)
chars = src.crop((l, t, r, b))

TARGET_W = 1780          # 相当于 1024 画布上的 ~890px 宽（87%）
scale = TARGET_W / chars.width
chars = chars.resize((TARGET_W, round(chars.height * scale)), Image.LANCZOS)
chars = chars.filter(ImageFilter.UnsharpMask(radius=2.2, percent=72, threshold=3))

# ---------- 2. 背景 2048：暖色奶油渐变（儿童暖调） ----------
def lerp(c1, c2, f):
    return tuple(round(a + (bb - a) * f) for a, bb in zip(c1, c2))

SKY_TOP = (255, 218, 183)      # #FFDAB7 蜜桃暖橙
SKY_LOW = (255, 246, 230)      # #FFF6E6 奶油米白
sky = Image.new("RGB", (S, S))
d = ImageDraw.Draw(sky)
for y in range(S):
    f = min(1.0, y / (S * 0.72))
    d.line([(0, y), (S, y)], fill=lerp(SKY_TOP, SKY_LOW, f))

# ---------- 3. 阳光光晕（角色身后，提升层次） ----------
glow_size = 1560
grad = Image.radial_gradient("L").resize((glow_size, glow_size))   # 中心黑->边缘白
glow_alpha = grad.point(lambda v: max(0, 145 - v))                 # 中心 145 -> 边缘 0
glow = Image.new("RGBA", (S, S), (0, 0, 0, 0))
warm = Image.new("RGBA", (glow_size, glow_size), (255, 243, 205, 255))
warm.putalpha(glow_alpha)
gx = (S - glow_size) // 2
gy = int(S * 0.545) - glow_size // 2
glow.alpha_composite(warm, (gx, gy))
sky = sky.convert("RGBA")
sky.alpha_composite(glow)

# ---------- 4. 草地缓坡（渐变绿椭圆，超采样平滑） ----------
HILL_TOP = 1502          # 椭圆顶点 y = 1502 - 744 ≈ 758（即 1024 上的 379）
hill_mask = Image.new("L", (S, S), 0)
hd = ImageDraw.Draw(hill_mask)
hd.ellipse((S//2 - 1900, HILL_TOP - 744, S//2 + 1900, HILL_TOP + 744), fill=255)

hill_grad = Image.new("RGB", (S, S))
hd2 = ImageDraw.Draw(hill_grad)
G_TOP = (216, 238, 190)        # #D8EEBE 暖黄绿
G_BOT = (166, 210, 140)        # #A6D28C 暖草绿
for y in range(S):
    f = min(1.0, max(0.0, (y - HILL_TOP + 744) / (S * 0.55)))
    hd2.line([(0, y), (S, y)], fill=lerp(G_TOP, G_BOT, f))

hill_layer = Image.new("RGBA", (S, S), (0, 0, 0, 0))
hill_layer.paste(hill_grad, (0, 0), hill_mask)
sky.alpha_composite(hill_layer)

# ---------- 5. 角色落影 ----------
shadow = Image.new("L", (S, S), 0)
sd = ImageDraw.Draw(shadow)
sd.ellipse((S//2 - 700, 1745 - 100, S//2 + 700, 1745 + 100), fill=84)
shadow = shadow.filter(ImageFilter.GaussianBlur(46))
shadow_layer = Image.new("RGBA", (S, S), (0, 0, 0, 0))
shadow_layer.putalpha(shadow)
sky.alpha_composite(shadow_layer)

# ---------- 6. 合成角色 ----------
cx = (S - chars.width) // 2
cy = 1756 - chars.height        # 角色底边 y=1756（1024 上 ~878），坐在坡上
sky.alpha_composite(chars, (cx, cy))

# ---------- 7. 降采样输出（不透明 RGB） ----------
icon = sky.resize((FINAL, FINAL), Image.LANCZOS).convert("RGB")
icon.save(OUT, optimize=True)
print("icon saved:", OUT, icon.size)

# ---------- 8. 预览图：圆角多尺寸 ----------
def rounded(im, radius_ratio=0.2237):
    w, h = im.size
    m = Image.new("L", (w, h), 0)
    ImageDraw.Draw(m).rounded_rectangle((0, 0, w, h), radius=round(w * radius_ratio), fill=255)
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    out.paste(im, (0, 0), m)
    return out

canvas = Image.new("RGBA", (1400, 700), (243, 244, 246, 255))
big = rounded(icon.resize((600, 600), Image.LANCZOS))
canvas.alpha_composite(big, (70, 50))
mid = rounded(icon.resize((280, 280), Image.LANCZOS))
canvas.alpha_composite(mid, (760, 90))
small = rounded(icon.resize((140, 140), Image.LANCZOS))
canvas.alpha_composite(small, (760, 420))
tiny = rounded(icon.resize((90, 90), Image.LANCZOS))
canvas.alpha_composite(tiny, (960, 455))
tiny2 = rounded(icon.resize((60, 60), Image.LANCZOS))
canvas.alpha_composite(tiny2, (1110, 470))
canvas.convert("RGB").save(PREVIEW, optimize=True)
print("preview saved:", PREVIEW)
