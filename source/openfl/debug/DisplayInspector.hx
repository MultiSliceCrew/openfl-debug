package openfl.debug;

import openfl.display.DisplayObject;
import openfl.display.DisplayObjectContainer;
import openfl.display.InteractiveObject;
import openfl.display.Stage;
import openfl.geom.Point;
import openfl.geom.Rectangle;

typedef DisplayNode =
{
	var name:String;
	var type:String;
	var x:Float;
	var y:Float;
	var width:Float;
	var height:Float;
	var scaleX:Float;
	var scaleY:Float;
	var rotation:Float;
	var alpha:Float;
	var visible:Bool;
	var blendMode:String;
	var filters:Int;
	var cached:Bool;
	var mouseEnabled:Bool;
	var children:Int;
	@:optional var nodes:Array<DisplayNode>;
}

class DisplayInspector
{
	public static var maxDepth:Int = 32;
	public static var maxNodes:Int = 5000;

	static var visited:Int = 0;

	public static function typeName(object:DisplayObject):String
	{
		var name:String = Type.getClassName(Type.getClass(object));
		if (name == null) return "DisplayObject";
		var dot:Int = name.lastIndexOf(".");
		return dot == -1 ? name : name.substr(dot + 1);
	}

	public static function describe(object:DisplayObject):DisplayNode
	{
		var bounds:Rectangle = object.stage != null ? object.getBounds(object.stage) : new Rectangle(object.x, object.y, object.width, object.height);
		var container:Null<DisplayObjectContainer> = Std.isOfType(object, DisplayObjectContainer) ? cast object : null;
		var interactive:Null<InteractiveObject> = Std.isOfType(object, InteractiveObject) ? cast object : null;
		return {
			name: object.name != null ? object.name : "",
			type: typeName(object),
			x: round(bounds.x),
			y: round(bounds.y),
			width: round(bounds.width),
			height: round(bounds.height),
			scaleX: round(object.scaleX),
			scaleY: round(object.scaleY),
			rotation: round(object.rotation),
			alpha: round(object.alpha),
			visible: object.visible,
			blendMode: Std.string(object.blendMode),
			filters: object.filters != null ? object.filters.length : 0,
			cached: object.cacheAsBitmap,
			mouseEnabled: interactive != null && interactive.mouseEnabled,
			children: container != null ? container.numChildren : 0
		};
	}

	public static function tree(root:DisplayObject, depth:Int = -1, visibleOnly:Bool = false):Null<DisplayNode>
	{
		visited = 0;
		return walk(root, depth < 0 ? maxDepth : Std.int(Math.min(depth, maxDepth)), visibleOnly);
	}

	static function walk(object:DisplayObject, depth:Int, visibleOnly:Bool):Null<DisplayNode>
	{
		if (object == null || (visibleOnly && !object.visible) || visited >= maxNodes) return null;
		visited++;
		var node:DisplayNode = describe(object);
		if (depth > 0 && Std.isOfType(object, DisplayObjectContainer))
		{
			var container:DisplayObjectContainer = cast object;
			var nodes:Array<DisplayNode> = [];
			for (i in 0...container.numChildren)
			{
				var child:Null<DisplayNode> = walk(container.getChildAt(i), depth - 1, visibleOnly);
				if (child != null) nodes.push(child);
			}
			if (nodes.length > 0) node.nodes = nodes;
		}
		return node;
	}

	public static function text(root:DisplayObject, depth:Int = -1, visibleOnly:Bool = false):String
	{
		var buffer:StringBuf = new StringBuf();
		var node:Null<DisplayNode> = tree(root, depth, visibleOnly);
		if (node != null) write(buffer, node, 0);
		return buffer.toString();
	}

	static function write(buffer:StringBuf, node:DisplayNode, indent:Int):Void
	{
		for (i in 0...indent)
			buffer.add("  ");
		buffer.add(node.type);
		if (node.name.length > 0) buffer.add(' "${node.name}"');
		buffer.add(' [${node.x}, ${node.y}, ${node.width}x${node.height}]');
		if (!node.visible) buffer.add(" hidden");
		if (node.alpha < 1) buffer.add(' alpha=${node.alpha}');
		if (node.blendMode != "normal" && node.blendMode != "NORMAL") buffer.add(' blend=${node.blendMode}');
		if (node.filters > 0) buffer.add(' filters=${node.filters}');
		if (node.cached) buffer.add(" cached");
		if (node.children > 0) buffer.add(' (${node.children})');
		buffer.add("\n");
		if (node.nodes != null) for (child in node.nodes)
			write(buffer, child, indent + 1);
	}

	public static function pathOf(object:DisplayObject):String
	{
		var parts:Array<String> = [];
		var current:DisplayObject = object;
		while (current != null && !Std.isOfType(current, Stage))
		{
			var label:String = typeName(current);
			if (current.name != null && current.name.length > 0 && !StringTools.startsWith(current.name, "instance")) label += '("${current.name}")';
			parts.unshift(label);
			current = current.parent;
		}
		parts.unshift("Stage");
		return parts.join(" > ");
	}

	public static function objectsAt(stage:Stage, x:Float, y:Float):Array<DisplayObject>
	{
		if (stage == null) return [];
		var found:Array<DisplayObject> = stage.getObjectsUnderPoint(new Point(x, y));
		found.reverse();
		return found;
	}

	public static function topAt(stage:Stage, x:Float, y:Float):Null<DisplayObject>
	{
		var found:Array<DisplayObject> = objectsAt(stage, x, y);
		return found.length > 0 ? found[0] : null;
	}

	public static function find(root:DisplayObject, query:String, limit:Int = 50):Array<DisplayObject>
	{
		var results:Array<DisplayObject> = [];
		var needle:String = query.toLowerCase();
		search(root, needle, results, limit);
		return results;
	}

	static function search(object:DisplayObject, needle:String, results:Array<DisplayObject>, limit:Int):Void
	{
		if (object == null || results.length >= limit) return;
		var name:String = object.name != null ? object.name.toLowerCase() : "";
		if (name.indexOf(needle) != -1 || typeName(object).toLowerCase().indexOf(needle) != -1) results.push(object);
		if (Std.isOfType(object, DisplayObjectContainer))
		{
			var container:DisplayObjectContainer = cast object;
			for (i in 0...container.numChildren)
				search(container.getChildAt(i), needle, results, limit);
		}
	}

	static inline function round(value:Float):Float
	{
		return Math.round(value * 100) / 100;
	}
}
