"""Fail closed on runtime network code and release Android network permissions."""
from pathlib import Path
import re,json,argparse,xml.etree.ElementTree as ET
root=Path(__file__).resolve().parents[1]
parser=argparse.ArgumentParser();parser.add_argument('--built',action='store_true');args=parser.parse_args()
errors=[]
patterns=[r"import\s+['\"]package:(?:http|dio|firebase|supabase|google_fonts|sentry|amplitude)",r'\bHttpClient\s*\(',r'\bWebSocket\.connect\(',r'\bSocket\.connect\(',r'\bNetworkImage\s*\(',r'Image\.network\s*\(',r'SvgPicture\.network\s*\(']
for folder in ['lib','packages/finance_core/lib']:
 for path in (root/folder).rglob('*.dart'):
  text=path.read_text()
  for pattern in patterns:
   if re.search(pattern,text):errors.append(f'Runtime network code in {path.relative_to(root)}')
manifest=ET.parse(root/'android/app/src/main/AndroidManifest.xml').getroot()
android='{http://schemas.android.com/apk/res/android}';tools='{http://schemas.android.com/tools}'
for permission in [node for node in manifest if node.tag.startswith('uses-permission')]:
 if permission.get(android+'name') in ['android.permission.INTERNET','android.permission.ACCESS_NETWORK_STATE'] and permission.get(tools+'node')!='remove':errors.append('Source manifest permits network access')
app=manifest.find('application')
if app.get(android+'allowBackup')!='false':errors.append('Android automatic backup is enabled')
if args.built:
 manifests=[p for p in (root/'build/app/intermediates').rglob('AndroidManifest.xml') if 'release' in str(p).lower() and ('merged_manifest' in str(p) or 'packaged_manifest' in str(p))]
 if not manifests:errors.append('No merged release manifest was found; cannot verify final permission set')
 for path in manifests:
  try:
   merged=ET.parse(path).getroot()
   for permission in [node for node in merged if node.tag.startswith('uses-permission')]:
    if permission.get(android+'name') in ['android.permission.INTERNET','android.permission.ACCESS_NETWORK_STATE']:errors.append(f'Built manifest permits network: {path}')
  except ET.ParseError:errors.append(f'Cannot inspect release manifest: {path}')
result={'source_network_scan':'PASS' if not errors else 'FAIL','built_manifest':'CHECKED' if args.built else 'NOT RUN','errors':errors,
        'scope':'Static source and manifest checks; does not substitute for physical-device packet capture.'}
(root/'evidence/offline-audit.json').write_text(json.dumps(result,indent=2))
print(json.dumps(result,indent=2))
if errors:raise SystemExit(1)
