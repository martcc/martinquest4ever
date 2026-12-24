"""The crashed Hellcat for Dr. Monkey's jungle (Martin: "make this look more like a hellcat"). A Diffus take
(Seedream 5.0 Pro, text to image: a crashed black Dodge Challenger SRT Hellcat in pure side profile on white),
cut with rembg isnet-general-use. tools/build_monkey_jungle.py pixelates hellcat_cut.png into the room."""
from pathlib import Path
from PIL import Image
from rembg import remove, new_session
HERE = Path(__file__).parent
cut = remove(Image.open(HERE / "hellcat_take1.jpg").convert("RGB"), session=new_session("isnet-general-use"))
cut = cut.crop(cut.getbbox())
cut.save(HERE / "hellcat_cut.png")
print(cut.size)
