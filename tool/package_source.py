from pathlib import Path
import zipfile,hashlib
root=Path(__file__).resolve().parents[1]
target=root.parent/'MIZON_1.0.0_SOURCE.zip'
excluded={'.git','.dart_tool','build','.ci','.idea','__pycache__','.pub-cache','.pub',
          '.gradle','.cxx','Pods','.symlinks','ephemeral','DerivedData','xcuserdata'}
generated_names={'.flutter-plugins-dependencies','.flutter-plugins','.packages',
                 'Generated.xcconfig','flutter_export_environment.sh','.last_build_id',
                 'GeneratedPluginRegistrant.java','GeneratedPluginRegistrant.h',
                 'GeneratedPluginRegistrant.m','.DS_Store'}
with zipfile.ZipFile(target,'w',zipfile.ZIP_DEFLATED,compresslevel=9) as archive:
 for file in sorted(root.rglob('*')):
  if not file.is_file() or any(part in excluded for part in file.relative_to(root).parts):continue
  if file.name in generated_names or file.name in ['local.properties','key.properties','mizon-upload.jks'] or file.suffix in ['.iml','.jks','.keystore','.pyc']:continue
  archive.write(file,Path('MIZON')/file.relative_to(root))
print(str(target))
print('bytes',target.stat().st_size)
print('sha256',hashlib.sha256(target.read_bytes()).hexdigest())
