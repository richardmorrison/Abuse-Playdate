"""Build-time lighting and steel materials for the launcher and opening."""
from pathlib import Path
from PIL import Image, ImageChops, ImageFilter

MATERIALS = Path(__file__).resolve().parents[1]/'art/level01'


def steel(size, strength=1):
    bay = Image.open(MATERIALS/'service-bay.png').convert('L')
    # Isolate the stamped panels and beveled upright in the registered sheet.
    bay = ImageChops.offset(bay,-143,-526).crop((18,24,155,202))
    insets = Image.open(MATERIALS/'corridor-insets.png').convert('L')
    width,height = size
    canvas = Image.new('L',size)
    canvas.paste(bay.resize((width//2,height),Image.Resampling.LANCZOS),(0,0))
    canvas.paste(insets.resize((width//2,height//3),Image.Resampling.LANCZOS),(width//2,height//9))
    return canvas.point(lambda v: min(255, round(255*(v/255)**0.72*strength)))


def lit(gray, gain):
    smooth = gray.filter(ImageFilter.BoxBlur(.45))
    relief = ImageChops.subtract(smooth,smooth.filter(ImageFilter.BoxBlur(2)))
    planes = smooth.point(lambda v: min(255,max(0,round((v-10)*gain))))
    return ImageChops.add(planes,relief.point(lambda v:min(255,v*3)))


def mount(canvas, image, xy):
    """Leave a narrow dark reveal around lettering or a lit silhouette."""
    layer = Image.new('L',canvas.size)
    layer.paste(image,xy)
    reveal = layer.point(lambda v:255 if v>18 else 0).filter(ImageFilter.MaxFilter(5))
    canvas.paste(0,mask=reveal)
    return ImageChops.lighter(canvas,layer)
