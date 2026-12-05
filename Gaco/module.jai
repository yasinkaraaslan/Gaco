#module_parameters (BACKEND := DEFAULT_BACKEND, DEBUG := false, REQUEST_HIGH_PERFORMANCE_GPU := true, GRAPHICAL_ERRORS := true) {
    Backend_Type :: enum u32 {
        OpenGL    :: 0;
        D3D11     :: 1;
        Metal     :: 2;
        OpenGL_ES :: 3;
    };

    DEFAULT_BACKEND :: #run -> Backend_Type {
        // TODO(Yasin): GLES backend for Android
        // TODO(Yasin): Metal backend if I can get my hands on a mac

        #if      OS == .WINDOWS || OS == .XBOX    return .D3D11;
        else #if OS == .LINUX   || OS == .ANDROID return .OpenGL;
        else #if OS == .MACOS   || OS == .IOS     return .Metal;
    }

    //
    // Note that you have to add this to your main program to enable DEBUG while using the D3D11 backend:
    // D3D11 :: #import "d3d11"()(INCLUDE_DEBUG_BINDINGS=true);
    //
}

Input_Element :: struct {
    semantic:        string;
    semantic_index:  u16;
    location:        u16;
    input_slot:      u8; // 0 = vertex, 1 = instance
    row_count:       u8 = 1;
    offset:          u16;
    step_rate:       u16;
    format:          Format;
}

Input_Layout :: struct {
    elements:  []Input_Element;
}

Shader_Bytecode :: struct {
    mappings: []Texture_Sampler_Mapping; // Only used for OpenGL SPIR-V backend
    input_layout: Input_Layout;
    vs: string;
    fs: string;
    cs: string;
}

Shader_Type :: enum_flags u8 {
    Unspecified :: 0;
    Vertex :: 1;
    Fragment;
    Compute;
};

Primitive_Type :: enum u32 {
    Line_List;
    Line_Strip;

    Triangle_List;
    Triangle_Strip;
}

// We use HLSL naming here since we expect it to be used for all backends.
Buffer_Type :: enum u32 {
    Vertex;
    Index;
    Constant;
    Copy;

    Indirect;
    Structured;
    Structured_RW;
}

Buffer_Usage :: enum u32 {
    Default;
    Dynamic;
    Immutable;
}

// Use this in create_buffer maybe?
Map_Flags :: enum_flags u32 {
    Read;
    Write;
    Non_Blocking;
}

Texture_Flags :: enum_flags u32 {
    None :: 0;
    Cubemap :: 1;
    Sampled;
    Generate_Mips;
    Is_3D;
    Multisample;
    Render_Target;
    Copy; // This actually makes the 'Texture' a pixel buffer object on OpenGL and a staging texture on D3D11.
    Compute_RW; // RWTexture2D
}

Format :: enum u16 {
    Unknown :: 0;

    // Fixed point formats.
    R8      :: 1;
    RG8;
    RGBA8;
    RGBA8_SRGB;
    BGRA8;
    BGRA8_SRGB;
    B5G6R5;
    RGB10A2;
    R16;

    // Floating point formats.
    R16F;
    RG16F;
    RGBA16F;
    R32F;
    RG32F;
    RGB32F;
    RGBA32F;
    RG11B10F;
    RGB9E5F;

    // Integer formats.
    R16I;
    RG16I;
    RGBA16I;
    R32I;
    RG32I;
    RGB32I;
    RGBA32I;

    // Unsigned integer formats
    R16U;
    RG16U;
    RGBA16U;
    R32U;
    RG32U;
    RGB32U;
    RGBA32U;

    // Block compression formats.
    BC1;
    BC1_SRGB;
    BC2;
    BC2_SRGB;
    BC3;
    BC3_SRGB;
    BC4U;
    BC4S;
    BC5U;
    BC5S;
    BC6UF; // Unsigned float16
    BC6SF; // Signed float16
    BC7;
    BC7_SRGB;

    // Depth formats.
    D16;
    D24S8;
    D32F;
    D32FS8;
}

Sampler_Filtering :: enum u32 {
    Linear;
    Nearest;
}

Sampler_Edge_Handling :: enum u32 {
    Wrap;
    Mirror;
    Clamp;
    Border;
}

Compare_Op :: enum u8 {
    None  :: 0;
    Never :: 1;
    Less;
    Equal;
    Less_Equal;
    Greater;
    Not_Equal;
    Greater_Equal;
    Always;
}

Stencil_Op :: enum u8 {
    Keep :: 1;
    Zero;
    Replace;
    Incr;
    Decr;
    Invert;
    Incr_Wrap;
    Decr_Wrap;
}

Blend :: enum u8 {
    Zero;
    One;
    Src_Color;
    Inv_Src_Color;
    Src_Alpha;
    Inv_Src_Alpha;
    Dest_Alpha;
    Inv_Dest_Alpha;
    Dest_Color;
    Inv_Dest_Color;
    Src_Alpha_Sat;
    Blend_Factor; // You pass it to the procedure
    Inv_Blend_Factor;
    Src1_Color;
    Inv_Src1_Color;
    Src1_Alpha;
    Inv_Src1_Alpha;
}

Blend_Op :: enum u8 {
    Add :: 1;
    Subtract;
    Rev_Subtract;
    Min;
    Max;
}

Fill_Mode :: enum u8 {
    Wireframe :: 2;
    Solid     :: 3;
}

Cull_Mode :: enum u8 {
    None  :: 1;
    Front;
    Back;
}

Rasterizer_Desc :: struct {
    fill_mode               := Fill_Mode.Solid;
    cull_mode               := Cull_Mode.Back;
    front_counter_clockwise := false;
    depth_bias              : s32 = 0;
    depth_bias_clamp        := 0.0;
    slope_scaled_depth_bias := 0.0;
    depth_clip_enable       := true;
    scissor_enable          := false;
    antialiased_line_enable := false;
}

Blend_Write_Mask :: enum_flags u8 {
    Red    :: 1;
    Green  :: 2;
    Blue   :: 4;
    Alpha  :: 8;
    All    :: 15;
}

// Helper struct for creating Draw_Indirect buffers.
// This is same for all the rendering APIs out there.
Draw_Indirect_Args :: struct(indexed: bool) {
    count: u32;
    instance_count: u32;
    first: u32;
    #if indexed {
        base_vertex: s32;
    }
    first_instance: u32;
}


Depth_Stencil_Desc :: struct {
    depth_enable := true;
    depth_write := true;
    depth_func := Compare_Op.Less_Equal;

    stencil_enable := true;
    stencil_read_mask : u8 = 0xFF;
    stencil_write_mask: u8 = 0xFF;

    front_face := Stencil_Face_Desc.{};
    back_face := Stencil_Face_Desc.{};
}

Stencil_Face_Desc :: struct {
    fail_op, depth_fail_op, pass_op := Stencil_Op.Keep;
    compare_op := Compare_Op.Always;
}

Blend_Desc :: struct {
    blend_enable     := false;
    src_blend        := Blend.One;
    dest_blend       := Blend.Zero;
    blend_op         := Blend_Op.Add;
    src_blend_alpha  := Blend.One;
    dest_blend_alpha := Blend.Zero;
    blend_op_alpha   := Blend_Op.Add;
    write_mask       := Blend_Write_Mask.All;
    alpha_to_coverage_enable := false;
}

Viewport_Desc :: struct {
    x, y, width, height: float;
    near_depth := 0.0;
    far_depth := 1.0;
}

Clear_Flags :: enum_flags u32 {
    None :: 0;
    Color :: 1;
    Depth;
    Stencil;
}

Rect :: struct {
    x, y, width, height: s32;
}

Box :: struct {
    x, y, z: s32;
    width, height, depth: s32;
}

// This is used for SPIR-V files because the sampler and texture indices
// are the same in OpenGL so we have to have a system to map our separate
// sampler and texture indices.
Texture_Sampler_Mapping :: struct {
    mapped_index: u8;
    texture_index: u8;
    sampler_index: u8;
    stage: Shader_Type;

    NO_SAMPLER :: 0xFF;
}

compile_shader :: inline (file_name: string, output_file_name: string, type: Shader_Type, defines := string.[]) -> bool {
    push_allocator(temp);
    source, ok := read_entire_file(file_name, zero_terminated=true);
    if !ok return false;

    file_data:, ok = compile_shader_from_memory(source, type, file_name, defines);
    if !ok return false;

    return write_entire_file(output_file_name, file_data);
}

compile_shader_from_memory :: (source: string, type: Shader_Type, debug_file_name: string, defines := string.[]) -> string, bool {
    bytecode, ok := compile_shader_to_bytecode(source, type, debug_file_name, defines,, temp);
    if !ok return "", false;

    header := Shader_Header.{
        magic = GACO_SHADER_MAGIC,
        version = GACO_SHADER_VERSION,
        backend = EXPECTED_SHADER_BACKEND,
        type = type,
        mapping_count = cast(u16)bytecode.mappings.count,
        input_element_count = cast(s16)bytecode.input_layout.elements.count,
        vs_size = xx bytecode.vs.count,
        fs_size = xx bytecode.fs.count,
        cs_size = xx bytecode.cs.count,
    };

    sb: String_Builder;
    append(*sb, cast(*u8)*header, size_of(Shader_Header));
    append(*sb, cast(*u8)bytecode.mappings.data, bytecode.mappings.count * size_of(Texture_Sampler_Mapping));
    for bytecode.input_layout.elements {
        append(*sb, cast(*u8)*it.semantic.count, size_of(u32));
        append(*sb, it.semantic);
        append(*sb, (*it).(*u8) + size_of(string), size_of(Input_Element) - size_of(string));
    }
    append(*sb, bytecode.vs);
    append(*sb, bytecode.fs);
    append(*sb, bytecode.cs);
    return builder_to_string(*sb), true;
}

load_shader :: inline (file_name: string) -> Shader {
    source, ok := read_entire_file(file_name,, temp);
    if !ok  return .{};
    return load_shader_from_memory(source, file_name);
}

load_shader_from_memory :: (source: string, debug_name := "") -> Shader {
    if source.count < size_of(Shader_Header) {
        gaco_error("Shader file is too small to contain a header.");
        return .{};
    }

    cursor := source.data;
    header := (cast(*Shader_Header)cursor).*;

    if header.magic != GACO_SHADER_MAGIC {
        gaco_error("Shader magic is wrong! Expected: % Got: %", formatInt(GACO_SHADER_MAGIC, 16), formatInt(header.magic, 16));
        return .{};
    }

    if header.version != GACO_SHADER_VERSION {
        gaco_error("Shader version is incompatible! Expected: % Got: %. Please recompile your shaders.", GACO_SHADER_VERSION, header.version);
        return .{};
    }

    if header.backend != EXPECTED_SHADER_BACKEND {
        gaco_error("Shader backend is incompatible! Expected: % Got: %. Please recompile your shaders.", EXPECTED_SHADER_BACKEND, header.backend);
        return .{};
    }

    bytecode: Shader_Bytecode;

    cursor += size_of(Shader_Header);
    bytecode.mappings.data = cast(*Texture_Sampler_Mapping)cursor;
    bytecode.mappings.count = header.mapping_count;

    cursor += header.mapping_count * size_of(Texture_Sampler_Mapping);

    elements: [..]Input_Element;
    elements.allocator = temp;
    array_reserve(*elements, header.input_element_count);

    for 0..header.input_element_count-1 {
        INLINE_ELEMENT_SIZE :: size_of(Input_Element) - size_of(string);
        semantic_length := cursor.(*u32).*;
        cursor += size_of(u32);

        element := array_add(*elements);
        element.semantic.data = cursor;
        element.semantic.count = semantic_length;

        cursor += semantic_length;
        memcpy(element.(*void) + size_of(string), cursor, INLINE_ELEMENT_SIZE);
        cursor += INLINE_ELEMENT_SIZE;
    }

    bytecode.input_layout.elements = elements;

    bytecode.vs.data = cursor;
    bytecode.vs.count = header.vs_size;

    cursor += header.vs_size;
    bytecode.fs.data = cursor;
    bytecode.fs.count = header.fs_size;

    cursor += header.fs_size;
    bytecode.cs.data = cursor;
    bytecode.cs.count = header.cs_size;

    return load_shader_from_bytecode(bytecode, header.type, debug_name);
}

set_shader :: inline (shader: Shader) {
    set_shader(shader, shader.type);
}

create_buffer :: inline (data: $T, $type: Buffer_Type, usage := Buffer_Usage.Default) -> Buffer(type) {
    data_pointer : *void = ---;
    DATA_INFO :: type_info(T);
    count, stride: u32;

    #if DATA_INFO.type == .ARRAY {
        #if type == .Index {
            #assert DATA_INFO.element_type == type_info(u32) || DATA_INFO.element_type == type_info(u16) "Index buffers can only be created with u16 or u32 arrays.";
        }

        stride = cast(u32)size_of(type_of(data[0]));
        count = cast(u32)data.count;
        data_pointer = data.data;
    }
    else {
        #assert type != .Index "Index buffers can only be created with u16 or u32 arrays.";

        stride = cast(u32)size_of(type_of(data));
        count = 1;
        data_pointer = *data;
    }
    return create_buffer(data_pointer, count, stride, type, usage);
}

create_texture_from_file :: inline (file_name: string, mip_levels: u32 = 1, format := Format.RGBA8, flags := Texture_Flags.Sampled) -> Texture {
    bytes, ok := read_entire_file(file_name,, temp);
    if !ok return .{};

    return create_texture_from_memory(bytes, mip_levels, format, flags);
}

create_texture_from_memory :: (memory: string, mip_levels: u32 = 1, format := Format.RGBA8, flags := Texture_Flags.Sampled) -> Texture {
    width, height, file_channels: s32;

    buffer := stbi_load_from_memory(memory.data, cast(s32)memory.count, *width, *height, *file_channels, format_to_channels(format));
    defer if buffer stbi_image_free(buffer);

    if !buffer {
        gaco_error("Failed to load image from memory.");
        return .{};
    }

    return create_texture(.[buffer], cast(u32)width, cast(u32)height, 1, mip_levels, format, flags);
}

create_texture_array_from_files :: (file_names: []string, mip_levels: u32 = 1, format := Format.RGBA8, flags := Texture_Flags.Sampled) -> Texture {
    data := NewArray(file_names.count, *u8,, temp);
    defer for data {
        if it stbi_image_free(it);
    }

    texture_width, texture_height: u32;

    for file_names {
        bytes, ok := read_entire_file(it,, temp);
        if !ok {
            gaco_error("Failed to read file for texture array: %", it);
            return .{};
        }

        width, height, file_channels: s32;
        data[it_index] = stbi_load_from_memory(bytes.data, cast(s32)bytes.count, *width, *height, *file_channels, format_to_channels(format));

        if !data[it_index] {
            gaco_error("STBI Failed to decode image for texture array: %", it);
            return .{};
        }

        if it_index == 0 {
            texture_width  = cast(u32)width;
            texture_height = cast(u32)height;
        } else if cast(u32)width != texture_width || cast(u32)height != texture_height {
            gaco_error("Texture array mismatch: % dimensions do not match the first slice.", it);
            return .{};
        }
    }

    count := cast(u32)file_names.count;
    if flags & .Cubemap {
        if count == 0 || count % 6 != 0 {
            gaco_error("Cubemaps require six images per cube. Got % images.", count);
            return .{};
        }
        // create_texture takes a cube count for cubemaps; the input data still
        // contains one image for every face.
        count /= 6;
    }
    return create_texture(data, texture_width, texture_height, count, mip_levels, format, flags);
}

// Use write_buffer for buffers with .Dynamic usage and update_buffer for those with .Default usage.
write_buffer :: inline (buffer: *Buffer, data: $T) {
    data_pointer: *void = ---;
    size: s64 = ---;
    #if type_info(T).type == .ARRAY {
        ELEMENT_SIZE :: size_of(type_of(data[0]));
        if ELEMENT_SIZE != buffer.stride {
            buffer.stride = ELEMENT_SIZE;
        }
        data_pointer = data.data;
        size = data.count * ELEMENT_SIZE;
    }
    else {
        data_pointer = *data;
        size = size_of(T);
    }
    write_buffer(buffer, data_pointer, ifx size < buffer.size else buffer.size);
}

// Allocates on temp
// NOTE(Yasin): This creates a huge performance penalty.
// So it's advised to use this only when debugging.
read_buffer :: (buffer: *Buffer, copy_buffer_to_use: *Buffer(.Copy) = null) -> *void {
    buffer_to_map: *Buffer(.Copy) = ---;
    temp_copy_buffer: Buffer(.Copy);
    defer if is_valid(temp_copy_buffer) destroy_buffer(*temp_copy_buffer);

    if copy_buffer_to_use {
        buffer_to_map = copy_buffer_to_use;
    }
    else {
        #if buffer.type == .Copy {
            buffer_to_map = buffer;
        }
        else {
            temp_copy_buffer = create_buffer(null, buffer.size / buffer.stride, buffer.stride, .Copy);
            buffer_to_map = *temp_copy_buffer;
        }
    }

    copy_buffer(buffer, buffer_to_map);

    data := alloc(buffer.size,, temp);

    mapped_data := map_buffer(buffer_to_map, .Read);
    memcpy(data, mapped_data, buffer.size);
    unmap_buffer(buffer_to_map);
    return data;
}

create_sampler :: inline (filtering := Sampler_Filtering.Linear, edge_handling := Sampler_Edge_Handling.Clamp, border_color := Vector4.{0,0,0,0}, max_anisotropy: u32 = 1, compare_op := Compare_Op.None, debug_name := "") -> Sampler {
    return create_sampler(filtering, filtering, filtering, edge_handling, edge_handling, edge_handling, border_color, max_anisotropy, compare_op, debug_name);
}

set_rasterizer_state :: inline (desc: Rasterizer_Desc) {
    if gaco_state.rasterizer == desc return;

    gaco_state.rasterizer = desc;
    backend_set_rasterizer_state(desc);
}

set_blend_state :: inline (desc: Blend_Desc, alpha_to_coverage_enable := false, blend_factor := Vector4.{}, sample_mask: u32 = 0xFFFF_FFFF) {
    if !gaco_state.independent_blend
        && gaco_state.blend_count == 1
        && gaco_state.blends[0] == desc
        && gaco_state.alpha_to_coverage == alpha_to_coverage_enable
        && gaco_state.blend_factor == blend_factor
        && gaco_state.sample_mask == sample_mask return;

    gaco_state.independent_blend = false;
    gaco_state.blend_count = 1;
    gaco_state.blends[0] = desc;
    gaco_state.alpha_to_coverage = alpha_to_coverage_enable;
    gaco_state.blend_factor = blend_factor;
    gaco_state.sample_mask = sample_mask;

    backend_set_blend_state(desc, alpha_to_coverage_enable, blend_factor, sample_mask);
}

set_blend_states :: inline (descs: []Blend_Desc, alpha_to_coverage_enable := false, blend_factor := Vector4.{}, sample_mask: u32 = 0xFFFF_FFFF) {
    assert(descs.count <= 8);

    if gaco_state.independent_blend
        && gaco_state.blend_count == descs.count
        && gaco_state.alpha_to_coverage == alpha_to_coverage_enable
        && gaco_state.blend_factor == blend_factor
        && gaco_state.sample_mask == sample_mask
        && memcmp(gaco_state.blends.data, descs.data, size_of(Blend_Desc) * descs.count) == 0 return;

    gaco_state.independent_blend = true;
    gaco_state.blend_count = descs.count;
    memcpy(gaco_state.blends.data, descs.data, size_of(Blend_Desc) * descs.count);
    gaco_state.alpha_to_coverage = alpha_to_coverage_enable;
    gaco_state.blend_factor = blend_factor;
    gaco_state.sample_mask = sample_mask;

    backend_set_blend_states(descs, alpha_to_coverage_enable, blend_factor, sample_mask);
}

set_depth_stencil_state :: inline (desc: Depth_Stencil_Desc, stencil_ref: u8 = 0xFF) {
    if gaco_state.depth_stencil == desc && gaco_state.stencil_ref == stencil_ref return;

    gaco_state.depth_stencil = desc;
    gaco_state.stencil_ref = stencil_ref;

    backend_set_depth_stencil_state(desc, stencil_ref);
}

set_viewport :: inline (desc: Viewport_Desc) {
    if gaco_state.viewport == desc return;

    gaco_state.viewport = desc;
    backend_set_viewport(desc);
}

set_scissor :: inline (desc: Rect) {
    if gaco_state.scissor == desc return;

    gaco_state.scissor = desc;
    backend_set_scissor(desc);
}

set_render_target :: inline (render_target: Render_Target) {
    if gaco_state.render_target == render_target return;

    gaco_state.render_target = render_target;
    backend_set_render_target(render_target);
}

set_primitive_type :: inline (primitive_type: Primitive_Type) {
    if gaco_state.primitive_type == primitive_type return;

    gaco_state.primitive_type = primitive_type;
    backend_set_primitive_type(primitive_type);
}

push_rasterizer_state :: (desc: Rasterizer_Desc, caller_scope := #scope_caller) #expand {
    saved_rs := gaco_state.rasterizer;
    set_rasterizer_state(desc);
    defer,scope(caller_scope) set_rasterizer_state(saved_rs);
}

push_depth_stencil_state :: (desc: Depth_Stencil_Desc, stencil_ref: u8 = 0xFF, caller_scope := #scope_caller) #expand {
    saved_ds  := gaco_state.depth_stencil;
    saved_ref := gaco_state.stencil_ref;
    set_depth_stencil_state(desc, stencil_ref);
    defer,scope(caller_scope) set_depth_stencil_state(saved_ds, saved_ref);
}

push_blend_state :: (desc: Blend_Desc, alpha_to_coverage_enable := false, blend_factor := Vector4.{}, sample_mask: u32 = 0xFFFF_FFFF, caller_scope := #scope_caller) #expand {
    saved_independent := gaco_state.independent_blend;
    saved_count       := gaco_state.blend_count;
    saved_blends      := gaco_state.blends;
    saved_a2c         := gaco_state.alpha_to_coverage;
    saved_factor      := gaco_state.blend_factor;
    saved_mask        := gaco_state.sample_mask;

    set_blend_state(desc, alpha_to_coverage_enable, blend_factor, sample_mask);

    defer,scope(caller_scope) {
        if saved_independent {
            slice: []Blend_Desc;
            slice.data = saved_blends.data;
            slice.count = saved_count;
            set_blend_states(slice, saved_a2c, saved_factor, saved_mask);
        } else {
            set_blend_state(saved_blends[0], saved_a2c, saved_factor, saved_mask);
        }
    }
}

push_viewport :: (desc: Viewport_Desc, caller_scope := #scope_caller) #expand {
    saved_viewport := gaco_state.viewport;
    set_viewport(desc);
    defer,scope(caller_scope) set_viewport(saved_viewport);
}

push_scissor :: (desc: Rect, caller_scope := #scope_caller) #expand {
    saved_scissor := gaco_state.scissor;
    set_scissor(desc);
    defer,scope(caller_scope) set_scissor(saved_scissor);
}

push_render_target :: (render_target: Render_Target, caller_scope := #scope_caller) #expand {
    saved_rt := gaco_state.render_target;
    set_render_target(render_target);
    defer,scope(caller_scope) set_render_target(saved_rt);
}

push_primitive_type :: (primitive_type: Primitive_Type, caller_scope := #scope_caller) #expand {
    saved_pt := gaco_state.primitive_type;
    set_primitive_type(primitive_type);
    defer,scope(caller_scope) set_primitive_type(saved_pt);
}

debug_region :: (name: string, caller_scope := #scope_caller) #expand {
    begin_debug_region(name);
    defer,scope(caller_scope) end_debug_region();
}

get_bytes_per_block :: inline (format: Format) -> u32 {
    return TEXTURE_BYTES_PER_BLOCK[format];
}

free :: (bytecode: Shader_Bytecode) {
    if bytecode.mappings array_free(bytecode.mappings);

    for bytecode.input_layout.elements {
        if it.semantic free(it.semantic);
    }

    if bytecode.input_layout.elements array_free(bytecode.input_layout.elements);
    if bytecode.vs  free(bytecode.vs);
    if bytecode.fs  free(bytecode.fs);
    if bytecode.cs  free(bytecode.cs);
}

gaco_state : struct {
    viewport: Viewport_Desc;
    scissor: Rect;
    rasterizer: Rasterizer_Desc;

    independent_blend: bool;
    blends: [8]Blend_Desc;
    blend_count: int = 1;
    alpha_to_coverage: bool;
    blend_factor: Vector4;
    sample_mask: u32;

    depth_stencil: Depth_Stencil_Desc;
    stencil_ref: u8 = 0xFF;

    render_target: Render_Target;
    primitive_type: Primitive_Type;
}

Shader_Header :: struct {
    magic: u32;
    version: u32;
    backend: Shader_Backend;
    type: Shader_Type;
    mapping_count: u16; // Only used for SPIR-V
    input_element_count: s16; // Signed so if we do 0..count-1 it works
    vs_size: u32;
    fs_size: u32;
    cs_size: u32;
}

#if BACKEND == {
case .D3D11;
    #load "backends/d3d11.jai";
case .OpenGL;
    #load "backends/opengl.jai";

    #import,dir "modules/spirv_reflect";
    DXC :: #import,dir "modules/dxc_compiler";
    #if OS == .LINUX {
        #import,dir "modules/EGL";
    }
case .OpenGL_ES;
    #load "backends/opengl_es.jai";

    #import,dir "modules/spirv_reflect";
    DXC :: #import,dir "modules/dxc_compiler";
    #if OS == .LINUX {
        #import,dir "modules/EGL";
    }
case .Metal;
    #load "backends/metal.jai";
}


operator == :: (a: Rasterizer_Desc, b: Rasterizer_Desc) -> bool {
    return a.fill_mode == b.fill_mode
        && a.cull_mode == b.cull_mode
        && a.front_counter_clockwise == b.front_counter_clockwise
        && a.depth_bias == b.depth_bias
        && a.depth_bias_clamp == b.depth_bias_clamp
        && a.slope_scaled_depth_bias == b.slope_scaled_depth_bias
        && a.depth_clip_enable == b.depth_clip_enable
        && a.scissor_enable == b.scissor_enable
        && a.antialiased_line_enable == b.antialiased_line_enable;
}

operator == :: (a: Stencil_Face_Desc, b: Stencil_Face_Desc) -> bool {
    return a.fail_op == b.fail_op
        && a.depth_fail_op == b.depth_fail_op
        && a.pass_op == b.pass_op
        && a.compare_op == b.compare_op;
}

operator == :: (a: Depth_Stencil_Desc, b: Depth_Stencil_Desc) -> bool {
    return a.depth_enable == b.depth_enable
        && a.depth_write == b.depth_write
        && a.depth_func == b.depth_func
        && a.stencil_enable == b.stencil_enable
        && a.stencil_read_mask == b.stencil_read_mask
        && a.stencil_write_mask == b.stencil_write_mask
        && a.front_face == b.front_face
        && a.back_face == b.back_face;
}

operator == :: (a: Blend_Desc, b: Blend_Desc) -> bool {
    return a.blend_enable == b.blend_enable
        && a.src_blend == b.src_blend
        && a.dest_blend == b.dest_blend
        && a.blend_op == b.blend_op
        && a.src_blend_alpha == b.src_blend_alpha
        && a.dest_blend_alpha == b.dest_blend_alpha
        && a.blend_op_alpha == b.blend_op_alpha
        && a.write_mask == b.write_mask
        && a.alpha_to_coverage_enable == b.alpha_to_coverage_enable;
}

operator == :: (a: Viewport_Desc, b: Viewport_Desc) -> bool {
    return a.x == b.x
        && a.y == b.y
        && a.width == b.width
        && a.height == b.height
        && a.near_depth == b.near_depth
        && a.far_depth == b.far_depth;
}

operator == :: (a: Rect, b: Rect) -> bool {
    return a.x == b.x
        && a.y == b.y
        && a.width == b.width
        && a.height == b.height;
}

operator == :: (a: Box, b: Box) -> bool {
    return a.x == b.x
        && a.y == b.y
        && a.z == b.z
        && a.width == b.width
        && a.height == b.height
        && a.depth == b.depth;
}

#scope_module

#if REQUEST_HIGH_PERFORMANCE_GPU && OS == .WINDOWS {
    #program_export
    NvOptimusEnablement: u32 = 1;
    #program_export
    AmdPowerXpressRequestHighPerformance: s32 = 1;
}

Shader_Backend :: enum u8 {
    Unspecified :: 0;
    DXBC :: 1;
    SPIR_V;
    GLSL_ES;
}

EXPECTED_SHADER_BACKEND :: #run -> Shader_Backend {
    #if BACKEND == {
        case .D3D11;     return .DXBC;
        case .OpenGL;    return .SPIR_V;
        case .OpenGL_ES; return .GLSL_ES;
        case;            return .Unspecified;
    }
}

GACO_SHADER_MAGIC :: 0x4F434147; // "GACO"
GACO_SHADER_VERSION :: 2;
VS_ENTRY_POINT :: "vertex_main";
FS_ENTRY_POINT :: "fragment_main";
CS_ENTRY_POINT :: "compute_main";

INSTANCE_PREFIX :: "INST_";

format_to_channels :: (format: Format) -> s32 {
    if format == {
        case .R8;         return 1;
        case .RG8;        return 2;
        case .RGBA8;      return 4;
        case .RGBA8_SRGB; return 4;
        case .BGRA8;      return 4;
        case .BGRA8_SRGB; return 4;
        case;             return 4;
    };
}

// This name wouldn't make sense if the enum values jump, but whatever.
enum_count :: ($T: Type) -> s64 {
    low, high := enum_range_given_info(type_info(T));
    return high + 1;
}

is_block_compression :: inline (format: Format) -> bool {
    return format >= .BC1 && format <= .BC7_SRGB;
}

block_size :: inline (texture: Texture) -> block_width: u32, block_height: u32 {
    block_width, block_height := block_size(texture.width, texture.height, texture.format);
    return block_width, block_height;
}

block_size :: inline (width: u32, height: u32, format: Format) -> block_width: u32, block_height: u32 {
    if !is_block_compression(format)
        return width, height;
    return (width + 3) / 4, (height + 3) / 4;
}

max_mip_levels :: inline (width: u32, height: u32) -> u32 {
    mip_levels: u32 = 0;
    max_dim := max(width, height);
    while max_dim > 0 {
        mip_levels += 1;
        max_dim >>= 1;
    }
    return mip_levels;
}

get_semantic_info :: (semantic: string) -> is_instance: bool, step_rate: u32 {
    if starts_with(semantic, INSTANCE_PREFIX) {
        step_rate: u32 = 1;

        // Get step rate from the semantic
        // NOTE(Yasin): If the numbered characters are the last ones (e.g. TEXTURE0, INST_3)
        // then the number gets passed as semantic index and cannot be seen by this code.

        c := INSTANCE_PREFIX.count;
        if c < semantic.count && is_digit(semantic[c]) { // INST_2_*
            s := advance(semantic, c);
            step_rate=, success, remainder := string_to_int(s, T = u32);
            assert(success);
        }

        return true, step_rate;
    }
    return false, 0;
}

// Number of components in an input format (1-4).
format_component_count :: (format: Format) -> u8 {
    if format == {
    case .R8;   #through; case .R16;  #through; case .R16F; #through; case .R32F; #through;
    case .R16I; #through; case .R32I; #through; case .R16U; #through; case .R32U;
        return 1;
    case .RG8;  #through; case .RG16F; #through; case .RG32F; #through;
    case .RG16I; #through; case .RG32I; #through; case .RG16U; #through; case .RG32U;
        return 2;
    case .RGB32F; #through; case .RGB32I; #through; case .RGB32U;
        return 3;
    };
    return 4;
}

// Bytes per component for an input format.
format_scalar_bytes :: (format: Format) -> u32 {
    if format == {
    case .R8;   #through; case .RG8; #through; case .RGBA8; #through; case .RGBA8_SRGB; #through;
    case .BGRA8; #through; case .BGRA8_SRGB;
        return 1;
    case .R16;  #through; case .R16F; #through; case .RG16F; #through; case .RGBA16F; #through;
    case .R16I; #through; case .RG16I; #through; case .RGBA16I; #through;
    case .R16U; #through; case .RG16U; #through; case .RGBA16U;
        return 2;
    };
    return 4;
}

input_format_from_count :: (base: Format, count: u8) -> Format {
    assert(count >= 1 && count <= 4);
    return cast(Format)(cast(u16)base + count - 1);
}

get_plain_old_data_hash :: (my_struct_with_no_pointers: $T) -> u32 {
    #import "Hash";
    return cast,trunc(u32) inline fnv1a_hash(*my_struct_with_no_pointers, size_of(T));
}

compare_plain_old_data :: (d0: $T, d1: T) -> bool{
    return memcmp(*d0, *d1, size_of(T)) == 0;
}

gaco_error :: (format_message: string, args: ..Any, identifier := "", $should_break: bool = DEBUG) #expand {
    name := identifier;
    #if #exists(`debug_name) if !identifier
        name = `debug_name;

    builder: String_Builder;
    builder.allocator = temp;

    append(*builder, "[Gaco] ");

    if name print_to_builder(*builder, "'%' - ", name);
    print_to_builder(*builder, format_message, ..args);

    error_message := builder_to_string(*builder,, temp);
    log_error(error_message);

    #if should_break debug_break();
}

#assert TEXTURE_BYTES_PER_BLOCK.count == enum_count(Format);
TEXTURE_BYTES_PER_BLOCK :: u32.[
    0,  // Unknown

    // Fixed point
    1,  // R8
    2,  // RG8
    4,  // RGBA8
    4,  // RGBA8_SRGB
    4,  // BGRA8
    4,  // BGRA8_SRGB
    2,  // B5G6R5
    4,  // RGB10A2
    2,  // R16

    // Floating point
    2,  // R16F
    4,  // RG16F
    8,  // RGBA16F
    4,  // R32F
    8,  // RG32F
    12, // RGB32F
    16, // RGBA32F
    4,  // RG11B10F
    4,  // RGB9E5F

    // Integer
    2,  // R16I
    4,  // RG16I
    8,  // RGBA16I
    4,  // R32I
    8,  // RG32I
    12, // RGB32I
    16, // RGBA32I

    // Unsigned integer
    2,  // R16U
    4,  // RG16U
    8,  // RGBA16U
    4,  // R32U
    8,  // RG32U
    12, // RGB32U
    16, // RGBA32U

    // Block compression (Bytes per 4x4 block)
    8,  // BC1
    8,  // BC1_SRGB
    16, // BC2
    16, // BC2_SRGB
    16, // BC3
    16, // BC3_SRGB
    8,  // BC4U
    8,  // BC4S
    16, // BC5U
    16, // BC5S
    16, // BC6UF
    16, // BC6SF
    16, // BC7
    16, // BC7_SRGB

    // Depth
    2,  // D16
    4,  // D24S8
    4,  // D32F
    8   // D32FS8 (D32_FLOAT_S8X24_UINT is 64 bits = 8 bytes)
];

#import "String";
#import "File";
#import "Basic";
#import "Hash_Table";
#import "Math";

#scope_file
#import "stb_image";
