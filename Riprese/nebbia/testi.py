from PIL import Image,ImageDraw,ImageFont
B='/usr/share/fonts/truetype/google-fonts/Poppins-Bold.ttf'
def f(s): return ImageFont.truetype(B,s)
im=Image.new('RGB',(1080,1920),(6,9,12)); d=ImageDraw.Draw(im)
def c(y,t,s,col): w=d.textlength(t,font=f(s)); d.text(((1080-w)/2,y),t,font=f(s),fill=col)
c(178,'ORIGINAL',54,(150,160,168)); c(938,'LIVING ZEBES',60,(120,240,190))
c(1722,'free mod for Super Metroid: Rebirth',34,(170,180,186))
im.save('sfondo.png')
im=Image.new('RGBA',(1080,1920),(6,9,12,255)); d=ImageDraw.Draw(im)
c(720,'LIVING ZEBES',118,(120,240,190)); c(880,'Free mod for',52,(225,232,236)); c(950,'Super Metroid: Rebirth',62,(225,232,236)); c(1100,'GitHub: Muramasa1982 / Living-Zebes',44,(170,180,186)); c(1200,'Rebirth by MrJackSpade',34,(130,140,148))
im.save('fine.png')
