# cython: embedsignature=True
'''
Systems that move physics entities.

CymunkTouchSystem lets the user drag them with a finger. SteeringSystem drives
them to a target. SteeringAISystem chooses that target, so that they follow
another entity.

What is inside:

- **CymunkTouchComponent**: The CymunkTouchComponent keeps track of a
  PivotJoint and a Body that has not been added to the cymunk Space in order to
  control physics objects actually added to the world.
- **CymunkTouchSystem**: The CymunkTouchSystem provides a way to interact with
  the entities in a CymunkPhysics GameSystem, either through touches or mouse
  clicks.
- **SteeringComponent**: The component associated with SteeringSystem.
- **SteeringSystem**: Drives entities to a target.
- **SteeringAIComponent**: The component associated with SteeringAISystem.
- **SteeringAISystem**: Lets entities follow another entity.
'''

from cymunk.cymunk cimport (
    GearJoint, PivotJoint, Vec2d, cpVect, cpv,
    cpFloat, cpBool, cpvunrotate, cpvrotate, cpvdot, cpvsub, cpvnear,
    cpBody, cpvmult, cpvlerp, Space, cpvforangle, cpvadd, cpvlength,
    cpvnormalize, cpBodyIsSleeping, cpvcross, cpvperp, cpvneg, cpBB,
    Shape, Circle, Poly, Segment,
    )
from kivy.properties import (
    ListProperty, NumericProperty, BooleanProperty,
    StringProperty, ObjectProperty
    )
from kivent_cymunk.physics cimport (
    PhysicsComponent, PhysicsStruct, CymunkPhysics
    )
from kivent_core.systems.staticmemgamesystem cimport (
    StaticMemGameSystem, MemComponent
    )
from kivent_core.memory_handlers.block cimport MemoryBlock
from kivent_core.memory_handlers.zone cimport MemoryZone
from kivent_core.memory_handlers.indexing cimport IndexedMemoryZone
from kivent_core.systems.position_systems cimport (PositionComponent2D,
    PositionStruct2D)
from kivent_core.systems.rotate_systems cimport RotateComponent2D
cimport cython
from kivent_core.entity cimport Entity
from kivy.factory import Factory
from libc.math cimport atan2, fabs, pow as cpow
from math import radians
from random import uniform
from kivent_core.managers.system_manager cimport SystemManager


cdef class CymunkTouchComponent(MemComponent):
    '''
    The CymunkTouchComponent keeps track of a PivotJoint and a Body that has
    not been added to the cymunk Space in order to control physics objects
    actually added to the world. The PivotJoint is bound to the **touch_body**
    of this component and the Body of the touched Entity.
    '''

    def __cinit__(self, MemoryBlock memory_block, unsigned int index,
            unsigned int offset):
        self._touch_body = None
        self._pivot = None

    @property
    def entity_id(self):
        '''
        unsigned int: The entity_id this component is currently associated
        with. Will be <unsigned int>-1 if the component is unattached.
        '''
        cdef CymunkTouchStruct* data = <CymunkTouchStruct*>self.pointer
        return data.entity_id

    @property
    def max_force(self):
        '''float: Maximum force the joint can exert on the attached body.'''
        return self._pivot.max_force

    @max_force.setter
    def max_force(self, float force):
        self._pivot.max_force = force

    @property
    def error_bias(self):
        '''float: The rate at which the joint is corrected.'''
        return self._pivot.error_bias

    @error_bias.setter
    def error_bias(self, float error_bias):
        self._pivot.error_bias = error_bias

    @property
    def touch_body(self):
        '''
        Body: This is a rogue body (unattached to the space) that influences
        another Body through a cymunk.constraint interaction.
        '''
        return self._touch_body

    @touch_body.setter
    def touch_body(self, Body body):
        self._touch_body = body

    @property
    def pivot(self):
        '''
        PivotJoint: The constraint that acts on this body and the one it is
        attached to.
        '''
        return self._pivot

    @pivot.setter
    def pivot(self, PivotJoint pivot):
        self._pivot = pivot

cdef class CymunkTouchSystem(StaticMemGameSystem):
    '''
    Processing Depends On: PositionSystem2D, CymunkTouchSystem

    The CymunkTouchSystem provides a way to interact with the entities in a
    CymunkPhysics GameSystem, either through touches or mouse clicks. Touched
    entities will be 'dragged'. This system will generate new entities when
    receiving an on_touch_down event that collides with an entity in the
    space of the CymunkPhysics GameSystem with system_id: **physics_system**.

    The entities will be generated in zone **zone_to_use** so make sure to set
    this up appropriately. This zone should not need more than 100 entities
    unless you are planning on receiving very many simultaneous touches.

    This system will be dependent on its own component and a
    PositionComponent2D (default system_id: 'position') for processing.
    '''
    system_id = StringProperty('cymunk_touch')
    '''
    Name of this system. It is used in GameWorld.init_gameworld, as the key in
    GameWorld.init_entity, and as the attribute of the entity that returns the
    component.
    '''

    physics_system = StringProperty('cymunk_physics')
    '''
    Name (system_id) of the physics system to use with this system. Defaults to
    'cymunk_physics'.
    '''

    updateable = BooleanProperty(True)
    '''If True, the GameWorld calls update for this system.'''

    touch_radius = NumericProperty(20.)
    '''
    Size of the touch query to see which entities we are touching. Defaults to
    20.
    '''

    max_force = NumericProperty(2500000.)
    '''
    Maximum force the PivotJoint will be able to exert. Defaults to 2500000.
    '''

    max_bias = NumericProperty(10000.)
    '''
    The rate at which the joints for touch entities will be corrected. Defaults
    to 10000.
    '''

    ignore_groups = ListProperty([])
    '''
    List of collision_type (int) to ignore when performing the collision query
    in on_touch_down. Defaults to [].
    '''

    processor = BooleanProperty(True)
    '''
    If True, this system processes components of several systems together,
    which are listed in system_names.
    '''

    type_size = NumericProperty(sizeof(CymunkTouchStruct))
    '''Size in bytes of the C struct that holds the data of one component.'''

    component_type = ObjectProperty(CymunkTouchComponent)
    '''Class of the Python objects that wrap the components.'''

    zone_to_use = StringProperty('touch')
    '''Name of the zone to create entities in. Defaults to 'touch'.'''

    system_names = ListProperty(['cymunk_touch','position'])
    '''
    List of the system_id of every system whose components are used in update.
    The order has to be kept: the first is this system itself.
    '''


    def init_component(self, unsigned int component_index,
        unsigned int entity_id, str zone, dict args):
        '''
        The entities for this system are typically generated by its
        on_touch_down event. However, if you do need to create a component
        the args dict looks like:

        You will also definitely want to look over how this GameSystem
        manipulates its components in the on_touch_down, on_touch_move,
        and on_touch_up event handling.

        Args:

            component_index (unsigned int): Index of the component to be
            initialized.

            entity_id (usigned int): Identity of the entity we will be
            adding this component to.

            zone (str): Name of the zone this entities memory will use.

            args (dict): Contains the arguments for creating the PivotJoint.
            Described below.

        Args dict looks like:

        .. code-block:: python

            args = {
                'touch_pos': (float, float),
                #Tuple of the position this touch is occuring at

                'touched_ent': (unsigned int),
                #The id of the entity that was touched.

                'max_bias': float,
                #The error correction rate for this connection

                'max_force': float,
                #The maximum amount of force this joint can generate.
                }

        '''
        cdef MemoryZone memory_zone = self.imz_components.memory_zone
        cdef CymunkTouchComponent py_component = self.components[
            component_index]
        cdef CymunkTouchStruct* component = <CymunkTouchStruct*>(
            memory_zone.get_pointer(component_index))
        component.entity_id = entity_id
        gameworld = self.gameworld
        cdef SystemManager system_manager = gameworld.system_manager
        cdef str physics_id = self.physics_system
        cdef object physics_system = system_manager[physics_id]
        cdef Body touch_body = Body(None, None)
        cdef IndexedMemoryZone entities = gameworld.entities
        cdef tuple touch_pos = args['touch_pos']
        cdef unsigned int touched_ent = args['touched_ent']
        touched_entity = entities[touched_ent]
        cdef PhysicsComponent physics_data = getattr(
            touched_entity, physics_id)
        cdef Body body = physics_data.body
        cdef cpVect body_local = body.world_to_local(touch_pos)
        cdef tuple body_pos = (body_local.x, body_local.y)
        cdef PivotJoint pivot = PivotJoint(touch_body, body, (0., 0.),
            body_pos)
        touch_body._body.p = cpv(touch_pos[0], touch_pos[1])
        pivot.max_bias = args['max_bias']
        pivot.error_bias = cpow(1.0 - 0.15, 60.0)
        pivot.max_force = args['max_force']
        cdef Space space = physics_system.space
        py_component._touch_body = touch_body
        py_component._pivot = pivot
        space.add(pivot)
        component.touch_body = touch_body._body
        component.pivot = pivot._pivotjoint
        return self.entity_components.add_entity(entity_id, zone)

    def clear_component(self, unsigned int component_index):
        '''
        Clears the component at **component_index**. We must set the
        pointers in the C struct to empty and the references in the
        CymunkTouchComponent to None.

        Args:

            component_index (unsigned int): Component to remove.

        '''
        cdef MemoryZone memory_zone = self.imz_components.memory_zone
        cdef CymunkTouchStruct* pointer = <CymunkTouchStruct*>(
            memory_zone.get_pointer(component_index))
        pointer.entity_id = -1
        pointer.touch_body = NULL
        pointer.pivot = NULL
        cdef CymunkTouchComponent py_component = self.components[
            component_index]
        py_component._pivot = None
        py_component._touch_body = None

    def remove_component(self, unsigned int component_index):
        '''
        Before we clear the component we perform some cleanup on the
        physics objects, removing the _pivot PivotJoint from our Space. We
        also remove our entity from the **entity_components** aggregator at
        this time.

        Args:

            component_index (unsigned int): Component to remove.

        '''
        cdef CymunkTouchComponent component = self.components[component_index]
        self.entity_components.remove_entity(component.entity_id)
        gameworld = self.gameworld
        cdef str physics_id = self.physics_system
        cdef SystemManager system_manager = gameworld.system_manager
        physics_system = system_manager[physics_id]
        cdef Space space = physics_system.space
        space.remove(component._pivot)
        super().remove_component(component_index)

    def on_touch_down(self, touch):
        '''
        The touch down handling for the CymunkTouchSystem queries the
        CymunkPhysics GameSystem with system_id: **physics_system** to see
        if any touches occur withtin a square of x +- **touch_radius**, y +-
        **touch_radius**.

        If we do collide with an entity, we will take the first one that can
        move and bind a new rogue body (unattached from the physics Space)
        together with the touched entity's physics Body by creating a
        PivotJoint. The new entity representing the PivotJoint will be created
        in zone: **zone_to_use**. Entities with a mass of 0, such as a floor,
        can't be dragged.

        '''
        cdef object gameworld = self.gameworld
        cdef SystemManager system_manager = gameworld.system_manager
        cdef object physics_system = system_manager[self.physics_system]
        cdef float tx = touch.x
        cdef float ty = touch.y
        cdef str system_id = self.system_id
        cdef float max_force = self.max_force
        cdef float max_bias = self.max_bias
        cdef float radius = self.touch_radius
        cdef list touch_box = [tx-radius, ty-radius, tx+radius, ty+radius]
        cdef list touched_ids = physics_system.query_bb(touch_box,
            ignore_groups=self.ignore_groups)
        cdef str physics_id = self.physics_system
        cdef PhysicsComponent physics_data
        for entity_id in touched_ids:
            # A floor or a wall can't be dragged. A joint between two bodies
            # that nothing can move makes their velocity nan, and then
            # everything falls through them.
            physics_data = getattr(gameworld.entities[entity_id], physics_id)
            if physics_data._body._body.m_inv == 0:
                continue
            creation_dict = {system_id:
                {'touched_ent': entity_id, 'touch_pos': (tx, ty),
                'max_force': max_force, 'max_bias':max_bias},
                'position': (tx, ty)}
            touch_ent = gameworld.init_entity(creation_dict, ['position',
                system_id], zone=self.zone_to_use)
            touch.ud['ent_id'] = touch_ent
            touch.ud['touched_ent_id'] = entity_id
            return True
        return False

    def on_touch_move(self, touch):
        '''
        The touch move handling keeps track of the touch entity generated in
        on_touch_down, updating its position to the new position of the touch.
        '''

        cdef object gameworld
        cdef SystemManager system_manager
        cdef object gameview
        cdef IndexedMemoryZone entities
        cdef tuple camera_pos
        cdef tuple touch_pos = (touch.x, touch.y)
        cdef float camera_scale
        cdef tuple converted_pos
        cdef unsigned int entity_id
        cdef object entity
        cdef PositionComponent2D pos_comp
        if 'ent_id' in touch.ud:
            gameworld = self.gameworld
            system_manager = gameworld.system_manager
            entities = gameworld.entities
            entity_id = touch.ud['ent_id']
            entity = entities[entity_id]
            pos_comp = entity.position
            pos_comp.pos = touch_pos

    def on_touch_up(self, touch):
        '''
        On touch up, if we have previously set the ud['ent_id'] in
        on_touch_down we will remove this entity from the GameWorld as the
        touch is now over.
        '''
        if 'ent_id' in touch.ud:
            self.gameworld.remove_entity(touch.ud['ent_id'])

    def update(self, float dt):
        '''
        Moves the body of every touch towards the position of the touch.

        Args:
            dt (float): Time since the last update in seconds.
        '''
        gameworld = self.gameworld
        cdef CymunkTouchStruct* system_component
        cdef PositionStruct2D* pos_comp
        cdef cpBody* body
        cdef cpVect p_position
        cdef cpVect body_pos
        cdef cpVect new_vel
        cdef cpVect new_point
        cdef void** component_data = <void**>(
            self.entity_components.memory_block.data)
        cdef unsigned int component_count = self.entity_components.count
        cdef unsigned int count = self.entity_components.memory_block.count
        cdef unsigned int i, real_index

        for i in range(count):
            real_index = i*component_count
            if component_data[real_index] == NULL:
                continue
            pos_comp = <PositionStruct2D*>component_data[real_index+1]
            system_component = <CymunkTouchStruct*>component_data[real_index]
            body = system_component.touch_body
            body_pos = body.p
            new_point = cpvlerp(body_pos, cpv(pos_comp.x, pos_comp.y), .25)
            new_vel = cpvmult(cpvsub(new_point, body_pos),  60.)
            body.v = new_vel
            body.p = new_point
            # The touched body can fall asleep while the finger holds still,
            # and moving the other end of the joint doesn't wake it up.
            if (cpBodyIsSleeping(system_component.pivot.constraint.b)
                    and not cpvnear(
                        body_pos, cpv(pos_comp.x, pos_comp.y), .01)):
                entity = gameworld.entities[system_component.entity_id]
                getattr(entity, self.system_id).pivot.activate_bodies()


cdef class SteeringComponent:
    '''
    The component associated with SteeringSystem. Holds the target of an entity
    and how it moves there.
    '''

    def __cinit__(self, MemoryBlock memory_block, unsigned int index,
            unsigned int offset):
        self._pivot = None
        self._steering_body = None
        self._gear = None

    @property
    def entity_id(self):
        '''
        unsigned int: The entity this component belongs to, or <unsigned int>-1
        if it is not in use.
        '''
        cdef SteeringStruct* data = <SteeringStruct*>self.pointer
        return data.entity_id

    @property
    def steering_body(self):
        '''
        Body: Body without a shape that is moved by the system. The body of the
        entity is pulled along by the joints.
        '''
        return self._steering_body

    @steering_body.setter
    def steering_body(self, Body body):
        self._steering_body = body

    @property
    def pivot(self):
        '''
        PivotJoint: The joint that makes the entity move with the
        steering_body.
        '''
        return self._pivot

    @pivot.setter
    def pivot(self, PivotJoint pivot):
        self._pivot = pivot

    @property
    def gear(self):
        '''
        GearJoint: The joint that makes the entity turn with the steering_body.
        '''
        return self._gear

    @gear.setter
    def gear(self, GearJoint gear):
        self._gear = gear

    @property
    def target(self):
        '''
        tuple: Position (x, y) the entity will go to. **active** has to be
        True.
        '''
        cdef SteeringStruct* data = <SteeringStruct*>self.pointer
        return (data.target[0], data.target[1])

    @target.setter
    def target(self, tuple target):
        cdef SteeringStruct* data = <SteeringStruct*>self.pointer
        data.target[0] = target[0]
        data.target[1] = target[1]

    @property
    def turn_speed(self):
        '''float: Highest speed of turning, the max_bias of **gear**.'''
        return self._gear.max_bias

    @turn_speed.setter
    def turn_speed(self, float turn_speed):
        self._gear.max_bias = turn_speed

    @property
    def active(self):
        '''
        bool: If True, the entity is on its way. It becomes False on arrival.
        '''
        cdef SteeringStruct* data = <SteeringStruct*>self.pointer
        return data.active

    @active.setter
    def active(self, bool new):
        cdef SteeringStruct* data = <SteeringStruct*>self.pointer
        data.active = new

    @property
    def speed(self):
        '''float: Speed of the movement.'''
        cdef SteeringStruct* data = <SteeringStruct*>self.pointer
        return data.speed

    @speed.setter
    def speed(self, float speed):
        cdef SteeringStruct* data = <SteeringStruct*>self.pointer
        data.speed = speed

    @property
    def stability(self):
        '''float: Highest force used for turning, the max_force of **gear**.'''
        return self._gear.max_force

    @stability.setter
    def stability(self, float stability):
        self._gear.max_force = stability

    @property
    def max_force(self):
        '''float: Highest force used for moving, the max_force of **pivot**.'''
        return self._pivot.max_force

    @max_force.setter
    def max_force(self, float force):
        self._pivot.max_force = force

    @property
    def do_movement(self):
        '''bool: If False, the entity turns to the target but doesn't move.'''
        cdef SteeringStruct* data = <SteeringStruct*>self.pointer
        return data.do_movement

    @do_movement.setter
    def do_movement(self, bool new):
        cdef SteeringStruct* data = <SteeringStruct*>self.pointer
        data.do_movement = new


cdef class SteeringSystem(StaticMemGameSystem):
    '''
    Processing Depends On: SteeringSystem, CymunkPhysics

    Drives entities to a target. An entity turns first, and moves when the
    target is roughly in front of it. It stops when it is closer than the
    arrived_radius.
    '''

    physics_system = StringProperty('cymunk_physics')
    '''
    The system_id of the CymunkPhysics system. Note that it is the name, not
    the system.
    '''

    system_id = StringProperty('steering')
    '''
    Name of this system. It is used in GameWorld.init_gameworld, as the key in
    GameWorld.init_entity, and as the attribute of the entity that returns the
    component.
    '''

    updateable = BooleanProperty(True)
    '''If True, the GameWorld calls update for this system.'''

    system_names = ListProperty(['steering','cymunk_physics'])
    '''
    List of the system_id of every system whose components are used in update.
    The order has to be kept: the first is this system itself.
    '''

    processor = BooleanProperty(True)
    '''
    If True, this system processes components of several systems together,
    which are listed in system_names.
    '''

    type_size = NumericProperty(sizeof(SteeringStruct))
    '''Size in bytes of the C struct that holds the data of one component.'''

    component_type = ObjectProperty(SteeringComponent)
    '''Class of the Python objects that wrap the components.'''

    def init_component(self, unsigned int component_index, 
        unsigned int entity_id, str zone, dict args):
        '''
        The entity needs a component in the physics system before this one is
        created.

        Args:
            args (dict): All keys are optional:

            'target' (tuple): Where to go. Defaults to (0., 0.).

            'speed' (float): Defaults to 250.

            'arrived_radius' (float): Distance at which the entity has
            arrived. Defaults to 50.

            'do_movement' (bool): Defaults to True.

            'turn_speed' (float): Defaults to 90.

            'stability' (float): Defaults to 360.

            'max_force' (float): Defaults to 1000.

            'gear_error_bias', 'pivot_max_bias', 'pivot_error_Bias'
            (float): Settings of the joints. Default to 0.
        '''

        cdef MemoryZone memory_zone = self.imz_components.memory_zone
        cdef SteeringComponent py_component = self.components[
            component_index]
        cdef SteeringStruct* component = <SteeringStruct*>(
            memory_zone.get_pointer(component_index))
        component.entity_id = entity_id
        gameworld = self.gameworld
        cdef SystemManager system_manager = gameworld.system_manager
        cdef str physics_id = self.physics_system
        cdef CymunkPhysics physics_system = system_manager[physics_id]
        cdef Body steering_body = Body(None, None)
        cdef IndexedMemoryZone entities = gameworld.entities
        cdef Entity entity = gameworld.entities[entity_id]
        cdef PhysicsComponent physics_data = getattr(entity, physics_id)
        cdef Body body = physics_data.body
        cdef PivotJoint pivot = PivotJoint(steering_body, body, (0, 0), (0, 0))
        cdef GearJoint gear = GearJoint(steering_body, body, 0.0, 1.0)
        gear.error_bias = args.get('gear_error_bias', 0.0)
        pivot.max_bias = args.get('pivot_max_bias', 0.0)
        pivot.error_bias = args.get('pivot_error_Bias', 0.0)
        gear.max_bias = args.get('turn_speed', 90.0)
        gear.max_force = args.get('stability', 360.0)
        pivot.max_force = args.get('max_force', 1000.0)
        cdef Space space = physics_system.space
        # Something that nothing can move, such as a wall, gets no joints. They
        # would make its velocity nan, and everything would fall through it.
        py_component._has_joints = body._body.m_inv != 0
        if py_component._has_joints:
            space.add(pivot)
            space.add(gear)
        component.gear = gear._gearjoint
        component.pivot = pivot._pivotjoint
        component.steering_body = steering_body._body
        component.do_movement = args.get('do_movement', 1)
        target = args.get('target', (0., 0.))
        component.target[0] = target[0]
        component.target[1] = target[1]
        component.speed = args.get('speed', 250.)
        component.arrived_radius = args.get('arrived_radius', 50.)
        py_component._steering_body = steering_body
        py_component._pivot = pivot
        py_component._gear = gear
        return self.entity_components.add_entity(entity_id, zone)

    def clear_component(self, unsigned int component_index):
        '''
        Clears the component at **component_index**. We must set the 
        pointers in the C struct to empty and the references in the 
        CymunkTouchComponent to None.

        Args:

            component_index (unsigned int): Component to remove.

        '''
        cdef MemoryZone memory_zone = self.imz_components.memory_zone
        cdef SteeringStruct* pointer = <SteeringStruct*>(
            memory_zone.get_pointer(component_index))
        cdef SteeringComponent py_component = self.components[
            component_index]
        pointer.entity_id = -1
        pointer.steering_body = NULL
        pointer.pivot = NULL
        pointer.gear = NULL
        pointer.target[0] = 0.
        pointer.target[1] = 0.
        pointer.do_movement = 0
        py_component._pivot = None
        py_component._steering_body = None
        py_component._gear = None

    def remove_component(self, unsigned int component_index):
        '''
        Removes the joints from the physics space before the component is
        cleared and its slot is made available again.

        Args:
            component_index (unsigned int): Index of the component to be
            removed.
        '''
        gameworld = self.gameworld
        cdef SteeringComponent py_component = self.components[
            component_index]
        cdef str physics_id = self.physics_system
        cdef CymunkPhysics physics_system = gameworld.system_manager[physics_id]
        cdef Space space = physics_system.space
        if py_component._has_joints:
            space.remove(py_component._pivot)
            space.remove(py_component._gear)
        self.entity_components.remove_entity(py_component.entity_id)
        super().remove_component(component_index)
        
    def update(self, dt):
        '''
        Sets the angle and velocity of every steering_body so that it leads to
        the target.

        Args:
            dt (float): Time since the last update in seconds.
        '''
        gameworld = self.gameworld
        cdef SteeringStruct* steering_component 
        cdef PhysicsStruct* physics_component
        cdef cpBody *body, *steering_body
        cdef void** component_data = <void**>(
            self.entity_components.memory_block.data)
        cdef unsigned int component_count = self.entity_components.count
        cdef unsigned int count = self.entity_components.memory_block.count
        cdef unsigned int i, real_index
        cdef cpVect target, body_pos, move_delta, v1, unrot, velocity_rot
        cdef float turn
        for i in range(count):
            real_index = i*component_count
            if component_data[real_index] == NULL:
                continue
            steering_component = <SteeringStruct*>component_data[real_index]
            physics_component = <PhysicsStruct*>component_data[real_index+1]
            if steering_component.active:
                body = physics_component.body
                steering_body = steering_component.steering_body

                target = cpv(
                    steering_component.target[0], steering_component.target[1]
                    )
                body_pos = body.p
                move_delta = cpvsub(target, body_pos)
                v1 = body.rot
                unrot = cpvunrotate(v1, move_delta)
                turn = atan2(unrot.y, unrot.x)
                steering_body.a = body.a - turn
                # Moving the steering_body doesn't wake up a sleeping body.
                if cpBodyIsSleeping(body) and (
                        fabs(turn) > .01 or steering_component.do_movement
                        and not cpvnear(target, body_pos,
                                        steering_component.arrived_radius)):
                    entity = gameworld.entities[steering_component.entity_id]
                    getattr(entity, self.physics_system).body.activate()
                if not steering_component.do_movement:
                    steering_body.v = cpv(0., 0.)
                    continue
                if cpvnear(target, body_pos, steering_component.arrived_radius):
                    velocity_rot = cpv(0., 0.)
                    steering_component.active = False
                elif (turn <= -1.3 or turn >= 1.3):
                    velocity_rot = cpv(0., 0.)
                else:
                    velocity_rot = cpvrotate(
                        v1, cpv(steering_component.speed, 0.0)
                        )  
                steering_body.v = velocity_rot


cdef class SteeringAIComponent: 
    '''
    The component associated with SteeringAISystem. Holds which entity to
    follow, and at which distance and angle.
    '''

    @property
    def entity_id(self):
        '''
        unsigned int: The entity this component belongs to, or <unsigned int>-1
        if it is not in use.
        '''
        cdef SteeringAIStruct* data = <SteeringAIStruct*>self.pointer
        return data.entity_id

    @property
    def target_id(self):
        '''
        unsigned int: The entity to follow. <unsigned int>-1 means none, and
        it is set to that when the target was removed.
        '''
        cdef SteeringAIStruct* data = <SteeringAIStruct*>self.pointer
        return data.target_id

    @target_id.setter
    def target_id(self, value):
        cdef SteeringAIStruct* data = <SteeringAIStruct*>self.pointer
        (<SteeringAISystem>data.system).set_target(data, value)

    @property
    def desired_angle(self):
        '''
        float: Side of the target to go to, in radians and relative to its
        angle.
        '''
        cdef SteeringAIStruct* data = <SteeringAIStruct*>self.pointer
        return data.desired_angle

    @desired_angle.setter
    def desired_angle(self, float value):
        cdef SteeringAIStruct* data = <SteeringAIStruct*>self.pointer
        data.desired_angle = value

    @property
    def desired_distance(self):
        '''float: Distance to keep from the target.'''
        cdef SteeringAIStruct* data = <SteeringAIStruct*>self.pointer
        return data.desired_distance

    @desired_distance.setter
    def desired_distance(self, float value):
        cdef SteeringAIStruct* data = <SteeringAIStruct*>self.pointer
        data.desired_distance = value

    @property
    def angle_variance(self):
        '''
        float: How far **desired_angle** can be from **base_angle**, in
        radians.
        '''
        cdef SteeringAIStruct* data = <SteeringAIStruct*>self.pointer
        return data.angle_variance

    @angle_variance.setter
    def angle_variance(self, float value):
        cdef SteeringAIStruct* data = <SteeringAIStruct*>self.pointer
        data.angle_variance = value

    @property
    def distance_variance(self):
        '''
        float: How far **desired_distance** can be from **base_distance**. The
        entity also stops moving when its distance differs less than this from
        desired_distance.
        '''
        cdef SteeringAIStruct* data = <SteeringAIStruct*>self.pointer
        return data.distance_variance

    @distance_variance.setter
    def distance_variance(self, float value):
        cdef SteeringAIStruct* data = <SteeringAIStruct*>self.pointer
        data.distance_variance = value

    @property
    def base_distance(self):
        '''
        float: Center of the range that **desired_distance** is picked from.
        '''
        cdef SteeringAIStruct* data = <SteeringAIStruct*>self.pointer
        return data.base_distance

    @base_distance.setter
    def base_distance(self, float value):
        cdef SteeringAIStruct* data = <SteeringAIStruct*>self.pointer
        data.base_distance = value

    @property
    def base_angle(self):
        '''
        float: Center of the range that **desired_angle** is picked from, in
        radians.
        '''
        cdef SteeringAIStruct* data = <SteeringAIStruct*>self.pointer
        return data.base_angle

    @base_angle.setter
    def base_angle(self, float value):
        cdef SteeringAIStruct* data = <SteeringAIStruct*>self.pointer
        data.base_angle = value

    @property
    def current_time(self):
        '''
        float: Time in seconds since the last angle and distance were picked.
        '''
        cdef SteeringAIStruct* data = <SteeringAIStruct*>self.pointer
        return data.current_time

    @current_time.setter
    def current_time(self, float value):
        cdef SteeringAIStruct* data = <SteeringAIStruct*>self.pointer
        data.current_time = value

    @property
    def recalculate_time(self):
        '''
        float: Time in seconds after which a new angle and distance are picked.
        '''
        cdef SteeringAIStruct* data = <SteeringAIStruct*>self.pointer
        return data.recalculate_time

    @recalculate_time.setter
    def recalculate_time(self, float value):
        cdef SteeringAIStruct* data = <SteeringAIStruct*>self.pointer
        data.recalculate_time = value

    @property
    def query_radius(self):
        '''
        float: Distance in which obstacles are looked for, from the middle of
        the entity. It has to be larger than the entity itself.
        '''
        cdef SteeringAIStruct* data = <SteeringAIStruct*>self.pointer
        return data.query_radius

    @query_radius.setter
    def query_radius(self, float value):
        cdef SteeringAIStruct* data = <SteeringAIStruct*>self.pointer
        data.query_radius = value


cdef cpVect nearest_on_line(cpVect a, cpVect b, cpVect point) noexcept:
    '''Returns the place between a and b that is nearest to the point.'''
    cdef cpVect line = cpvsub(b, a)
    cdef cpFloat length = cpvdot(line, line)
    if length == 0:
        return a
    return cpvadd(a, cpvmult(
        line, max(0., min(1., cpvdot(cpvsub(point, a), line) / length))))


cdef cpVect nearest_on_shape(Shape shape, cpVect point) noexcept:
    '''
    Returns the place on a shape that is nearest to the point. This is the
    point itself if it is inside.
    '''
    cdef cpBody* body = shape._body._body
    cdef cpVect a, b, found, best = point
    cdef cpFloat distance, radius = 0, best_distance = -1
    cdef bint left = False, right = False
    cdef Poly poly
    cdef int i
    if isinstance(shape, Poly):
        poly = <Poly>shape
        a = cpvadd(poly._vertices[poly._vertices_count - 1], poly._offset)
        a = cpvadd(body.p, cpvrotate(a, body.rot))
        for i in range(poly._vertices_count):
            b = cpvadd(poly._vertices[i], poly._offset)
            b = cpvadd(body.p, cpvrotate(b, body.rot))
            if cpvcross(cpvsub(b, a), cpvsub(point, a)) > 0:
                left = True
            else:
                right = True
            found = nearest_on_line(a, b, point)
            distance = cpvlength(cpvsub(point, found))
            if best_distance < 0 or distance < best_distance:
                best, best_distance = found, distance
            a = b
        # Inside, all sides are on the same side of the point
        return best if left and right else point
    if isinstance(shape, Circle):
        radius = (<Circle>shape).radius
        best = cpvadd(body.p, cpvrotate((<Circle>shape).offset, body.rot))
    elif isinstance(shape, Segment):
        radius = (<Segment>shape)._segment_shape.r
        best = nearest_on_line((<Segment>shape)._segment_shape.ta,
                               (<Segment>shape)._segment_shape.tb, point)
    distance = cpvlength(cpvsub(point, best))
    if distance <= radius:
        return point
    return cpvadd(best, cpvmult(cpvsub(point, best), radius / distance))


cdef class SteeringAISystem(StaticMemGameSystem):
    '''
    Processing Depends On: SteeringAISystem, SteeringSystem, CymunkPhysics

    Lets entities follow another entity. It picks a random place near the
    target from time to time, and sets it as the target of the
    SteeringComponent. If something is in the way, it steers around it. It only
    knows what is near, so it doesn't find its way out of a dead end.
    '''

    system_id = StringProperty("steering_ai")
    '''
    Name of this system. It is used in GameWorld.init_gameworld, as the key in
    GameWorld.init_entity, and as the attribute of the entity that returns the
    component.
    '''

    updateable = BooleanProperty(True)
    '''If True, the GameWorld calls update for this system.'''

    system_names = ListProperty(['steering_ai', 'steering', 'cymunk_physics'])
    '''
    List of the system_id of every system whose components are used in update.
    The order has to be kept: the first is this system itself.
    '''

    processor = BooleanProperty(True)
    '''
    If True, this system processes components of several systems together,
    which are listed in system_names.
    '''

    type_size = NumericProperty(sizeof(SteeringAIStruct))
    '''Size in bytes of the C struct that holds the data of one component.'''

    component_type = ObjectProperty(SteeringAIComponent)
    '''Class of the Python objects that wrap the components.'''

    physics_system = ObjectProperty(None)
    '''
    The CymunkPhysics system, which is used to find obstacles. It has to be the
    system itself, not a proxy such as an id in a kv file.
    '''

    def init_component(self, unsigned int component_index, 
                       unsigned int entity_id, str zone, dict args):
        '''
        The entity needs components in the physics and the steering system as
        well.

        Args:
            args (dict): Has to contain 'target' (unsigned int), the
            entity_id to follow. The other keys are optional:

            'desired_angle' (float): Defaults to radians(180).

            'desired_distance' (float): Defaults to 250.

            'angle_variance' (float): Defaults to radians(45).

            'distance_variance' (float): Defaults to 75.

            'base_distance' (float): Defaults to 250.

            'base_angle' (float): Defaults to 0.

            'query_radius' (float): Defaults to 150.

            'recalculate_time' (float): Defaults to 30.
        '''
        cdef MemoryZone memory_zone = self.imz_components.memory_zone
        cdef SteeringAIStruct* component = <SteeringAIStruct*>(
            memory_zone.get_pointer(component_index))
        component.entity_id = entity_id
        component.system = <void*>self
        self.set_target(component, args.get('target'))
        component.desired_angle = args.get('desired_angle', radians(180.))
        component.desired_distance = args.get('desired_distance', 250.)
        component.angle_variance = args.get('angle_variance', radians(45.))
        component.distance_variance = args.get('distance_variance', 75.)
        component.base_distance = args.get('base_distance', 250.)
        component.base_angle = args.get('base_angle', radians(0.))
        component.current_time = 0.
        component.query_radius = args.get('query_radius', 150.)
        component.recalculate_time = args.get('recalculate_time', 30.)
        return self.entity_components.add_entity(entity_id, zone)

    cdef void set_target(self, SteeringAIStruct* component,
                         object target_id) except *:
        '''
        Sets the target, and remembers which entity has this entity_id now. It
        can belong to another one after the target was removed.

        Args:
            component (SteeringAIStruct*): The component that gets the target.

            target_id (unsigned int): The entity to follow. None and -1 both
            mean that there is no target.
        '''
        cdef Entity target
        if target_id is None or target_id == -1:
            component.target_id = <unsigned int>-1
        else:
            target = self.gameworld.entities[target_id]
            component.target_id = target_id
            component.target_times_used = target._times_used

    cdef cpVect steer_around(self, list obstacles, PhysicsComponent physics,
                             SteeringAIStruct* entity_ai, cpVect goal) except *:
        '''
        Returns where to go now, to get to the goal without bumping into the
        obstacles. This is the goal itself if nothing is in the way. Close and
        heavy ones count more. Sensors, the entity itself and the one that it
        follows are no obstacles.

        Args:
            obstacles (list): entity_id of everything nearby.

            physics (PhysicsComponent): Physics of the entity that is steered.

            entity_ai (SteeringAIStruct*): Settings of that entity.

            goal (cpVect): Where it wants to go.
        '''
        cdef cpBody* body = physics._body._body
        cdef cpBody* other
        cdef IndexedMemoryZone entities = self.gameworld.entities
        cdef unsigned int obstacle_id
        cdef PhysicsComponent obstacle
        cdef Shape shape
        cdef cpBB box
        cdef cpVect way = cpvsub(goal, body.p)
        cdef cpFloat goal_distance = cpvlength(way)
        cdef cpVect ahead = cpvnormalize(way)
        cdef cpVect found, middle, to_obstacle, to_middle, side
        cdef cpVect turn = cpv(0., 0.)
        cdef cpFloat distance, nearest, weight, in_front, size = 0
        # Things behind the goal are not in the way
        cdef cpFloat radius = min(entity_ai.query_radius, goal_distance)
        for shape in physics._shapes:
            box = shape._shape.bb
            size = max(size, box.r - body.p.x, body.p.x - box.l,
                       box.t - body.p.y, body.p.y - box.b)
        if radius <= size:
            return goal
        for obstacle_id in set(obstacles):
            if obstacle_id == entity_ai.entity_id \
               or obstacle_id == entity_ai.target_id:
                continue
            obstacle = (<Entity>entities[obstacle_id]).cymunk_physics
            nearest = radius
            for shape in obstacle._shapes:
                if shape._shape.sensor:
                    continue
                found = cpvsub(nearest_on_shape(shape, body.p), body.p)
                distance = cpvlength(found)
                if distance < nearest:
                    nearest = distance
                    to_obstacle = found
                    box = shape._shape.bb
                    middle = cpv((box.l + box.r) / 2, (box.b + box.t) / 2)
            if nearest >= radius:
                continue
            to_middle = cpvsub(middle, body.p)
            to_obstacle = cpvnormalize(
                to_obstacle if nearest > 0 else to_middle)
            weight = min(1., (radius - nearest) / (radius - size))
            other = obstacle._body._body
            # Something that nothing can move has an endless mass
            if other.m_inv > 0 and body.m_inv > 0:
                weight *= min(1., body.m_inv / other.m_inv)
            in_front = cpvdot(ahead, to_obstacle)
            # Go to the side where less of it is in the way
            side = cpvperp(to_obstacle)
            if cpvcross(ahead, to_middle) > 0:
                side = cpvneg(side)
            turn = cpvadd(turn, cpvmult(
                to_obstacle, -weight * min(1., 1. + in_front)))
            turn = cpvadd(turn, cpvmult(side, weight * max(0., in_front)))
        if turn.x == 0 and turn.y == 0:
            return goal
        way = cpvnormalize(cpvadd(ahead, cpvmult(turn, 2.)))
        return cpvadd(body.p, cpvmult(way, goal_distance))

    def update(self, dt):
        '''
        Sets the target of the SteeringComponent for every entity that follows
        another.

        Args:
            dt (float): Time since the last update in seconds.
        '''
        gameworld = self.gameworld
        cdef IndexedMemoryZone entities = gameworld.entities
        cdef SteeringStruct* steering_component 
        cdef PhysicsStruct* physics_component
        cdef cpBody *body, *steering_body, *target_body
        cdef void** component_data = <void**>(
            self.entity_components.memory_block.data)
        cdef unsigned int component_count = self.entity_components.count
        cdef unsigned int count = self.entity_components.memory_block.count
        cdef unsigned int i, real_index
        cdef Entity target_entity, current_entity
        cdef PositionComponent2D target_position
        cdef PhysicsComponent target_physics
        cdef CymunkPhysics physics_system = self.physics_system
        cdef cpVect target_pos, unit_vector, actual_target, body_pos
        cdef list touch_box, touched_ids
        cdef float radius
        cdef float distance_between
        for i in range(count):
            real_index = i*component_count
            if component_data[real_index] == NULL:
                continue
            ai_component = <SteeringAIStruct*>component_data[real_index]
            steering_component = <SteeringStruct*>component_data[real_index+1]
            physics_component = <PhysicsStruct*>component_data[real_index+2]
            current_entity = entities[ai_component.entity_id]
            body_pos = physics_component.body.p
            ai_component.current_time += dt
            if ai_component.current_time >= ai_component.recalculate_time:
                ai_component.current_time = 0.
                ai_component.desired_angle = uniform(
                    ai_component.base_angle - ai_component.angle_variance,
                    ai_component.base_angle + ai_component.angle_variance
                    )
                ai_component.desired_distance = uniform(
                    ai_component.base_distance - ai_component.distance_variance,
                    ai_component.base_distance + ai_component.distance_variance
                    )
            if ai_component.target_id != <unsigned int>-1:
                target_entity = entities[ai_component.target_id]
                # system_manager is None if there never was an entity with this id
                if (target_entity._times_used != ai_component.target_times_used
                        or target_entity.system_manager is None
                        or target_entity.get_component_index('cymunk_physics')
                        == <unsigned int>-1):
                    # The target was removed. Its entity_id can already belong
                    # to another entity.
                    ai_component.target_id = <unsigned int>-1
            if ai_component.target_id != <unsigned int>-1:
                target_physics = target_entity.cymunk_physics
                target_body = target_physics._body._body
                target_pos = target_body.p
                unit_vector = cpvforangle(
                    ai_component.desired_angle +target_body.a)
                distance_between = cpvlength(cpvsub(target_pos, body_pos))
                actual_target = cpvadd(
                    cpvmult(
                        unit_vector, ai_component.desired_distance),
                        cpvadd(target_pos, 
                               cpvmult(target_body.v,
                               distance_between / steering_component.speed))
                    )
                radius = ai_component.query_radius
                touch_box = [
                    body_pos.x-radius, body_pos.y-radius,
                    body_pos.x+radius, body_pos.y+radius
                    ]
                touched_ids = physics_system.query_bb(touch_box)
                actual_target = self.steer_around(
                    touched_ids, current_entity.cymunk_physics, ai_component,
                    actual_target)
                steering_component.target[0] = actual_target.x
                steering_component.target[1] = actual_target.y
                desired_distance = ai_component.desired_distance
                distance_variance = ai_component.distance_variance
                if desired_distance - distance_variance <= distance_between \
                   <= desired_distance + distance_variance:
                    actual_target = target_body.p
                    #If we are near the goal, stop moving and just turn.
                    steering_component.do_movement = False
                else:

                    steering_component.do_movement = True
                steering_component.active = True

            else:
                steering_component.do_movement = False
                steering_component.active = False



    def clear_component(self, unsigned int component_index):
        '''
        Clears the component at **component_index**. We must set the 
        pointers in the C struct to empty and the references in the 
        CymunkTouchComponent to None.

        Args:

            component_index (unsigned int): Component to remove.

        '''
        cdef MemoryZone memory_zone = self.imz_components.memory_zone
        cdef SteeringAIStruct* component = <SteeringAIStruct*>(
            memory_zone.get_pointer(component_index))
        component.entity_id = -1
        component.target_id = -1
        component.desired_angle = 0.
        component.desired_distance = 0.
        component.angle_variance = 0.
        component.distance_variance = 0.
        component.base_distance = 0.
        component.base_angle = 0.
        component.current_time = 0.
        component.recalculate_time = 0.
        component.query_radius = 100.


    def remove_component(self, unsigned int component_index):
        '''
        Removes the component from the aggregator of this system before it is
        cleared and its slot is made available again.

        Args:
            component_index (unsigned int): Index of the component to be
            removed.
        '''
        cdef SteeringAIComponent py_component = self.components[
            component_index]
        self.entity_components.remove_entity(py_component.entity_id)
        super().remove_component(component_index)
        


Factory.register('CymunkTouchSystem', cls=CymunkTouchSystem)
Factory.register('SteeringSystem', cls=SteeringSystem)
Factory.register('SteeringAISystem', cls=SteeringAISystem)
