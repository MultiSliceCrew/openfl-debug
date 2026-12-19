package openfl.debug;

import openfl.Lib;
import openfl.display.DisplayObject;
import openfl.display.DisplayObjectContainer;
import openfl.display.Stage;
import openfl.system.System;

class RenderInfo
{
	public static var available(get, never):Bool;

	static var statsClass:Dynamic = null;
	static var statsResolved:Bool = false;

	static function stats():Dynamic
	{
		if (!statsResolved)
		{
			statsResolved = true;
			statsClass = Type.resolveClass("openfl.display.RenderStats");
		}
		return statsClass;
	}

	public static function stat(name:String, fallback:Float = 0):Float
	{
		var target:Dynamic = stats();
		if (target == null) return fallback;
		var value:Dynamic = Reflect.getProperty(target, name);
		return value == null ? fallback : value;
	}

	public static function text(name:String):String
	{
		var target:Dynamic = stats();
		if (target == null) return "";
		var value:Dynamic = Reflect.getProperty(target, name);
		return value == null ? "" : Std.string(value);
	}

	public static function report():String
	{
		var target:Dynamic = stats();
		if (target == null) return "Renderer stats are not available in this OpenFL version.";
		var method:Dynamic = Reflect.field(target, "report");
		return method == null ? "" : Std.string(Reflect.callMethod(target, method, []));
	}

	public static function snapshot():Dynamic
	{
		var stage:Stage = Lib.current != null ? Lib.current.stage : null;
		var context = stage != null ? stage.context3D : null;
		return {
			available: available,
			drawCalls: stat("drawCalls"),
			peakDrawCalls: stat("peakDrawCalls"),
			averageDrawCalls: stat("averageDrawCalls"),
			triangles: stat("triangles"),
			renderTime: stat("renderTime"),
			averageRenderTime: stat("averageRenderTime"),
			peakRenderTime: stat("peakRenderTime"),
			gpuMemory: stat("gpuMemory", context != null ? context.totalGPUMemory : 0),
			peakGpuMemory: stat("peakGpuMemory"),
			textureUploads: stat("textureUploads"),
			textureUploadBytes: stat("textureUploadBytes"),
			totalTextureUploads: stat("totalTextureUploads"),
			failedUploads: stat("failedUploads"),
			lastUploadError: text("lastUploadError"),
			shaderBlendDraws: stat("shaderBlendDraws"),
			programSwitches: stat("programSwitches"),
			targetSwitches: stat("targetSwitches"),
			liveTextures: stat("liveTextures"),
			peakLiveTextures: stat("peakLiveTextures"),
			slowFrames: stat("slowFrames"),
			glVersion: text("glVersion"),
			glRenderer: text("glRenderer"),
			glVendor: text("glVendor"),
			maxTextureSize: stat("maxTextureSize"),
			driverInfo: context != null ? context.driverInfo : "",
			profile: context != null ? Std.string(context.profile) : "",
			memory: System.totalMemoryNumber,
			stageWidth: stage != null ? stage.stageWidth : 0,
			stageHeight: stage != null ? stage.stageHeight : 0,
			frameRate: stage != null ? stage.frameRate : 0,
			displayObjects: stage != null ? countObjects(stage) : 0
		};
	}

	public static function countObjects(root:DisplayObject, visibleOnly:Bool = false):Int
	{
		if (root == null || (visibleOnly && !root.visible)) return 0;
		var count:Int = 1;
		if (Std.isOfType(root, DisplayObjectContainer))
		{
			var container:DisplayObjectContainer = cast root;
			for (i in 0...container.numChildren)
				count += countObjects(container.getChildAt(i), visibleOnly);
		}
		return count;
	}

	public static function formatBytes(bytes:Float):String
	{
		var units:Array<String> = ["B", "KB", "MB", "GB"];
		var unit:Int = 0;
		while (bytes >= 1024 && unit < units.length - 1)
		{
			bytes /= 1024;
			unit++;
		}
		return (unit == 0 ? Std.string(Std.int(bytes)) : Std.string(Math.round(bytes * 10) / 10)) + " " + units[unit];
	}

	static function get_available():Bool
	{
		return stats() != null;
	}
}
