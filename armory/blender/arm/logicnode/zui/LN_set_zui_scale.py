from arm.logicnode.arm_nodes import *


class SetZuiScaleNode(ArmLogicTreeNode):
    """
    """
    bl_idname = 'LNSetZuiScaleNode'
    bl_label = 'Set Scale'
    arm_section = 'default'
    arm_version = 1

    def arm_init(self, context):
        self.add_input('ArmNodeSocketAction', 'UI')
        self.add_input('ArmFloatSocket', 'Scale', default_value=1.0)

        self.add_output('ArmNodeSocketAction', 'Out')