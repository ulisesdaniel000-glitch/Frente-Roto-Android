#!/usr/bin/env python3
"""Download a first CC0 batch and audit file structure, size and hashes."""
import hashlib, json, pathlib, struct, sys, urllib.request

ROOT=pathlib.Path(__file__).resolve().parents[1]
OUT=ROOT/"assets"/"external"
UA="FrenteRoto-AssetPipeline/1.0 (Godot 4.3 Android RTS)"
RECORDS=[]

def get(url,limit=30000000):
    req=urllib.request.Request(url,headers={"User-Agent":UA})
    with urllib.request.urlopen(req,timeout=60) as r:
        data=r.read(limit+1)
    if not data or len(data)>limit: raise RuntimeError("Empty/oversized download: "+url)
    return data

def save(path,data,source,license_name,fmt,notes):
    path.parent.mkdir(parents=True,exist_ok=True)
    if fmt=="glb":
        if len(data)<20 or data[:4]!=b"glTF": raise RuntimeError("Invalid GLB header: "+str(path))
        version,size=struct.unpack_from("<II",data,4)
        chunk_size,chunk_type=struct.unpack_from("<II",data,12)
        if version!=2 or size!=len(data) or chunk_type!=0x4E4F534A or chunk_size>len(data)-20:
            raise RuntimeError("Invalid GLB v2 structure: "+str(path))
        json.loads(data[20:20+chunk_size].decode("utf-8").rstrip(" \t\r\n\0"))
    elif fmt=="jpg" and not data.startswith(b"\xff\xd8\xff"): raise RuntimeError("Invalid JPEG: "+str(path))
    elif fmt=="png" and not data.startswith(b"\x89PNG\r\n\x1a\n"): raise RuntimeError("Invalid PNG: "+str(path))
    path.write_bytes(data)
    RECORDS.append({"file":str(path.relative_to(ROOT)),"source":source,"license":license_name,
      "bytes":len(data),"sha256":hashlib.sha256(data).hexdigest(),"format":fmt,"notes":notes})
    print("VERIFIED",path.relative_to(ROOT),len(data),"bytes")

def polyhaven(asset,folder):
    api="https://api.polyhaven.com/files/"+asset
    payload=json.loads(get(api,12000000).decode("utf-8"))
    found=0
    for map_name in ("Diffuse","nor_gl","rough"):
        maps=payload.get(map_name,{})
        for resolution in ("2k","1k"):
            variants=maps.get(resolution,{})
            info=variants.get("jpg") or variants.get("png")
            if isinstance(info,dict) and info.get("url"):
                url=info["url"]
                ext="png" if url.lower().split("?")[0].endswith(".png") else "jpg"
                data=get(url,25000000)
                save(OUT/"terrain"/folder/(map_name.lower()+"."+ext),data,
                  "https://polyhaven.com/a/"+asset,"CC0 1.0 Universal",ext,
                  "Poly Haven PBR map; 2K preferred, 1K fallback.")
                found+=1
                break
        if found>=2: break
    if found<2: raise RuntimeError("Poly Haven API did not expose enough maps for "+asset)

def mint(slug,filename,note):
    url="https://mint.gg/free-3d-models/download/"+slug+".glb"
    save(OUT/"buildings"/filename,get(url,15000000),
      "https://mint.gg/free-3d-models/"+slug,"CC0 1.0 Universal","glb",note)

def tevy(slug,folder,filename,note):
    url="https://tevy.dev/models/"+slug+"/v1/lod2.glb"
    save(OUT/folder/filename,get(url,3000000),
      "https://tevy.dev/models/"+slug,"CC0 1.0","glb",note)

def main():
    polyhaven("forrest_ground_01","forest_ground_01")
    polyhaven("dirt_aerial_02","dirt_aerial_02")
    mint("old-farmhouse","old_farmhouse.glb","Static GLB; publisher declares 19,150 triangles and 3 embedded textures.")
    mint("old-village-house","old_village_house.glb","Static GLB; publisher declares 19,924 triangles and 3 embedded textures.")
    tevy("sandbag-firing-position","fortifications","sandbag_firing_position_lod2.glb","LOD2; publisher declares 2,002 triangles.")
    tevy("tracked-infantry-fighting-vehicle","vehicles","tracked_ifv_lod2.glb","LOD2; publisher declares 5,191 triangles.")
    (OUT/"ASSET_MANIFEST.json").write_text(json.dumps({
      "project":"Frente Roto","engine_target":"Godot 4.3",
      "scope":"First CC0 batch; infantry excluded by user instruction.","assets":RECORDS
    },indent=2,ensure_ascii=False)+"\n",encoding="utf-8")
    credits=ROOT/"docs"/"ASSET_CREDITS.md"
    credits.parent.mkdir(parents=True,exist_ok=True)
    credits.write_text("""# Registro de recursos externos — Frente Roto

Los archivos descargados se registran en assets/external/ASSET_MANIFEST.json
con origen, licencia declarada, tamaño y SHA-256.

## Recursos CC0 incluidos por el pipeline
- [Poly Haven — Forest Ground 01](https://polyhaven.com/a/forrest_ground_01), CC0.
- [Poly Haven — Dirt Aerial 02](https://polyhaven.com/a/dirt_aerial_02), CC0.
- [Mint — Old Farmhouse](https://mint.gg/free-3d-models/old-farmhouse), CC0.
- [Mint — Old Village House](https://mint.gg/free-3d-models/old-village-house), CC0.
- [tevy — Sandbag Firing Position](https://tevy.dev/models/sandbag-firing-position), CC0.
- [tevy — Tracked Infantry Fighting Vehicle](https://tevy.dev/models/tracked-infantry-fighting-vehicle), CC0.

CC0 no exige atribución; los enlaces se conservan para trazabilidad. El pipeline
valida contenedores, firmas y hashes. La importación real en Godot 4.3 y el
rendimiento Android todavía deben probarse.

Vegetación, VFX y audio no se incluyen en este primer lote: necesitan descarga
binaria e inspección adicional antes de aprobar su integración. Infantería queda
excluida.
""",encoding="utf-8")
    print("ASSET PIPELINE PASS:",len(RECORDS),"files")

if __name__=="__main__":
    try: main()
    except Exception as e:
        print("ASSET PIPELINE FAIL:",e,file=sys.stderr)
        raise
