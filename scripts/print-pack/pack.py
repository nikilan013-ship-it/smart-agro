import pymupdf, io, sys
from PIL import Image
Image.MAX_IMAGE_PIXELS = None
MODE = sys.argv[1]          # bw | colour
OUT = sys.argv[2]
P = 'png/' + MODE + '_'
MM = 72 / 25.4
A4W, A4H = 210 * MM, 297 * MM
GLUE = 10  # mm
doc = pymupdf.open()


def img_bytes(im):
    im = im.convert('L') if MODE == 'bw' else im.convert('RGB')
    b = io.BytesIO()
    im.save(b, 'JPEG', quality=85, dpi=(200, 200))
    return b.getvalue()


def header(page, title, sub=''):
    page.insert_text((12 * MM, 11 * MM), title, fontsize=10, fontname='hebo')
    if sub:
        page.insert_text((12 * MM, 15.5 * MM), sub, fontsize=7.5, fontname='helv', color=(0.3, 0.3, 0.3))


def place(page, im, x, y, w, h):
    page.insert_image(pymupdf.Rect(x * MM, y * MM, (x + w) * MM, (y + h) * MM), stream=img_bytes(im))


def strip(sh, r):
    sh.draw_rect(r)
    sh.finish(color=None, fill=(0.85, 0.85, 0.85), fill_opacity=0.55)


def dashed(sh, a, b):
    sh.draw_line(a, b)
    sh.finish(color=(0, 0, 0), width=0.8, dashes='[4 3] 0')


def tiles(name, title, w_mm, h_mm, cols, rows):
    im = Image.open(P + name + '.png')
    px = im.width / w_mm
    tw, th = w_mm / cols, h_mm / rows
    n = 0
    for r in range(rows):
        for c in range(cols):
            n += 1
            gr = GLUE if c < cols - 1 else 0
            gb = GLUE if r < rows - 1 else 0
            x0, y0 = c * tw, r * th
            crop = im.crop((round(x0 * px), round(y0 * px), round((x0 + tw + gr) * px), round((y0 + th + gb) * px)))
            pg = doc.new_page(width=A4W, height=A4H)
            pos = f'row {r+1}, column {c+1}' if rows > 1 else f'left to right: {c+1}'
            header(pg, f'{title}  -  part {n} of {cols*rows}  ({pos})',
                   'Print at 100% / Actual size. Stick the next part ON TOP of the grey glue strip, its edge on the dashed line.')
            ox, oy = (210 - (tw + gr)) / 2, 22
            place(pg, crop, ox, oy, tw + gr, th + gb)
            sh = pymupdf.Shape(pg)
            L, T, R, B = ox * MM, oy * MM, (ox + tw + gr) * MM, (oy + th + gb) * MM
            if gr:
                strip(sh, pymupdf.Rect((ox + tw) * MM, T, R, B))
                dashed(sh, ((ox + tw) * MM, T), ((ox + tw) * MM, B))
            if gb:
                strip(sh, pymupdf.Rect(L, (oy + th) * MM, R, B))
                dashed(sh, (L, (oy + th) * MM), (R, (oy + th) * MM))
            sh.draw_rect(pymupdf.Rect(L, T, R, B))
            sh.finish(color=(0.6, 0.6, 0.6), width=0.4)
            sh.commit()
            pg.insert_text((L, B + 6 * MM), f'Whole poster when stuck: {w_mm/10:g} x {h_mm/10:g} cm',
                           fontsize=7.5, fontname='helv', color=(0.3, 0.3, 0.3))


def single(name, title, w_mm=None, rotate=False):
    im = Image.open(P + name + '.png')
    if rotate:
        im = im.rotate(90, expand=True)
    pg = doc.new_page(width=A4W, height=A4H)
    header(pg, title)
    if w_mm is None:
        w = 186
        h = w * im.height / im.width
        if h > 265:
            h = 265
            w = h * im.width / im.height
    else:
        w = w_mm
        h = w * im.height / im.width
    place(pg, im, (210 - w) / 2, 22, w, h)


def full(name):
    im = Image.open(P + name + '.png')
    pg = doc.new_page(width=A4W, height=A4H)
    place(pg, im, 0, 0, 210, 297)


INTRO = [
    ('Smart Agro - A4 print pack, BLACK AND WHITE (ink saver)', 14, 'hebo'), ('', 8, 'helv'),
    ('Print every page on A4, black and white, at 100% / "Actual size" (NOT "Fit to page").', 10, 'helv'),
    ('White backgrounds on purpose: uses very little toner.', 10, 'helv'), ('', 8, 'helv'),
    ('PAGES TO STICK TOGETHER: 32 pages make 8 big posters', 11, 'hebo'),
    ('  Pages  2-4    Box poster 1  Smart Agro title   3 parts -> 45 x 20.5 cm', 9.5, 'cour'),
    ('  Pages  5-7    Box poster 2  How it works       3 parts -> 45 x 20.5 cm', 9.5, 'cour'),
    ('  Pages  8-10   Box poster 3  IKS wisdom         3 parts -> 45 x 20.5 cm', 9.5, 'cour'),
    ('  Pages 11-13   Box poster 4  Herb friend        3 parts -> 45 x 20.5 cm', 9.5, 'cour'),
    ('  Pages 14-21   Standing board (A2)              8 parts -> 59.4 x 42 cm', 9.5, 'cour'),
    ('  Pages 22-25   A3 poster  Smart Agro            4 parts -> 29.7 x 42 cm', 9.5, 'cour'),
    ('  Pages 26-29   A3 poster  How it works          4 parts -> 29.7 x 42 cm', 9.5, 'cour'),
    ('  Pages 30-33   A3 poster  Mooligai Nanban       4 parts -> 29.7 x 42 cm', 9.5, 'cour'),
    ('', 8, 'helv'), ('SINGLE PAGES (no sticking): 11 pages', 11, 'hebo'),
    ('  Page  1       This page (instructions)', 9.5, 'cour'),
    ('  Page  34      Name board with QR (A6, real size) - cut out', 9.5, 'cour'),
    ('  Page  35      Guide: table layout', 9.5, 'cour'),
    ('  Page  36      Guide: wiring (wire colours need the colour file)', 9.5, 'cour'),
    ('  Page  37      Small labels, real size - cut on the dashed lines', 9.5, 'cour'),
    ('  Pages 38-43   Judges feature guide (6 pages, staple)', 9.5, 'cour'),
    ('', 8, 'helv'), ('HOW TO STICK', 11, 'hebo'),
    ('  1. Lay the parts out in order (row 1 left to right, then row 2).', 10, 'helv'),
    ('  2. Each part has a grey 1 cm GLUE STRIP on its right and/or bottom side.', 10, 'helv'),
    ('  3. Glue the strip. Lay the next part on top, its edge exactly on the dashed line.', 10, 'helv'),
    ('  4. Do NOT cut the glue strips off. Trim the white page margins at the end.', 10, 'helv'),
    ('', 8, 'helv'), ('OPTIONAL COLOUR FILE: Smart-Agro-COLOUR-5-pages.pdf', 11, 'hebo'),
    ('  If you print it, SKIP these B&W pages: 2, 3, 4 (front title), 34 (name board), 36 (wiring).', 10, 'helv'),
    ('  Then you print 38 B&W pages + 5 colour pages.', 10, 'helv'),
]

if MODE == 'bw':
    pg = doc.new_page(width=A4W, height=A4H)
    y = 22
    for t, s, f in INTRO:
        pg.insert_text((14 * MM, y * MM), t, fontsize=s, fontname=f)
        y += s * 0.55 + 1.2
    tiles('box1', 'Box poster 1 - Smart Agro title', 450, 205, 3, 1)
    tiles('box2', 'Box poster 2 - How it works', 450, 205, 3, 1)
    tiles('box3', 'Box poster 3 - IKS wisdom', 450, 205, 3, 1)
    tiles('box4', 'Box poster 4 - Herb friend', 450, 205, 3, 1)
    tiles('board', 'Standing board (A2)', 594, 420, 4, 2)
    tiles('a3_1', 'A3 poster - Smart Agro', 297, 420, 2, 2)
    tiles('a3_2', 'A3 poster - How it works', 297, 420, 2, 2)
    tiles('a3_3', 'A3 poster - Mooligai Nanban', 297, 420, 2, 2)
    single('name', 'Name board with QR (A6, real size 14.8 x 10.5 cm) - cut out', w_mm=148)
    single('layout', 'Guide - table layout (scaled to A4)', rotate=True)
    single('wiring', 'Guide - wiring (scaled to A4). Wire colours: see the colour file.', rotate=True)
    full('labels')
    g = pymupdf.open(P + 'guide.pdf')
    for i in range(g.page_count):
        pix = g[i].get_pixmap(dpi=200, colorspace=pymupdf.csGRAY)
        p2 = doc.new_page(width=A4W, height=A4H)
        p2.insert_image(p2.rect, stream=pix.tobytes('jpeg', jpg_quality=85))
else:
    tiles('box1', 'COLOUR - Box poster 1, Smart Agro title (replaces B&W pages 2-4)', 450, 205, 3, 1)
    single('name', 'COLOUR - Name board with QR, A6 real size (replaces B&W page 34)', w_mm=148)
    single('wiring', 'COLOUR - Guide: wiring (replaces B&W page 36)', rotate=True)
doc.save(OUT, garbage=4, deflate=True)
print(OUT, doc.page_count, 'pages')
