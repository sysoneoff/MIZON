"""Bundle the license files of the exact packages resolved by flutter pub get."""
from pathlib import Path
import json,urllib.parse
root=Path(__file__).resolve().parents[1]
config=json.loads((root/'.dart_tool/package_config.json').read_text())
output=['# Third-party notices\n\nVersions are locked in `pubspec.lock`. These notices do not license original MIZON code.\n']
missing=[];count=0
for package in config['packages']:
    if package['name'] in ['mizon','finance_core']:continue
    uri=package['rootUri']
    folder=Path(urllib.parse.unquote(urllib.parse.urlparse(uri).path)) if uri.startswith('file:') else (root/'.dart_tool'/uri).resolve()
    candidates=[folder/name for name in ['LICENSE','LICENSE.md','LICENSE.txt','COPYING']]
    candidates.extend(parent/'LICENSE' for parent in folder.parents if (parent/'bin/flutter').exists() and (parent/'packages/flutter/lib/material.dart').exists())
    license=next((p for p in candidates if p.is_file()),None)
    if license is None:missing.append(package['name']);continue
    output.append(f"\n## {package['name']}\n\n```text\n{license.read_text(errors='replace').rstrip()}\n```\n");count+=1
output.append('\n## Inter\n\n'+(root/'assets/fonts/OFL.txt').read_text())
(root/'THIRD_PARTY_NOTICES.md').write_text(''.join(output))
result={'bundled_packages':count,'unresolved':missing,'font':'Inter; SIL OFL 1.1','scope':'Resolved Dart package and Flutter SDK license files. Native Gradle/CocoaPods release notices require build review.'}
(root/'evidence/dependency-licenses.json').write_text(json.dumps(result,indent=2))
print(json.dumps(result,indent=2))
if missing:raise SystemExit(1)
