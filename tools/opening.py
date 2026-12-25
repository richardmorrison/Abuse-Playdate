"""Prepare the original title and plot artwork for the 400 x 240 display."""
import re
import textwrap
from PIL import Image, ImageFilter, ImageChops
from steel_art import steel, lit, mount


def picture(archive, name, palette='palette'):
    raw = archive[name]
    w, h = (int.from_bytes(raw[i:i+2], 'little') for i in (0, 2))
    image = Image.frombytes('P', (w, h), raw[4:4+w*h])
    image.putpalette(archive[palette][2:])
    return image.convert('L')


def build_opening(out, data, spe):
    def archive(name):
        return {key: raw for key, _, raw in spe('art/'+name)}

    # Keep the full figure, omitting the Macintosh subtitle.
    titles = archive('title')
    logo = picture(titles, 'cdc_logo')
    plaque = lit(logo,4.0)
    # Backlight the rim; leave the original engraved lettering intact.
    studio = ImageChops.lighter(steel(logo.size,.42),plaque)
    studio.convert('1').save(out/'studio.png')
    art = picture(titles, 'title_screen_hires', 'palette_hires')
    title = steel((400,200),.85)
    figure = art.crop((0, 122, 378, 460)).resize((224, 200), Image.Resampling.LANCZOS)
    title = mount(title,lit(figure,2.35),(174,0))
    logo = picture(titles, 'title_screen').crop((85, 165, 231, 197))
    logo = logo.resize((178, 40), Image.Resampling.LANCZOS)
    title = mount(title,lit(logo,1.6),(10,76))
    title.convert('1').save(out/'title.png')

    smoke = archive('smoke')
    background = picture(smoke, 'gray_pict_hires').crop((0, 48, 640, 432)).resize((400, 240))
    intro = mount(steel((400,240),.52),lit(background,1.65).point(lambda v:min(v,105)),(0,0))
    intro.convert('1').save(out/'intro.png')
    # Original smoke origin (60,75) after cropping and scaling.
    frames = Image.new('1', (24*5, 126))
    for i in range(5):
        frame = picture(smoke, f'smoke{i+1:04}.pcx_hires').resize((24, 126))
        smoke_frame = ImageChops.lighter(intro.crop((38,17,62,143)),frame.point(lambda v:min(255,v*22)))
        frames.paste(smoke_frame.convert('1'), (i*24, 0))
    frames.save(out/'smoke-table-24-126.png')

    script = (data/'lisp/english.lsp').read_bytes().decode('latin1')
    block = script.split('(setq plot_start', 1)[1].split('(setq plot_middle', 1)[0]
    # The Lisp concatenate expression inserts quotation marks as character lists.
    block = block.replace(r"""'(#\")""", '"@"')
    story = ''.join(re.findall(r'"([^"]*)"', block)).replace('@', '"')
    paragraphs = story.split(r'\n')
    assert len(paragraphs)==4 and '"Abuse"' in story and story.strip().endswith('depend on you.')
    font = picture(archive('fonts'), 'screen11_hires')
    lines = []
    for paragraph in paragraphs:
        lines.extend(textwrap.wrap(' '.join(paragraph.split()), 26, break_on_hyphens=False))
        lines.append('')
    lines.pop()
    ink = Image.new('L', (184, 14*len(lines)))
    for row, line in enumerate(lines):
        for col, char in enumerate(line):
            x, y = ord(char)%32*7, ord(char)//32*13
            glyph = font.crop((x, y, x+7, y+13))
            assert char==' ' or glyph.getbbox(), char
            ink.paste(glyph, (1+col*7, 14*row))
    ink = ink.point(lambda v: 255 if v>100 else 0)
    ink = ink.resize((ink.width*2, ink.height*2), Image.Resampling.NEAREST)
    strip = ink.convert('RGBA')
    strip.putalpha(ink.filter(ImageFilter.MaxFilter(5)))
    strip.save(out/'story.png')
