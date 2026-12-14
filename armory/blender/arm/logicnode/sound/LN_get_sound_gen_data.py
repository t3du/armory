from arm.logicnode.arm_nodes import *

class GetSoundGenDataNode(ArmLogicTreeNode):
    """Gets the data of the given SoundGen."""
    bl_idname = 'LNGetSoundGenDataNode'
    bl_label = 'Get SoundGen Data'
    arm_section = 'gen-get'
    arm_version = 1

    def arm_init(self, context):
        self.add_input('ArmDynamicSocket', 'SoundGen')

        self.add_output('ArmFloatSocket', 'Volume')
        self.add_output('ArmIntSocket', 'Length')
        self.add_output('ArmFloatSocket', 'Position')