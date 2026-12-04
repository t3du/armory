
from arm.logicnode.arm_nodes import *


class WriteRenderTargetImageNode(ArmLogicTreeNode):
    """
    Write Render Target Image to PNG
    """
    bl_idname = 'LNWriteRenderTargetImageNode'
    bl_label = 'Write Render Target Image'
    arm_section = 'draw'
    arm_version = 1

    def arm_init(self, context):
        self.add_input('ArmNodeSocketAction', 'In')
        self.add_input('ArmNodeSocketObject', 'Object')
        self.add_input('ArmDynamicSocket', 'Material')
        self.add_input('ArmStringSocket', 'Node')
        self.add_input('ArmStringSocket', 'Image File')
        self.add_input('ArmIntSocket', 'sX')
        self.add_input('ArmIntSocket', 'sY')
        self.add_input('ArmIntSocket', 'sWidth')
        self.add_input('ArmIntSocket', 'sHeight')

        self.add_output('ArmNodeSocketAction', 'Out')