from arm.logicnode.arm_nodes import *


class SoundGenSetPositionNode(ArmLogicTreeNode):
    """Sets the playing channel Position. `setPosition(Position)`.

    @input In: Apply the Position.
    @input SoundGen: The generator that was played.
    @input Position

    @output Out: Activated after setPosition().
    """
    bl_idname = 'LNSoundGenSetPositionNode'
    bl_label = 'SoundGen Set Position'
    arm_section = 'gen-control'
    arm_version = 1

    def arm_init(self, context):
        self.add_input('ArmNodeSocketAction', 'In')
        self.add_input('ArmDynamicSocket', 'SoundGen')
        self.add_input('ArmFloatSocket', 'Position')

        self.add_output('ArmNodeSocketAction', 'Out')
