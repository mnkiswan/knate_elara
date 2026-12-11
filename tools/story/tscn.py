import re,sys,json
def parse(path):
    txt=open(path,encoding='utf-8',errors='replace').read()
    blocks=[];cur=None
    # split on headers at line start
    for m in re.finditer(r'^\[(\w+)([^\]]*)\]\s*$', txt, re.M):
        pass
    parts=re.split(r'^(\[[a-z_]+[^\n]*\])\s*$', txt, flags=re.M)
    res=[]
    for i in range(1,len(parts),2):
        hdr=parts[i]; body=parts[i+1]
        m=re.match(r'\[(\w+)(.*)\]$',hdr.strip())
        kind=m.group(1); attrs=dict(re.findall(r'(\w+)=("[^"]*"|\S+)',m.group(2)))
        attrs={k:v.strip('"') for k,v in attrs.items()}
        props={}
        # props: key = value possibly multiline
        lines=body.split('\n'); key=None; val=[]
        for ln in lines:
            mm=re.match(r'^([\w/:\.]+) = (.*)$',ln)
            if mm:
                if key: props[key]='\n'.join(val)
                key=mm.group(1); val=[mm.group(2)]
            elif key: val.append(ln)
        if key: props[key]='\n'.join(val).strip()
        res.append((kind,attrs,props))
    return res
def vec(s):
    m=re.search(r'Vector2\(([-\d\.e]+), ([-\d\.e]+)\)',s or '')
    return (float(m.group(1)),float(m.group(2))) if m else None
