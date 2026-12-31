# cython: embedsignature=True
'''
The systems that draw.

Every renderer draws the entities that have its component. They differ in what
they read from other systems: Renderer uses only the position, RotateRenderer
also the rotation, and so on for scale and color. Use the one that has just
what you need, because it sends the least data to the graphics card.

The renderers with Poly in their name draw colored shapes without a texture.
The components of all of them are RenderComponent.

What is inside:

- **RenderComponent**: The component associated with various renderers
  including: Renderer and RotateRenderer.
- **Renderer**: Draws entities with a texture at their position.
- **RotateRenderer**: Draws entities with a texture that can be rotated.
- **RotateScaleRenderer**: Draws entities with a texture that can be rotated
  and scaled.
- **RotateColorRenderer**: Draws entities with a texture that can be rotated
  and tinted with a color.
- **RotateColorScaleRenderer**: Draws entities with a texture that can be
  rotated, scaled and tinted with a color.
- **ColorRenderer**: Draws entities with a texture that can be tinted with a
  color.
- **PolyRenderer**: Draws shapes without a texture, in the colors of their
  vertices.
- **RotatePolyRenderer**: Draws shapes without a texture that can be rotated.
- **RotateColorScalePolyRenderer**: Draws shapes without a texture that can be
  rotated, scaled and tinted with a color.
- **ColorPolyRenderer**: Draws shapes without a texture that can be tinted with
  a color.
- **ScaledPolyRenderer**: Draws shapes without a texture that can be scaled and
  tinted with a color.
- **LerpScaledPolyRenderer**: Draws shapes without a texture that can be scaled
  and tinted with a color, at a position between the last and the current one.
'''

from cpython cimport bool
from libc.stdlib cimport free, qsort, realloc
from kivy.properties import (
    BooleanProperty, StringProperty, NumericProperty, ListProperty
    )
from kivy.graphics import Callback
from kivy.graphics.instructions cimport RenderContext
from kivent_core.rendering.vertex_formats cimport (
    VertexFormat4F, VertexFormat2F4UB, VertexFormat7F, VertexFormat4F4UB,
    VertexFormat5F4UB, VertexFormat7F4UB
    )
from kivent_core.rendering.vertex_formats import (
    vertex_format_4f, vertex_format_7f, vertex_format_4f4ub, 
    vertex_format_2f4ub, vertex_format_5f4ub, vertex_format_7f4ub
    )
from kivent_core.rendering.vertex_format cimport KEVertexFormat
from kivent_core.rendering.cmesh cimport CMesh, SortedMesh
from kivent_core.rendering.batching cimport BatchManager, IndexedBatch
from kivent_core.managers.resource_managers import texture_manager
from kivent_core.managers.resource_managers cimport ModelManager, TextureManager
from kivy.graphics.opengl import (
    glEnable, glDisable, glBlendFunc, GL_SRC_ALPHA, GL_ONE, 
    GL_ZERO, GL_SRC_COLOR, GL_ONE_MINUS_SRC_COLOR, GL_ONE_MINUS_SRC_ALPHA, 
    GL_DST_ALPHA, GL_ONE_MINUS_DST_ALPHA, GL_DST_COLOR, GL_ONE_MINUS_DST_COLOR,
    )
cimport cython
from kivy.graphics.cgl cimport GLfloat, GLushort
from kivent_core.systems.staticmemgamesystem cimport StaticMemGameSystem, MemComponent
from kivent_core.systems.position_systems cimport PositionStruct2D
from kivent_core.systems.rotate_systems cimport RotateStruct2D
from kivent_core.systems.scale_systems cimport ScaleStruct2D
from kivent_core.systems.color_systems cimport ColorStruct
from kivent_core.entity cimport Entity
from kivent_core.rendering.model cimport VertexModel
from kivy.graphics.instructions cimport Instruction
from kivy.factory import Factory
from libc.math cimport cos, fabs, sin
from kivent_core.memory_handlers.indexing cimport IndexedMemoryZone
from kivent_core.memory_handlers.zone cimport MemoryZone
from kivent_core.memory_handlers.membuffer cimport Buffer
from kivent_core.systems.staticmemgamesystem cimport ComponentPointerAggregator
from kivent_core.memory_handlers.block cimport MemoryBlock
from kivy.properties import ObjectProperty, NumericProperty
from kivy.clock import Clock
from kivent_core.rendering.gl_debug cimport gl_log_debug_message
from functools import partial


cdef float lerp(float v0, float v1, float t) noexcept:
    '''
    Returns the value between **v0** and **v1** at **t**, where 0 is v0 and 1
    is v1.
    '''
    return (1.-t)*v0 + t * v1

cdef int compare_feet(const void* a, const void* b) noexcept nogil:
    '''
    Compares two SortItem for qsort, the highest first. If both are at the same
    height, the entity_id decides. Otherwise their order could change between
    two frames, and they would flicker.
    '''
    cdef const SortItem* first = <const SortItem*>a
    cdef const SortItem* second = <const SortItem*>b
    if first.y != second.y:
        return -1 if first.y > second.y else 1
    return (first.entity_id > second.entity_id) - (
        first.entity_id < second.entity_id)

cdef float stands_at(RenderStruct* component):
    '''
    Where the entity stands, seen from its position: the lowest point of the
    model, and **sort_offset**.
    '''
    cdef VertexModel model = <VertexModel>component.model
    # The position is the first thing in every vertex format
    cdef char* vertices = <char*>model.vertices_block.data
    cdef unsigned int stride = model.vertices_block.type_size
    cdef unsigned int i
    cdef float y, low = 0.
    for i in range(model._vertex_count):
        y = (<float*>(vertices + i * stride))[1]
        if i == 0 or y < low:
            low = y
    return low + component.sort_offset


cdef class RenderComponent(MemComponent):
    '''The component associated with various renderers including: Renderer 
    and RotateRenderer. Designed for 2d sprites, but potentially useful for 
    other types of models as well. If not using for sprites, ignore **width**,
    **height**, and **texture_key** properties as they are designed for
    convenience when working with textured quads. Prefer instead to modify the
    properties of the **model** directly.
    '''

    @property
    def entity_id(self):
        '''
        unsigned int: The entity_id this component is currently associated
        with. Will be <unsigned int>-1 if the component is unattached.
        '''
        cdef RenderStruct* data = <RenderStruct*>self.pointer
        return data.entity_id

    @property
    def width(self):
        '''float: The width of the sprite.'''
        cdef RenderStruct* component_data = <RenderStruct*>self.pointer
        cdef VertexModel model = <VertexModel>component_data.model
        return fabs(model[0].pos[0]*2.)

    @width.setter
    def width(self, float value):
        cdef RenderStruct* component_data = <RenderStruct*>self.pointer
        cdef VertexModel model = <VertexModel>component_data.model
        cdef float w
        if value != 0:
            w = .5*value
            model[0].pos = [-w, model[0].pos[1]]
            model[1].pos = [-w, model[1].pos[1]]
            model[2].pos = [w, model[2].pos[1]]
            model[3].pos = [w, model[3].pos[1]]


    @property
    def height(self):
        '''float: The height of the sprite.'''
        cdef RenderStruct* component_data = <RenderStruct*>self.pointer
        cdef VertexModel model = <VertexModel>component_data.model
        return fabs(model[0].pos[1]*2.)

    @height.setter
    def height(self, float value):
        cdef RenderStruct* component_data = <RenderStruct*>self.pointer
        cdef VertexModel model = <VertexModel>component_data.model
        cdef float h
        if value != 0:
            h = .5*value
            model[0].pos = [model[0].pos[0], -h]
            model[1].pos = [model[1].pos[0], h]
            model[2].pos = [model[2].pos[0], h]
            model[3].pos = [model[3].pos[0], -h]


    @property
    def batch_id(self):
        '''
        unsigned int: The batch the entity is assigned to. Read Only. If the
        entity is not currently batched will be <unsigned int>-1.
        '''
        cdef RenderStruct* component_data = <RenderStruct*>self.pointer
        return component_data.batch_id


    @property
    def texture_key(self):
        '''
        str: The name of the texture for this component. If there is no texture
        None will be returned.
        '''
        cdef RenderStruct* component_data = <RenderStruct*>self.pointer
        if component_data.texkey == <unsigned int>-1:
            return None
        else:
            return texture_manager.get_texname_from_texkey(
                component_data.texkey)

    @texture_key.setter
    def texture_key(self, str value):
        cdef RenderStruct* component_data = <RenderStruct*>self.pointer
        cdef unsigned int groupkey = (
            texture_manager.get_groupkey_from_texkey(component_data.texkey))
        cdef unsigned int texkey = texture_manager.get_texkey_from_name(
            value)
        cdef float u0, v0, u1, v1
        cdef list uv_list = texture_manager.get_uvs(texkey)
        u0 = uv_list[0]
        v0 = uv_list[1]
        u1 = uv_list[2]
        v1 = uv_list[3]
        same_batch = texture_manager.get_texkey_in_group(texkey, groupkey)
        cdef VertexModel model = <VertexModel>component_data.model
        cdef Renderer renderer = <Renderer>component_data.renderer
        if not same_batch:
            renderer._unbatch_entity(component_data.entity_id,
                component_data)
        component_data.texkey = texkey
        model[0].uvs = [u0, v0]
        model[1].uvs = [u0, v1]
        model[2].uvs = [u1, v1]
        model[3].uvs = [u1, v0]
        if not same_batch:
            renderer._batch_entity(component_data.entity_id,
                component_data)


    @property
    def render(self):
        '''bool: Whether or not this entity should actually be rendered.'''
        cdef RenderStruct* component_data = <RenderStruct*>self.pointer
        return component_data.render

    @render.setter
    def render(self, bool value):
        cdef RenderStruct* component_data = <RenderStruct*>self.pointer
        if value:
            component_data.render = 1
        else:
            component_data.render = 0


    @property
    def sort_offset(self):
        '''
        float: Only for renderers with **y_sort** or **upright**. How much
        higher than its lowest point the entity stands. With **y_sort**, a
        negative number brings it further to the front. With **upright**, the
        picture turns around this place.
        '''
        cdef RenderStruct* component_data = <RenderStruct*>self.pointer
        return component_data.sort_offset

    @sort_offset.setter
    def sort_offset(self, float value):
        cdef RenderStruct* component_data = <RenderStruct*>self.pointer
        component_data.sort_offset = value

    @property
    def vertex_count(self):
        '''
        unsigned int: The number of vertices in the current model. You should
        not modify the number of vertices while an entity is batched.
        '''
        cdef RenderStruct* component_data = <RenderStruct*>self.pointer
        cdef VertexModel model = <VertexModel>component_data.model
        return model._vertex_count

    @vertex_count.setter
    def vertex_count(self, int value):
        cdef RenderStruct* component_data = <RenderStruct*>self.pointer
        cdef VertexModel model = <VertexModel>component_data.model
        cdef Renderer renderer = <Renderer>component_data.renderer
        renderer._unbatch_entity(component_data.entity_id, component_data)
        model.vertex_count = value
        renderer._batch_entity(component_data.entity_id, component_data)


    @property
    def index_count(self):
        '''
        unsigned int: The number of indices in the current model. You should
        not modify the number of indices while an entity is batched.
        '''
        cdef RenderStruct* component_data = <RenderStruct*>self.pointer
        cdef VertexModel model = <VertexModel>component_data.model
        return model._index_count

    @index_count.setter
    def index_count(self, int value):
        cdef RenderStruct* component_data = <RenderStruct*>self.pointer
        cdef VertexModel model = <VertexModel>component_data.model
        cdef Renderer renderer = <Renderer>component_data.renderer
        renderer._unbatch_entity(component_data.entity_id, component_data)
        model.index_count = value
        renderer._batch_entity(component_data.entity_id, component_data)


    @property
    def model(self):
        '''
        VertexModel: The model that is drawn. It can be shared with other
        entities.
        '''
        cdef RenderStruct* component_data = <RenderStruct*>self.pointer
        cdef VertexModel model = <VertexModel>component_data.model
        return model

    @model.setter
    def model(self, str model_name):
        cdef RenderStruct* component_data = <RenderStruct*>self.pointer
        cdef Renderer renderer = <Renderer>component_data.renderer
        renderer._unbatch_entity(component_data.entity_id, component_data)
        cdef ModelManager manager = renderer.gameworld.model_manager
        manager.unregister_entity_with_model(component_data.entity_id,
            (<VertexModel>component_data.model)._name)
        cdef VertexModel model = manager._models[model_name]
        component_data.model = <void*>model
        manager.register_entity_with_model(component_data.entity_id,
            renderer.system_id, model._name)
        renderer._batch_entity(component_data.entity_id, component_data)


cdef class Renderer(StaticMemGameSystem):
    '''
    Draws entities with a texture at their position. This is the base of all
    renderers.

    Processing Depends On: PositionSystem2D, Renderer

    The basic KivEnt renderer draws with the VertexFormat4F:

    .. code-block:: cython

        ctypedef struct VertexFormat4F:
            GLfloat[2] pos
            GLfloat[2] uvs

    Entities will be batched into groups that fit in **size_of_batches**, if
    they can share the source of texture. This GameSystem is only
    dependent on its own component and the PositionComponent2D.

    If you want a static renderer, set **frame_count** to 1 and **updateable**
    to false.
    '''
    system_id = StringProperty('renderer')
    '''
    Name of this system. It is used in GameWorld.init_gameworld, as the key in
    GameWorld.init_entity, and as the attribute of the entity that returns the
    component.
    '''

    updateable = BooleanProperty(True)
    '''If True, the GameWorld calls update for this system.'''

    renderable = BooleanProperty(True)
    '''
    If True, the GameWorld adds the canvas of this system to its **gameview**.
    '''

    static_rendering = BooleanProperty(False)
    '''
    Set static_rendering to True, if you do not want to redraw every Entity
    every frame. Usually used in combination with force_update = True.
    '''

    force_update = BooleanProperty(False)
    '''
    Set force_update if you want to be sure an Entity is drawn immediately upon
    being added instead of waiting for the next update tick. Useful if you want
    to have a static renderer, or if you are adding and removing an Entity
    every frame.
    '''

    y_sort = BooleanProperty(False)
    '''
    Set y_sort to True if the entities that stand lower on the screen should be
    drawn in front of those that stand higher, like in a game seen from above.
    The lowest point of the model counts as the feet of the entity. Has to be
    set before the GameWorld is initialized.

    It works with several textures too, but is fastest if all pictures are in
    one atlas.
    '''

    upright = BooleanProperty(False)
    '''
    Set upright to True if the pictures should keep standing when the camera of
    **gameview** turns, like people and trees in a game seen from above. Every
    picture then turns back around its feet, and the feet stay at their place in
    the world. The lowest point of the model counts as the feet, see
    **sort_offset**. With **y_sort**, whoever is lower on the turned screen is
    in front.
    '''

    max_batches = NumericProperty(20)
    '''
    The maximum number of space to reserve for this renderer. Will be
    **max_batches** * **frame_count** * **size_of_batches**.
    '''

    size_of_batches = NumericProperty(256)
    '''Size in kibibytes of each batch.'''

    vertex_format_size = NumericProperty(sizeof(VertexFormat4F))
    '''
    The size in bytes of the vertex_format to be used. Will typically be the
    result of calling sizeof on the struct being used.
    '''

    frame_count = NumericProperty(2)
    '''The number of frames to multibuffer.'''

    smallest_vertex_count = NumericProperty(4)
    '''
    Used to estimate the number of entities that can fit in each batch at max,
    batch ComponentPointerAggregator will then be **size_of_batches** //
    **smallest_vertex_count** * **vertex_format_size**.
    '''

    system_names = ListProperty(['renderer', 'position'])
    '''
    List of the system_id of every system whose components are used in update.
    The order has to be kept: the first is this system itself.
    '''

    shader_source = StringProperty('positionshader.glsl')
    '''
    Path to the .glsl to be used, do include '.glsl' in the name. You must
    ensure that your shader matches your vertex format or you will have
    problems.
    '''

    model_format = StringProperty('vertex_format_4f')
    '''
    Name of the vertex format that models for this renderer have to be loaded
    with.
    '''

    blend_factor_source = NumericProperty(GL_SRC_ALPHA)
    '''
    Sets the Blend Source. for a visual exploration of this concept visit :
    http://www.andersriggelsen.dk/glblendfunc.php Options Include:
    GL_SRC_ALPHA, GL_ONE, GL_ZERO, GL_SRC_COLOR, GL_ONE_MINUS_SRC_COLOR,
    GL_ONE_MINUS_SRC_ALPHA, GL_DST_ALPHA, GL_ONE_MINUS_DST_ALPHA, GL_DST_COLOR,
    GL_ONE_MINUS_DST_COLOR
    '''

    blend_factor_dest = NumericProperty(GL_ONE_MINUS_SRC_ALPHA)
    '''Sets the Blend Dest. See blend_factor_source for more details.'''

    reset_blend_factor_source = NumericProperty(GL_SRC_ALPHA)
    '''
    The blend source will be reset to this after drawing this canvas. See
    blend_factor_source for more details.
    '''

    reset_blend_factor_dest = NumericProperty(GL_ONE_MINUS_SRC_ALPHA)
    '''
    The blend dest will be reset to this after drawing this canvas. See
    blend_factor_source for more details.
    '''

    type_size = NumericProperty(sizeof(RenderStruct))
    '''Size in bytes of the C struct that holds the data of one component.'''

    component_type = ObjectProperty(RenderComponent)
    '''Class of the Python objects that wrap the components.'''

    def __init__(self, **kwargs):
        self.canvas = RenderContext(use_parent_projection=True,
                                    nocompiler=True)
        if 'shader_source' in kwargs:
            self.canvas.shader.source = kwargs.get('shader_source')
        super().__init__(**kwargs)
        with self.canvas.before:
            Callback(self._set_blend_func)
        with self.canvas.after:
            Callback(self._reset_blend_func)
        self.update_trigger = Clock.create_trigger(self._redraw)
        self.extras = {}


    @property
    def update_trigger(self):
        '''
        function: Invoke update_trigger if you want to force the renderer to
        redraw a frame. force_update = True will call update_trigger
        automatically on batching and unbatching of an Entity.
        '''
        return self.update_trigger

    def _set_blend_func(self, instruction):
        '''
        This function is called internally in a callback on canvas.before
        to set up the blend function, it will obey **blend_factor_source**
        and **blend_factor_dest** properties.
        '''
        gl_log_debug_message('Renderer._set_blend_func-preglBlendFunc')
        glBlendFunc(self.blend_factor_source, self.blend_factor_dest)
        gl_log_debug_message('Renderer._set_blend_func-glBlendFunc')

    def _reset_blend_func(self, instruction):
        '''
        This function is called internally in a callback on canvas.after
        to reset the blend function, it will obey **reset_blend_factor_source**
        and **reset_blend_factor_dest** properties.
        '''
        glBlendFunc(self.reset_blend_factor_source,
            self.reset_blend_factor_dest)
        gl_log_debug_message('Renderer._reset_blend_func-glBlendFunc')

    def _update(self, dt):
        '''
        We only want to update renderer once per frame, so we will override
        the basic GameSystem logic here which accounts appropriately for
        dt.
        '''
        cdef float turn = self.get_turn()
        # Things that stand still have to be written again too, if they turn
        cdef bint turned = turn != self.drawn_turn
        self.update(turned, dt)
        if self.static_rendering and not turned:
            return
        self._stand_up(turn)
        if self.sorted_mesh is not None:
            self._sort_by_y()

    def _redraw(self, dt):
        '''Draws everything again, also with **static_rendering**.'''
        self.update(True, dt)
        self._stand_up(self.get_turn())
        if self.sorted_mesh is not None:
            self._sort_by_y()

    def draw_after(self, unsigned int entity_id, Instruction instruction):
        '''
        Draws a Kivy instruction right after an entity: over it, and under
        everything that stands in front of it. Only for renderers with
        **y_sort**. Use it for something that belongs to a thing, but needs its
        own shader, like a shadow on a wall.

        Args:
            entity_id (unsigned int): The entity.

            instruction (Instruction): What to draw, for example a
            RenderContext with a Mesh. It stays there until you give another
            one. None takes it away. Take it away before you remove the entity.
        '''
        if instruction is None:
            self.extras.pop(entity_id, None)
        elif not self.y_sort:
            raise ValueError('draw_after needs a renderer with y_sort: True')
        else:
            self.extras[entity_id] = instruction

    cdef float get_turn(self) except? -1000:
        '''How far the camera is turned, or 0 if that changes nothing here.'''
        if not self.upright or self.gameview is None:
            return 0.
        return self.gameworld.system_manager[self.gameview].camera_rotate

    cdef int _stand_up(self, float turn) except -1:
        '''
        Turns all pictures back around their feet, after **update** has written
        them.
        '''
        cdef IndexedBatch batch
        cdef ComponentPointerAggregator entity_components
        cdef MemoryBlock block
        cdef RenderStruct* render_comp
        cdef PositionStruct2D* pos_comp
        cdef void** data
        cdef char* first
        cdef char* vertex
        cdef float* place
        cdef unsigned int stride, width, vertex_count, t, i
        cdef int center = self.center_offset, rot = self.rot_offset
        cdef float turn_cos = cos(turn), turn_sin = sin(turn)
        cdef float foot_x, foot_y, x, y, low

        self.drawn_turn = turn
        if turn == 0.:
            return 0
        for batch in self.batch_manager.batches:
            entity_components = batch.entity_components
            block = entity_components.memory_block
            width = entity_components.count
            data = <void**>block.data
            first = <char*>batch.get_vbo_frame_to_draw()
            stride = self.batch_manager.vertex_format.vbytesize
            for t in range(block.used_count):
                render_comp = <RenderStruct*>data[t * width]
                if render_comp == NULL or not render_comp.render:
                    continue
                vertex_count = (
                    <VertexModel>render_comp.model)._vertex_count
                vertex = first + render_comp.vert_index * stride
                # This is what was drawn, so its scale is in it
                low = 0.
                for i in range(vertex_count):
                    y = (<float*>(vertex + i * stride))[1]
                    if i == 0 or y < low:
                        low = y
                if center >= 0:
                    place = <float*>(vertex + center)
                    foot_x = place[0]
                    foot_y = place[1] + low + render_comp.sort_offset
                else:
                    pos_comp = <PositionStruct2D*>data[t * width + 1]
                    foot_x = pos_comp.x
                    foot_y = low + render_comp.sort_offset
                for i in range(vertex_count):
                    place = <float*>(vertex + (center if center >= 0 else 0))
                    x, y = place[0] - foot_x, place[1] - foot_y
                    place[0] = foot_x + x * turn_cos + y * turn_sin
                    place[1] = foot_y - x * turn_sin + y * turn_cos
                    if rot >= 0:
                        (<float*>(vertex + rot))[0] -= turn
                    vertex += stride
        return 0

    def __dealloc__(self):
        free(self.sort_items)

    cdef int _sort_by_y(self) except -1:
        '''
        Puts the entities in the order of their feet, the highest first, and
        writes their indices again in that order.
        '''
        cdef BatchManager batch_manager = self.batch_manager
        cdef SortedMesh mesh = self.sorted_mesh
        cdef IndexedBatch batch
        cdef ComponentPointerAggregator entity_components
        cdef MemoryBlock block
        cdef VertexModel model
        cdef RenderStruct* render_comp
        cdef SortItem* item
        cdef SortItem* items
        cdef void** data
        cdef PositionStruct2D* pos_comp
        cdef GLushort* indices
        cdef GLushort* model_indices
        cdef unsigned int count = 0, total = 0, width, t, i
        # What is up on the screen
        cdef float up_x = sin(self.drawn_turn), up_y = cos(self.drawn_turn)

        for batch in batch_manager.batches:
            total += batch.entity_components.memory_block.used_count
        if total > self.sort_space:
            items = <SortItem*>realloc(
                self.sort_items, total * 2 * sizeof(SortItem))
            if items == NULL:
                raise MemoryError()
            self.sort_items = items
            self.sort_space = total * 2
        items = self.sort_items

        for batch in batch_manager.batches:
            entity_components = batch.entity_components
            block = entity_components.memory_block
            width = entity_components.count
            data = <void**>block.data
            for t in range(block.used_count):
                render_comp = <RenderStruct*>data[t * width]
                if render_comp == NULL or not render_comp.render:
                    continue
                pos_comp = <PositionStruct2D*>data[t * width + 1]
                item = &items[count]
                item.y = (pos_comp.x * up_x
                    + (pos_comp.y + stands_at(render_comp)) * up_y)
                item.entity_id = render_comp.entity_id
                item.component = render_comp
                item.batch = <void*>batch
                count += 1

        qsort(items, count, sizeof(SortItem), compare_feet)

        mesh.start_sorting()
        mesh.blend_source = self.blend_factor_source
        mesh.blend_dest = self.blend_factor_dest
        for t in range(count):
            item = &items[t]
            batch = <IndexedBatch>item.batch
            model = <VertexModel>item.component.model
            model_indices = <GLushort*>model.indices_block.data
            indices = (<GLushort*>batch.get_indices_frame_to_draw() +
                batch.sorted_count)
            for i in range(model._index_count):
                indices[i] = model_indices[i] + item.component.vert_index
            mesh.add(batch, model._index_count)
            if self.extras and item.entity_id in self.extras:
                mesh.add_extra(self.extras[item.entity_id])
        for batch in batch_manager.batches:
            batch.set_index_count_for_frame(batch.sorted_count)
        mesh.flag_update()

    def on_shader_source(self, instance, value):
        '''
        Event that sets the canvas.shader.source property when the
        **shader_source** property is set
        '''
        self.canvas.shader.source = value

    def clear_component(self, unsigned int component_index):
        '''
        Resets the component at **component_index** to its default values, so
        that it can be used by the next entity.

        Args:
            component_index (unsigned int): Index of the component to be
            cleared.
        '''
        cdef MemoryZone memory_zone = self.imz_components.memory_zone
        cdef RenderStruct* pointer = <RenderStruct*>memory_zone.get_pointer(
            component_index)
        pointer.entity_id = -1
        pointer.model = NULL
        pointer.renderer = NULL
        pointer.texkey = -1
        pointer.render = 0
        pointer.batch_id = -1
        pointer.vert_index = -1
        pointer.ind_index = -1
        pointer.sort_offset = 0.

    cdef void* setup_batch_manager(self, Buffer master_buffer) except NULL:
        '''
        Function called internally during **allocate** to setup the
        BatchManager. The KEVertexFormat should be initialized in this
        function as well.
        '''
        cdef KEVertexFormat batch_vertex_format = KEVertexFormat(
            sizeof(VertexFormat4F), *vertex_format_4f)
        self.batch_manager = BatchManager(
            self.size_of_batches, self.max_batches, self.frame_count,
            batch_vertex_format, master_buffer, 'triangles', self.canvas,
            [x for x in self.system_names],
            self.smallest_vertex_count, self.gameworld)
        return <void*>self.batch_manager

    def allocate(self, Buffer master_buffer, dict reserve_spec):
        '''
        Overrides StaticMemGameSystem's allocate to set up the batches as well.

        Args:
            master_buffer (Buffer): The buffer the memory is taken from.

            reserve_spec (dict): Number of components for each zone.
        '''
        super().allocate(master_buffer, reserve_spec)
        self.setup_batch_manager(master_buffer)
        self.center_offset = self.rot_offset = -1
        for attribute in self.batch_manager.vertex_format.fmt:
            if attribute[0] == b'center':
                self.center_offset = attribute[3]
            elif attribute[0] in (b'rot', b'rotate'):
                self.rot_offset = attribute[3]
        if self.y_sort:
            self.sorted_mesh = SortedMesh(self.batch_manager.batches)
            self.batch_manager.sorted_mesh = self.sorted_mesh
            self.canvas.add(self.sorted_mesh)

    def get_system_size(self):
        '''
        Returns the memory in bytes that is used by the components and the
        batches.
        '''
        return super().get_system_size() + self.batch_manager.get_size()

    def get_size_estimate(self, dict reserve_spec):
        '''
        Returns the memory in KiB that the components and the batches will
        need.

        Args:
            reserve_spec (dict): Number of components for each zone.
        '''
        cdef unsigned int total = super().get_size_estimate(
            reserve_spec)
        cdef unsigned int count = len(self.system_names)
        cdef unsigned int vsize_in_bytes = self.size_of_batches * 1024
        cdef unsigned int vtype_size = self.vertex_format_size
        cdef unsigned int vert_slots_per_block = vsize_in_bytes // vtype_size
        cdef unsigned int ent_per_batch = (
            vert_slots_per_block // self.smallest_vertex_count)

        cdef unsigned int size_per_ent = sizeof(void*) * count
        pointer_size_in_kb = (
            (self.max_batches * ent_per_batch * size_per_ent) // 1024) + 1
        return total + pointer_size_in_kb + (
            self.max_batches * self.size_of_batches * self.frame_count * 2)

    def on_gameworld(self, instance, value):
        '''Forgets the managers of the old **gameworld**.'''
        super().on_gameworld(instance, value)
        self._model_manager = None

    cdef ModelManager get_model_manager(self):
        '''
        Returns the ModelManager of **gameworld**. It is kept for the same
        reason as in **get_entity_manager**.
        '''
        if self._model_manager is None:
            self._model_manager = self.gameworld.model_manager
        return self._model_manager

    cdef void* _init_component(self, unsigned int component_index,
        unsigned int entity_id, bool render, VertexModel model,
        unsigned int texkey) except NULL:
        '''
        Writes the values for a new component to its struct. Used by
        **init_component**.
        '''
        cdef MemoryZone memory_zone = self.imz_components.memory_zone
        cdef RenderStruct* pointer = <RenderStruct*>memory_zone.get_pointer(
            component_index)
        pointer.entity_id = entity_id
        pointer.model = <void*>model
        pointer.renderer = <void*>self
        pointer.texkey = texkey
        if render:
            pointer.render = 1
        else:
            pointer.render = 0
        self._batch_entity(entity_id, pointer)
        return pointer

    def init_component(self, unsigned int component_index,
        unsigned int entity_id, str zone_name, args):
        '''
        A RenderComponent is initialized with an args dict with many
        optional values.

        Optional Args:

            texture (str): If 'texture' is in args, the appropriate texture
            will be loaded from managers.resource_managers.texture_manager.
            #change to model_key
            vert_mesh_key (str): If 'vert_mesh_key' is in args, the associated
            model from managers.resource_managers.model_manager will be loaded.
            Otherwise, it will be assumed we are rendering a sprite and the
            appropriate model for that sprite will either be generated or
            loaded from the model_manager if it already exists. If this occurs
            the models name will be str(**attribute_count**) + texture_key.

            size (tuple): If size is provided and there is no 'vert_mesh_key'
            and the sprite has not been loaded before the size of the newly
            generated sprite VertMesh will be set to (width, height).

            render (bool): If 'render' is in args, the components render
            attribute will be set to the provided, otherwise it defaults to
            True.

            sort_offset (float): See RenderComponent.sort_offset.

        Keep in mind that all RenderComponent will share the same VertMesh if
        they have the same vert_mesh_key or load the same sprite.
        '''
        cdef float w, h
        cdef int vert_index_key, texkey
        cdef bool copy, render
        if 'texture' in args:
            texture_key = args['texture']
            texkey = texture_manager.get_texkey_from_name(texture_key)
            w, h = texture_manager.get_size(texkey)
        else:
            texture_key = str(None)
            texkey = -1
        if 'size' in args:
            w, h = args['size']
        copy = args.get('copy', False)
        copy_name = args.get('copy_name', None)
        render = args.get('render', True)
        model_key = args.get('model_key', None)
        cdef ModelManager model_manager = self.get_model_manager()
        if model_key is None:
            if copy_name is None:
                copy_name = self.model_format + '_' + texture_key
            model_key = model_manager.load_textured_rectangle(
                self.model_format, w, h, texture_key, copy_name,
                do_copy=copy)
        elif model_key is not None and copy:
            model_key = model_manager.copy_model(model_key,
                model_name=copy_name)
        cdef VertexModel model = model_manager._models[model_key]
        model_manager.register_entity_with_model(entity_id, self.system_id,
            model_key)
        self._init_component(component_index, entity_id, render, model, texkey)
        cdef RenderStruct* pointer = <RenderStruct*>(
            self.imz_components.memory_zone.get_pointer(component_index))
        pointer.sort_offset = args.get('sort_offset', 0.)

    def update(self, force_update, dt):
        '''
        Update function where all drawing of entities is performed.
        Override this method if you would like to create a renderer with
        customized behavior. The basic logic is that we iterate through
        each batch getting the entities in that batch, then iterate through
        the vertices in the RenderComponent.vert_mesh, copying every
        vertex into the batches data and combining it with data from other
        components.

        Args:
            dt (float): The time elapsed since last update, not usually
            used in rendering but passed in to maintain a consistent API.
        '''
        cdef IndexedBatch batch
        cdef list batches
        cdef unsigned int batch_key
        cdef unsigned int index_offset, vert_offset
        cdef RenderStruct* render_comp
        cdef PositionStruct2D* pos_comp
        cdef VertexFormat4F* frame_data
        cdef GLushort* frame_indices
        cdef VertexFormat4F* vertex
        cdef VertexModel model
        cdef GLushort* model_indices
        cdef VertexFormat4F* model_vertices
        cdef VertexFormat4F model_vertex
        cdef unsigned int used, i, ri, component_count, n, t
        cdef ComponentPointerAggregator entity_components
        cdef BatchManager batch_manager = self.batch_manager
        cdef dict batch_groups = batch_manager.batch_groups
        cdef CMesh mesh_instruction
        cdef MemoryBlock components_block
        cdef void** component_data
        cdef bint static_rendering = self.static_rendering

        for batch_key in batch_groups:
            batches = batch_groups[batch_key]
            for batch in batches:
                if not static_rendering or force_update:
                    entity_components = batch.entity_components
                    components_block = entity_components.memory_block
                    used = components_block.used_count
                    component_count = entity_components.count
                    component_data = <void**>components_block.data
                    frame_data = <VertexFormat4F*>batch.get_vbo_frame_to_draw()
                    frame_indices = <GLushort*>batch.get_indices_frame_to_draw()
                    index_offset = 0
                    for t in range(used):
                        ri = t * component_count
                        if component_data[ri] == NULL:
                            continue
                        render_comp = <RenderStruct*>component_data[ri+0]
                        vert_offset = render_comp.vert_index
                        model = <VertexModel>render_comp.model
                        if render_comp.render:
                            pos_comp = <PositionStruct2D*>component_data[ri+1]
                            model_vertices = <VertexFormat4F*>(
                                model.vertices_block.data)
                            model_indices = <GLushort*>model.indices_block.data
                            for i in range(model._index_count):
                                frame_indices[i+index_offset] = (
                                    model_indices[i] + vert_offset)
                            for n in range(model._vertex_count):
                                vertex = &frame_data[n + vert_offset]
                                model_vertex = model_vertices[n]
                                vertex.pos[0] = pos_comp.x + model_vertex.pos[0]
                                vertex.pos[1] = pos_comp.y + model_vertex.pos[1]
                                vertex.uvs[0] = model_vertex.uvs[0]
                                vertex.uvs[1] = model_vertex.uvs[1]
                            index_offset += model._index_count
                    batch.set_index_count_for_frame(index_offset)
                    mesh_instruction = batch.mesh_instruction
                    mesh_instruction.flag_update()

    def remove_component(self, unsigned int component_index):
        '''
        Removes the component from the aggregator of this system before it is
        cleared and its slot is made available again.

        Args:
            component_index (unsigned int): Index of the component to be
            removed.
        '''
        cdef IndexedMemoryZone components = self.imz_components
        cdef RenderStruct* pointer = <RenderStruct*>components.get_pointer(
            component_index)
        self._unbatch_entity(pointer.entity_id, pointer)
        self.get_model_manager().unregister_entity_with_model(
            pointer.entity_id, (<VertexModel>pointer.model)._name)
        super().remove_component(component_index)

    cdef object fast_class(self):
        '''This system has a fast way, see StaticMemGameSystem.'''
        return Renderer

    def create_components(self, list entity_ids, str zone, list args):
        '''
        Makes this component for many entities. If several entities in a row
        have the same args, the model is only looked up for the first.
        '''
        self.last_args = None
        try:
            super().create_components(entity_ids, zone, args)
        finally:
            self.last_args = None
            self.last_model = None

    cdef VertexModel find_model(self, args, unsigned int* texkey):
        '''
        Finds or makes the model for the **args** of **init_component**, and
        writes the key of the texture to **texkey**.
        '''
        cdef float w = 0., h = 0.
        cdef bool copy = args.get('copy', False)
        cdef ModelManager model_manager = self.get_model_manager()
        texkey[0] = -1
        texture_key = str(None)
        if 'texture' in args:
            texture_key = args['texture']
            texkey[0] = texture_manager.get_texkey_from_name(texture_key)
            w, h = texture_manager.get_size(texkey[0])
        if 'size' in args:
            w, h = args['size']
        copy_name = args.get('copy_name', None)
        model_key = args.get('model_key', None)
        if model_key is None:
            if copy_name is None:
                copy_name = self.model_format + '_' + texture_key
            model_key = model_manager.load_textured_rectangle(
                self.model_format, w, h, texture_key, copy_name,
                do_copy=copy)
        elif copy:
            model_key = model_manager.copy_model(model_key,
                model_name=copy_name)
        return model_manager._models[model_key]

    cdef int write_component(self, void* pointer, unsigned int entity_id,
        args) except -1:
        '''The same as **init_component**, see StaticMemGameSystem.'''
        cdef RenderStruct* component = <RenderStruct*>pointer
        cdef ModelManager model_manager = self.get_model_manager()
        cdef VertexModel model
        cdef bool render = args.get('render', True)
        # clear_component sets these, and they have to be right if we fail
        component.entity_id = -1
        component.model = NULL
        if self.last_args is None or (
                args is not self.last_args and args != self.last_args):
            self.last_args = None
            self.last_model = self.find_model(args, &self.last_texkey)
            # Every copy needs its own model
            if not args.get('copy', False):
                self.last_args = args
        model = self.last_model
        component.model = <void*>model
        component.renderer = <void*>self
        component.texkey = self.last_texkey
        component.render = render
        component.sort_offset = args.get('sort_offset', 0.)
        self._batch_entity(entity_id, component)
        model_manager.register_entity_with_model(entity_id, self.system_id,
            model._name)
        component.entity_id = entity_id
        return 0

    cdef int wipe_component(self, void* pointer) except -1:
        '''The same as **remove_component**, see StaticMemGameSystem.'''
        cdef RenderStruct* component = <RenderStruct*>pointer
        self._unbatch_entity(component.entity_id, component)
        self.get_model_manager().unregister_entity_with_model(
            component.entity_id, (<VertexModel>component.model)._name)
        component.entity_id = -1
        component.model = NULL
        component.renderer = NULL
        component.texkey = -1
        component.render = 0
        component.sort_offset = 0.
        return 0

    def unbatch_entity(self, unsigned int entity_id):
        '''
        Python accessible function for unbatching the entity, the real work
        is done in the cdefed _unbatch_entity.

        Args:
            entity_id (unsigned int): The id of the entity to unbatch.
        '''
        cdef IndexedMemoryZone components = self.imz_components
        cdef IndexedMemoryZone entities = self.gameworld.entities
        cdef Entity entity = entities[entity_id]
        cdef unsigned int component_index = entity.get_component_index(
            self.system_id)
        self._unbatch_entity(entity_id, <RenderStruct*>components.get_pointer(
            component_index))

    cdef void* _unbatch_entity(self, unsigned int entity_id,
        RenderStruct* component_data) except NULL:
        '''
        The actual unbatching function. Will call
        **batch_manager**.unbatch_entity.

        Args:
            entity_id (unsigned int): The id of the entity to be unbatched.

            component_data (RenderStruct*): Pointer to the actual component
            data for the entity.

        Return:
            void*: Will return a pointer to the component_data passed in
            if successful, will raise an exception if NULL is returned. This
            return is required for exception propogation.
        '''
        cdef VertexModel model = <VertexModel>component_data.model
        self.batch_manager.unbatch_entity(entity_id, component_data.batch_id,
            model._vertex_count, model._index_count, component_data.vert_index,
            component_data.ind_index)
        component_data.batch_id = -1
        component_data.vert_index = -1
        component_data.ind_index = -1
        if self.force_update:
            self.update_trigger()
        return component_data

    def batch_entity(self, unsigned int entity_id):
        '''
        Python accessible function for batching the entity, the real work
        is done in the cdefed _batch_entity.

        Args:
            entity_id (unsigned int): The id of the entity to unbatch.
        '''
        cdef IndexedMemoryZone components = self.imz_components
        cdef IndexedMemoryZone entities = self.gameworld.entities
        cdef Entity entity = entities[entity_id]
        cdef unsigned int component_index = entity.get_component_index(
            self.system_id)
        self._batch_entity(entity_id,
            <RenderStruct*>components.get_pointer(component_index))

    cdef void* _batch_entity(self, unsigned int entity_id,
        RenderStruct* component_data) except NULL:
        '''
        The actual batching function. Will call
        **batch_manager**.batch_entity.

        Args:
            entity_id (unsigned int): The id of the entity to be unbatched.

            component_data (RenderStruct*): Pointer to the actual component
            data for the entity.

        Return:
            void*: Will return a pointer to the component_data passed in
            if successful, will raise an exception if NULL is returned. This
            return is required for exception propogation.
        '''
        cdef tuple batch_indices
        cdef VertexModel model = <VertexModel>component_data.model
        cdef unsigned int texkey = texture_manager.get_groupkey_from_texkey(
            component_data.texkey)
        batch_indices = self.batch_manager.batch_entity(entity_id,
            texkey, model._vertex_count, model._index_count)
        component_data.batch_id = batch_indices[0]
        component_data.vert_index = batch_indices[1]
        component_data.ind_index = batch_indices[2]
        if self.force_update:
            self.update_trigger()
        return component_data


cdef class RotateRenderer(Renderer):
    '''
    Draws entities with a texture that can be rotated.

    Processing Depends On: PositionSystem2D, RotateSystem2D, RotateRenderer

    The renderer draws with the VertexFormat7F:

    .. code-block:: cython

        ctypedef struct VertexFormat7F:
            GLfloat[2] pos
            GLfloat[2] uvs
            GLfloat rot
            GLfloat[2] center


    This renderer draws every entity with rotation data suitable
    for use with entities using the CymunkPhysics GameSystems.

    '''
    system_names = ListProperty(['rotate_renderer', 'position',
        'rotate'])
    '''
    List of the system_id of every system whose components are used in update.
    The order has to be kept: the first is this system itself.
    '''

    system_id = StringProperty('rotate_renderer')
    '''
    Name of this system. It is used in GameWorld.init_gameworld, as the key in
    GameWorld.init_entity, and as the attribute of the entity that returns the
    component.
    '''

    vertex_format_size = NumericProperty(sizeof(VertexFormat7F))
    '''Size in bytes of one vertex in the vertex format of this renderer.'''

    cdef void* setup_batch_manager(self, Buffer master_buffer) except NULL:
        '''
        Creates the BatchManager with the vertex format of this renderer.
        Called while memory is being allocated.

        Args:
            master_buffer (Buffer): The buffer the batches are allocated
            from.
        '''
        cdef KEVertexFormat batch_vertex_format = KEVertexFormat(
            sizeof(VertexFormat7F), *vertex_format_7f)
        self.batch_manager = BatchManager(
            self.size_of_batches, self.max_batches, self.frame_count,
            batch_vertex_format, master_buffer, 'triangles', self.canvas,
            [x for x in self.system_names],
            self.smallest_vertex_count, self.gameworld)
        return <void*>self.batch_manager


    def update(self, force_update, dt):
        '''
        Writes the vertices and indices of every entity that is rendered into
        the batches.

        Args:
            force_update (bool): Needed to redraw batches that are static
            (**static_rendering**).

            dt (float): Time since the last update in seconds.
        '''
        cdef IndexedBatch batch
        cdef list batches
        cdef unsigned int batch_key
        cdef unsigned int index_offset, vert_offset
        cdef RenderStruct* render_comp
        cdef PositionStruct2D* pos_comp
        cdef RotateStruct2D* rot_comp
        cdef VertexFormat7F* frame_data
        cdef GLushort* frame_indices
        cdef VertexFormat7F* vertex
        cdef VertexModel model
        cdef GLushort* model_indices
        cdef VertexFormat4F* model_vertices
        cdef VertexFormat4F model_vertex
        cdef unsigned int used, i, ri, component_count, n, t
        cdef ComponentPointerAggregator entity_components
        cdef BatchManager batch_manager = self.batch_manager
        cdef dict batch_groups = batch_manager.batch_groups
        cdef CMesh mesh_instruction
        cdef MemoryBlock components_block
        cdef void** component_data
        cdef bint static_rendering = self.static_rendering

        for batch_key in batch_groups:
            batches = batch_groups[batch_key]
            for batch in batches:
                if not static_rendering or force_update:
                    entity_components = batch.entity_components
                    components_block = entity_components.memory_block
                    used = components_block.used_count
                    component_count = entity_components.count
                    component_data = <void**>components_block.data
                    frame_data = <VertexFormat7F*>batch.get_vbo_frame_to_draw()
                    frame_indices = <GLushort*>batch.get_indices_frame_to_draw()
                    index_offset = 0
                    for t in range(used):
                        ri = t * component_count
                        if component_data[ri] == NULL:
                            continue
                        render_comp = <RenderStruct*>component_data[ri+0]
                        vert_offset = render_comp.vert_index
                        model = <VertexModel>render_comp.model
                        if render_comp.render:
                            pos_comp = <PositionStruct2D*>component_data[ri+1]
                            rot_comp = <RotateStruct2D*>component_data[ri+2]
                            model_vertices = <VertexFormat4F*>(
                                model.vertices_block.data)
                            model_indices = <GLushort*>model.indices_block.data
                            for i in range(model._index_count):
                                frame_indices[i+index_offset] = (
                                    model_indices[i] + vert_offset)
                            for n in range(model._vertex_count):
                                vertex = &frame_data[n + vert_offset]
                                model_vertex = model_vertices[n]
                                vertex.pos[0] = model_vertex.pos[0]
                                vertex.pos[1] = model_vertex.pos[1]
                                vertex.uvs[0] = model_vertex.uvs[0]
                                vertex.uvs[1] = model_vertex.uvs[1]
                                vertex.rot = rot_comp.r
                                vertex.center[0] = pos_comp.x
                                vertex.center[1] = pos_comp.y
                            index_offset += model._index_count
                    batch.set_index_count_for_frame(index_offset)
                    mesh_instruction = batch.mesh_instruction
                    mesh_instruction.flag_update()


cdef class RotateScaleRenderer(RotateRenderer):
    '''
    Draws entities with a texture that can be rotated and scaled.

    Processing Depends On: PositionSystem2D, RotateSystem2D, ScaleSystem2D, RotateScaleRenderer

    The renderer draws with the VertexFormat7F:

    .. code-block:: cython

        ctypedef struct VertexFormat7F:
            GLfloat[2] pos
            GLfloat[2] uvs
            GLfloat rot
            GLfloat[2] center


    This renderer draws every entity with rotation data suitable
    for use with entities using the CymunkPhysics GameSystems.

    '''
    system_names = ListProperty(['rotate_scale_renderer', 'position',
        'rotate', 'scale'])
    '''
    List of the system_id of every system whose components are used in update.
    The order has to be kept: the first is this system itself.
    '''

    system_id = StringProperty('rotate_scale_renderer')
    '''
    Name of this system. It is used in GameWorld.init_gameworld, as the key in
    GameWorld.init_entity, and as the attribute of the entity that returns the
    component.
    '''
    
    
    def update(self, force_update, dt):
        '''
        Writes the vertices and indices of every entity that is rendered into
        the batches.

        Args:
            force_update (bool): Needed to redraw batches that are static
            (**static_rendering**).

            dt (float): Time since the last update in seconds.
        '''
        cdef IndexedBatch batch
        cdef list batches
        cdef unsigned int batch_key
        cdef unsigned int index_offset, vert_offset
        cdef RenderStruct* render_comp
        cdef PositionStruct2D* pos_comp
        cdef RotateStruct2D* rot_comp
        cdef ScaleStruct2D* scale_comp
        cdef VertexFormat7F* frame_data
        cdef GLushort* frame_indices
        cdef VertexFormat7F* vertex
        cdef VertexModel model
        cdef GLushort* model_indices
        cdef VertexFormat4F* model_vertices
        cdef VertexFormat4F model_vertex
        cdef unsigned int used, i, ri, component_count, n, t
        cdef ComponentPointerAggregator entity_components
        cdef BatchManager batch_manager = self.batch_manager
        cdef dict batch_groups = batch_manager.batch_groups
        cdef CMesh mesh_instruction
        cdef MemoryBlock components_block
        cdef void** component_data
        cdef bint static_rendering = self.static_rendering

        for batch_key in batch_groups:
            batches = batch_groups[batch_key]
            for batch in batches:
                if not static_rendering or force_update:
                    entity_components = batch.entity_components
                    components_block = entity_components.memory_block
                    used = components_block.used_count
                    component_count = entity_components.count
                    component_data = <void**>components_block.data
                    frame_data = <VertexFormat7F*>batch.get_vbo_frame_to_draw()
                    frame_indices = <GLushort*>batch.get_indices_frame_to_draw()
                    index_offset = 0
                    for t in range(used):
                        ri = t * component_count
                        if component_data[ri] == NULL:
                            continue
                        render_comp = <RenderStruct*>component_data[ri+0]
                        vert_offset = render_comp.vert_index
                        model = <VertexModel>render_comp.model
                        if render_comp.render:
                            pos_comp = <PositionStruct2D*>component_data[ri+1]
                            rot_comp = <RotateStruct2D*>component_data[ri+2]
                            scale_comp = <ScaleStruct2D*>component_data[ri+3]
                            model_vertices = <VertexFormat4F*>(
                                model.vertices_block.data)
                            model_indices = <GLushort*>model.indices_block.data
                            for i in range(model._index_count):
                                frame_indices[i+index_offset] = (
                                    model_indices[i] + vert_offset)
                            for n in range(model._vertex_count):
                                vertex = &frame_data[n + vert_offset]
                                model_vertex = model_vertices[n]
                                vertex.pos[0] = model_vertex.pos[0] * scale_comp.sx
                                vertex.pos[1] = model_vertex.pos[1] * scale_comp.sy
                                vertex.uvs[0] = model_vertex.uvs[0]
                                vertex.uvs[1] = model_vertex.uvs[1]
                                vertex.rot = rot_comp.r
                                vertex.center[0] = pos_comp.x
                                vertex.center[1] = pos_comp.y
                            index_offset += model._index_count
                    batch.set_index_count_for_frame(index_offset)
                    mesh_instruction = batch.mesh_instruction
                    mesh_instruction.flag_update()
                


cdef class RotateColorRenderer(Renderer):
    '''
    Draws entities with a texture that can be rotated and tinted with a color.

    Processing Depends On: PositionSystem2D, RotateSystem2D,
    ColorSystem, RotateColorRenderer

    The renderer draws with the VertexFormat7F4UB:

    .. code-block:: cython

        ctypedef struct VertexFormat7F:
            GLfloat[2] pos
            GLfloat[2] uvs
            GLfloat rot
            GLfloat[2] center
            GLubyte[4] v_color


    This renderer draws every entity with rotation data suitable
    for use with entities using the CymunkPhysics GameSystems. 

    '''
    system_names = ListProperty(['rotate_color_renderer', 'position',
        'rotate', 'color'])
    '''
    List of the system_id of every system whose components are used in update.
    The order has to be kept: the first is this system itself.
    '''

    system_id = StringProperty('rotate_color_renderer')
    '''
    Name of this system. It is used in GameWorld.init_gameworld, as the key in
    GameWorld.init_entity, and as the attribute of the entity that returns the
    component.
    '''

    vertex_format_size = NumericProperty(sizeof(VertexFormat7F4UB))
    '''Size in bytes of one vertex in the vertex format of this renderer.'''
    
    cdef void* setup_batch_manager(self, Buffer master_buffer) except NULL:
        '''
        Creates the BatchManager with the vertex format of this renderer.
        Called while memory is being allocated.

        Args:
            master_buffer (Buffer): The buffer the batches are allocated
            from.
        '''
        cdef KEVertexFormat batch_vertex_format = KEVertexFormat(
            sizeof(VertexFormat7F4UB), *vertex_format_7f4ub)
        self.batch_manager = BatchManager(
            self.size_of_batches, self.max_batches, self.frame_count, 
            batch_vertex_format, master_buffer, 'triangles', self.canvas,
            [x for x in self.system_names], 
            self.smallest_vertex_count, self.gameworld)
        return <void*>self.batch_manager


    def update(self, force_update, dt):
        '''
        Writes the vertices and indices of every entity that is rendered into
        the batches.

        Args:
            force_update (bool): Needed to redraw batches that are static
            (**static_rendering**).

            dt (float): Time since the last update in seconds.
        '''
        cdef IndexedBatch batch
        cdef list batches
        cdef unsigned int batch_key
        cdef unsigned int index_offset, vert_offset
        cdef RenderStruct* render_comp
        cdef PositionStruct2D* pos_comp
        cdef RotateStruct2D* rot_comp
        cdef VertexFormat7F4UB* frame_data
        cdef GLushort* frame_indices
        cdef VertexFormat7F4UB* vertex
        cdef ColorStruct* color_comp
        cdef VertexModel model
        cdef GLushort* model_indices
        cdef VertexFormat4F* model_vertices
        cdef VertexFormat4F model_vertex
        cdef unsigned int used, i, ri, component_count, n, t
        cdef ComponentPointerAggregator entity_components
        cdef BatchManager batch_manager = self.batch_manager
        cdef dict batch_groups = batch_manager.batch_groups
        cdef CMesh mesh_instruction
        cdef MemoryBlock components_block
        cdef void** component_data
        cdef bint static_rendering = self.static_rendering

        for batch_key in batch_groups:
            batches = batch_groups[batch_key]
            for batch in batches:
                if not static_rendering or force_update:
                    entity_components = batch.entity_components
                    components_block = entity_components.memory_block
                    used = components_block.used_count
                    component_count = entity_components.count
                    component_data = <void**>components_block.data
                    frame_data = <VertexFormat7F4UB*>batch.get_vbo_frame_to_draw()
                    frame_indices = <GLushort*>batch.get_indices_frame_to_draw()
                    index_offset = 0
                    for t in range(used):
                        ri = t * component_count
                        if component_data[ri] == NULL:
                            continue
                        render_comp = <RenderStruct*>component_data[ri+0]
                        vert_offset = render_comp.vert_index
                        model = <VertexModel>render_comp.model
                        if render_comp.render:
                            pos_comp = <PositionStruct2D*>component_data[ri+1]
                            rot_comp = <RotateStruct2D*>component_data[ri+2]
                            color_comp = <ColorStruct*>component_data[ri+3]
                            model_vertices = <VertexFormat4F*>(
                                model.vertices_block.data)
                            model_indices = <GLushort*>model.indices_block.data
                            for i in range(model._index_count):
                                frame_indices[i+index_offset] = (
                                    model_indices[i] + vert_offset)
                            for n in range(model._vertex_count):
                                vertex = &frame_data[n + vert_offset]
                                model_vertex = model_vertices[n]
                                vertex.pos[0] = model_vertex.pos[0]
                                vertex.pos[1] = model_vertex.pos[1]
                                vertex.uvs[0] = model_vertex.uvs[0]
                                vertex.uvs[1] = model_vertex.uvs[1]
                                vertex.rot = rot_comp.r
                                vertex.center[0] = pos_comp.x
                                vertex.center[1] = pos_comp.y
                                vertex.v_color[0] = color_comp.color[0]
                                vertex.v_color[1] = color_comp.color[1]
                                vertex.v_color[2] = color_comp.color[2]
                                vertex.v_color[3] = color_comp.color[3]

                            index_offset += model._index_count
                    batch.set_index_count_for_frame(index_offset)
                    mesh_instruction = batch.mesh_instruction
                    mesh_instruction.flag_update()


cdef class RotateColorScaleRenderer(RotateColorRenderer):
    '''
    Draws entities with a texture that can be rotated, scaled and tinted with a
    color.

    Processing Depends On: PositionSystem2D, RotateSystem2D,
    ColorSystem, ScaleSystem2D, RotateColorRenderer

    The renderer draws with the VertexFormat7F4UB:

    .. code-block:: cython

        ctypedef struct VertexFormat7F:
            GLfloat[2] pos
            GLfloat[2] uvs
            GLfloat rot
            GLfloat[2] center
            GLubyte[4] v_color


    This renderer draws every entity with rotation data suitable
    for use with entities using the CymunkPhysics GameSystems. 

    '''
    system_names = ListProperty(['rotate_color_scale_renderer', 'position',
        'rotate', 'color', 'scale'])
    '''
    List of the system_id of every system whose components are used in update.
    The order has to be kept: the first is this system itself.
    '''

    system_id = StringProperty('rotate_color_scale_renderer')
    '''
    Name of this system. It is used in GameWorld.init_gameworld, as the key in
    GameWorld.init_entity, and as the attribute of the entity that returns the
    component.
    '''
    

    def update(self, force_update, dt):
        '''
        Writes the vertices and indices of every entity that is rendered into
        the batches.

        Args:
            force_update (bool): Needed to redraw batches that are static
            (**static_rendering**).

            dt (float): Time since the last update in seconds.
        '''
        cdef IndexedBatch batch
        cdef list batches
        cdef unsigned int batch_key
        cdef unsigned int index_offset, vert_offset
        cdef RenderStruct* render_comp
        cdef PositionStruct2D* pos_comp
        cdef RotateStruct2D* rot_comp
        cdef ScaleStruct2D* scale_comp
        cdef VertexFormat7F4UB* frame_data
        cdef GLushort* frame_indices
        cdef VertexFormat7F4UB* vertex
        cdef ColorStruct* color_comp
        cdef VertexModel model
        cdef GLushort* model_indices
        cdef VertexFormat4F* model_vertices
        cdef VertexFormat4F model_vertex
        cdef unsigned int used, i, ri, component_count, n, t
        cdef ComponentPointerAggregator entity_components
        cdef BatchManager batch_manager = self.batch_manager
        cdef dict batch_groups = batch_manager.batch_groups
        cdef CMesh mesh_instruction
        cdef MemoryBlock components_block
        cdef void** component_data
        cdef bint static_rendering = self.static_rendering

        for batch_key in batch_groups:
            batches = batch_groups[batch_key]
            for batch in batches:
                if not static_rendering or force_update:
                    entity_components = batch.entity_components
                    components_block = entity_components.memory_block
                    used = components_block.used_count
                    component_count = entity_components.count
                    component_data = <void**>components_block.data
                    frame_data = <VertexFormat7F4UB*>batch.get_vbo_frame_to_draw()
                    frame_indices = <GLushort*>batch.get_indices_frame_to_draw()
                    index_offset = 0
                    for t in range(used):
                        ri = t * component_count
                        if component_data[ri] == NULL:
                            continue
                        render_comp = <RenderStruct*>component_data[ri+0]
                        vert_offset = render_comp.vert_index
                        model = <VertexModel>render_comp.model
                        if render_comp.render:
                            pos_comp = <PositionStruct2D*>component_data[ri+1]
                            rot_comp = <RotateStruct2D*>component_data[ri+2]
                            color_comp = <ColorStruct*>component_data[ri+3]
                            scale_comp = <ScaleStruct2D*>component_data[ri+4]
                            model_vertices = <VertexFormat4F*>(
                                model.vertices_block.data)
                            model_indices = <GLushort*>model.indices_block.data
                            for i in range(model._index_count):
                                frame_indices[i+index_offset] = (
                                    model_indices[i] + vert_offset)
                            for n in range(model._vertex_count):
                                vertex = &frame_data[n + vert_offset]
                                model_vertex = model_vertices[n]
                                vertex.pos[0] = model_vertex.pos[0] * scale_comp.sx
                                vertex.pos[1] = model_vertex.pos[1] * scale_comp.sy
                                vertex.uvs[0] = model_vertex.uvs[0]
                                vertex.uvs[1] = model_vertex.uvs[1]
                                vertex.rot = rot_comp.r
                                vertex.center[0] = pos_comp.x
                                vertex.center[1] = pos_comp.y
                                vertex.v_color[0] = color_comp.color[0]
                                vertex.v_color[1] = color_comp.color[1]
                                vertex.v_color[2] = color_comp.color[2]
                                vertex.v_color[3] = color_comp.color[3]

                            index_offset += model._index_count
                    batch.set_index_count_for_frame(index_offset)
                    mesh_instruction = batch.mesh_instruction
                    mesh_instruction.flag_update()
    


cdef class ColorRenderer(Renderer):
    '''
    Draws entities with a texture that can be tinted with a color.

    Processing Depends On: PositionSystem2D, ColorSystem, ColorRenderer

    The renderer draws with the VertexFormat8F:

    .. code-block:: cython

        ctypedef struct VertexFormat8F:
            GLfloat[2] pos
            GLfloat[2] uvs
            GLubyte[4] v_color

    '''
    system_names = ListProperty(['color_renderer', 'position',
        'color'])
    '''
    List of the system_id of every system whose components are used in update.
    The order has to be kept: the first is this system itself.
    '''

    system_id = StringProperty('color_renderer')
    '''
    Name of this system. It is used in GameWorld.init_gameworld, as the key in
    GameWorld.init_entity, and as the attribute of the entity that returns the
    component.
    '''

    vertex_format_size = NumericProperty(sizeof(VertexFormat4F4UB))
    '''Size in bytes of one vertex in the vertex format of this renderer.'''

    cdef void* setup_batch_manager(self, Buffer master_buffer) except NULL:
        '''
        Creates the BatchManager with the vertex format of this renderer.
        Called while memory is being allocated.

        Args:
            master_buffer (Buffer): The buffer the batches are allocated
            from.
        '''
        cdef KEVertexFormat batch_vertex_format = KEVertexFormat(
            sizeof(VertexFormat4F4UB), *vertex_format_4f4ub)
        self.batch_manager = BatchManager(
            self.size_of_batches, self.max_batches, self.frame_count,
            batch_vertex_format, master_buffer, 'triangles', self.canvas,
            [x for x in self.system_names],
            self.smallest_vertex_count, self.gameworld)
        return <void*>self.batch_manager


    def update(self, force_update, dt):
        '''
        Writes the vertices and indices of every entity that is rendered into
        the batches.

        Args:
            force_update (bool): Needed to redraw batches that are static
            (**static_rendering**).

            dt (float): Time since the last update in seconds.
        '''
        cdef IndexedBatch batch
        cdef list batches
        cdef unsigned int batch_key
        cdef unsigned int index_offset, vert_offset
        cdef RenderStruct* render_comp
        cdef PositionStruct2D* pos_comp
        cdef ColorStruct* color_comp
        cdef VertexFormat4F4UB* frame_data
        cdef GLushort* frame_indices
        cdef VertexFormat4F4UB* vertex
        cdef VertexModel model
        cdef GLushort* model_indices
        cdef VertexFormat4F* model_vertices
        cdef VertexFormat4F model_vertex
        cdef unsigned int used, i, ri, component_count, n, t
        cdef ComponentPointerAggregator entity_components
        cdef BatchManager batch_manager = self.batch_manager
        cdef dict batch_groups = batch_manager.batch_groups
        cdef CMesh mesh_instruction
        cdef MemoryBlock components_block
        cdef void** component_data
        cdef bint static_rendering = self.static_rendering
        cdef int ii

        for batch_key in batch_groups:
            batches = batch_groups[batch_key]
            for batch in batches:
                if not static_rendering or force_update:
                    entity_components = batch.entity_components
                    components_block = entity_components.memory_block
                    used = components_block.used_count
                    component_count = entity_components.count
                    component_data = <void**>components_block.data
                    frame_data = <VertexFormat4F4UB*>batch.get_vbo_frame_to_draw()
                    frame_indices = <GLushort*>batch.get_indices_frame_to_draw()
                    index_offset = 0
                    for t in range(used):
                        ri = t * component_count
                        if component_data[ri] == NULL:
                            continue
                        render_comp = <RenderStruct*>component_data[
                            ri+0]
                        vert_offset = render_comp.vert_index
                        model = <VertexModel>render_comp.model
                        if render_comp.render:
                            pos_comp = <PositionStruct2D*>component_data[
                                ri+1]
                            color_comp = <ColorStruct*>component_data[
                                ri+2]
                            model_vertices = <VertexFormat4F*>(
                                model.vertices_block.data)
                            model_indices = <GLushort*>model.indices_block.data
                            for i in range(model._index_count):
                                frame_indices[i+index_offset] = (
                                    model_indices[i] + vert_offset)
                            for n in range(model._vertex_count):
                                vertex = &frame_data[n + vert_offset]
                                model_vertex = model_vertices[n]
                                vertex.pos[0] = pos_comp.x + model_vertex.pos[0]
                                vertex.pos[1] = pos_comp.y + model_vertex.pos[1]
                                vertex.uvs[0] = model_vertex.uvs[0]
                                vertex.uvs[1] = model_vertex.uvs[1]
                                for ii in range(4):
                                    vertex.v_color[ii] = color_comp.color[ii]
                            index_offset += model._index_count
                    batch.set_index_count_for_frame(index_offset)
                    mesh_instruction = batch.mesh_instruction
                    mesh_instruction.flag_update()

cdef unsigned char blend_integer_colors(unsigned char color1,
                                        unsigned char color2) noexcept:
    '''Multiplies two color values, where 255 stands for 1.'''
    return <unsigned char>((<float>color1 / 255.) * (
                           <float>color2 / 255.) * 255)

cdef class PolyRenderer(Renderer):
    '''
    Draws shapes without a texture, in the colors of their vertices.

    Processing Depends On: PositionSystem2D, PolyRenderer

    The renderer draws with the VertexFormat2F4UB:

    .. code-block:: cython

        ctypedef struct VertexFormat2F4UB:
            GLfloat[2] pos
            GLubyte[4] v_color

    '''
    system_names = ListProperty(['poly_renderer', 'position'])
    '''
    List of the system_id of every system whose components are used in update.
    The order has to be kept: the first is this system itself.
    '''

    system_id = StringProperty('poly_renderer')
    '''
    Name of this system. It is used in GameWorld.init_gameworld, as the key in
    GameWorld.init_entity, and as the attribute of the entity that returns the
    component.
    '''

    model_format = StringProperty('vertex_format_2f4ub')
    '''
    Name of the vertex format that models for this renderer have to be loaded
    with.
    '''

    vertex_format_size = NumericProperty(sizeof(VertexFormat2F4UB))
    '''Size in bytes of one vertex in the vertex format of this renderer.'''
    
    cdef void* setup_batch_manager(self, Buffer master_buffer) except NULL:
        '''
        Creates the BatchManager with the vertex format of this renderer.
        Called while memory is being allocated.

        Args:
            master_buffer (Buffer): The buffer the batches are allocated
            from.
        '''
        cdef KEVertexFormat batch_vertex_format = KEVertexFormat(
            sizeof(VertexFormat2F4UB), *vertex_format_2f4ub)
        self.batch_manager = BatchManager(
            self.size_of_batches, self.max_batches, self.frame_count, 
            batch_vertex_format, master_buffer, 'triangles', self.canvas,
            [x for x in self.system_names], 
            self.smallest_vertex_count, self.gameworld)
        return <void*>self.batch_manager


    def update(self, force_update, dt):
        '''
        Writes the vertices and indices of every entity that is rendered into
        the batches.

        Args:
            force_update (bool): Needed to redraw batches that are static
            (**static_rendering**).

            dt (float): Time since the last update in seconds.
        '''
        cdef IndexedBatch batch
        cdef list batches
        cdef unsigned int batch_key
        cdef unsigned int index_offset, vert_offset
        cdef RenderStruct* render_comp
        cdef PositionStruct2D* pos_comp
        cdef VertexFormat2F4UB* frame_data
        cdef GLushort* frame_indices
        cdef VertexFormat2F4UB* vertex
        cdef VertexModel model
        cdef GLushort* model_indices
        cdef VertexFormat2F4UB* model_vertices
        cdef VertexFormat2F4UB model_vertex
        cdef unsigned int used, i, ri, component_count, n
        cdef ComponentPointerAggregator entity_components
        cdef BatchManager batch_manager = self.batch_manager
        cdef dict batch_groups = batch_manager.batch_groups
        cdef CMesh mesh_instruction
        cdef MemoryBlock components_block
        cdef void** component_data
        cdef bint static_rendering = self.static_rendering

        for batch_key in batch_groups:
            batches = batch_groups[batch_key]
            for batch in batches:
                if not static_rendering or force_update:
                    entity_components = batch.entity_components
                    components_block = entity_components.memory_block
                    used = components_block.used_count
                    component_count = entity_components.count
                    component_data = <void**>components_block.data
                    frame_data = <VertexFormat2F4UB*>batch.get_vbo_frame_to_draw()
                    frame_indices = <GLushort*>batch.get_indices_frame_to_draw()
                    index_offset = 0
                    for i in range(used):
                        ri = i * component_count
                        if component_data[ri] == NULL:
                            continue
                        render_comp = <RenderStruct*>component_data[ri+0]
                        vert_offset = render_comp.vert_index
                        model = <VertexModel>render_comp.model
                        if render_comp.render:
                            pos_comp = <PositionStruct2D*>component_data[
                                ri+1]
                            model_vertices = <VertexFormat2F4UB*>(
                                model.vertices_block.data)
                            model_indices = <GLushort*>model.indices_block.data
                            for i in range(model._index_count):
                                frame_indices[i+index_offset] = (
                                    model_indices[i] + vert_offset)
                            for n in range(model._vertex_count):
                                vertex = &frame_data[n + vert_offset]
                                model_vertex = model_vertices[n]
                                vertex.pos[0] = pos_comp.x + model_vertex.pos[0]
                                vertex.pos[1] = pos_comp.y + model_vertex.pos[1]
                                vertex.v_color[0] = model_vertex.v_color[0]
                                vertex.v_color[1] = model_vertex.v_color[1]
                                vertex.v_color[2] = model_vertex.v_color[2]
                                vertex.v_color[3] = model_vertex.v_color[3]
                            index_offset += model._index_count
                    batch.set_index_count_for_frame(index_offset)
                    mesh_instruction = batch.mesh_instruction
                    mesh_instruction.flag_update()


cdef class RotatePolyRenderer(Renderer):
    '''
    Draws shapes without a texture that can be rotated.

    Processing Depends On: PositionSystem2D, RotateSystem2D, RotatePolyRenderer

    The renderer draws with the VertexFormat5F:

    .. code-block:: cython

        ctypedef struct VertexFormat5F4UB:
            GLfloat[2] pos
            GLfloat rot
            GLfloat[2] center
            GLubyte[4] v_color

    '''
    system_names = ListProperty(['rotate_poly_renderer', 'position', 'rotate'])
    '''
    List of the system_id of every system whose components are used in update.
    The order has to be kept: the first is this system itself.
    '''

    system_id = StringProperty('rotate_poly_renderer')
    '''
    Name of this system. It is used in GameWorld.init_gameworld, as the key in
    GameWorld.init_entity, and as the attribute of the entity that returns the
    component.
    '''

    model_format = StringProperty('vertex_format_2f4ub')
    '''
    Name of the vertex format that models for this renderer have to be loaded
    with.
    '''

    vertex_format_size = NumericProperty(sizeof(VertexFormat5F4UB))
    '''Size in bytes of one vertex in the vertex format of this renderer.'''

    cdef void* setup_batch_manager(self, Buffer master_buffer) except NULL:
        '''
        Creates the BatchManager with the vertex format of this renderer.
        Called while memory is being allocated.

        Args:
            master_buffer (Buffer): The buffer the batches are allocated
            from.
        '''
        cdef KEVertexFormat batch_vertex_format = KEVertexFormat(
            sizeof(VertexFormat5F4UB), *vertex_format_5f4ub)
        self.batch_manager = BatchManager(
            self.size_of_batches, self.max_batches, self.frame_count,
            batch_vertex_format, master_buffer, 'triangles', self.canvas,
            [x for x in self.system_names],
            self.smallest_vertex_count, self.gameworld)
        return <void*>self.batch_manager


    def update(self, force_update, dt):
        '''
        Writes the vertices and indices of every entity that is rendered into
        the batches.

        Args:
            force_update (bool): Needed to redraw batches that are static
            (**static_rendering**).

            dt (float): Time since the last update in seconds.
        '''
        cdef IndexedBatch batch
        cdef list batches
        cdef unsigned int batch_key
        cdef unsigned int index_offset, vert_offset
        cdef RenderStruct* render_comp
        cdef PositionStruct2D* pos_comp
        cdef RotateStruct2D* rot_comp
        cdef VertexFormat5F4UB* frame_data
        cdef GLushort* frame_indices
        cdef VertexFormat5F4UB* vertex
        cdef VertexModel model
        cdef GLushort* model_indices
        cdef VertexFormat2F4UB* model_vertices
        cdef VertexFormat2F4UB model_vertex
        cdef unsigned int used, i, ri, component_count, n
        cdef ComponentPointerAggregator entity_components
        cdef BatchManager batch_manager = self.batch_manager
        cdef dict batch_groups = batch_manager.batch_groups
        cdef CMesh mesh_instruction
        cdef MemoryBlock components_block
        cdef void** component_data
        cdef bint static_rendering = self.static_rendering
        
        for batch_key in batch_groups:
            batches = batch_groups[batch_key]
            for batch in batches:
                if not static_rendering or force_update:
                    entity_components = batch.entity_components
                    components_block = entity_components.memory_block
                    used = components_block.used_count
                    component_count = entity_components.count
                    component_data = <void**>components_block.data
                    frame_data = <VertexFormat5F4UB*>batch.get_vbo_frame_to_draw()
                    frame_indices = <GLushort*>batch.get_indices_frame_to_draw()
                    index_offset = 0
                    for i in range(used):
                        ri = i * component_count
                        if component_data[ri] == NULL:
                            continue
                        render_comp = <RenderStruct*>component_data[ri+0]
                        vert_offset = render_comp.vert_index
                        model = <VertexModel>render_comp.model
                        if render_comp.render:
                            pos_comp = <PositionStruct2D*>component_data[
                                ri+1]
                            rot_comp = <RotateStruct2D*>component_data[
                                ri+2]
                            model_vertices = <VertexFormat2F4UB*>(
                                model.vertices_block.data)
                            model_indices = <GLushort*>model.indices_block.data
                            for i in range(model._index_count):
                                frame_indices[i+index_offset] = (
                                    model_indices[i] + vert_offset)
                            for n in range(model._vertex_count):
                                vertex = &frame_data[n + vert_offset]
                                model_vertex = model_vertices[n]
                                vertex.pos[0] = model_vertex.pos[0]
                                vertex.pos[1] = model_vertex.pos[1]
                                vertex.rot = rot_comp.r
                                vertex.center[0] = pos_comp.x
                                vertex.center[1] = pos_comp.y
                                vertex.v_color[0] = model_vertex.v_color[0]
                                vertex.v_color[1] = model_vertex.v_color[1]
                                vertex.v_color[2] = model_vertex.v_color[2]
                                vertex.v_color[3] = model_vertex.v_color[3]
                            index_offset += model._index_count
                    batch.set_index_count_for_frame(index_offset)
                    mesh_instruction = batch.mesh_instruction
                    mesh_instruction.flag_update()


cdef class RotateColorScalePolyRenderer(RotatePolyRenderer):
    '''
    Draws shapes without a texture that can be rotated, scaled and tinted with
    a color.

    Processing Depends On: PositionSystem2D, RotateSystem2D, ColorSystem,
    ScaleSystem2D, RotateColorScalePolyRenderer

    The renderer draws with the VertexFormat5F:

    .. code-block:: cython

        ctypedef struct VertexFormat5F4UB:
            GLfloat[2] pos
            GLfloat rot
            GLfloat[2] center
            GLubyte[4] v_color

    '''
    system_names = ListProperty(['rotate_color_scale_poly_renderer', 'position', 'rotate', 'color', 'scale'])
    '''
    List of the system_id of every system whose components are used in update.
    The order has to be kept: the first is this system itself.
    '''

    system_id = StringProperty('rotate_color_scale_poly_renderer')
    '''
    Name of this system. It is used in GameWorld.init_gameworld, as the key in
    GameWorld.init_entity, and as the attribute of the entity that returns the
    component.
    '''

    model_format = StringProperty('vertex_format_2f4ub')
    '''
    Name of the vertex format that models for this renderer have to be loaded
    with.
    '''

    vertex_format_size = NumericProperty(sizeof(VertexFormat5F4UB))
    '''Size in bytes of one vertex in the vertex format of this renderer.'''

    def update(self, force_update, dt):
        '''
        Writes the vertices and indices of every entity that is rendered into
        the batches.

        Args:
            force_update (bool): Needed to redraw batches that are static
            (**static_rendering**).

            dt (float): Time since the last update in seconds.
        '''
        cdef IndexedBatch batch
        cdef list batches
        cdef unsigned int batch_key
        cdef unsigned int index_offset, vert_offset
        cdef RenderStruct* render_comp
        cdef PositionStruct2D* pos_comp
        cdef RotateStruct2D* rot_comp
        cdef ScaleStruct2D* scale_comp
        cdef ColorStruct* color_comp
        cdef VertexFormat5F4UB* frame_data
        cdef GLushort* frame_indices
        cdef VertexFormat5F4UB* vertex
        cdef VertexModel model
        cdef GLushort* model_indices
        cdef VertexFormat2F4UB* model_vertices
        cdef VertexFormat2F4UB model_vertex
        cdef unsigned int used, i, ri, component_count, n
        cdef ComponentPointerAggregator entity_components
        cdef BatchManager batch_manager = self.batch_manager
        cdef dict batch_groups = batch_manager.batch_groups
        cdef CMesh mesh_instruction
        cdef MemoryBlock components_block
        cdef void** component_data
        cdef bint static_rendering = self.static_rendering
        cdef int ii
        
        for batch_key in batch_groups:
            batches = batch_groups[batch_key]
            for batch in batches:
                if not static_rendering or force_update:
                    entity_components = batch.entity_components
                    components_block = entity_components.memory_block
                    used = components_block.used_count
                    component_count = entity_components.count
                    component_data = <void**>components_block.data
                    frame_data = <VertexFormat5F4UB*>batch.get_vbo_frame_to_draw()
                    frame_indices = <GLushort*>batch.get_indices_frame_to_draw()
                    index_offset = 0
                    for i in range(used):
                        ri = i * component_count
                        if component_data[ri] == NULL:
                            continue
                        render_comp = <RenderStruct*>component_data[ri+0]
                        vert_offset = render_comp.vert_index
                        model = <VertexModel>render_comp.model
                        if render_comp.render:
                            pos_comp = <PositionStruct2D*>component_data[ri+1]
                            rot_comp = <RotateStruct2D*>component_data[ri+2]
                            color_comp = <ColorStruct*>component_data[ri+3]
                            scale_comp = <ScaleStruct2D*>component_data[ri+4]
                            model_vertices = <VertexFormat2F4UB*>(
                                model.vertices_block.data)
                            model_indices = <GLushort*>model.indices_block.data
                            for i in range(model._index_count):
                                frame_indices[i+index_offset] = (
                                    model_indices[i] + vert_offset)
                            for n in range(model._vertex_count):
                                vertex = &frame_data[n + vert_offset]
                                model_vertex = model_vertices[n]
                                vertex.pos[0] = model_vertex.pos[0] * scale_comp.sx
                                vertex.pos[1] = model_vertex.pos[1] * scale_comp.sy
                                vertex.rot = rot_comp.r
                                vertex.center[0] = pos_comp.x
                                vertex.center[1] = pos_comp.y
                                for ii in range(4):
                                    vertex.v_color[ii] = blend_integer_colors(
                                        model_vertex.v_color[ii],
                                        color_comp.color[ii]) 
                            index_offset += model._index_count
                    batch.set_index_count_for_frame(index_offset)
                    mesh_instruction = batch.mesh_instruction
                    mesh_instruction.flag_update()


cdef class ColorPolyRenderer(Renderer):
    '''
    Draws shapes without a texture that can be tinted with a color.

    Processing Depends On: PositionSystem2D, ColorSystem, ColorPolyRenderer

    The renderer draws with the VertexFormat2F4UB:

    .. code-block:: cython

        ctypedef struct VertexFormat2F4UB:
            GLfloat[2] pos
            GLubyte[4] v_color

    '''
    system_names = ListProperty(['color_poly_renderer', 'position', 'color'])
    '''
    List of the system_id of every system whose components are used in update.
    The order has to be kept: the first is this system itself.
    '''

    system_id = StringProperty('color_poly_renderer')
    '''
    Name of this system. It is used in GameWorld.init_gameworld, as the key in
    GameWorld.init_entity, and as the attribute of the entity that returns the
    component.
    '''

    model_format = StringProperty('vertex_format_2f4ub')
    '''
    Name of the vertex format that models for this renderer have to be loaded
    with.
    '''

    vertex_format_size = NumericProperty(sizeof(VertexFormat2F4UB))
    '''Size in bytes of one vertex in the vertex format of this renderer.'''
    
    cdef void* setup_batch_manager(self, Buffer master_buffer) except NULL:
        '''
        Creates the BatchManager with the vertex format of this renderer.
        Called while memory is being allocated.

        Args:
            master_buffer (Buffer): The buffer the batches are allocated
            from.
        '''
        cdef KEVertexFormat batch_vertex_format = KEVertexFormat(
            sizeof(VertexFormat2F4UB), *vertex_format_2f4ub)
        self.batch_manager = BatchManager(
            self.size_of_batches, self.max_batches, self.frame_count, 
            batch_vertex_format, master_buffer, 'triangles', self.canvas,
            [x for x in self.system_names], 
            self.smallest_vertex_count, self.gameworld)
        return <void*>self.batch_manager


    def update(self, force_update, dt):
        '''
        Writes the vertices and indices of every entity that is rendered into
        the batches.

        Args:
            force_update (bool): Needed to redraw batches that are static
            (**static_rendering**).

            dt (float): Time since the last update in seconds.
        '''
        cdef IndexedBatch batch
        cdef list batches
        cdef unsigned int batch_key
        cdef unsigned int index_offset, vert_offset
        cdef RenderStruct* render_comp
        cdef PositionStruct2D* pos_comp
        cdef ColorStruct* color_comp
        cdef VertexFormat2F4UB* frame_data
        cdef GLushort* frame_indices
        cdef VertexFormat2F4UB* vertex
        cdef VertexModel model
        cdef GLushort* model_indices
        cdef VertexFormat2F4UB* model_vertices
        cdef VertexFormat2F4UB model_vertex
        cdef unsigned int used, i, ri, component_count, n
        cdef ComponentPointerAggregator entity_components
        cdef BatchManager batch_manager = self.batch_manager
        cdef dict batch_groups = batch_manager.batch_groups
        cdef CMesh mesh_instruction
        cdef MemoryBlock components_block
        cdef void** component_data
        cdef bint static_rendering = self.static_rendering
        
        for batch_key in batch_groups:
            batches = batch_groups[batch_key]
            for batch in batches:
                if not static_rendering or force_update:
                    entity_components = batch.entity_components
                    components_block = entity_components.memory_block
                    used = components_block.used_count
                    component_count = entity_components.count
                    component_data = <void**>components_block.data
                    frame_data = <VertexFormat2F4UB*>batch.get_vbo_frame_to_draw()
                    frame_indices = <GLushort*>batch.get_indices_frame_to_draw()
                    index_offset = 0
                    for i in range(used):
                        ri = i * component_count
                        if component_data[ri] == NULL:
                            continue
                        render_comp = <RenderStruct*>component_data[ri+0]
                        vert_offset = render_comp.vert_index
                        model = <VertexModel>render_comp.model
                        if render_comp.render:
                            pos_comp = <PositionStruct2D*>component_data[
                                ri+1]
                            color_comp = <ColorStruct*>component_data[
                                ri+2]
                            model_vertices = <VertexFormat2F4UB*>(
                                model.vertices_block.data)
                            model_indices = <GLushort*>model.indices_block.data
                            for i in range(model._index_count):
                                frame_indices[i+index_offset] = (
                                    model_indices[i] + vert_offset)
                            for n in range(model._vertex_count):
                                vertex = &frame_data[n + vert_offset]
                                model_vertex = model_vertices[n]
                                vertex.pos[0] = pos_comp.x + model_vertex.pos[0]
                                vertex.pos[1] = pos_comp.y + model_vertex.pos[1]
                                vertex.v_color[0] = blend_integer_colors(
                                    model_vertex.v_color[0],
                                    color_comp.color[0]) 
                                vertex.v_color[1] = blend_integer_colors(
                                    model_vertex.v_color[1],
                                    color_comp.color[1]) 
                                vertex.v_color[2] = blend_integer_colors(
                                    model_vertex.v_color[2],
                                    color_comp.color[2]) 
                                vertex.v_color[3] = blend_integer_colors(
                                    model_vertex.v_color[3],
                                    color_comp.color[3]) 
                            index_offset += model._index_count
                    batch.set_index_count_for_frame(index_offset)
                    mesh_instruction = batch.mesh_instruction
                    mesh_instruction.flag_update()

cdef class ScaledPolyRenderer(Renderer):
    '''
    Draws shapes without a texture that can be scaled and tinted with a color.

    Processing Depends On: PositionSystem2D, PolyRenderer

    The renderer draws with the VertexFormat2F4UB:

    .. code-block:: cython

        ctypedef struct VertexFormat2F4UB:
            GLfloat[2] pos
            GLubyte[4] v_color

    '''
    system_names = ListProperty(['scaled_poly_renderer', 'position', 'scale', 'color'])
    '''
    List of the system_id of every system whose components are used in update.
    The order has to be kept: the first is this system itself.
    '''

    system_id = StringProperty('scaled_poly_renderer')
    '''
    Name of this system. It is used in GameWorld.init_gameworld, as the key in
    GameWorld.init_entity, and as the attribute of the entity that returns the
    component.
    '''

    model_format = StringProperty('vertex_format_2f4ub')
    '''
    Name of the vertex format that models for this renderer have to be loaded
    with.
    '''

    vertex_format_size = NumericProperty(sizeof(VertexFormat2F4UB))
    '''Size in bytes of one vertex in the vertex format of this renderer.'''
    
    cdef void* setup_batch_manager(self, Buffer master_buffer) except NULL:
        '''
        Creates the BatchManager with the vertex format of this renderer.
        Called while memory is being allocated.

        Args:
            master_buffer (Buffer): The buffer the batches are allocated
            from.
        '''
        cdef KEVertexFormat batch_vertex_format = KEVertexFormat(
            sizeof(VertexFormat2F4UB), *vertex_format_2f4ub)
        self.batch_manager = BatchManager(
            self.size_of_batches, self.max_batches, self.frame_count, 
            batch_vertex_format, master_buffer, 'triangles', self.canvas,
            [x for x in self.system_names], 
            self.smallest_vertex_count, self.gameworld)
        return <void*>self.batch_manager


    def update(self, force_update, dt):
        '''
        Writes the vertices and indices of every entity that is rendered into
        the batches.

        Args:
            force_update (bool): Needed to redraw batches that are static
            (**static_rendering**).

            dt (float): Time since the last update in seconds.
        '''
        cdef IndexedBatch batch
        cdef list batches
        cdef unsigned int batch_key
        cdef unsigned int index_offset, vert_offset
        cdef RenderStruct* render_comp
        cdef PositionStruct2D* pos_comp
        cdef ScaleStruct2D* scale_comp
        cdef ColorStruct* color_comp
        cdef VertexFormat2F4UB* frame_data
        cdef GLushort* frame_indices
        cdef VertexFormat2F4UB* vertex
        cdef VertexModel model
        cdef GLushort* model_indices
        cdef VertexFormat2F4UB* model_vertices
        cdef VertexFormat2F4UB model_vertex
        cdef unsigned int used, i, ri, component_count, n
        cdef ComponentPointerAggregator entity_components
        cdef BatchManager batch_manager = self.batch_manager
        cdef dict batch_groups = batch_manager.batch_groups
        cdef CMesh mesh_instruction
        cdef MemoryBlock components_block
        cdef void** component_data
        cdef bint static_rendering = self.static_rendering
        
        for batch_key in batch_groups:
            batches = batch_groups[batch_key]
            for batch in batches:
                if not static_rendering or force_update:
                    entity_components = batch.entity_components
                    components_block = entity_components.memory_block
                    used = components_block.used_count
                    component_count = entity_components.count
                    component_data = <void**>components_block.data
                    frame_data = <VertexFormat2F4UB*>batch.get_vbo_frame_to_draw()
                    frame_indices = <GLushort*>batch.get_indices_frame_to_draw()
                    index_offset = 0
                    for i in range(used):
                        ri = i * component_count
                        if component_data[ri] == NULL:
                            continue
                        render_comp = <RenderStruct*>component_data[ri+0]
                        vert_offset = render_comp.vert_index
                        model = <VertexModel>render_comp.model
                        if render_comp.render:
                            pos_comp = <PositionStruct2D*>component_data[ri+1]
                            scale_comp = <ScaleStruct2D*>component_data[ri+2]
                            color_comp = <ColorStruct*>component_data[
                                ri+3]
                            model_vertices = <VertexFormat2F4UB*>(
                                model.vertices_block.data)
                            model_indices = <GLushort*>model.indices_block.data
                            for i in range(model._index_count):
                                frame_indices[i+index_offset] = (
                                    model_indices[i] + vert_offset)
                            for n in range(model._vertex_count):
                                vertex = &frame_data[n + vert_offset]
                                model_vertex = model_vertices[n]
                                vertex.pos[0] = pos_comp.x + (
                                                model_vertex.pos[0] * 
                                                scale_comp.sx)
                                vertex.pos[1] = pos_comp.y + (
                                                model_vertex.pos[1] * 
                                                scale_comp.sy)
                                vertex.v_color[0] = blend_integer_colors(
                                    model_vertex.v_color[0],
                                    color_comp.color[0]) 
                                vertex.v_color[1] = blend_integer_colors(
                                    model_vertex.v_color[1],
                                    color_comp.color[1]) 
                                vertex.v_color[2] = blend_integer_colors(
                                    model_vertex.v_color[2],
                                    color_comp.color[2]) 
                                vertex.v_color[3] = blend_integer_colors(
                                    model_vertex.v_color[3],
                                    color_comp.color[3]) 
                            index_offset += model._index_count
                    batch.set_index_count_for_frame(index_offset)
                    mesh_instruction = batch.mesh_instruction
                    mesh_instruction.flag_update()


cdef class LerpScaledPolyRenderer(Renderer):
    '''
    Draws shapes without a texture that can be scaled and tinted with a color,
    at a position between the last and the current one. This keeps movement
    smooth when a frame falls between two updates. It needs a second
    PositionSystem2D with the system_id last_position, which the game has to
    keep up to date.

    Processing Depends On: PositionSystem2D, PolyRenderer

    The renderer draws with the VertexFormat2F4UB:

    .. code-block:: cython

        ctypedef struct VertexFormat2F4UB:
            GLfloat[2] pos
            GLubyte[4] v_color

    '''
    system_names = ListProperty(['scaled_poly_renderer', 'position',
                                 'last_position', 'scale', 'color'])
    '''
    List of the system_id of every system whose components are used in update.
    The order has to be kept: the first is this system itself.
    '''

    system_id = StringProperty('scaled_poly_renderer')
    '''
    Name of this system. It is used in GameWorld.init_gameworld, as the key in
    GameWorld.init_entity, and as the attribute of the entity that returns the
    component.
    '''

    model_format = StringProperty('vertex_format_2f4ub')
    '''
    Name of the vertex format that models for this renderer have to be loaded
    with.
    '''

    vertex_format_size = NumericProperty(sizeof(VertexFormat2F4UB))
    '''Size in bytes of one vertex in the vertex format of this renderer.'''

    cdef void* setup_batch_manager(self, Buffer master_buffer) except NULL:
        '''
        Creates the BatchManager with the vertex format of this renderer.
        Called while memory is being allocated.

        Args:
            master_buffer (Buffer): The buffer the batches are allocated
            from.
        '''
        cdef KEVertexFormat batch_vertex_format = KEVertexFormat(
            sizeof(VertexFormat2F4UB), *vertex_format_2f4ub)
        self.batch_manager = BatchManager(
            self.size_of_batches, self.max_batches, self.frame_count,
            batch_vertex_format, master_buffer, 'triangles', self.canvas,
            [x for x in self.system_names],
            self.smallest_vertex_count, self.gameworld)
        return <void*>self.batch_manager


    def update(self, force_update, dt):
        '''
        Writes the vertices and indices of every entity that is rendered into
        the batches.

        Args:
            force_update (bool): Needed to redraw batches that are static
            (**static_rendering**).

            dt (float): Time since the last update in seconds.
        '''
        cdef IndexedBatch batch
        cdef list batches
        cdef unsigned int batch_key
        cdef unsigned int index_offset, vert_offset
        cdef RenderStruct* render_comp
        cdef PositionStruct2D* pos_comp
        cdef PositionStruct2D* last_pos_comp
        cdef ScaleStruct2D* scale_comp
        cdef ColorStruct* color_comp
        cdef VertexFormat2F4UB* frame_data
        cdef GLushort* frame_indices
        cdef VertexFormat2F4UB* vertex
        cdef VertexModel model
        cdef GLushort* model_indices
        cdef VertexFormat2F4UB* model_vertices
        cdef VertexFormat2F4UB model_vertex
        cdef unsigned int used, i, ri, component_count, n
        cdef ComponentPointerAggregator entity_components
        cdef BatchManager batch_manager = self.batch_manager
        cdef dict batch_groups = batch_manager.batch_groups
        cdef CMesh mesh_instruction
        cdef MemoryBlock components_block
        cdef void** component_data
        cdef bint static_rendering = self.static_rendering
        cdef float update_speed = self.gameworld.update_time
        cdef float leftover = (dt - update_speed)/update_speed
        for batch_key in batch_groups:
            batches = batch_groups[batch_key]
            for batch in batches:
                if not static_rendering or force_update:
                    entity_components = batch.entity_components
                    components_block = entity_components.memory_block
                    used = components_block.used_count
                    component_count = entity_components.count
                    component_data = <void**>components_block.data
                    frame_data = <VertexFormat2F4UB*>batch.get_vbo_frame_to_draw()
                    frame_indices = <GLushort*>batch.get_indices_frame_to_draw()
                    index_offset = 0
                    for i in range(used):
                        ri = i * component_count
                        if component_data[ri] == NULL:
                            continue
                        render_comp = <RenderStruct*>component_data[ri+0]
                        vert_offset = render_comp.vert_index
                        model = <VertexModel>render_comp.model
                        if render_comp.render:
                            pos_comp = <PositionStruct2D*>component_data[ri+1]
                            last_pos_comp = <PositionStruct2D*>(
                                component_data[ri+2])
                            scale_comp = <ScaleStruct2D*>component_data[ri+3]
                            color_comp = <ColorStruct*>(
                                component_data[ri+4])
                            model_vertices = <VertexFormat2F4UB*>(
                                model.vertices_block.data)
                            model_indices = <GLushort*>model.indices_block.data
                            for i in range(model._index_count):
                                frame_indices[i+index_offset] = (
                                    model_indices[i] + vert_offset)
                            for n in range(model._vertex_count):
                                vertex = &frame_data[n + vert_offset]
                                model_vertex = model_vertices[n]
                                vertex.pos[0] = lerp(last_pos_comp.x,
                                                     pos_comp.x,
                                                     leftover) + \
                                                (model_vertex.pos[0] *
                                                 scale_comp.sx)
                                vertex.pos[1] = lerp(last_pos_comp.y,
                                                     pos_comp.y,
                                                     leftover) + \
                                                (model_vertex.pos[1] *
                                                 scale_comp.sy)
                                vertex.v_color[0] = blend_integer_colors(
                                    model_vertex.v_color[0],
                                    color_comp.color[0])
                                vertex.v_color[1] = blend_integer_colors(
                                    model_vertex.v_color[1],
                                    color_comp.color[1])
                                vertex.v_color[2] = blend_integer_colors(
                                    model_vertex.v_color[2],
                                    color_comp.color[2])
                                vertex.v_color[3] = blend_integer_colors(
                                    model_vertex.v_color[3],
                                    color_comp.color[3])
                            index_offset += model._index_count
                    batch.set_index_count_for_frame(index_offset)
                    mesh_instruction = batch.mesh_instruction
                    mesh_instruction.flag_update()



Factory.register('Renderer', cls=Renderer)
Factory.register('RotateRenderer', cls=RotateRenderer)
Factory.register('RotateScaleRenderer', cls=RotateScaleRenderer)
Factory.register('RotateColorRenderer', cls=RotateColorRenderer)
Factory.register('RotateColorScaleRenderer', cls=RotateColorScaleRenderer)
Factory.register('ColorRenderer', cls=ColorRenderer)
Factory.register('PolyRenderer', cls=PolyRenderer)
Factory.register('RotatePolyRenderer', cls=RotatePolyRenderer)
Factory.register('ColorPolyRenderer', cls=ColorPolyRenderer)
Factory.register('ScaledPolyRenderer', cls=ScaledPolyRenderer)
Factory.register('RotateColorScalePolyRenderer', cls=RotateColorScalePolyRenderer)
Factory.register('LerpScaledPolyRenderer', cls=LerpScaledPolyRenderer)