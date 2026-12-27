#!/usr/bin/env python3
import hashlib,json,os,pathlib,struct,subprocess,sys,urllib.request,zipfile,io,tarfile,shutil
ROOT=pathlib.Path(__file__).resolve().parents[1]; OUT=ROOT/"assets"/"external"
UA="FrenteRoto-AssetPipeline/1.1 (Godot 4.3)"; RECORDS=[]; GLTFPACK=None
def get(url,limit=40000000):
 r=urllib.request.urlopen(urllib.request.Request(url,headers={"User-Agent":UA}),timeout=90)
 d=r.read(limit+1)
 if not d or len(d)>limit: raise RuntimeError("Empty/oversized: "+url)
 return d
def parse(data,path):
 if len(data)<20 or data[:4]!=b"glTF": raise RuntimeError("Bad GLB: "+str(path))
 v,n=struct.unpack_from("<II",data,4); z,t=struct.unpack_from("<II",data,12)
 if v!=2 or n!=len(data) or t!=0x4E4F534A or z>len(data)-20: raise RuntimeError("Bad GLB v2: "+str(path))
 doc=json.loads(data[20:20+z].decode("utf-8").rstrip(" \t\r\n\0")); acc=doc.get("accessors",[]); tris=0
 for m in doc.get("meshes",[]):
  for p in m.get("primitives",[]):
   i=p.get("indices"); a=p.get("attributes",{}).get("POSITION"); count=acc[i].get("count",0) if i is not None else (acc[a].get("count",0) if a is not None else 0)
   mode=p.get("mode",4); tris+=count//3 if mode==4 else max(0,count-2) if mode in (5,6) else 0
 info={"meshes":len(doc.get("meshes",[])),"nodes":len(doc.get("nodes",[])),"materials":len(doc.get("materials",[])),"textures":len(doc.get("textures",[])),"images":len(doc.get("images",[])),"animations":len(doc.get("animations",[])),"triangles_estimate":tris,"extensions_used":doc.get("extensionsUsed",[]),"extensions_required":doc.get("extensionsRequired",[])}
 return doc,info
def save(path,data,source,lic,fmt,note):
 path.parent.mkdir(parents=True,exist_ok=True); info=None
 if fmt=="glb": _,info=parse(data,path)
 elif fmt=="jpg" and not data.startswith(b"\xff\xd8\xff"): raise RuntimeError("Bad JPEG")
 elif fmt=="ogg" and not data.startswith(b"OggS"): raise RuntimeError("Bad OGG audio")
 path.write_bytes(data); rec={"file":str(path.relative_to(ROOT)),"source":source,"license":lic,"bytes":len(data),"sha256":hashlib.sha256(data).hexdigest(),"format":fmt,"notes":note}
 if info: rec["inspection"]=info
 RECORDS.append(rec); print("VERIFIED",path,len(data))
def gltfpack():
 global GLTFPACK
 if GLTFPACK: return GLTFPACK
 z=zipfile.ZipFile(io.BytesIO(get("https://github.com/zeux/meshoptimizer/releases/download/v1.3/gltfpack-ubuntu.zip",8000000)))
 d=pathlib.Path("/tmp/fr-gltfpack"); d.mkdir(exist_ok=True); z.extractall(d)
 found=list(d.rglob("gltfpack"))
 if not found: raise RuntimeError("Official gltfpack binary missing")
 GLTFPACK=str(found[0]); os.chmod(GLTFPACK,0o755); return GLTFPACK
def ensure_ktx_tools():
 root=pathlib.Path("/tmp/fr-ktx")
 root.mkdir(parents=True,exist_ok=True)
 archive=get("https://github.com/KhronosGroup/KTX-Software/releases/download/v4.4.2/KTX-Software-4.4.2-Linux-x86_64.tar.bz2",16000000)
 with tarfile.open(fileobj=io.BytesIO(archive),mode="r:bz2") as tar: tar.extractall(root)
 binaries=list(root.rglob("ktx"))
 if not binaries: raise RuntimeError("KTX-Software ktx binary missing")
 bindir=str(binaries[0].parent)
 os.environ["PATH"]=bindir+os.pathsep+os.environ.get("PATH","")
 libdirs=[str(p) for p in root.rglob("lib") if p.is_dir()]
 if libdirs: os.environ["LD_LIBRARY_PATH"]=os.pathsep.join(libdirs)+os.pathsep+os.environ.get("LD_LIBRARY_PATH","")
 subprocess.run(["npm","install","--global","@gltf-transform/cli@4.5.0"],check=True,timeout=300)

def update_record(path,data,info,conversion,original_hash):
 rec=next(x for x in RECORDS if x["file"]==str(path.relative_to(ROOT)))
 rec.setdefault("original_sha256",original_hash)
 rec["bytes"]=len(data); rec["sha256"]=hashlib.sha256(data).hexdigest()
 rec["inspection"]=info; rec.setdefault("conversions",[]).append(conversion)

def decompress_basis(path):
 data=path.read_bytes(); doc,info=parse(data,path)
 if "KHR_texture_basisu" not in doc.get("extensionsUsed",[])+doc.get("extensionsRequired",[]): return
 old=hashlib.sha256(data).hexdigest()
 ensure_ktx_tools()
 out=path.with_name(path.stem+"_ktxdecoded.glb")
 subprocess.run(["gltf-transform","ktxdecompress",str(path),str(out)],check=True,timeout=180)
 d=out.read_bytes(); doc2,info2=parse(d,out)
 if "KHR_texture_basisu" in doc2.get("extensionsUsed",[])+doc2.get("extensionsRequired",[]):
  raise RuntimeError("KTX Basis extension still present after decompression: "+str(path))
 out.replace(path)
 update_record(path,d,info2,"glTF Transform 4.5.0 ktxdecompress (Basis/KTX2 to PNG)",old)
 print("DECOMPRESSED KTX2",path,info2)

def convert(path):
 decompress_basis(path)
 data=path.read_bytes(); doc,info=parse(data,path); bad={"EXT_meshopt_compression","KHR_mesh_quantization","KHR_texture_basisu"}
 if not bad.intersection(doc.get("extensionsUsed",[])+doc.get("extensionsRequired",[])): return
 old=hashlib.sha256(data).hexdigest(); out=path.with_name(path.stem+"_godot43.glb")
 subprocess.run([gltfpack(),"-i",str(path),"-o",str(out),"-noq","-kn","-km","-ke"],check=True,timeout=120)
 d=out.read_bytes(); doc2,info2=parse(d,out)
 if bad.intersection(doc2.get("extensionsRequired",[])) or "KHR_texture_basisu" in doc2.get("extensionsRequired",[]):
  raise RuntimeError("Unsupported GLTF extension remains: "+str(path))
 out.replace(path); update_record(path,d,info2,"meshoptimizer gltfpack v1.3 -noq -kn -km -ke",old)
 print("CONVERTED FOR GODOT 4.3",path,info2)
def poly(asset,folder):
 j=json.loads(get("https://api.polyhaven.com/files/"+asset,12000000))
 found=0
 for name in ("Diffuse","nor_gl","rough"):
  for res in ("2k","1k"):
   v=j.get(name,{}).get(res,{})
   f=v.get("jpg") or v.get("png")
   if isinstance(f,dict) and f.get("url"):
    u=f["url"]; ext="png" if u.lower().split("?")[0].endswith(".png") else "jpg"
    save(OUT/"terrain"/folder/(name.lower()+"."+ext),get(u,25000000),"https://polyhaven.com/a/"+asset,"CC0 1.0 Universal",ext,"PBR texture map, 2K preferred.")
    found+=1; break
  if found>=2: break
 if found<2: raise RuntimeError("Poly Haven map API incomplete: "+asset)
def mint(slug,folder,file,note):
 save(OUT/folder/file,get("https://mint.gg/free-3d-models/download/"+slug+".glb",20000000),"https://mint.gg/free-3d-models/"+slug,"CC0 1.0 Universal","glb",note)
def tevy(slug,folder,file,note):
 save(OUT/folder/file,get("https://tevy.dev/models/"+slug+"/v1/lod2.glb",8000000),"https://tevy.dev/models/"+slug,"CC0 1.0","glb",note)
def inner(slug,file,note):
 save(OUT/"vegetation"/file,get("https://www.innerscene.com/api/library/"+slug+"/download",20000000),"https://www.innerscene.com/tools/library/3d-parts/"+slug,"CC0 1.0 Universal","glb",note)
def sound(sound_id,file,page_url,note):
 url="https://bigsoundbank.com/UPLOAD/ogg/"+sound_id+".ogg"
 save(OUT/"audio"/file,get(url,20000000),page_url,"CC0 (public domain)","ogg",note)

def military_sfx_mini():
 url="https://hamsunqiu.itch.io/military-sfx-mini-free-12-cc0-gun-explosion-sounds"
 temp=pathlib.Path("/tmp/fr-military-sfx"); temp.mkdir(parents=True,exist_ok=True)
 subprocess.run(["itchio-downloader","--url",url,"--downloadDirectory",str(temp)],check=True,timeout=300)
 zips=list(temp.rglob("*.zip"))
 if not zips: raise RuntimeError("itchio-downloader did not return the CC0 military SFX ZIP")
 archive=next((x for x in zips if "military_sfx_mini" in x.name.lower()),zips[0])
 unpack=temp/"unpacked"; unpack.mkdir(exist_ok=True)
 with zipfile.ZipFile(archive) as z: z.extractall(unpack)
 licenses=list(unpack.rglob("SOURCES_CC0.txt")); manifests=list(unpack.rglob("manifest.csv"))
 if not licenses or not manifests: raise RuntimeError("Military SFX Mini missing SOURCES_CC0.txt or manifest.csv")
 license_text=licenses[0].read_text(encoding="utf-8",errors="replace")
 if "CC0" not in license_text.upper(): raise RuntimeError("Military SFX Mini per-file license audit does not declare CC0")
 out=OUT/"audio"/"military_sfx_mini"; out.mkdir(parents=True,exist_ok=True)
 shutil.copy2(licenses[0],out/"SOURCES_CC0.txt"); shutil.copy2(manifests[0],out/"manifest.csv")
 wavs=list(unpack.rglob("*.wav"))
 if len(wavs)<8: raise RuntimeError("Expected at least 8 WAV files in the military mini pack")
 for wav in wavs:
  rel=wav.relative_to(unpack)
  target=(out/rel).with_suffix(".ogg"); target.parent.mkdir(parents=True,exist_ok=True)
  subprocess.run(["ffmpeg","-hide_banner","-loglevel","error","-y","-i",str(wav),"-c:a","libvorbis","-b:a","96k",str(target)],check=True,timeout=90)
  data=target.read_bytes()
  if not data.startswith(b"OggS"): raise RuntimeError("Invalid converted military OGG: "+str(target))
  RECORDS.append({"file":str(target.relative_to(ROOT)),"source":url,"license":"CC0 1.0 Universal",
    "bytes":len(data),"sha256":hashlib.sha256(data).hexdigest(),"format":"ogg",
    "notes":"Military SFX Mini WAV source "+str(rel)+"; converted to OGG 96k for Godot/Android. Per-file source manifest retained."})
 print("VERIFIED MILITARY SFX MINI:",len(wavs),"WAV files converted to OGG")

def compress_audio(file,bitrate,channels):
 path=OUT/"audio"/file
 if not shutil.which("ffmpeg"):
  print("WARNING: ffmpeg unavailable; keeping source OGG:",file); return
 temp=path.with_name(path.stem+"_mobile.ogg")
 subprocess.run(["ffmpeg","-hide_banner","-loglevel","error","-y","-i",str(path),"-ac",str(channels),"-c:a","libvorbis","-b:a",bitrate,str(temp)],check=True,timeout=180)
 data=temp.read_bytes()
 if not data.startswith(b"OggS"): raise RuntimeError("Compressed audio is not OGG: "+file)
 temp.replace(path)
 rec=next(x for x in RECORDS if x["file"]==str(path.relative_to(ROOT)))
 rec["bytes"]=len(data); rec["sha256"]=hashlib.sha256(data).hexdigest()
 rec["notes"]+=" Re-encoded for Android: "+bitrate+", "+str(channels)+" channels."
def main():
 poly("forrest_ground_01","forest_ground_01"); poly("dirt_aerial_02","dirt_aerial_02"); poly("leafy_grass","leafy_grass")
 mint("old-farmhouse","buildings","old_farmhouse.glb","Rural farmhouse, embedded materials.")
 mint("old-village-house","buildings","old_village_house.glb","Rural house, embedded materials.")
 mint("military-barracks-building","buildings","military_barracks.glb","Weathered military barracks, embedded PBR.")
 mint("concrete-bunker","fortifications","concrete_bunker.glb","Concrete bunker, firing slit and metal door.")
 mint("military-checkpoint","fortifications","military_checkpoint.glb","Checkpoint compound, guard hut and barriers.")
 tevy("sandbag-firing-position","fortifications","sandbag_firing_position_lod2.glb","LOD2 sandbag position, publisher: 2,002 triangles.")
 tevy("tracked-infantry-fighting-vehicle","vehicles","tracked_ifv_lod2.glb","LOD2 tracked IFV, publisher: 5,191 triangles.")
 tevy("main-battle-tank","vehicles","main_battle_tank_lod2.glb","LOD2 modern tank, publisher: 6,221 triangles.")
 inner("conifer-detailed-needles-ca8e7cef","conifer_detailed.glb","CC0 conifer with individual needle strips.")
 inner("spreading-broadleaf-tree-in-leaf-7-m-3c8379b2","broadleaf_spreading.glb","CC0 broadleaf tree, leaf-by-leaf, 7 m.")
 inner("small-broadleaf-street-tree-in-leaf-6-5-m-4e134156","broadleaf_small.glb","CC0 broadleaf tree, leaf-by-leaf, 6.5 m.")
 for old in ("explosion_mid_01.ogg","explosion_close_01.ogg","explosion_distant_01.ogg","explosion_distant_02.ogg","gunshot_single.ogg"):
  stale=OUT/"audio"/old
  if stale.exists(): stale.unlink()
 sound("1145","diesel_truck_engine.ogg","https://bigsoundbank.com/truck-engine-s1145.html","Diesel truck engine recording; CC0.")
 sound("1097","wind_cornfield.ogg","https://bigsoundbank.com/wind-in-a-cornfield-s1097.html","Wind in a cornfield ambience; CC0.")
 sound("0097","countryside_ambience.ogg","https://bigsoundbank.com/countryside-s0097.html","Rural countryside ambience with wind, insects and birds; CC0.")
 compress_audio("diesel_truck_engine.ogg","64k",1)
 compress_audio("wind_cornfield.ogg","96k",2)
 compress_audio("countryside_ambience.ogg","96k",2)
 military_sfx_mini()
 compress_audio("diesel_truck_engine.ogg","64k",1)
 compress_audio("wind_cornfield.ogg","96k",2)
 compress_audio("countryside_ambience.ogg","96k",2)
 for folder in ("buildings","fortifications","vehicles","vegetation"):
  for p in sorted((OUT/folder).glob("*.glb")): convert(p)
 (OUT/"ASSET_MANIFEST.json").write_text(json.dumps({"project":"Frente Roto","engine_target":"Godot 4.3","scope":"CC0 asset batch; infantry excluded.","assets":RECORDS},indent=2,ensure_ascii=False)+"\n",encoding="utf-8")
 (ROOT/"docs"/"ASSET_CREDITS.md").write_text("""# Registro de recursos externos — Frente Roto

Origen, licencia, tamaño, SHA-256 e inspección GLB: assets/external/ASSET_MANIFEST.json.

## Recursos CC0
- Poly Haven — Forest Ground 01: https://polyhaven.com/a/forrest_ground_01
- Poly Haven — Dirt Aerial 02: https://polyhaven.com/a/dirt_aerial_02
- Mint — Old Farmhouse: https://mint.gg/free-3d-models/old-farmhouse
- Mint — Old Village House: https://mint.gg/free-3d-models/old-village-house
- Mint — Military Barracks: https://mint.gg/free-3d-models/military-barracks-building
- Mint — Concrete Bunker: https://mint.gg/free-3d-models/concrete-bunker
- Mint — Military Checkpoint: https://mint.gg/free-3d-models/military-checkpoint
- tevy — Sandbag Firing Position: https://tevy.dev/models/sandbag-firing-position
- tevy — Tracked IFV: https://tevy.dev/models/tracked-infantry-fighting-vehicle
- tevy — Main Battle Tank: https://tevy.dev/models/main-battle-tank
- Innerscene — Conifer detailed needles: https://www.innerscene.com/tools/library/3d-parts/conifer-detailed-needles-ca8e7cef
- Innerscene — Spreading broadleaf: https://www.innerscene.com/tools/library/3d-parts/spreading-broadleaf-tree-in-leaf-7-m-3c8379b2
- Innerscene — Small broadleaf: https://www.innerscene.com/tools/library/3d-parts/small-broadleaf-street-tree-in-leaf-6-5-m-4e134156
- [Military SFX Mini — hamsunqiu](https://hamsunqiu.itch.io/military-sfx-mini-free-12-cc0-gun-explosion-sounds), 12 CC0 game-ready military WAV sources; the per-file manifest and SOURCES_CC0.txt are retained.
- BigSoundBank — [truck engine](https://bigsoundbank.com/truck-engine-s1145.html), [wind in a cornfield](https://bigsoundbank.com/wind-in-a-cornfield-s1097.html), [countryside ambience](https://bigsoundbank.com/countryside-s0097.html); CC0.

Tevy GLBs that require meshopt/quantization are converted with meshoptimizer gltfpack v1.3 (-noq -kn -km -ke) before Godot import. Original and converted hashes are kept in the manifest.
Infantry remains excluded. VFX remains pending.
""",encoding="utf-8")
 print("ASSET PIPELINE PASS",len(RECORDS),"files")
if __name__=="__main__":
 try: main()
 except Exception as e: print("ASSET PIPELINE FAIL",e,file=sys.stderr); raise
