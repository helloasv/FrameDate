"""Build the three OFL subsets for the illustrated calendar, with fonttools 4.65.0."""
import hashlib
import json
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
 ('DayInk','zhimangxing','ZhiMangXing-Regular.ttf','644e0cae9b40f0b10ab729a01bd32032e3973bac22be3dccae01bf6ae7fde969',zh),
 ('DayNote','longcang','LongCang-Regular.ttf','e5bf2c3f24ef2327c6f136d8f73e2f9dfdf44896fdbeb35a9515f44777bb91bc',zh),
 ('DayLatin','caveat','Caveat%5Bwght%5D.ttf','0bdb6b660482d31531b3945849fba5916b3ef8695da7024a9e6b9ee3c4157988',latin),
]
notices=[]
for alias,name,filename,digest,text in sources:
    url='https://raw.githubusercontent.com/google/fonts/main/ofl/'+name+'/'
    ttf=cache/(name+'.ttf')
    license_path=cache/(name+'.txt')
    for target,source in [(ttf,filename),(license_path,'OFL.txt')]:
        if not target.is_file():
            run(['curl','--fail','--location','--silent','--show-error','--max-time','60',url+source,'-o',str(target)],check=True)
    assert hashlib.sha256(ttf.read_bytes()).hexdigest()==digest, 'Review upstream changes before rebuilding'
    notices.append(alias+' is a renamed subset of '+filename.replace('%5B','[').replace('%5D',']')+'\n'+url+filename+'\n\n'+'\n'.join(line.rstrip() for line in license_path.read_text(encoding='utf-8-sig').strip().splitlines()))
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
    font.save(target)
    result=TTFont(target)
    missing=set(text)-set(map(chr,result.getBestCmap()))
    assert not missing,(alias,missing)
    assert result['name'].getDebugName(6)==alias+'-Regular'
    print(alias,len(text),'characters',target.stat().st_size,'bytes')
(output/'Notices.txt').write_text('\n\n'.join(notices)+'\n',encoding='utf8',newline='\n')
