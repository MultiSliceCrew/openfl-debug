package openfl.debug;

import haxe.Timer;
import openfl.display.Shape;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.system.System;
import openfl.text.TextField;
import openfl.text.TextFieldAutoSize;
import openfl.text.TextFormat;

class DebugOverlay extends Sprite
{
	public static inline final GRAPH_WIDTH:Int = 180;
	public static inline final GRAPH_HEIGHT:Int = 48;

	public var targetFrameTime:Float = 1000 / 60;
	public var refreshInterval:Float = 0.25;
	public var showGraph(default, set):Bool = true;
	public var extraLines:Array<Void->String> = [];

	public var fps(default, null):Float = 0;
	public var frameTime(default, null):Float = 0;
	public var worstFrame(default, null):Float = 0;

	var label:TextField;
	var background:Shape;
	var graph:Shape;
	var samples:Array<Float> = [];
	var lastStamp:Float = 0;
	var nextRefresh:Float = 0;
	var framesSinceRefresh:Int = 0;
	var timeSinceRefresh:Float = 0;

	public function new()
	{
		super();
		mouseEnabled = false;
		mouseChildren = false;
		name = "DebugOverlay";

		background = new Shape();
		addChild(background);

		label = new TextField();
		label.selectable = false;
		label.mouseEnabled = false;
		label.autoSize = TextFieldAutoSize.LEFT;
		label.defaultTextFormat = new TextFormat("_sans", 12, 0xFFFFFF);
		label.x = 6;
		label.y = 4;
		addChild(label);

		graph = new Shape();
		addChild(graph);

		addEventListener(Event.ENTER_FRAME, onFrame);
	}

	function onFrame(_:Event):Void
	{
		var now:Float = Timer.stamp();
		if (lastStamp == 0)
		{
			lastStamp = now;
			nextRefresh = now + refreshInterval;
			return;
		}

		var delta:Float = (now - lastStamp) * 1000;
		lastStamp = now;
		samples.push(delta);
		if (samples.length > GRAPH_WIDTH) samples.shift();
		framesSinceRefresh++;
		timeSinceRefresh += delta;
		if (delta > worstFrame) worstFrame = delta;

		if (now < nextRefresh || !visible) return;
		nextRefresh = now + refreshInterval;

		fps = timeSinceRefresh > 0 ? framesSinceRefresh * 1000 / timeSinceRefresh : 0;
		frameTime = framesSinceRefresh > 0 ? timeSinceRefresh / framesSinceRefresh : 0;
		framesSinceRefresh = 0;
		timeSinceRefresh = 0;
		refresh();
		worstFrame = 0;
	}

	public function refresh():Void
	{
		var lines:Array<String> = [
			'FPS ${Math.round(fps)}  ${round(frameTime)} ms  worst ${round(worstFrame)} ms',
			'Memory ${RenderInfo.formatBytes(System.totalMemoryNumber)}'
		];

		if (RenderInfo.available)
		{
			lines.push('Draws ${Std.int(RenderInfo.stat("drawCalls"))}  tris ${Std.int(RenderInfo.stat("triangles"))}  blend ${Std.int(RenderInfo.stat("shaderBlendDraws"))}');
			lines.push('GPU ${RenderInfo.formatBytes(RenderInfo.stat("gpuMemory"))}  textures ${Std.int(RenderInfo.stat("liveTextures"))}  uploads ${Std.int(RenderInfo.stat("textureUploads"))}');
			lines.push('Programs ${Std.int(RenderInfo.stat("programSwitches"))}  targets ${Std.int(RenderInfo.stat("targetSwitches"))}  slow ${Std.int(RenderInfo.stat("slowFrames"))}');
			lines.push('Render ${round(RenderInfo.stat("renderTime"))} ms');
		}
		else if (stage != null && stage.context3D != null)
		{
			lines.push('GPU ${RenderInfo.formatBytes(stage.context3D.totalGPUMemory)}');
		}

		if (stage != null) lines.push('Objects ${RenderInfo.countObjects(stage, true)}');

		for (line in extraLines)
		{
			var value:String = null;
			try
			{
				value = line();
			}
			catch (e:Dynamic)
			{
				value = 'error: $e';
			}
			if (value != null && value.length > 0) lines.push(value);
		}

		label.text = lines.join("\n");

		var width:Float = Math.max(label.width + 12, showGraph ? GRAPH_WIDTH + 12 : 0);
		var height:Float = label.height + 8 + (showGraph ? GRAPH_HEIGHT + 6 : 0);

		background.graphics.clear();
		background.graphics.beginFill(0x000000, 0.7);
		background.graphics.drawRect(0, 0, width, height);
		background.graphics.endFill();

		drawGraph(label.y + label.height + 4);
	}

	function drawGraph(top:Float):Void
	{
		graph.graphics.clear();
		if (!showGraph || samples.length == 0) return;

		var scale:Float = GRAPH_HEIGHT / (targetFrameTime * 3);
		graph.x = 6;
		graph.y = top;

		graph.graphics.lineStyle(1, 0x666666, 0.8);
		var targetY:Float = GRAPH_HEIGHT - targetFrameTime * scale;
		graph.graphics.moveTo(0, targetY);
		graph.graphics.lineTo(GRAPH_WIDTH, targetY);
		graph.graphics.lineStyle();

		for (i in 0...samples.length)
		{
			var value:Float = samples[i];
			var barHeight:Float = Math.min(GRAPH_HEIGHT, value * scale);
			var color:Int = value <= targetFrameTime * 1.1 ? 0x4CD964 : (value <= targetFrameTime * 2 ? 0xFFCC00 : 0xFF3B30);
			graph.graphics.beginFill(color, 0.9);
			graph.graphics.drawRect(i, GRAPH_HEIGHT - barHeight, 1, barHeight);
			graph.graphics.endFill();
		}
	}

	public function dispose():Void
	{
		removeEventListener(Event.ENTER_FRAME, onFrame);
		if (parent != null) parent.removeChild(this);
	}

	function set_showGraph(value:Bool):Bool
	{
		showGraph = value;
		if (label != null) refresh();
		return value;
	}

	static inline function round(value:Float):Float
	{
		return Math.round(value * 10) / 10;
	}
}
