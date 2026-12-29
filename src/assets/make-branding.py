#!/usr/bin/env python3
"""Installer art for Win11 Linux. The mark is our own: one tall pane and two stacked panes (snap layout)."""
import sys, os
from PIL import Image, ImageDraw, ImageFont

OUT = sys.argv[1]
FONTS = sys.argv[2]   # folder holding the Inter .otf files

def font(weight, size):
    return ImageFont.truetype(os.path.join(FONTS, 'Inter-%s.otf' % weight), size)

def mark(d, x, y, s, fill='white'):
    g = max(2, s // 14); r = max(2, s // 12); left = int(s * 0.54)
    d.rounded_rectangle([x, y, x + left, y + s], r, fill=fill)
    half = (s - g) // 2
    d.rounded_rectangle([x + left + g, y, x + s, y + half], r, fill=fill)
    d.rounded_rectangle([x + left + g, y + half + g, x + s, y + s], r, fill=fill)

def background(w, h):
    a, b, c = (20, 70, 156), (10, 22, 60), (38, 96, 210)
    small = Image.new('RGB', (64, 36))
    for j in range(36):
        for i in range(64):
            t = (i / 63 + j / 35) / 2
            base = [a[k] + (b[k] - a[k]) * t for k in range(3)]
            glow = max(0.0, 1 - (((i - 52) / 30) ** 2 + (j / 24) ** 2))
            small.putpixel((i, j), tuple(int(base[k] + (c[k] - base[k]) * glow) for k in range(3)))
    return small.resize((w, h), Image.BICUBIC)

def slide(name, title, line, note):
    im = background(1600, 900); d = ImageDraw.Draw(im)
    mark(d, 120, 120, 110)
    d.text((120, 340), title, font=font('Bold', 112), fill='white')
    d.text((124, 505), line, font=font('Regular', 48), fill=(222, 232, 255))
    d.text((124, 582), note, font=font('Regular', 40), fill=(168, 192, 240))
    im.save(os.path.join(OUT, name))

def welcome(name):
    im = background(800, 300); d = ImageDraw.Draw(im)
    mark(d, 60, 100, 100)
    d.text((190, 92), 'Win11 Linux', font=font('Bold', 56), fill='white')
    d.text((192, 170), 'Windows-style desktop, built on Ubuntu 26.04', font=font('Regular', 24), fill=(222, 232, 255))
    im.save(os.path.join(OUT, name))

def icon(name, size):
    im = Image.new('RGBA', (size * 4, size * 4), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    d.rounded_rectangle([0, 0, size * 4 - 1, size * 4 - 1], size, fill=(0, 103, 192, 255))
    mark(d, size, size, size * 2)
    im.resize((size, size), Image.LANCZOS).save(os.path.join(OUT, name))

welcome('welcome.png'); welcome('welcome-oem.png')
icon('icon.png', 512); icon('logo.png', 86); icon('start-here.png', 256)
slide('01_slide.png', 'Easy install', 'A few clicks: language, disk, your name and password.', 'No internet needed to install.')
slide('02_slide.png', 'Feels familiar', 'Start menu, File Explorer, Task Manager and Settings.', 'Press the Windows key to search.')
slide('03_slide.png', 'Apps your way', 'Get apps from Raye Store, or open a Windows .exe file.', 'Not every Windows program runs; many everyday ones do.')
