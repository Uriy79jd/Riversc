# Where the Rivers Went

A hand-drawn open-world game about two small aliens on a red planet, built on its own engine.

## How it is put together

| Folder | What is in it |
| --- | --- |
| `engine/` | The Rivers engine, in plain C++20 with no outside libraries: maths, asset loader, live sound, and the drawing interface |
| `engine/gfx_metal.mm` | Drawing with Metal, for iPhone, iPad and Mac |
| `engine/gfx_gl.cpp` | Drawing with OpenGL ES 3, for Android and PC. Used by the test bench today |
| `engine/shaders/rivers.shader` | Every shader, written once. `tools/shaders.py` turns it into Metal and OpenGL |
| `game/` | The game: land, characters, play, story, interface. The same on every platform |
| `platform/ios/` | The iPhone shell: window, touch, controllers, vibration, sound output |
| `data/rivers.pak` | Models, caves, paintings and letters, made by `tools/bake.py` |
| `tests/` | Plays the real game without a screen and takes pictures (`tests/build.sh`, Linux with Mesa). `tests/bot.h` is a robot that plays the story, solves the temples and fights the bosses with the real controls |

To bring it to another platform: write a shell like `platform/ios/main.mm` that opens a window, passes in touches or buttons, and calls `Game::tick`.

## Building for iPhone

GitHub builds an unsigned `Rivers.ipa` on every push and puts it in the `latest` release. To build on a Mac: `brew install xcodegen && xcodegen generate`, then open `Rivers.xcodeproj`.
