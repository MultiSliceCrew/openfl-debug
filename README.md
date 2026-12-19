# openfl-debug

Debug tools for OpenFL games (and HaxeFlixel), built on top of [lime-debug](https://github.com/MultiSliceCrew/lime-debug). Like lime-debug, everything is turned on only in debug builds.

- **Overlay**: FPS, frame time, worst frame, memory, draw calls, triangles, shader blend draws, GPU memory, live textures, texture uploads, program and render target switches, slow frames, render time, visible display objects and a frame time graph
- **Bounds view**: outlines the display object under the pointer with its path and size, or every visible object
- **Display inspector**: the display list as JSON or text, search by name or type, objects under a point
- **Screenshots** of the stage as `BitmapData`, PNG bytes or a file
- **Debug server routes** and **commands** added to lime-debug

Renderer numbers (draw calls, triangles, uploads, switches, live textures) come from `openfl.display.RenderStats` in the [MultiSliceCrew OpenFL fork](https://github.com/MultiSliceCrew/openfl). With another OpenFL the overlay shows FPS, memory, GPU memory and object counts only.

## Install

```
haxelib git lime-debug https://github.com/MultiSliceCrew/lime-debug
haxelib git openfl-debug https://github.com/MultiSliceCrew/openfl-debug
```

```xml
<haxelib name="openfl-debug" />
```

## Usage

```haxe
import lime.debug.Debug;
import openfl.debug.OpenFLDebug;

Debug.init({server: true});
OpenFLDebug.init(stage, {overlay: true});
OpenFLDebug.addOverlayLine(() -> 'Song: ${PlayState.song}');
```

| Input | Action |
| --- | --- |
| F3 | Show or hide the overlay |
| F4 | Bounds: off, hover, all |
| Three fingers on the screen | Show or hide the overlay |

Options: `overlay`, `bounds`, `routes`, `commands`, `watches`, `shortcuts`, `touchToggle` and `touchFingers`.

## Debug server routes

| Route | What it returns |
| --- | --- |
| `/render`, `/render.txt` | Renderer stats, GPU memory, driver and stage info |
| `/display?depth=6&visible=1`, `/display.txt` | The display list |
| `/find?q=text` | Display objects whose name or type matches |
| `/at?x=0&y=0` | Display objects under a stage point |
| `/screenshot?scale=50` | A page with a screenshot of the stage |
| `/screenshot.png.b64?scale=100` | The screenshot as base64 PNG |

## Commands

`overlay [on|off]`, `bounds [off|hover|all]`, `tree [depth]`, `find <text>` and `screenshot [path]`, runnable through `Debug.run`, key bindings or `/run?name=` on the debug server.

## Defines

| Define | Effect |
| --- | --- |
| `debug` | Turns the tools on |
| `lime_debug_force` | Turns them on in release builds |
| `lime_debug_off` or `openfl_debug_off` | Turns them off |
