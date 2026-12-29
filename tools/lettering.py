"""Build the three OFL subsets for the illustrated calendar, with fonttools 4.65.0."""
import hashlib
import argparse
import json
from io import BytesIO
from pathlib import Path
from subprocess import run
from fontTools import subset
from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont

root=Path(__file__).resolve().parent.parent
cache=root/'tmp/brush'
output=root/'shared/fonts'
cache.mkdir(exist_ok=True,parents=True)
output.mkdir(exist_ok=True,parents=True)
cards=json.loads((root/'shared/catalog.json').read_text(encoding='utf8'))['cards']
zh=''.join(x['zh']+x.get('aside','')+x['seal'] for x in cards)
latin=''.join(x['en']+(x.get('original','') if x.get('lang') not in ('fa','ja') else '') for x in cards)
latin+=''.join(map(chr,range(32,127)))+' …’“”‘—–«»'
sources=[
 ('DayInk','zhimangxing','ZhiMangXing-Regular.ttf','644e0cae9b40f0b10ab729a01bd32032e3973bac22be3dccae01bf6ae7fde969',zh,None,None),
 ('DayNote','lxgwwenkai','LXGWWenKai-Regular.ttf','2d73eea94ad808999d90c0000c239a84a33b09d4bc6ab6c5b8bbf1eda8a7fc8b',zh,
  'https://github.com/lxgw/LxgwWenKai/releases/download/v1.530/LXGWWenKai-Regular.ttf',
  'https://raw.githubusercontent.com/lxgw/LxgwWenKai/v1.530/OFL.txt'),
 ('DayLatin','caveat','Caveat%5Bwght%5D.ttf','0bdb6b660482d31531b3945849fba5916b3ef8695da7024a9e6b9ee3c4157988',latin,None,None),
]
parser=argparse.ArgumentParser(description=__doc__)
parser.add_argument('--only',action='append',choices=[source[0] for source in sources],help='Rebuild only this font; still refresh the combined license notices')
selected=parser.parse_args().only
notices=[]
for alias,name,filename,digest,text,font_url,license_url in sources:
    url='https://raw.githubusercontent.com/google/fonts/main/ofl/'+name+'/'
    font_url=font_url or url+filename
    license_url=license_url or url+'OFL.txt'
    ttf=cache/(name+'.ttf')
    license_path=cache/(name+'.txt')
    for target,source in [(ttf,font_url),(license_path,license_url)]:
        if not target.is_file():
            run(['curl','--fail','--location','--silent','--show-error','--max-time','60',source,'-o',str(target)],check=True)
    assert hashlib.sha256(ttf.read_bytes()).hexdigest()==digest, 'Review upstream changes before rebuilding'
    if alias=='DayNote':
        assert hashlib.sha256(license_path.read_bytes()).hexdigest()=='1a25e35da1031c6c3436fde545bb9cb5aca954e9873afe510c834b8b79bd21a0', 'Review upstream font license changes before rebuilding'
    notices.append(alias+' is a renamed subset of '+filename.replace('%5B','[').replace('%5D',']')+(' (LXGW WenKai Regular v1.530)' if alias=='DayNote' else '')+'\n'+font_url+'\n\n'+'\n'.join(line.rstrip() for line in license_path.read_text(encoding='utf-8-sig').strip().splitlines()))
    if selected and alias not in selected:
        continue
    font=TTFont(ttf,recalcTimestamp=False)
    if 'fvar' in font:
        font=instantiateVariableFont(font,{'wght':520},inplace=True)
    opts=subset.Options()
    opts.hinting=False
    opts.name_IDs=[0,1,2,3,4,5,6,13,14,16,17]
    sub=subset.Subsetter(options=opts)
    text=''.join(sorted(set(text+' ')-set('\r\n')))
    sub.populate(text=text)
    sub.subset(font)
    names=font['name']
    for key,value in {1:alias,2:'Regular',3:alias+'-Regular-1',4:alias+' Regular',6:alias+'-Regular',16:alias,17:'Regular'}.items():
        names.removeNames(nameID=key)
        for platID,encID,langID in [(3,1,0x409),(1,0,0)]:
            names.setName(value,key,platID,encID,langID)
    target=output/(alias+'.ttf')
    buffer=BytesIO()
    font.save(buffer)
    data=buffer.getvalue()
    result=TTFont(BytesIO(data))
    missing=set(text)-set(map(chr,result.getBestCmap()))
    assert not missing,(alias,missing)
    assert result['name'].getDebugName(6)==alias+'-Regular'
    if not target.is_file() or target.read_bytes()!=data:
        target.write_bytes(data)
    print(alias,len(text),'characters',target.stat().st_size,'bytes')
(output/'Notices.txt').write_text('\n\n'.join(notices)+'\n',encoding='utf8',newline='\n')
