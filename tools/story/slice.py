import sys,json,numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy import ndimage
Image.MAX_IMAGE_PIXELS=None
def slice_sheet(path, dilate=6, min_area=400, row_tol=0.5):
    im=Image.open(path).convert('RGBA')
    a=np.array(im)[:,:,3]>20
    m=ndimage.binary_dilation(a,iterations=dilate) if dilate else a
    lab,n=ndimage.label(m)
    objs=ndimage.find_objects(lab)
    boxes=[]
    for i,sl in enumerate(objs):
        y0,y1=sl[0].start,sl[0].stop; x0,x1=sl[1].start,sl[1].stop
        if (x1-x0)*(y1-y0)<min_area: continue
        # tighten to actual alpha
        sub=a[y0:y1,x0:x1]
        ys,xs=np.nonzero(sub)
        if len(ys)==0: continue
        boxes.append([int(x0+xs.min()),int(y0+ys.min()),int(x0+xs.max()+1),int(y0+ys.max()+1)])
    # cluster rows by vertical overlap
    boxes.sort(key=lambda b:(b[1]+b[3])/2)
    rows=[]
    for b in boxes:
        cy=(b[1]+b[3])/2; h=b[3]-b[1]
        for r in rows:
            if abs(r['cy']-cy) < row_tol*max(r['h'],h):
                r['b'].append(b); r['cy']=np.mean([(x[1]+x[3])/2 for x in r['b']]); r['h']=max(r['h'],h); break
        else: rows.append({'cy':cy,'h':h,'b':[b]})
    rows.sort(key=lambda r:r['cy'])
    out=[sorted(r['b'],key=lambda b:b[0]) for r in rows]
    return im,out
def annotate(im,rows,out,maxw=2400):
    s=min(1.0,maxw/im.width)
    bg=Image.new('RGBA',im.size,(60,60,70,255)); bg.alpha_composite(im)
    d=ImageDraw.Draw(bg)
    try: f=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',max(14,int(28/s)))
    except: f=None
    for ri,r in enumerate(rows):
        for ci,b in enumerate(r):
            d.rectangle(b,outline=(255,255,0,255),width=max(1,int(2/s)))
            d.text((b[0],b[1]),f'{ri}.{ci}',fill=(255,60,60,255),font=f)
    bg=bg.resize((int(im.width*s),int(im.height*s)),Image.LANCZOS)
    bg.convert('RGB').save(out,quality=85)
if __name__=='__main__':
    p=sys.argv[1]; out=sys.argv[2]; dil=int(sys.argv[3]) if len(sys.argv)>3 else 6
    im,rows=slice_sheet(p,dil)
    print(len(rows),'rows',[len(r) for r in rows])
    for i,r in enumerate(rows): print(i,[ (b[2]-b[0],b[3]-b[1]) for b in r][:12])
    annotate(im,rows,out)
    json.dump(rows,open(out+'.json','w'))
