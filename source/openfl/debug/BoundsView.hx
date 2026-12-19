package openfl.debug;

import openfl.display.DisplayObject;
import openfl.display.DisplayObjectContainer;
import openfl.display.Shape;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.events.MouseEvent;
import openfl.geom.Rectangle;
import openfl.text.TextField;
import openfl.text.TextFieldAutoSize;
import openfl.text.TextFormat;

enum abstract BoundsMode(Int) from Int to Int
{
	var OFF = 0;
	var HOVER = 1;
	var ALL = 2;
}

class BoundsView extends Sprite
{
	public var mode(default, set):BoundsMode = OFF;
	public var color:Int = 0x00C8FF;
	public var hoverColor:Int = 0xFF2D55;
	public var maxObjects:Int = 2000;
	public var ignore:Array<DisplayObject> = [];

	public var hovered(default, null):Null<DisplayObject> = null;

	var lines:Shape;
	var info:TextField;
	var pointerX:Float = -1;
	var pointerY:Float = -1;
	var drawn:Int = 0;

	public function new()
	{
		super();
		name = "BoundsView";
		mouseEnabled = false;
		mouseChildren = false;

		lines = new Shape();
		addChild(lines);

		info = new TextField();
		info.selectable = false;
		info.mouseEnabled = false;
		info.autoSize = TextFieldAutoSize.LEFT;
		info.background = true;
		info.backgroundColor = 0x000000;
		info.defaultTextFormat = new TextFormat("_sans", 11, 0xFFFFFF);
		info.visible = false;
		addChild(info);

		addEventListener(Event.ADDED_TO_STAGE, onAdded);
		addEventListener(Event.REMOVED_FROM_STAGE, onRemoved);
	}

	function onAdded(_:Event):Void
	{
		stage.addEventListener(MouseEvent.MOUSE_MOVE, onPointer);
		stage.addEventListener(MouseEvent.MOUSE_DOWN, onPointer);
		addEventListener(Event.ENTER_FRAME, onFrame);
	}

	function onRemoved(_:Event):Void
	{
		if (stage != null)
		{
			stage.removeEventListener(MouseEvent.MOUSE_MOVE, onPointer);
			stage.removeEventListener(MouseEvent.MOUSE_DOWN, onPointer);
		}
		removeEventListener(Event.ENTER_FRAME, onFrame);
	}

	function onPointer(event:MouseEvent):Void
	{
		pointerX = event.stageX;
		pointerY = event.stageY;
	}

	function onFrame(_:Event):Void
	{
		lines.graphics.clear();
		info.visible = false;
		hovered = null;
		if (mode == OFF || stage == null) return;

		if (mode == ALL)
		{
			drawn = 0;
			lines.graphics.lineStyle(1, color, 0.6);
			drawAll(stage);
		}

		if (pointerX >= 0)
		{
			for (object in DisplayInspector.objectsAt(stage, pointerX, pointerY))
			{
				if (isIgnored(object)) continue;
				hovered = object;
				break;
			}
		}

		if (hovered != null)
		{
			var bounds:Rectangle = hovered.getBounds(stage);
			lines.graphics.lineStyle(2, hoverColor, 1);
			lines.graphics.drawRect(bounds.x, bounds.y, bounds.width, bounds.height);

			var node = DisplayInspector.describe(hovered);
			info.text = DisplayInspector.pathOf(hovered) + '\n${node.x}, ${node.y}  ${node.width}x${node.height}  alpha ${node.alpha}  scale ${node.scaleX}x${node.scaleY}';
			info.x = Math.min(Math.max(0, pointerX + 12), stage.stageWidth - info.width);
			info.y = Math.min(Math.max(0, pointerY + 12), stage.stageHeight - info.height);
			info.visible = true;
		}
	}

	function drawAll(object:DisplayObject):Void
	{
		if (object == null || !object.visible || drawn >= maxObjects || isIgnored(object)) return;
		if (object != stage)
		{
			var bounds:Rectangle = object.getBounds(stage);
			if (bounds.width > 0 && bounds.height > 0)
			{
				lines.graphics.drawRect(bounds.x, bounds.y, bounds.width, bounds.height);
				drawn++;
			}
		}
		if (Std.isOfType(object, DisplayObjectContainer))
		{
			var container:DisplayObjectContainer = cast object;
			for (i in 0...container.numChildren)
				drawAll(container.getChildAt(i));
		}
	}

	function isIgnored(object:DisplayObject):Bool
	{
		var current:DisplayObject = object;
		while (current != null)
		{
			if (current == this || ignore.indexOf(current) != -1) return true;
			current = current.parent;
		}
		return false;
	}

	public function cycle():BoundsMode
	{
		mode = switch (mode)
		{
			case OFF: HOVER;
			case HOVER: ALL;
			default: OFF;
		}
		return mode;
	}

	function set_mode(value:BoundsMode):BoundsMode
	{
		mode = value;
		if (value == OFF && lines != null)
		{
			lines.graphics.clear();
			info.visible = false;
		}
		return value;
	}
}
