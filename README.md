![logo](https://github.com/user-attachments/assets/154cf349-17ab-4ef1-a491-e2c1a0294d6b)

---


Strap in and help our slightly-overwhelmed astronaut fix the bizarre hazards popping up across the spaceship.

### 🚀 Get started

You'll need [Godot](https://godotengine.org/download/) installed and accessible from your terminal using the godot command.

If you're on macOS and godot isn't recognized, you can link it with:

```
sudo ln -s /Applications/Godot.app/Contents/MacOS/Godot /usr/local/bin/godot
```

![gg](https://github.com/user-attachments/assets/a1636847-3f64-45d0-8f48-e8404bd2b0b9)

### 🛰️ Build

To generate a new build, run:

```
./build.sh
```

This compiles the game and prepares it for deployment.

The game ships with its own smaller build of Godot 4.4.1, without 3D and other parts it doesn't use. If a new mini game needs one of those parts, turn it on and rebuild the engine with [`engine/build.sh`](engine/build.sh).

Mini games and music download after the menu shows. List new mini games in `assets/later/later.tscn`.

### 👽 Contribute

Help us make the game better! 

Feel free to fix bugs, or even develop a new mini game. You can fork, branch, and send a pull request.

### What's Instatus?

[Instatus](https://instatus.com) helps you:
1. Monitor your services
2. Fix incidents with your team
3. Share your status with customers

