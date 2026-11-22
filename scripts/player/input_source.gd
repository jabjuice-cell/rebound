class_name InputSource
extends RefCounted
## Base input source: one InputFrame per physics tick.
## HumanInputSource reads the gamepad/keyboard; ScriptedInputSource plays back recorded inputs
## (autotests now, the automated playtester later).


func sample() -> InputFrame:
	return InputFrame.new()
