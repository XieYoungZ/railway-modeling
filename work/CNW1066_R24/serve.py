"""Use RS04's page allowlist and bounded proof handlers. Add the local A/B sheet."""
from pathlib import Path
import sys,gzip
P=Path(__file__).resolve().parent
sys.path.insert(0,str(P/'preview/studio/rs04'))
from preview import Preview,ThreadingHTTPServer,ROOT
Preview.pages={}
for page,paths in [(P/'RailwayViewer_v0.9.6_CNW1066_R24.html',['/','/viewer/','/index.html','/RailwayViewer_v0.9.6.html']),
                   (P/'RailwayStudio_v0.4.0_CNW1066_R24.html',['/studio/','/RailwayStudio_v0.4.0.html']),
                   (P/'CNW1066_R23_R24.html',['/compare/'])]:
 raw=page.read_bytes()
 pair=(raw,gzip.compress(raw,compresslevel=3))
 for path in paths+['/'+page.name]:
  Preview.pages[path]=pair
ThreadingHTTPServer(('0.0.0.0',3000),Preview).serve_forever()
