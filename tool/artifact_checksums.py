from pathlib import Path
import hashlib,json
root=Path(__file__).resolve().parents[1]
files=[*root.glob('build/app/outputs/flutter-apk/*-release.apk'),*root.glob('build/app/outputs/bundle/*Release/*.aab')]
if len(files)<2: raise SystemExit('APK and AAB are both required')
result=[{'file':str(p.relative_to(root)),'size_bytes':p.stat().st_size,'sha256':hashlib.sha256(p.read_bytes()).hexdigest()} for p in files]
(root/'evidence/artifact-checksums.json').write_text(json.dumps(result,indent=2))
print(json.dumps(result,indent=2))
