from PIL import Image,ImageDraw,ImageFont,ImageFilter,ImageChops,ImageEnhance
def grade(p):
    im=Image.open(p).convert('RGB'); w,h=im.size
    hot=im.point(lambda v:max(0,v-150)*2); g=hot.filter(ImageFilter.GaussianBlur(w/45)); im=ImageChops.screen(im,g.point(lambda v:int(v*.6)))
    im=ImageChops.screen(im,hot.filter(ImageFilter.GaussianBlur(w/200)).point(lambda v:int(v*.35)))
    return ImageEnhance.Color(ImageEnhance.Contrast(im).enhance(1.12)).enhance(1.22).filter(ImageFilter.UnsharpMask(2,60,2))
def word(im,text,size,xy,top,bottom,turn):
    f=ImageFont.truetype('/tmp/th2/lg.ttf',size); W=int(f.getlength(text))+160; H=size+150
    m=Image.new('L',(W,H),0); ImageDraw.Draw(m).text((80,60),text,font=f,fill=255)
    o=Image.new('L',(W,H),0); ImageDraw.Draw(o).text((80,60),text,font=f,fill=255,stroke_width=size//11,stroke_fill=255)
    lay=Image.new('RGBA',(W,H),(0,0,0,0)); dark=Image.new('RGBA',(W,H),(24,10,40,255))
    for d in range(size//14,-1,-1): lay.paste(dark,(0,d),o)
    gr=Image.new('RGBA',(1,H)); 
    for y in range(H):
        t=min(1,max(0,(y-60)/size)); gr.putpixel((0,y),tuple(int(a+(b-a)*t) for a,b in zip(top,bottom))+(255,))
    lay.paste(gr.resize((W,H)),(0,0),m); lay=lay.rotate(turn,Image.BICUBIC,expand=True)
    im.paste(lay,xy,lay)
import sys,os
a=grade('w1.png'); a.save('thumb_plain.png')
word(a,'CRITTER',205,(-10,-20),(255,250,190),(255,170,40),4); word(a,'CLASH',235,(40,165),(215,255,170),(60,215,90),4)
a.save('thumbnail.png')
i=grade('i1.png').resize((512,512),Image.LANCZOS); i.save('icon.png')
