package openfl.debug;

import haxe.Json;
import haxe.crypto.Base64;
import lime.debug.Debug;
import lime.debug.DebugServer;
import lime.debug.Watch;
import openfl.Lib;
import openfl.display.BitmapData;
import openfl.display.DisplayObject;
import openfl.display.PNGEncoderOptions;
import openfl.display.Stage;
import openfl.events.TouchEvent;
import openfl.geom.Matrix;
import openfl.utils.ByteArray;

typedef OpenFLDebugOptions =
{
	@:optional var overlay:Bool;
	@:optional var bounds:Bool;
	@:optional var routes:Bool;
	@:optional var commands:Bool;
	@:optional var watches:Bool;
	@:optional var shortcuts:Bool;
	@:optional var touchToggle:Bool;
	@:optional var touchFingers:Int;
}

class OpenFLDebug
{
	public static inline var ENABLED:Bool = #if (((debug || lime_debug_force) && !lime_debug_off) && !openfl_debug_off) true #else false #end;

	public static var initialized(default, null):Bool = false;
	public static var overlay(default, null):Null<DebugOverlay> = null;
	public static var bounds(default, null):Null<BoundsView> = null;
	public static var stage(default, null):Null<Stage> = null;

	static var touches:Map<Int, Bool> = new Map();
	static var touchFingers:Int = 3;

	public static function init(?target:Stage, ?options:OpenFLDebugOptions):Void
	{
		if (!ENABLED || initialized) return;
		stage = target != null ? target : (Lib.current != null ? Lib.current.stage : null);
		if (stage == null) return;
		initialized = true;
		if (options == null) options = {};

		overlay = new DebugOverlay();
		overlay.visible = options.overlay == true;
		bounds = new BoundsView();
		bounds.ignore.push(overlay);
		if (options.bounds == true) bounds.mode = HOVER;
		stage.addChild(bounds);
		stage.addChild(overlay);
		stage.addEventListener(openfl.events.Event.ADDED, keepOnTop);

		if (options.watches != false) addWatches();
		if (options.commands != false) addCommands();
		if (options.routes != false) addRoutes();
		if (options.shortcuts != false)
		{
			Debug.bindKey(lime.ui.KeyCode.F3, "overlay");
			Debug.bindKey(lime.ui.KeyCode.F4, "bounds");
		}
		if (options.touchToggle != false)
		{
			touchFingers = options.touchFingers != null ? options.touchFingers : 3;
			stage.addEventListener(TouchEvent.TOUCH_BEGIN, onTouchBegin);
			stage.addEventListener(TouchEvent.TOUCH_END, onTouchEnd);
		}
	}

	public static function shutdown():Void
	{
		if (!initialized) return;
		initialized = false;
		stage.removeEventListener(openfl.events.Event.ADDED, keepOnTop);
		stage.removeEventListener(TouchEvent.TOUCH_BEGIN, onTouchBegin);
		stage.removeEventListener(TouchEvent.TOUCH_END, onTouchEnd);
		if (overlay != null) overlay.dispose();
		if (bounds != null && bounds.parent != null) bounds.parent.removeChild(bounds);
		overlay = null;
		bounds = null;
		Watch.removeGroup("openfl");
		for (path in ["/render", "/render.txt", "/display", "/display.txt", "/find", "/at", "/screenshot", "/screenshot.png.b64"])
			DebugServer.unroute(path);
		for (name in ["overlay", "bounds", "tree", "screenshot", "find"])
			Debug.removeCommand(name);
		stage = null;
	}

	public static function toggleOverlay(?value:Bool):Bool
	{
		if (overlay == null) return false;
		overlay.visible = value != null ? value : !overlay.visible;
		if (overlay.visible) overlay.refresh();
		return overlay.visible;
	}

	public static function addOverlayLine(line:Void->String):Void
	{
		if (overlay != null) overlay.extraLines.push(line);
	}

	public static function screenshot(scale:Float = 1, ?target:DisplayObject):Null<BitmapData>
	{
		if (stage == null) return null;
		var source:DisplayObject = target != null ? target : stage;
		var width:Int = Std.int(Math.max(1, Math.round((target != null ? target.width : stage.stageWidth) * scale)));
		var height:Int = Std.int(Math.max(1, Math.round((target != null ? target.height : stage.stageHeight) * scale)));
		var bitmap:BitmapData = new BitmapData(width, height, false, stage.color);
		var hidden:Array<DisplayObject> = [];
		var tools:Array<DisplayObject> = [overlay, bounds];
		for (tool in tools)
			if (tool != null && tool.visible)
			{
				tool.visible = false;
				hidden.push(tool);
			}
		var matrix:Matrix = new Matrix();
		matrix.scale(scale, scale);
		bitmap.draw(source, matrix, null, null, null, true);
		for (tool in hidden)
			tool.visible = true;
		return bitmap;
	}

	public static function screenshotPNG(scale:Float = 1):Null<ByteArray>
	{
		var bitmap:Null<BitmapData> = screenshot(scale);
		if (bitmap == null) return null;
		var bytes:ByteArray = bitmap.encode(bitmap.rect, new PNGEncoderOptions());
		bitmap.dispose();
		return bytes;
	}

	public static function saveScreenshot(path:String, scale:Float = 1):Bool
	{
		#if sys
		var bytes:Null<ByteArray> = screenshotPNG(scale);
		if (bytes == null) return false;
		try
		{
			var folder:String = haxe.io.Path.directory(path);
			if (folder.length > 0 && !sys.FileSystem.exists(folder)) sys.FileSystem.createDirectory(folder);
			sys.io.File.saveBytes(path, bytes);
			return true;
		}
		catch (e:Dynamic)
		{
			return false;
		}
		#else
		return false;
		#end
	}

	static function keepOnTop(_:openfl.events.Event):Void
	{
		if (stage == null) return;
		var top:Int = stage.numChildren - 1;
		if (overlay != null && overlay.parent == stage && bounds != null && bounds.parent == stage && stage.getChildIndex(overlay) == top
			&& stage.getChildIndex(bounds) == top - 1) return;
		if (bounds != null && bounds.parent == stage) stage.setChildIndex(bounds, top);
		if (overlay != null && overlay.parent == stage) stage.setChildIndex(overlay, top);
	}

	static function onTouchBegin(event:TouchEvent):Void
	{
		touches.set(event.touchPointID, true);
		var count:Int = 0;
		for (_ in touches)
			count++;
		if (count == touchFingers) toggleOverlay();
	}

	static function onTouchEnd(event:TouchEvent):Void
	{
		touches.remove(event.touchPointID);
	}

	static function addWatches():Void
	{
		Watch.add("fps", () -> overlay != null ? Math.round(overlay.fps) : 0, "openfl");
		Watch.add("frame ms", () -> overlay != null ? Math.round(overlay.frameTime * 10) / 10 : 0, "openfl");
		Watch.add("display objects", () -> stage != null ? RenderInfo.countObjects(stage, true) : 0, "openfl");
		if (RenderInfo.available)
		{
			Watch.add("draw calls", () -> RenderInfo.stat("drawCalls"), "openfl");
			Watch.add("triangles", () -> RenderInfo.stat("triangles"), "openfl");
			Watch.add("gpu memory", () -> RenderInfo.formatBytes(RenderInfo.stat("gpuMemory")), "openfl");
			Watch.add("texture uploads", () -> RenderInfo.stat("textureUploads"), "openfl");
			Watch.add("live textures", () -> RenderInfo.stat("liveTextures"), "openfl");
			Watch.add("program switches", () -> RenderInfo.stat("programSwitches"), "openfl");
			Watch.add("render target switches", () -> RenderInfo.stat("targetSwitches"), "openfl");
		}
	}

	static function addCommands():Void
	{
		Debug.command("overlay", function(args:Array<String>):Dynamic
		{
			var value:Null<Bool> = args.length > 0 ? (args[0] == "on" || args[0] == "1" || args[0] == "true") : null;
			return "overlay " + (toggleOverlay(value) ? "on" : "off");
		}, "Show or hide the OpenFL stats overlay");

		Debug.command("bounds", function(args:Array<String>):Dynamic
		{
			if (bounds == null) return "bounds unavailable";
			if (args.length > 0) bounds.mode = switch (args[0])
			{
				case "hover": HOVER;
				case "all": ALL;
				default: OFF;
			}
			else
				bounds.cycle();
			return "bounds " + (switch (bounds.mode)
			{
				case HOVER: "hover";
				case ALL: "all";
				default: "off";
			});
		}, "Show display object bounds: off, hover or all");

		Debug.command("tree", function(args:Array<String>):Dynamic
		{
			var depth:Int = args.length > 0 ? DebugServer.number(args[0], 3) : 3;
			return stage != null ? DisplayInspector.text(stage, depth, true) : "";
		}, "Print the display list (depth, default 3)");

		Debug.command("find", function(args:Array<String>):Dynamic
		{
			if (stage == null || args.length == 0) return "usage: find <name or type>";
			return [for (object in DisplayInspector.find(stage, args.join(" "))) DisplayInspector.pathOf(object)].join("\n");
		}, "Find display objects by name or type");

		Debug.command("screenshot", function(args:Array<String>):Dynamic
		{
			#if sys
			var path:String = args.length > 0 ? args[0] : "screenshots/debug-" + Std.int(Date.now().getTime() / 1000) + ".png";
			return saveScreenshot(path) ? "saved " + path : "screenshot failed";
			#else
			return "screenshots need a sys target";
			#end
		}, "Save a PNG of the stage");
	}

	static function addRoutes():Void
	{
		DebugServer.json("/render", _ -> RenderInfo.snapshot(), "Renderer stats, GPU memory and stage info");
		DebugServer.text("/render.txt", _ -> RenderInfo.report(), "Renderer report");

		DebugServer.json("/display", function(query:Map<String, String>):Dynamic
		{
			if (stage == null) return null;
			return DisplayInspector.tree(stage, DebugServer.number(query.get("depth"), 6), query.get("visible") == "1");
		}, "Display list as JSON (?depth=6&visible=1)");

		DebugServer.text("/display.txt", function(query:Map<String, String>):String
		{
			return stage != null ? DisplayInspector.text(stage, DebugServer.number(query.get("depth"), 6), query.get("visible") == "1") : "";
		}, "Display list as text (?depth=6&visible=1)");

		DebugServer.json("/find", function(query:Map<String, String>):Dynamic
		{
			var text:Null<String> = query.get("q");
			if (stage == null || text == null) return [];
			return [for (object in DisplayInspector.find(stage, text)) {path: DisplayInspector.pathOf(object), node: DisplayInspector.describe(object)}];
		}, "Find display objects by name or type (?q=text)");

		DebugServer.json("/at", function(query:Map<String, String>):Dynamic
		{
			if (stage == null) return [];
			var x:Float = DebugServer.number(query.get("x"), 0);
			var y:Float = DebugServer.number(query.get("y"), 0);
			return [for (object in DisplayInspector.objectsAt(stage, x, y)) {path: DisplayInspector.pathOf(object), node: DisplayInspector.describe(object)}];
		}, "Display objects under a stage point (?x=0&y=0)");

		DebugServer.route("/screenshot", function(query:Map<String, String>)
		{
			var scale:Float = Math.max(0.1, Math.min(1, DebugServer.number(query.get("scale"), 50) / 100));
			var bytes:Null<ByteArray> = screenshotPNG(scale);
			if (bytes == null) return {status: 503, type: "text/plain", body: "No stage"};
			var data:String = Base64.encode(bytes);
			return {
				status: 200,
				type: "text/html; charset=utf-8",
				body: '<!DOCTYPE html><html><body style="margin:0;background:#111"><img style="max-width:100%" src="data:image/png;base64,$data"></body></html>'
			};
		}, "Stage screenshot page (?scale=50 percent)");

		DebugServer.text("/screenshot.png.b64", function(query:Map<String, String>):String
		{
			var scale:Float = Math.max(0.1, Math.min(1, DebugServer.number(query.get("scale"), 100) / 100));
			var bytes:Null<ByteArray> = screenshotPNG(scale);
			return bytes != null ? Base64.encode(bytes) : "";
		}, "Stage screenshot as base64 PNG (?scale=100 percent)");
	}
}
