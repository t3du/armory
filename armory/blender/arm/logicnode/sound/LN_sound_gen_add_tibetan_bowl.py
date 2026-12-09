from arm.logicnode.arm_nodes import *


class SoundGenAddTibetanBowlNode(ArmLogicTreeNode):
    """Appends a tibetan bowl sound.

    @input In: Append the tone.
    @input SoundGen: SoundGen from SoundGen New.
    @input Frequency: Hz. Default 440.
    @input Duration: Seconds. Default 1.

    @output Out: Activated after the tone is appended.
    @output SoundGen: Same generator, for chaining.
    """
    bl_idname = 'LNSoundGenAddTibetanBowlNode'
    bl_label = 'SoundGen Add Tibetan Bowl'
    arm_section = 'gen-add'
    arm_version = 1

    def arm_init(self, context):
        self.add_input('ArmNodeSocketAction', 'In')
        self.add_input('ArmDynamicSocket', 'SoundGen')
        self.add_input('ArmFloatSocket', 'Frequency', default_value=440.0)
        self.add_input('ArmFloatSocket', 'Duration', default_value=1.0)
        self.add_input('ArmFloatSocket', 'Brightness', default_value=0.9)
        self.add_input('ArmBoolSocket', 'Strike', default_value=True)

        self.add_output('ArmNodeSocketAction', 'Out')
        self.add_output('ArmDynamicSocket', 'SoundGen')
