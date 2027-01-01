import flixel.addons.effects.FlxTrail;

<<<<<<< HEAD
var self = this;
var trail:FlxTrail;
function postCreate() {
	trail = new FlxTrail(self, null, 4, 24, 0.3, 0.069);
}

var toAdd:Bool = true;  // Using this just to make sure
function update(elapsed) {
	if(toAdd) {
		toAdd = false;
		PlayState.instance.insert(PlayState.instance.members.indexOf(self), trail);
		disableScript();
	}
=======
function gamePostCreate() {
	PlayState.instance.insert(PlayState.instance.members.indexOf(this), new FlxTrail(this, null, 4, 0.4, 0.3, 0.069));
	disableScript();
>>>>>>> v1.1.0
}