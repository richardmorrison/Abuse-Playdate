"""Compile the launcher artwork from the same SPEC data as the game."""
from PIL import Image, ImageDraw, ImageOps, ImageFilter
from steel_art import steel, lit, mount


def build_launcher(out, archive, actors):
    dest = out / 'launcher'
    for folder in ('card-highlighted', 'icon-highlighted', 'launchImages'):
        (dest / folder).mkdir(parents=True, exist_ok=True)

    def save(name, image):
        image.convert('1').save(dest / (name + '.png'))

    def image(key):
        raw = archive[key]
        size = tuple(int.from_bytes(raw[i:i+2], 'little') for i in (0, 2))
        im = Image.frombytes('P', size, raw[4:4+size[0]*size[1]])
        im.putpalette(archive['palette_hires' if key.endswith('_hires') else 'palette'][2:])
        return im.convert('L')

    art = image('title_screen_hires')
    logo = image('title_screen').crop((85, 165, 231, 197))
    logo = lit(logo,1.6)
    portrait = lit(art.crop((62,119,262,274)),2.05)
    card = mount(steel((350,155),.85), portrait, (150,0))
    card = mount(card,logo,(15,60))
    # Dither only once per light level so the shadows stay still.
    normal = card.convert('1')
    bright = card.point(lambda v: min(255, v*1.7)).convert('1')
    save('card', normal)
    save('card-pressed', bright)
    for i in range(10):
        frame = normal.copy()
        if i:
            x = 192+18*(i-1)
            mask = Image.new('1', card.size)
            ImageDraw.Draw(mask).line((x+16, 0, x-16, card.height), 1, 18)
            frame.paste(bright, mask=mask)
        save(f'card-highlighted/{i+1}', frame)
    (dest/'card-highlighted'/'animation.txt').write_text(
        'frames = 1x30, 2x2, 3x2, 4x2, 5x2, 6x2, 7x2, 8x2, 9x2, 10x2\n')

    def actor(index):
        x, y = index % 8 * 64, index // 8 * 48
        return actors.crop((x, y, x+64, y+48))

    def icon(index):
        canvas = Image.new('L', (32, 32), 0)
        sprite = actor(index)
        sprite = sprite.resize((34, 26), Image.Resampling.LANCZOS)
        silhouette = sprite.getchannel('A').point(lambda v:255 if v>110 else 0)
        outline = silhouette.filter(ImageFilter.MaxFilter(3))
        canvas.paste(200,(-1,0),outline)
        canvas.paste(sprite.convert('L'),(-1,0),silhouette)
        pen = ImageDraw.Draw(canvas)
        pen.line((1,26,30,26), 255)
        for x in range(2, 32, 5):
            pen.line((x,30,x+2,28),180)
        return canvas.point(lambda v: 255 if v>135 else 0)

    save('icon', icon(36))
    save('icon-pressed', icon(55))
    for i in range(10):
        save(f'icon-highlighted/{i+1}', icon(36+i))
    (dest/'icon-highlighted'/'animation.txt').write_text(
        'frames = 1x2, 2x2, 3x2, 4x2, 5x2, 6x2, 7x2, 8x2, 9x2, 10x2\n')

    # Follow the SDK template: paper is visible in four panels around the bow.
    # White ink stock with recessed steel impressions around the ribbon.
    paper = ImageOps.invert(steel((400,240),.9)).convert('1')
    pen = ImageDraw.Draw(paper)
    ant = actor(36)
    mark = logo.resize((100, 22)).point(lambda v: 0 if v>110 else 255).convert('1')
    for x,y in ((99, 74), (302, 168)):
        pen.rectangle((x-61,y-16,x+61,y+16),1)
        paper.paste(mark, (x-50,y-11))
    for x,y,flip in ((98, 168, False), (302, 74, True)):
        sprite = ant.transpose(Image.Transpose.FLIP_LEFT_RIGHT) if flip else ant
        paper.paste(sprite, (x-32,y-29), sprite)
    save('wrapping-pattern', paper)

    # Expand from the launcher's pressed-card rectangle to the opening scene.
    launch = Image.new('1', (400, 240))
    # Leave the plaque dim at launch so the runtime can finish fading it in.
    studio = Image.open(out/'studio.png')
    dim = studio.point(lambda v: 32 if v else 0, 'L').convert('1')
    launch.paste(dim, (40, 79))
    save('launchImage', launch)
    save('launchImage-list', launch)
    # Split in the gap between the logo and the barrel. Both slide outwards.
    for i, distance in enumerate((4, 12, 26, 47, 74, 106, 142, 180, 211), 1):
        frame = launch.copy()
        left, right = 185-distance, 185+distance
        if left >= 0:
            ImageDraw.Draw(frame).rectangle((0,0,left,239), 0)
        ImageDraw.Draw(frame).rectangle((right,0,399,239), 0)
        frame.paste(bright.crop((0,0,160,155)), (25-distance,43))
        frame.paste(bright.crop((160,0,350,155)), (right,43))
        for x in (left,right):
            ImageDraw.Draw(frame).line((x,0,x,239), 1)
        save(f'launchImages/{i}', frame)
