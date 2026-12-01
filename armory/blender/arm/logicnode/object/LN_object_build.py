from arm.logicnode.arm_nodes import *

class ObjectBuildNode(ArmLogicTreeNode):
    """Progressively builds a mesh object."""

    bl_idname = 'LNObjectBuildNode'
    bl_label = 'Object Build'
    arm_version = 1

    def arm_init(self, context):
        self.add_input('ArmNodeSocketAction', 'In')
        self.add_input('ArmNodeSocketObject', 'Object')
        self.add_input('ArmFloatSocket', 'Duration', default_value=1.0)
        self.add_input('ArmBoolSocket', 'Reversed')
        self.add_input('ArmBoolSocket', 'Randomize')
        self.add_input('ArmIntSocket', 'Seed')

        self.add_output('ArmNodeSocketAction', 'Out')
        self.add_output('ArmNodeSocketAction', 'Done')