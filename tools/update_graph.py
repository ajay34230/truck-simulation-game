#!/usr/bin/env python3
"""Free, incremental source knowledge graph. Tracks hashes and API symbols, not raw source."""
import hashlib,json,re
from pathlib import Path
root=Path(__file__).resolve().parent.parent
out=root/'docs/knowledge_graph.json'
try: old=json.loads(out.read_text()).get('files',{})
except (OSError, ValueError): old={}
files={}
for p in sorted((root/'scripts').glob('*.gd')):
    name=p.relative_to(root).as_posix(); data=p.read_bytes(); digest=hashlib.sha256(data).hexdigest()
    if name in old and old[name].get('sha256')==digest:
        files[name]=old[name]; continue
    source=data.decode()
    files[name]={'sha256':digest,'class':next(iter(re.findall(r'^class_name\s+(\w+)',source,re.M)),None),'functions':re.findall(r'^func\s+(\w+)\s*\(',source,re.M),'signals':re.findall(r'^signal\s+(\w+)',source,re.M),'preloads':re.findall(r'preload\("res://([^"\n]+)"\)',source),'public_state':[v for v in re.findall(r'^var\s+(\w+)',source,re.M) if not v.startswith('_')]}
names={v['class']:k for k,v in files.items() if v['class']}
for name in files: # which other classes a script names or preloads, comments left out
    text=re.sub(r'#.*','',(root/name).read_text())
    words=set(re.findall(r'\b[A-Z]\w+',text))-set(re.findall(r'^const (\w+)',text,re.M)); loaded=set(files[name]['preloads'])
    files[name]['uses']=sorted(c for c,k in names.items() if k!=name and (c in words or k in loaded))
relations=[{'source':'scripts/main.gd','target':t,'kind':'integrates'} for t in ['scripts/mountain_world.gd','scripts/truck.gd','scripts/traffic.gd','scripts/economy.gd','scripts/game_ui.gd','scripts/front_menu.gd','scripts/settings_manager.gd','scripts/settings_ui.gd','scripts/journey_store.gd','scripts/cockpit_view.gd','scripts/region_catalog.gd']]+[{'source':'scripts/truck.gd','target':'scripts/mountain_world.gd','kind':'pose API'},{'source':'scripts/traffic.gd','target':'scripts/mountain_world.gd','kind':'pose API'},{'source':'scripts/traffic.gd','target':'scripts/truck.gd','kind':'contact state'},{'source':'scripts/game_ui.gd','target':'scripts/economy.gd','kind':'catalog and settings via main'}]
relations.extend([{'source':'scripts/settings_ui.gd','target':'scripts/settings_manager.gd','kind':'schema and draft settings'},{'source':'scripts/journey_store.gd','target':'scripts/economy.gd','kind':'validated catalog'},{'source':'scripts/front_menu.gd','target':'scripts/safe_area.gd','kind':'mobile layout'},{'source':'scripts/game_ui.gd','target':'scripts/safe_area.gd','kind':'mobile layout'},{'source':'scripts/settings_ui.gd','target':'scripts/safe_area.gd','kind':'mobile layout'}])
relations.extend([{'source':'scripts/mountain_world.gd','target':'scripts/region_catalog.gd','kind':'stable region ids'}, {'source':'scripts/journey_store.gd','target':'scripts/region_catalog.gd','kind':'region save validation'}, {'source':'scripts/cockpit_view.gd','target':'scripts/truck.gd','kind':'cabin mount and mirror feeds'}, {'source':'scripts/game_ui.gd','target':'scripts/main.gd','kind':'touch inputs / free look / minimap'}, {'source':'scripts/traffic.gd','target':'scripts/truck.gd','kind':'collision impulses and speed constraints'}])
relations.extend([
    {'source':'scripts/main.gd','target':target,'kind':'integrates realism foundation'}
    for target in ['scripts/cargo_manifest.gd','scripts/weather_manager.gd','scripts/cargo_visuals.gd']
])
relations.extend([
    {'source':'scripts/truck.gd','target':'scripts/road_surface.gd','kind':'surface and impact model'},
    {'source':'scripts/mountain_world.gd','target':'scripts/road_surface.gd','kind':'visual road hazards'},
    {'source':'scripts/weather_manager.gd','target':'scripts/truck.gd','kind':'grip and wind'},
    {'source':'scripts/weather_manager.gd','target':'scripts/mountain_world.gd','kind':'road wetness visuals'},
    {'source':'scripts/cargo_visuals.gd','target':'scripts/cargo_manifest.gd','kind':'bounded packet view'}
])
out.write_text(json.dumps({'schema':1,'update':'Rehash scripts; parse symbols only when hash changes.','files':files,'relations':relations},indent=2)+'\n')
print(f'Indexed {len(files)} scripts; {sum(old.get(k,{}).get("sha256")!=v["sha256"] for k,v in files.items())} changed')
