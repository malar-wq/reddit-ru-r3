import struct, zipfile, json, plistlib, sys
from pathlib import Path
app='Payload/RedditApp.app/'
prefix=app+'Frameworks/'
old='RedditRuTranslateBark.dylib'
framework='R3.framework/'
new=framework+'R3'
bundle='MLKitTranslate_resource.bundle/'
def change(data,command):
    assert data[:8]==bytes.fromhex('cffaedfe0c000001')
    n,total=struct.unpack_from('<II',data,16)
    i=32
    before=b'@rpath/'+old.encode()+b'\0'
    after=b'@rpath/'+new.encode()+b'\0'
    assert len(after)<=len(before)
    hits=[]
    for _ in range(n):
        cmd,size=struct.unpack_from('<II',data,i)
        assert size>=8
        if cmd==command:
            offset=i+struct.unpack_from('<I',data,i+8)[0]
            if data.startswith(before,offset):
                assert offset+len(before)<=i+size
                hits.append(offset)
        i+=size
    assert i==32+total and len(hits)==1
    pos=hits[0]
    return data[:pos]+after.ljust(len(before),b'\0')+data[pos+len(before):]
def package(src,dst):
    fw=prefix+framework
    with zipfile.ZipFile(src) as z,zipfile.ZipFile(dst,'x',compression=8,compresslevel=2) as out:
        assert not any(x.startswith(fw) for x in z.namelist())
        info=plistlib.loads(z.read(app+bundle+'Info.plist'))
        info.update(CFBundleIdentifier='local.reader.translation.R3',CFBundleExecutable='R3',CFBundleName='R3',CFBundlePackageType='FMWK',CFBundleShortVersionString='3.1',CFBundleVersion='31',MinimumOSVersion='18.0')
        out.writestr(fw+'Info.plist',plistlib.dumps(info,fmt=plistlib.FMT_BINARY))
        for item in z.infolist():
            name=item.filename
            data=z.read(item)
            if name==app+'RedditApp': data=change(data,0x80000018)
            if name==prefix+old:
                data=change(data,13)
                item.filename=prefix+new
                item.external_attr=0o100755<<16
            if name.startswith(app+bundle):
                item.filename=fw+name[len(app):]
            out.writestr(item,data,compresslevel=2)
    with zipfile.ZipFile(dst) as z, zipfile.ZipFile(src) as prev:
        assert not z.testzip()
        for name in prev.namelist():
            if name in [app+'RedditApp',prefix+old]:continue
            to=fw+name[len(app):] if name.startswith(app+bundle) else name
            assert z.getinfo(to).CRC==prev.getinfo(name).CRC
        for f in [app+'RedditApp',prefix+new]:
            assert b'@rpath/R3.framework/R3\0' in z.open(f).read(65536)
        assert json.loads(z.read(fw+bundle+'profiles_r29.json'))['PKG_HIGH']['en_ru']['RV']==29
        print('verified',Path(dst).stat().st_size)
if __name__=='__main__': package(*sys.argv[1:])
