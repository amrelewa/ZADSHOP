Placeholder avatar: "RobotExpressive" by Tomás Laulhé (CC0 1.0), glTF conversion by Don McCurdy,
from the three.js examples (examples/models/gltf/RobotExpressive).

To use your own avatar (e.g. an Avaturn export from your selfie):
  - replace avatar.glb here and rebuild, OR
  - without rebuilding: adb push my_avatar.glb /sdcard/EX2Voice/avatar.glb  (the app prefers that file)

The app plays an animation named "Idle" (or the first one), "Wave" when greeting, and opens the
mouth with the first morph target it finds among: mouthOpen, jawOpen, viseme_aa, Surprised.
