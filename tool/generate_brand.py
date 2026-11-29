"""Render the MIZON vector identity and local outline icon family.
No network, generative models, or runtime image/font downloads are used.
"""
from pathlib import Path
import json
import cairosvg

root = Path(__file__).resolve().parents[1]
mark = 'M17 47V17H24L32 26L40 17H47V47H40V28L32 37L24 28V47Z'
icon = f'<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 64 64"><path fill="#315CF5" d="M0 0H64V64H0Z"/><path fill="white" d="{mark}"/></svg>'
(root/'assets/brand/mizon-icon.svg').write_text(icon)
(root/'assets/brand/mizon-mark.svg').write_text(f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64"><path fill="#315CF5" d="{mark}"/></svg>')
cairosvg.svg2png(bytestring=icon.encode(),write_to=str(root/'assets/brand/mizon-icon-1024.png'))
paths = {
'home':'M3 10L12 3L21 10V20A1 1 0 0 1 20 21H15V14H9V21H4A1 1 0 0 1 3 20Z',
'transactions':'M5 4H19V21L16 19L12 21L8 19L5 21ZM8 8H16M8 12H14',
'analytics':'M4 20H21M5 15V11M11 15V5M17 15V8',
'menu':'M4 5H20M4 12H20M4 19H20',
'add':'M12 5V19M5 12H19',
'wallet':'M20 8V5H5A2 2 0 0 0 5 9H21V20H5A2 2 0 0 1 3 18V7M21 12H16V16H21',
'arrowUp':'M12 20V4M5 11L12 4L19 11',
'arrowDown':'M12 4V20M5 13L12 20L19 13',
'transfer':'M3 7H20M15 2L20 7L15 12M21 17H4M9 12L4 17L9 22',
'search':'M20 20L15 15M17 10A7 7 0 1 1 3 10A7 7 0 1 1 17 10',
'filter':'M3 5H21M6 12H18M9 19H15',
'calendar':'M3 6H21V21H3ZM7 3V9M17 3V9M3 11H21M7 15H9M14 15H16',
'shield':'M12 2L21 6V12C21 17 17 20 12 22C7 20 3 17 3 12V6ZM8 12L11 15L16 9',
'goal':'M21 12A9 9 0 1 1 12 3M17 3H21V7M21 3L12 12M16 12A4 4 0 1 1 12 8',
'budget':'M12 3A9 9 0 1 0 21 12H12ZM15 3V9H21A9 9 0 0 0 15 3',
'debt':'M3 17L7 13H12L14 15H19C22 15 22 17 20 18L12 22L7 20L4 22M15 9A3 3 0 1 0 15 3A3 3 0 1 0 15 9',
'credit':'M3 5H21V19H3ZM3 9H21M6 15H10',
'subscription':'M4 8H20M6 4H18M3 12H21V21H3ZM10 15L15 17L10 19Z',
'profile':'M16 7A4 4 0 1 1 8 7A4 4 0 1 1 16 7M4 22V20A8 8 0 0 1 20 20V22',
'report':'M5 3H15L20 8V21H5ZM15 3V8H20M8 12H16M8 16H14',
'medal':'M8 3L12 8L16 3M18 14A6 6 0 1 1 6 14A6 6 0 1 1 18 14M12 10V17M9 14L12 17L15 14',
'backup':'M5 18H4A3 3 0 0 1 4 12A8 8 0 0 1 20 12A3 3 0 0 1 20 18H19M12 12V22M8 18L12 22L16 18',
'settings':'M10 3H14L15 6L18 7L21 7V11L19 13L19 16L20 19L17 21L14 19H11L8 21L5 19L6 16L5 13L3 11V7L6 7L9 6ZM16 12A4 4 0 1 1 8 12A4 4 0 1 1 16 12',
'category':'M3 3H10V10H3ZM14 3H21V10H14ZM3 14H10V21H3ZM14 14H21V21H14Z',
'repeat':'M3 10V5H18L21 8M21 14V19H6L3 16M3 5L7 9M21 19L17 15',
'currency':'M12 2V22M18 6H9A4 4 0 0 0 9 12H15A4 4 0 0 1 15 18H6',
'bell':'M4 17H20L18 14V9A6 6 0 0 0 6 9V14ZM9 21H15',
'food':'M5 3V10M9 3V10M3 6H11M7 10V22M19 3C15 6 15 11 19 12V22M19 3V12',
'transport':'M5 6H19L22 13V20H19V17H5V20H2V13ZM2 13H22M6 14V15M18 14V15',
'health':'M9 3H15V9H21V15H15V21H9V15H3V9H9Z',
'shopping':'M4 7H20L21 21H3ZM8 9V6A4 4 0 0 1 16 6V9',
'education':'M2 8L12 3L22 8L12 13ZM6 11V17L12 20L18 17V11M22 8V16',
'entertainment':'M8 7H16C21 7 24 20 19 20L15 16H9L5 20C0 20 3 7 8 7ZM7 10V14M5 12H9M16 11H17M18 14H19',
'salary':'M3 7H21V21H3ZM8 7V3H16V7M3 12H21M10 12V15H14V12',
'business':'M3 21H21M5 21V9H11V21M13 21V3H19V21M7 12H9M15 7H17M15 11H17M15 15H17',
'gift':'M3 9H21V14H3ZM5 14V22H19V14M12 9V22M12 9C3 9 4 0 9 3L12 9C21 9 20 0 15 3Z',
'other':'M5 12H5.1M12 12H12.1M19 12H19.1',
'chevron':'M9 5L16 12L9 19',
'eye':'M2 12C7 3 17 3 22 12C17 21 7 21 2 12ZM15 12A3 3 0 1 1 9 12A3 3 0 1 1 15 12',
'close':'M5 5L19 19M19 5L5 19',
'check':'M4 12L9 17L20 6',
'text':'M3 5H21M12 5V21M8 21H16',
'lock':'M5 10H19V22H5ZM8 10V6A4 4 0 0 1 16 6V10M12 15V18',
'sun':'M16 12A4 4 0 1 1 8 12A4 4 0 1 1 16 12M12 1V3M12 21V23M1 12H3M21 12H23M4 4L6 6M18 18L20 20M4 20L6 18M18 6L20 4',
'moon':'M20 15A9 9 0 1 1 9 3A8 8 0 0 0 20 15Z',
'file':'M5 2H14L20 8V22H5ZM14 2V8H20M8 13H16M8 17H14',
'camera':'M3 7H7L9 3H15L17 7H21V21H3ZM16 13A4 4 0 1 1 8 13A4 4 0 1 1 16 13',
'history':'M3 4V10H9M3 10A9 9 0 1 1 5 18M12 7V12L16 14',
'star':'M12 2L15 8L22 9L17 14L18 21L12 18L6 21L7 14L2 9L9 8Z',
'edit':'M14 5L19 10M3 21L4 15L17 2L22 7L9 20Z',
'trash':'M3 6H21M9 6V3H15V6M5 6L6 22H18L19 6M10 10V18M14 10V18',
'dots':'M12 4H12.1M12 12H12.1M12 20H12.1',
}
for name,path in paths.items():
    (root/f'assets/icons/{name}.svg').write_text(f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="#101828" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"><path d="{path}"/></svg>')
for folder,size in [('mdpi',48),('hdpi',72),('xhdpi',96),('xxhdpi',144),('xxxhdpi',192)]:
    target=root/f'android/app/src/main/res/mipmap-{folder}/ic_launcher.png'
    target.parent.mkdir(parents=True,exist_ok=True)
    cairosvg.svg2png(bytestring=icon.encode(),write_to=str(target),output_width=size,output_height=size)
ios=root/'ios/Runner/Assets.xcassets/AppIcon.appiconset'
metadata=json.loads((ios/'Contents.json').read_text())
for entry in metadata['images']:
    if 'filename' in entry:
        size=round(float(entry['size'].split('x')[0])*float(entry['scale'].replace('x','')))
        cairosvg.svg2png(bytestring=icon.encode(),write_to=str(ios/entry['filename']),output_width=size,output_height=size)
print(f'Brand, Android/iOS launchers and {len(paths)} local SVG icons generated')
# A static native splash and adaptive launchers; no default framework brand remains.
foreground=f'<vector xmlns:android="http://schemas.android.com/apk/res/android" android:width="108dp" android:height="108dp" android:viewportWidth="64" android:viewportHeight="64"><path android:fillColor="#FFFFFF" android:pathData="{mark}"/></vector>'
splash=f'<vector xmlns:android="http://schemas.android.com/apk/res/android" android:width="96dp" android:height="96dp" android:viewportWidth="64" android:viewportHeight="64"><path android:fillColor="#315CF5" android:pathData="M0 0H64V64H0Z"/><path android:fillColor="#FFFFFF" android:pathData="{mark}"/></vector>'
res=root/'android/app/src/main/res'
(res/'drawable/ic_launcher_foreground.xml').write_text(foreground)
(res/'drawable/ic_splash.xml').write_text(splash)
(res/'values/colors.xml').write_text('<resources><color name="mizon_icon_background">#315CF5</color></resources>')
for version,mono in [('26',''),('33','<monochrome android:drawable="@drawable/ic_launcher_foreground"/>')]:
    folder=res/f'mipmap-anydpi-v{version}';folder.mkdir(exist_ok=True)
    (folder/'ic_launcher.xml').write_text(f'<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android"><background android:drawable="@color/mizon_icon_background"/><foreground android:drawable="@drawable/ic_launcher_foreground"/>{mono}</adaptive-icon>')
for folder in ['drawable','drawable-v21']:
    (res/folder/'launch_background.xml').write_text('<layer-list xmlns:android="http://schemas.android.com/apk/res/android"><item android:drawable="?android:colorBackground"/><item android:width="96dp" android:height="96dp" android:gravity="center" android:drawable="@drawable/ic_splash"/></layer-list>')
for folder,color,status,parent in [('values-v31','#F5F7FB','true','Theme.AppCompat.Light.NoActionBar'),('values-night-v31','#10141F','false','Theme.AppCompat.DayNight.NoActionBar')]:
    target=res/folder;target.mkdir(exist_ok=True)
    (target/'styles.xml').write_text(f'<resources><style name="LaunchTheme" parent="{parent}"><item name="android:windowSplashScreenBackground">{color}</item><item name="android:windowSplashScreenAnimatedIcon">@drawable/ic_splash</item><item name="android:windowLightStatusBar">{status}</item><item name="android:statusBarColor">{color}</item></style></resources>')
launch=root/'ios/Runner/Assets.xcassets/LaunchImage.imageset'
for suffix,scale in [('',1),('@2x',2),('@3x',3)]:
    cairosvg.svg2png(bytestring=icon.encode(),write_to=str(launch/f'LaunchImage{suffix}.png'),output_width=96*scale,output_height=96*scale)
story=root/'ios/Runner/Base.lproj/LaunchScreen.storyboard'
story.write_text(story.read_text().replace('width="168" height="185"','width="96" height="96"'))
