"""Run with the Godot 4.8 stable android_source.zip before Gradle export."""
import sys,zipfile
from pathlib import Path
root=Path(__file__).resolve().parents[1]/"android"
build=root/"build"
if not build.exists():
    with zipfile.ZipFile(sys.argv[1]) as z: z.extractall(build)
    (root/".build_version").write_text("4.8.stable")
    (build/".gdignore").touch()
    (build/"gradlew").chmod(0o755)
p=build/"dataLib/src/main/AndroidManifest.xml"
s=p.read_text("utf8")
if 'android:scheme="ateshatti"' not in s:
    assert '</application>' in s
    p.write_text(s.replace('</application>', '''<activity-alias android:name="com.godot.game.Invite840" android:targetActivity="com.godot.game.GodotApp" android:exported="true">
            <intent-filter>
                <action android:name="android.intent.action.VIEW" />
                <category android:name="android.intent.category.DEFAULT" />
                <category android:name="android.intent.category.BROWSABLE" />
                <data android:scheme="ateshatti" android:host="join" android:pathPrefix="/" />
            </intent-filter>
        </activity-alias>
    </application>''',1),'utf8')
p=build/"dataLib/src/main/java/com/godot/game/GodotApp.java"
s=p.read_text("utf8")
if 'readInvite(' not in s:
    s=s.replace("super.onCreate(savedInstanceState);","super.onCreate(savedInstanceState);\n        readInvite(getIntent());")
    p.write_text(s.rstrip()[:-1]+'''
    private void readInvite(android.content.Intent intent) {
        String input = intent == null ? null : intent.getDataString();
        if (input == null || !input.matches("ateshatti://join/[0-9]{6}")) return;
        try (java.io.FileOutputStream out = openFileOutput("invite840.txt", MODE_PRIVATE)) {
            out.write(input.getBytes(java.nio.charset.StandardCharsets.UTF_8));
        } catch (java.io.IOException ignored) {}
        intent.setData(null);
    }
    @Override public void onNewIntent(android.content.Intent intent) {
        readInvite(intent);
        super.onNewIntent(intent);
    }
}
''','utf8')
