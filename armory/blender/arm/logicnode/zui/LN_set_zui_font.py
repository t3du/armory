from arm.logicnode.arm_nodes import *


class SetZuiFontNode(ArmLogicTreeNode):
    """
    """
    bl_idname = 'LNSetZuiFontNode'
    bl_label = 'Set Font'
    arm_section = 'default'
    arm_version = 1

    def arm_init(self, context):
        self.add_input('ArmNodeSocketAction', 'In')
        self.add_input('ArmDynamicSocket', 'UI')
        self.add_input('ArmStringSocket', 'Font', default_value='font_default.ttf')
        self.add_input('ArmIntSocket', 'Font Size')

        self.add_output('ArmNodeSocketAction', 'Out')