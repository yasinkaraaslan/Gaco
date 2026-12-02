// Shared types, enum tables, helpers, and platform context creation
// used by both the desktop OpenGL (4.5) and OpenGL ES (3.2) backends.

Shader :: struct {
    type: Shader_Type;
    input_vao: GLuint;
    vs_program: GLuint;
    fs_program: GLuint;
    cs_program: GLuint;

    mappings: []Texture_Sampler_Mapping;
}

Buffer :: struct (type: Buffer_Type) {
    object: GLuint;
    size: u32;
    stride: u32;
    fence: GLsync;
}

Texture :: struct {
    object: GLuint;
    width, height, stride: u32;
    depth: u32 = 1;
    mip_levels: u32 = 1;
    format: Format;
    flags: Texture_Flags;

    union {
        target: GLenum; // For sampled textures
        struct { // For pbos (.Copy textures)
            pbo_size: u32;
            fence: GLsync;
        }
    }
}

Sampler :: struct {
    object: GLuint;
}

Render_Target :: struct {
    framebuffer: GLuint;
    color_view_count: u32;
}

operator == :: (a: Render_Target, b: Render_Target) -> bool {
    return a.framebuffer == b.framebuffer && a.color_view_count == b.color_view_count;
}

Timer :: struct {
    start_query: GLuint;
    end_query: GLuint;
    #overlay(start_query) queries: [2]GLuint;
    recording: bool;
}

is_valid :: (texture: Texture) -> bool {
    if texture.flags & .Copy return glIsBuffer(texture.object);
    return glIsTexture(texture.object);
}

is_valid :: (sampler: Sampler) -> bool {
    return glIsSampler(sampler.object);
}

is_valid :: (buffer: Buffer) -> bool {
    return glIsBuffer(buffer.object);
}

is_valid :: (using shader: Shader) -> bool {
    empty_vs := type & .Vertex   && (!glIsProgram(vs_program) || !glIsVertexArray(input_vao));
    empty_fs := type & .Fragment && !glIsProgram(fs_program);
    empty_cs := type & .Compute  && !glIsProgram(cs_program);

    return type != .Unspecified && !empty_vs && !empty_fs && !empty_cs;
}

is_valid :: (render_target: Render_Target) -> bool {
    return glIsFramebuffer(render_target.framebuffer);
}

is_valid :: (timer: Timer) -> bool {
    return glIsQuery(timer.start_query) && glIsQuery(timer.end_query);
}

deinit :: () {
    glDeleteProgramPipelines(1, *global_pipeline);
    glDeleteVertexArrays(1, *empty_stupid_vao);
    destroy_sampler(*default_sampler);

    #if OS == .WINDOWS {
        hglrc := wglGetCurrentContext();
        if hglrc {
            hdc := wglGetCurrentDC();

            wglMakeCurrent(null, null);
            ReleaseDC(ifx wgl_compute_window else main_window, hdc);
            wglDeleteContext(hglrc);
        }
        if wgl_compute_window {
            DestroyWindow(wgl_compute_window);
            wgl_compute_window = null;
            #import "Windows_Utf8";
            UnregisterClassW(utf8_to_wide("Gaco GL Bootstrap",, temp), GetModuleHandleW(null));
        }
    }
    else #if OS == .LINUX || OS == .ANDROID {
        gl_context := eglGetCurrentContext();
        if egl_display != EGL_NO_DISPLAY {
            eglMakeCurrent(egl_display, EGL_NO_SURFACE, EGL_NO_SURFACE, EGL_NO_CONTEXT);
            if egl_surface != EGL_NO_SURFACE {
                eglDestroySurface(egl_display, egl_surface);
                egl_surface = EGL_NO_SURFACE;
            }
            if gl_context {
                eglDestroyContext(egl_display, gl_context);
            }
        }
        #if OS == .LINUX {
            if egl_child_window {
                XDestroyWindow(x_global_display, egl_child_window);
            }
        }
    }
}

bind_buffer :: (buffer: Buffer(.Vertex), slot: u32 = 0, offset: u32 = 0) {
    if slot == 0 {
        bound_vertex_buffer.object = buffer.object;
        bound_vertex_buffer.stride = buffer.stride;
        bound_vertex_buffer.offset = offset;
    }
    else if slot == 1 {
        bound_instance_buffer.object = buffer.object;
        bound_instance_buffer.stride = buffer.stride;
        bound_instance_buffer.offset = offset;
    }
    glBindVertexBuffer(slot, buffer.object, offset, buffer.stride);
}

bind_buffer :: (buffer: Buffer(.Index)) {
    current_index_stride = buffer.stride;
    bound_index_buffer = buffer.object;
    glBindBuffer(GL_ELEMENT_ARRAY_BUFFER, buffer.object);
}

bind_buffer :: (buffer: Buffer(.Constant), slot: u32 = 0, bind_to: Shader_Type) {
    if bind_to & .Vertex
        glBindBufferBase(GL_UNIFORM_BUFFER, slot + VS_SHIFT, buffer.object);
    if bind_to & .Fragment
        glBindBufferBase(GL_UNIFORM_BUFFER, slot + FS_SHIFT, buffer.object);
    if bind_to & .Compute
        glBindBufferBase(GL_UNIFORM_BUFFER, slot + CS_SHIFT, buffer.object);
}

bind_buffer :: (buffer: Buffer(.Structured), slot: u32 = 0, bind_to: Shader_Type) {
    if bind_to & .Vertex
        glBindBufferBase(GL_SHADER_STORAGE_BUFFER, slot + VS_SHIFT, buffer.object);
    if bind_to & .Fragment
        glBindBufferBase(GL_SHADER_STORAGE_BUFFER, slot + FS_SHIFT, buffer.object);
    if bind_to & .Compute
        glBindBufferBase(GL_SHADER_STORAGE_BUFFER, slot + CS_SHIFT, buffer.object);
}

bind_buffer :: (buffer: Buffer(.Structured_RW), slot: u32 = 0) {
    glBindBufferBase(GL_SHADER_STORAGE_BUFFER, slot, buffer.object);
}

bind_buffer :: (buffer: Buffer(.Indirect), slot: u32 = 0) {
    glBindBufferBase(GL_SHADER_STORAGE_BUFFER, slot, buffer.object);
}

bind_sampler :: (sampler: Sampler, slot: u32, bind_to := Shader_Type.Fragment) {
    if bind_to & .Vertex   bound_samplers[slot + VS_SHIFT] = sampler.object;
    if bind_to & .Fragment bound_samplers[slot + FS_SHIFT] = sampler.object;
    if bind_to & .Compute  bound_samplers[slot + CS_SHIFT] = sampler.object;
}

update_texture :: inline (using texture: *Texture, data: *void, subresource: u32 = 0) {
    if flags & .Is_3D {
        update_texture(texture, data, Box.{0, 0, 0, cast(s32)width, cast(s32)height, cast(s32)depth}, subresource);
    } else {
        update_texture(texture, data, Rect.{0, 0, cast(s32)width, cast(s32)height}, subresource);
    }
}

set_shader :: (shader: Shader, stages_to_set: Shader_Type) {
    if stages_to_set & .Vertex {
        bind :: (buffer: GL_State.Bound_Buffer, slot: u32) {
            glBindVertexBuffer(slot, buffer.object, buffer.offset, buffer.stride);
        }

        glBindVertexArray(shader.input_vao);

        bind(bound_vertex_buffer, 0);
        bind(bound_instance_buffer, 1);
        glBindBuffer(GL_ELEMENT_ARRAY_BUFFER, bound_index_buffer);

        vs_mappings = shader.mappings;
        glUseProgramStages(global_pipeline, GL_VERTEX_SHADER_BIT, shader.vs_program);
    }
    if stages_to_set & .Fragment {
        fs_mappings = shader.mappings;
        glUseProgramStages(global_pipeline, GL_FRAGMENT_SHADER_BIT, shader.fs_program);
    }
    if stages_to_set & .Compute {
        cs_mappings = shader.mappings;
        glUseProgramStages(global_pipeline, GL_COMPUTE_SHADER_BIT, shader.cs_program);
    }

    #if DEBUG {
        glValidateProgramPipeline(global_pipeline);

        is_valid: GLint;
        glGetProgramPipelineiv(global_pipeline, GL_VALIDATE_STATUS, *is_valid);
        if is_valid == 0 {
            info_len: GLint;
            glGetProgramPipelineiv(global_pipeline, GL_INFO_LOG_LENGTH, *info_len);
            if info_len > 0 {
                info_log := alloc(info_len,, temp);
                glGetProgramPipelineInfoLog(global_pipeline, cast(GLsizei)info_len, null, info_log);
                log_error("[Gaco] Pipeline validation failed: %", to_string(info_log));
            }
            else {
                log_error("[Gaco] Pipeline validation failed with no info.");
            }
        }
    }
}

draw :: ($indexed: bool, count: u32, first: u32 = 0, base_vertex: s32 = 0) {
    flush_graphics_bindings();
    #if indexed {
        format := ifx current_index_stride == 4 cast(u32)GL_UNSIGNED_INT else cast(u32)GL_UNSIGNED_SHORT;
        glDrawElementsBaseVertex(current_primitive_mode, count, format, cast(*void)(current_index_stride * first), base_vertex);
    }
    else {
        glDrawArrays(current_primitive_mode, cast(GLint)first, count);
    }
}

draw_indirect :: ($indexed: bool, buffer: Buffer(.Indirect), byte_offset: u32 = 0) {
    flush_graphics_bindings();
    glBindBuffer(GL_DRAW_INDIRECT_BUFFER, buffer.object);
    #if indexed {
        format := ifx current_index_stride == 4 cast(u32)GL_UNSIGNED_INT else cast(u32)GL_UNSIGNED_SHORT;
        glDrawElementsIndirect(current_primitive_mode, format, cast(*void)byte_offset);
    }
    else {
        glDrawArraysIndirect(current_primitive_mode, cast(*void)byte_offset);
    }
}

dispatch_compute :: (num_groups_x: u32, num_groups_y: u32, num_groups_z: u32) {
    flush_compute_bindings();
    glDispatchCompute(num_groups_x, num_groups_y, num_groups_z);
    glMemoryBarrier(GL_BUFFER_UPDATE_BARRIER_BIT | GL_SHADER_STORAGE_BARRIER_BIT);
}

dispatch_compute_indirect :: (buffer: Buffer(.Indirect), byte_offset: u32 = 0) {
    flush_compute_bindings();
    glBindBuffer(GL_DISPATCH_INDIRECT_BUFFER, buffer.object);
    glDispatchComputeIndirect(cast(GLintptr)byte_offset);
    glMemoryBarrier(GL_COMMAND_BARRIER_BIT | GL_SHADER_STORAGE_BARRIER_BIT);
}

destroy_buffer :: (buffer: *Buffer) {
    if buffer.fence {
        glDeleteSync(buffer.fence);
        buffer.fence = 0;
    }
    if buffer.object {
        if bound_vertex_buffer.object   == buffer.object  bound_vertex_buffer   = .{};
        if bound_instance_buffer.object == buffer.object  bound_instance_buffer = .{};
        if bound_index_buffer           == buffer.object  bound_index_buffer    = 0;
    }
    glDeleteBuffers(1, *buffer.object);
    buffer.object = 0;
}

destroy_texture :: (texture: *Texture) {
    if texture.object {
        for * bound_textures {
            #if BACKEND == .OpenGL {
                if it.* == texture.object  it.* = 0;
            } else {
                if it.object == texture.object  it.* = .{};
            }
        }
    }
    if texture.flags & .Copy {
        glDeleteBuffers(1, *texture.object);
        if texture.fence {
            glDeleteSync(texture.fence);
            texture.fence = 0;
        }
    }
    else
        glDeleteTextures(1, *texture.object);
    texture.object = 0;
}

destroy_shader :: (shader: *Shader) {
    if shader.type & .Vertex {
        glDeleteVertexArrays(1, *shader.input_vao);
        shader.input_vao = 0;
        glDeleteProgram(shader.vs_program);
        shader.vs_program = 0;
    }
    if shader.type & .Fragment {
        glDeleteProgram(shader.fs_program);
        shader.fs_program = 0;
    }
    if shader.type & .Compute {
        glDeleteProgram(shader.cs_program);
        shader.cs_program = 0;
    }

    array_free(shader.mappings);
}

destroy_render_target :: (render_target: *Render_Target) {
    glDeleteFramebuffers(1, *render_target.framebuffer);
    render_target.color_view_count = 0;
}

destroy_sampler :: (sampler: *Sampler) {
    if sampler.object {
        for * bound_samplers {
            if it.* == sampler.object  it.* = 0;
        }
    }
    glDeleteSamplers(1, *sampler.object);
    sampler.object = 0;
}

destroy_timer :: (timer: *Timer) {
    if timer.start_query || timer.end_query {
        glDeleteQueries(timer.queries.count, timer.queries.data);
        timer.start_query = 0;
        timer.end_query = 0;
    }
}

begin_debug_region :: (name: string) {
    #if DEBUG {
        glPushDebugGroup(GL_DEBUG_SOURCE_APPLICATION, 0, cast(GLsizei)name.count, name.data);
    }
}

end_debug_region :: () {
    #if DEBUG {
        glPopDebugGroup();
    }
}

insert_debug_marker :: (name: string) {
    #if DEBUG {
        glDebugMessageInsert(GL_DEBUG_SOURCE_APPLICATION, GL_DEBUG_TYPE_MARKER, 0, GL_DEBUG_SEVERITY_NOTIFICATION, cast(GLsizei)name.count, name.data);
    }
}

#scope_module

#if BACKEND == .OpenGL {
    MAX_SLOTS :: 96;
    VS_SHIFT :: 0;
    FS_SHIFT :: 32;
    CS_SHIFT :: 64;
    VS_SHIFT_STR :: "0";
    FS_SHIFT_STR :: "32";
    CS_SHIFT_STR :: "64";
} else {
    // Tighter shifts for GLES 3.2 minimum binding limits (36 UBOs, 32 combined textures).
    // Compute never executes concurrently with graphics, so CS_SHIFT can be 0.
    MAX_SLOTS :: 48;
    VS_SHIFT :: 0;
    FS_SHIFT :: 12;
    CS_SHIFT :: 0;
    VS_SHIFT_STR :: "0";
    FS_SHIFT_STR :: "12";
    CS_SHIFT_STR :: "0";
}

flush_graphics_bindings :: () {
    if vs_mappings flush_resource_bindings(vs_mappings, .Vertex);
    if fs_mappings flush_resource_bindings(fs_mappings, .Fragment);
}

flush_compute_bindings :: () {
    if cs_mappings flush_resource_bindings(cs_mappings, .Compute);
}

using GL_State: struct {
    main_window: Window_Type;

    internal_width, internal_height: s32;
    window_width, window_height: s32;
    current_msaa: u32;
    current_swap_interval: s32;

    custom_fbo: GLuint;
    custom_color_texture: GLuint;
    custom_rbo: GLuint;

    // Sigh...
    resolve_fbo: GLuint;
    resolve_color_texture: GLuint;

    global_pipeline: GLuint;
    empty_stupid_vao: GLuint; // Because we cannot bind a vertex buffer without a vao

    #if OS == .LINUX || OS == .ANDROID {
        egl_display: EGLDisplay;
        egl_surface: EGLSurface;
        #if OS == .LINUX {
            egl_child_window: Window;
        }
    }
    else #if OS == .WINDOWS {
        wgl_compute_window: HWND;
    }

    Bound_Buffer :: struct {
        object: GLuint;
        stride: u32;
        offset: u32;
    }

    bound_vertex_buffer: Bound_Buffer;
    bound_instance_buffer: Bound_Buffer;
    bound_index_buffer: GLuint;

    current_primitive_mode: GLenum;
    current_index_stride: u32;

    vs_mappings: []Texture_Sampler_Mapping;
    fs_mappings: []Texture_Sampler_Mapping;
    cs_mappings: []Texture_Sampler_Mapping;

    #if BACKEND == .OpenGL {
        bound_textures: [MAX_SLOTS] GLuint;
    } else {
        Bound_Texture :: struct {
            object: GLuint;
            target: GLenum;
        }
        bound_textures: [MAX_SLOTS] Bound_Texture;
    }
    bound_samplers: [MAX_SLOTS] GLuint;

    default_sampler: Sampler;
}

backend_set_primitive_type :: (primitive_type: Primitive_Type) {
    if #complete primitive_type == {
    case .Line_List;
        current_primitive_mode = GL_LINES;
    case .Line_Strip;
        current_primitive_mode = GL_LINE_STRIP;
    case .Triangle_List;
        current_primitive_mode = GL_TRIANGLES;
    case .Triangle_Strip;
        current_primitive_mode = GL_TRIANGLE_STRIP;
    }
}

backend_set_scissor :: (using rect: Rect) {
    glScissor(x, y, cast(u32)width, cast(u32)height);
}

backend_set_blend_state :: (desc: Blend_Desc, alpha_to_coverage_enable := false, blend_factor := Vector4.{}, sample_mask: u32 = 0xFFFF_FFFF) {
    if desc.blend_enable {
        glEnable(GL_BLEND);

        glBlendFuncSeparate(
            GL_BLEND_MAP[desc.src_blend], GL_BLEND_MAP[desc.dest_blend],
            GL_BLEND_MAP[desc.src_blend_alpha], GL_BLEND_MAP[desc.dest_blend_alpha]
        );

        glBlendEquationSeparate(
            GL_BLEND_OP_MAP[desc.blend_op], GL_BLEND_OP_MAP[desc.blend_op_alpha]
        );
    } else {
        glDisable(GL_BLEND);
    }

    glBlendColor(blend_factor.x, blend_factor.y, blend_factor.z, blend_factor.w);

    r := cast(GLboolean) ((desc.write_mask & .Red)   != 0);
    g := cast(GLboolean) ((desc.write_mask & .Green) != 0);
    b := cast(GLboolean) ((desc.write_mask & .Blue)  != 0);
    a := cast(GLboolean) ((desc.write_mask & .Alpha) != 0);
    glColorMask(r, g, b, a);

    glSampleMaski(0, sample_mask);
    if alpha_to_coverage_enable
        glEnable(GL_SAMPLE_ALPHA_TO_COVERAGE);
    else
        glDisable(GL_SAMPLE_ALPHA_TO_COVERAGE);
}

backend_set_blend_states :: (descs: []Blend_Desc, alpha_to_coverage_enable := false, blend_factor := Vector4.{}, sample_mask: u32 = 0xFFFF_FFFF) {
    for descs {
        i := cast(GLuint) it_index;

        if it.blend_enable {
            glEnablei(GL_BLEND, i);

            glBlendFuncSeparatei(i,
                GL_BLEND_MAP[it.src_blend], GL_BLEND_MAP[it.dest_blend],
                GL_BLEND_MAP[it.src_blend_alpha], GL_BLEND_MAP[it.dest_blend_alpha]
            );

            glBlendEquationSeparatei(i,
                GL_BLEND_OP_MAP[it.blend_op], GL_BLEND_OP_MAP[it.blend_op_alpha]
            );
        } else {
            glDisablei(GL_BLEND, i);
        }

        r := cast(GLboolean) ((it.write_mask & .Red)   != 0);
        g := cast(GLboolean) ((it.write_mask & .Green) != 0);
        b := cast(GLboolean) ((it.write_mask & .Blue)  != 0);
        a := cast(GLboolean) ((it.write_mask & .Alpha) != 0);
        glColorMaski(i, r, g, b, a);
    }

    glBlendColor(blend_factor.x, blend_factor.y, blend_factor.z, blend_factor.w);
    glSampleMaski(0, sample_mask);

    if alpha_to_coverage_enable
        glEnable(GL_SAMPLE_ALPHA_TO_COVERAGE);
    else
        glDisable(GL_SAMPLE_ALPHA_TO_COVERAGE);
}

backend_set_depth_stencil_state :: (desc: Depth_Stencil_Desc, stencil_ref: u8 = 0xFF) {
    if desc.depth_enable {
        glEnable(GL_DEPTH_TEST);
        glDepthFunc(GL_COMPARISON_MAP[desc.depth_func]);
    }
    else {
        glDisable(GL_DEPTH_TEST);
    }

    glDepthMask(desc.depth_write);

    if desc.stencil_enable {
        glEnable(GL_STENCIL_TEST);

        func_and_op :: (using face_desc: Stencil_Face_Desc, front: bool) #expand {
            face := ifx front GL_FRONT.(u32) else GL_BACK;
            glStencilFuncSeparate(face, GL_COMPARISON_MAP[compare_op], stencil_ref, desc.stencil_read_mask);
            glStencilOpSeparate(face, GL_STENCIL_OP_MAP[fail_op], GL_STENCIL_OP_MAP[depth_fail_op], GL_STENCIL_OP_MAP[pass_op]);
        }

        func_and_op(desc.front_face, true);
        func_and_op(desc.back_face, false);
    }
    else {
        glDisable(GL_STENCIL_TEST);
    }

    glStencilMask(desc.stencil_write_mask);
}

backend_set_render_target :: (render_target: Render_Target) {
    glBindFramebuffer(GL_FRAMEBUFFER, render_target.framebuffer);
}

// PBOs use the D3D11 subresource order: every mip of layer 0,
// followed by every mip of layer 1. A 3D texture has one layer and its depth
// shrinks with each mip.
gl_pbo_mip_size :: inline (texture: Texture, mip: u32) -> u32 {
    width  := mip_size(texture.width, mip);
    height := mip_size(texture.height, mip);
    depth  := ifx texture.flags & .Is_3D mip_size(texture.depth, mip) else 1;

    block_width, block_height := block_size(width, height, texture.format);
    return block_width * block_height * depth * texture.stride;
}

gl_pbo_subresource_offset :: inline (texture: Texture, subresource: u32) -> u32 {
    mip, layer := unpack_subresource(subresource, texture.mip_levels);

    offset: u32 = 0;
    if layer > 0 && (!texture.flags & .Is_3D) {
        for 0..cast(u32)layer - 1 {
            for level: 0..texture.mip_levels - 1
                offset += gl_pbo_mip_size(texture, level);
        }
    }
    if mip > 0 {
        for level: 0..cast(u32)mip - 1
            offset += gl_pbo_mip_size(texture, level);
    }
    return offset;
}

mip_size :: inline (size: u32, mip: u32) -> u32 {
    return max(1, size >> mip).(u32);
}

unpack_subresource :: inline (subresource: u32, mip_levels: u32) -> (mip: s32, layer: s32) {
    if mip_levels <= 1 return 0, cast(s32)subresource;
    mip   := cast(s32)(subresource % mip_levels);
    layer := cast(s32)(subresource / mip_levels);
    return mip, layer;
}

set_swap_interval :: (interval: s32) {
    #if OS == .WINDOWS {
        wglSwapIntervalEXT(interval);
    }
    else #if OS == .LINUX || OS == .ANDROID {
        eglSwapInterval(egl_display, interval);
    }
    current_swap_interval = interval;
}

Attrib_Type :: enum u8 {
    Float;
    Normalized;
    Int;
    Double;
}

input_format_to_gl :: (format: Format) -> type: GLenum, attrib_type: Attrib_Type, component_count: u8 {
    count := format_component_count(format);

    if format == {
    // 16-bit formats
    case .R16F; #through; case .RG16F; #through; case .RGBA16F;
        return GL_HALF_FLOAT, .Float, count;
    case .R16U; #through; case .RG16U; #through; case .RGBA16U;
        return GL_UNSIGNED_SHORT, .Int, count;
    case .R16I; #through; case .RG16I; #through; case .RGBA16I;
        return GL_SHORT, .Int, count;

    // 32-bit formats
    case .R32F; #through; case .RG32F; #through; case .RGB32F; #through; case .RGBA32F;
        return GL_FLOAT, .Float, count;
    case .R32U; #through; case .RG32U; #through; case .RGB32U; #through; case .RGBA32U;
        return GL_UNSIGNED_INT, .Int, count;
    case .R32I; #through; case .RG32I; #through; case .RGB32I; #through; case .RGBA32I;
        return GL_INT, .Int, count;

    case;
        log_error("[Gaco] Unsupported input format for the OpenGL VAO: %", format);
        return 0, .Float, count;
    }
}

input_format_from_spv_reflect :: (format: SpvReflectFormat) -> Format {
    if format == {
    // 16-bit formats
    case .R16_UINT;          return .R16U;
    case .R16G16_UINT;       return .RG16U;
    case .R16G16B16A16_UINT; return .RGBA16U;
    case .R16_SINT;          return .R16I;
    case .R16G16_SINT;       return .RG16I;
    case .R16G16B16A16_SINT; return .RGBA16I;
    case .R16_SFLOAT;          return .R16F;
    case .R16G16_SFLOAT;       return .RG16F;
    case .R16G16B16A16_SFLOAT; return .RGBA16F;

    // 32-bit formats
    case .R32_UINT;          return .R32U;
    case .R32G32_UINT;       return .RG32U;
    case .R32G32B32_UINT;    return .RGB32U;
    case .R32G32B32A32_UINT; return .RGBA32U;
    case .R32_SINT;          return .R32I;
    case .R32G32_SINT;       return .RG32I;
    case .R32G32B32_SINT;    return .RGB32I;
    case .R32G32B32A32_SINT; return .RGBA32I;
    case .R32_SFLOAT;          return .R32F;
    case .R32G32_SFLOAT;       return .RG32F;
    case .R32G32B32_SFLOAT;    return .RGB32F;
    case .R32G32B32A32_SFLOAT; return .RGBA32F;

    case;
        return .Unknown;
    }
}

reflect_input_layout :: (spv_bytecode: string) -> Input_Layout {
    #import "Sort";

    layout: Input_Layout;

    module: SpvReflectShaderModule;
    result := spvReflectCreateShaderModule(cast(u64)spv_bytecode.count, spv_bytecode.data, *module);
    if result != .SUCCESS {
        gaco_error("SPIR-V shader reflection failed: %", result);
        return layout;
    }
    defer spvReflectDestroyShaderModule(*module);

    entry_count: u32;
    result = spvReflectEnumerateEntryPointInputVariables(*module, VS_ENTRY_POINT, *entry_count, null);
    if result != .SUCCESS {
        gaco_error("Failed to enumerate SPIR-V entry point input variables: %", result);
        return layout;
    }

    raw_variables := NewArray(entry_count, *SpvReflectInterfaceVariable,, temp);
    if entry_count > 0 {
        spvReflectEnumerateEntryPointInputVariables(*module, VS_ENTRY_POINT, *entry_count, raw_variables.data);
    }

    valid_variables: [..] *SpvReflectInterfaceVariable;
    valid_variables.allocator = temp;
    for raw_variables {
        if it.location != 0xFFFF_FFFF {
            array_add(*valid_variables, it);
        }
    }
    quick_sort(valid_variables, x => x.location);

    elements: [..]Input_Element;

    offsets: [2]u32;

    for valid_variables {
        format := input_format_from_spv_reflect(it.format);
        if format == .Unknown {
            log_error("[Gaco] Unsupported SPIR-V format mapped to an input layout: %", it.format);
            continue;
        }

        semantic := ifx it.semantic then to_string(it.semantic) else {
            name := to_string(it.name);
            advance(name, "in.var.".count);
        };

        is_instance, step_rate := get_semantic_info(semantic);
        slot := ifx is_instance 1 else 0;

        scalar_bytes    := format_scalar_bytes(format);
        component_count := format_component_count(format);

        row_count := it.numeric.matrix.row_count;
        if row_count == 0 row_count = 1;
        assert(row_count <= 0xFF);

        offsets[slot] = (offsets[slot] + scalar_bytes - 1) & ~(scalar_bytes - 1);

        element: Input_Element;
        element.semantic       = copy_string(semantic);
        element.semantic_index = 0;
        element.location       = cast(u16)it.location;
        element.input_slot     = cast(u8)slot;
        element.row_count      = cast(u8)row_count;
        element.offset         = cast(u16)offsets[slot];
        element.step_rate      = cast(u16)step_rate;
        element.format         = format;
        array_add(*elements, element);

        offsets[slot] += cast(u32)row_count * component_count * scalar_bytes;
    }

    layout.elements  = elements;
    return layout;
}

GL_Format_Info :: struct {
    internal_format : u32;
    pixel_format   : u32;
    pixel_type     : u32;
}

#assert GL_TEXTURE_MAP_ARRAY.count == enum_count(Format);
GL_TEXTURE_MAP_ARRAY :: GL_Format_Info.[
    .{ GL_NONE, 0, 0 }, // Unknown

    // Fixed point formats
    .{ GL_R8,             GL_RED,  GL_UNSIGNED_BYTE },                  // R8
    .{ GL_RG8,            GL_RG,   GL_UNSIGNED_BYTE },                  // RG8
    .{ GL_RGBA8,          GL_RGBA, GL_UNSIGNED_BYTE },                  // RGBA8
    .{ GL_SRGB8_ALPHA8,   GL_RGBA, GL_UNSIGNED_BYTE },                  // RGBA8_SRGB
    .{ GL_RGBA8,          GL_BGRA, GL_UNSIGNED_BYTE },                  // BGRA8
    .{ GL_SRGB8_ALPHA8,   GL_BGRA, GL_UNSIGNED_BYTE },                  // BGRA8_SRGB
    .{ GL_RGB565,         GL_RGB,  GL_UNSIGNED_SHORT_5_6_5 },           // B5G6R5
    .{ GL_RGB10_A2,       GL_RGBA, GL_UNSIGNED_INT_2_10_10_10_REV },    // RGB10A2
    .{ GL_R16,            GL_RED,  GL_UNSIGNED_SHORT },                 // R16

    // Floating point formats
    .{ GL_R16F,     GL_RED,  GL_HALF_FLOAT },                           // R16F
    .{ GL_RG16F,    GL_RG,   GL_HALF_FLOAT },                           // RG16F
    .{ GL_RGBA16F,  GL_RGBA, GL_HALF_FLOAT },                           // RGBA16F
    .{ GL_R32F,     GL_RED,  GL_FLOAT },                                // R32F
    .{ GL_RG32F,    GL_RG,   GL_FLOAT },                                // RG32F
    .{ GL_RGB32F,   GL_RGB,  GL_FLOAT },                                // RGB32F
    .{ GL_RGBA32F,  GL_RGBA, GL_FLOAT },                                // RGBA32F
    .{ GL_R11F_G11F_B10F, GL_RGB, GL_UNSIGNED_INT_10F_11F_11F_REV},     // RG11B10F
    .{ GL_RGB9_E5,  GL_RGB,  GL_UNSIGNED_INT_5_9_9_9_REV },             // RGB9E5F

    // Integer formats
    .{ GL_R16I,     GL_RED_INTEGER,  GL_SHORT },                        // R16I
    .{ GL_RG16I,    GL_RG_INTEGER,   GL_SHORT },                        // RG16I
    .{ GL_RGBA16I,  GL_RGBA_INTEGER, GL_SHORT },                        // RGBA16I
    .{ GL_R32I,     GL_RED_INTEGER,  GL_INT },                          // R32I
    .{ GL_RG32I,    GL_RG_INTEGER,   GL_INT },                          // RG32I
    .{ GL_RGB32I,   GL_RGB_INTEGER,  GL_INT },                          // RGB32I
    .{ GL_RGBA32I,  GL_RGBA_INTEGER, GL_INT },                          // RGBA32I

    // Unsigned integer formats
    .{ GL_R16UI,    GL_RED_INTEGER,  GL_UNSIGNED_SHORT },               // R16U
    .{ GL_RG16UI,   GL_RG_INTEGER,   GL_UNSIGNED_SHORT },               // RG16U
    .{ GL_RGBA16UI, GL_RGBA_INTEGER, GL_UNSIGNED_SHORT },               // RGBA16U
    .{ GL_R32UI,    GL_RED_INTEGER,  GL_UNSIGNED_INT },                 // R32U
    .{ GL_RG32UI,   GL_RG_INTEGER,   GL_UNSIGNED_INT },                 // RG32U
    .{ GL_RGB32UI,  GL_RGB_INTEGER,  GL_UNSIGNED_INT },                 // RGB32U
    .{ GL_RGBA32UI, GL_RGBA_INTEGER, GL_UNSIGNED_INT },                 // RGBA32U

    // Block compression formats
    .{ GL_COMPRESSED_RGBA_S3TC_DXT1_EXT,         0, 0 },                // BC1
    .{ GL_COMPRESSED_SRGB_ALPHA_S3TC_DXT1_EXT,   0, 0 },                // BC1_SRGB
    .{ GL_COMPRESSED_RGBA_S3TC_DXT3_EXT,         0, 0 },                // BC2
    .{ GL_COMPRESSED_SRGB_ALPHA_S3TC_DXT3_EXT,   0, 0 },                // BC2_SRGB
    .{ GL_COMPRESSED_RGBA_S3TC_DXT5_EXT,         0, 0 },                // BC3
    .{ GL_COMPRESSED_SRGB_ALPHA_S3TC_DXT5_EXT,   0, 0 },                // BC3_SRGB
    .{ GL_COMPRESSED_RED_RGTC1,                  0, 0 },                // BC4U
    .{ GL_COMPRESSED_SIGNED_RED_RGTC1,           0, 0 },                // BC4S
    .{ GL_COMPRESSED_RG_RGTC2,                   0, 0 },                // BC5U
    .{ GL_COMPRESSED_SIGNED_RG_RGTC2,            0, 0 },                // BC5S
    .{ GL_COMPRESSED_RGB_BPTC_UNSIGNED_FLOAT,    0, 0 },                // BC6UF
    .{ GL_COMPRESSED_RGB_BPTC_SIGNED_FLOAT,      0, 0 },                // BC6SF
    .{ GL_COMPRESSED_RGBA_BPTC_UNORM,            0, 0 },                // BC7
    .{ GL_COMPRESSED_SRGB_ALPHA_BPTC_UNORM,      0, 0 },                // BC7_SRGB

    // Depth formats
    .{ GL_DEPTH_COMPONENT16, GL_DEPTH_COMPONENT, GL_UNSIGNED_SHORT },                // D16
    .{ GL_DEPTH24_STENCIL8,  GL_DEPTH_STENCIL,   GL_UNSIGNED_INT_24_8 },             // D24S8
    .{ GL_DEPTH_COMPONENT32F,GL_DEPTH_COMPONENT, GL_FLOAT },                         // D32F
    .{ GL_DEPTH32F_STENCIL8, GL_DEPTH_STENCIL,   GL_FLOAT_32_UNSIGNED_INT_24_8_REV } // D32FS8
];

#assert GL_COMPARISON_MAP.count == enum_count(Compare_Op);
GL_COMPARISON_MAP :: GLenum.[GL_NONE, GL_NEVER, GL_LESS, GL_EQUAL, GL_LEQUAL, GL_GREATER, GL_NOTEQUAL, GL_GEQUAL, GL_ALWAYS];

#assert GL_STENCIL_OP_MAP.count == enum_count(Stencil_Op);
GL_STENCIL_OP_MAP :: GLenum.[GL_NONE, GL_KEEP, GL_ZERO, GL_REPLACE, GL_INCR, GL_DECR, GL_INVERT, GL_INCR_WRAP, GL_DECR_WRAP];

#assert GL_BLEND_MAP.count == enum_count(Blend);
GL_BLEND_MAP :: GLenum.[
    GL_ZERO,
    GL_ONE,
    GL_SRC_COLOR,
    GL_ONE_MINUS_SRC_COLOR,
    GL_SRC_ALPHA,
    GL_ONE_MINUS_SRC_ALPHA,
    GL_DST_ALPHA,
    GL_ONE_MINUS_DST_ALPHA,
    GL_DST_COLOR,
    GL_ONE_MINUS_DST_COLOR,
    GL_SRC_ALPHA_SATURATE,
    GL_CONSTANT_COLOR,
    GL_ONE_MINUS_CONSTANT_COLOR,
    GL_SRC1_COLOR,
    GL_ONE_MINUS_SRC1_COLOR,
    GL_SRC1_ALPHA,
    GL_ONE_MINUS_SRC1_ALPHA,
];

#assert GL_BLEND_OP_MAP.count == enum_count(Blend_Op);
GL_BLEND_OP_MAP :: GLenum.[
    GL_NONE,
    GL_FUNC_ADD,
    GL_FUNC_SUBTRACT,
    GL_FUNC_REVERSE_SUBTRACT,
    GL_MIN,
    GL_MAX,
];

#assert GL_FILL_MODE_MAP.count == enum_count(Fill_Mode);
GL_FILL_MODE_MAP :: GLenum.[
    0,0,
    GL_LINE,
    GL_FILL,
];

#assert GL_CULL_MODE_MAP.count == enum_count(Cull_Mode);
GL_CULL_MODE_MAP :: GLenum.[
    0,
    GL_NONE,
    GL_FRONT,
    GL_BACK,
];

#if DEBUG {
gl_debug_callback :: (source: GLenum, type: GLenum, id: GLuint, severity: GLenum, length: GLsizei, message: *u8, userParam: *void) #c_call {
    push_context,defer_pop;

    if source != GL_DEBUG_SOURCE_APPLICATION && type != GL_DEBUG_TYPE_OTHER && type != GL_DEBUG_TYPE_UNDEFINED_BEHAVIOR {
        error := type == GL_DEBUG_TYPE_ERROR;
        flags := ifx error Log_Flags.ERROR else .WARNING;
        message_str := string.{length, message};

        log("[Gaco] %", message_str, flags=flags);
        if error {
            #if GRAPHICAL_ERRORS {
                #if OS == .WINDOWS
                    MessageBoxA(null, message_str.data, "OpenGL Error", MB_OK | MB_ICONERROR);
                else #if OS == .LINUX {
                    message_str.count += 1; // Seems to be a problem with x_message_box?
                    x_message_box(None, message_str, "OpenGL Error", .ST_OK);
                }
            }
            // D3D11 crashes on errors (because there is no way to register a callback...)
            // so we do the same thing here to be compatible.
            debug_break();
        }
    }
}
}

gl_set_debug_name :: inline (id: GLuint, type: GLenum, name: string) {
    #if DEBUG {
        if id == 0 return;
        glObjectLabel(type, id, cast(GLsizei) name.count, name.data);
    }
}

gl_get_proc_address :: (name: *u8) -> *void {
    #if OS == .WINDOWS {
        address := cast(*void) wglGetProcAddress(name);
        // Core 1.1 functions are exported by opengl32.dll instead of WGL.
        value := cast(s64) address;
        if !address || value == 1 || value == 2 || value == 3 || value == -1 {
            address = cast(*void) GetProcAddress(GetModuleHandleA("opengl32.dll"), name);
        }
        return address;
    } else #if OS == .LINUX {
        return cast(*void) eglGetProcAddress(name);
    }
}

load_gl :: () -> bool {
    members := type_info(GL_Procedures).members;
    data := cast(*u8) *gl;
    for members {
        if it.flags & .CONSTANT continue;
        if it.type.type != .PROCEDURE && !(it.flags & .PROCEDURE_WITH_VOID_POINTER_TYPE_INFO) continue;

        address := gl_get_proc_address(it.name.data);
        if !address {
            gaco_error("Failed to load OpenGL procedure '%'.", it.name);
            return false;
        }
        dest := cast(**void) (data + it.offset_in_bytes);
        dest.* = address;
    }
    #if OS == .WINDOWS {
        wglSwapIntervalEXT = xx wglGetProcAddress("wglSwapIntervalEXT");
        if !wglSwapIntervalEXT {
            gaco_error("Failed to load WGL swap interval procedure.");
            return false;
        }
    }
    return true;
}

#if OS == .WINDOWS {

WGL_ACCELERATION_ARB :: 0x2003;
WGL_COLOR_BITS_ARB :: 0x2014;
WGL_CONTEXT_CORE_PROFILE_BIT_ARB :: 0x00000001;
WGL_CONTEXT_ES2_PROFILE_BIT_EXT  :: 0x00000004;
WGL_CONTEXT_DEBUG_BIT_ARB :: 0x00000001;
WGL_CONTEXT_FLAGS_ARB :: 0x2094;
WGL_CONTEXT_MAJOR_VERSION_ARB :: 0x2091;
WGL_CONTEXT_MINOR_VERSION_ARB :: 0x2092;
WGL_CONTEXT_PROFILE_MASK_ARB :: 0x9126;
WGL_DEPTH_BITS_ARB :: 0x2022;
WGL_DOUBLE_BUFFER_ARB :: 0x2011;
WGL_DRAW_TO_WINDOW_ARB :: 0x2001;
WGL_FRAMEBUFFER_SRGB_CAPABLE_ARB :: 0x20A9;
WGL_FULL_ACCELERATION_ARB :: 0x2027;
WGL_PIXEL_TYPE_ARB :: 0x2013;
WGL_SAMPLE_BUFFERS_ARB :: 0x2041;
WGL_SUPPORT_OPENGL_ARB :: 0x2010;
WGL_TYPE_RGBA_ARB :: 0x202B;

// Owned only when Gaco creates a hidden window for compute work.
wglSwapIntervalEXT: (interval: s32) -> BOOL #c_call;

wgl_create_context :: (window: HWND, major: s32, minor: s32, debug: bool, is_gles := false) -> bool {
    #import "Windows_Utf8";
    success := false;
    wc: WNDCLASSEXW;
    wc.cbSize = size_of(WNDCLASSEXW);
    wc.style = CS_OWNDC;
    wc.lpfnWndProc = DefWindowProcW;
    wc.hInstance = GetModuleHandleW(null);
    wc.lpszClassName = utf8_to_wide("Gaco GL Bootstrap",, temp);
    if !RegisterClassExW(*wc) return false;
    defer if !wgl_compute_window UnregisterClassW(wc.lpszClassName, wc.hInstance);

    bootstrap_window := CreateWindowExW(0, wc.lpszClassName, wc.lpszClassName, 0, 0, 0, 1, 1, null, null, wc.hInstance, null);
    if !bootstrap_window return false;
    defer if bootstrap_window != wgl_compute_window DestroyWindow(bootstrap_window);
    bootstrap_dc := GetDC(bootstrap_window);
    if !bootstrap_dc return false;
    defer if bootstrap_window != wgl_compute_window ReleaseDC(bootstrap_window, bootstrap_dc);

    pfd: PIXELFORMATDESCRIPTOR;
    pfd.nSize = size_of(PIXELFORMATDESCRIPTOR);
    pfd.nVersion = 1;
    pfd.dwFlags = PFD_DRAW_TO_WINDOW | PFD_SUPPORT_OPENGL | PFD_DOUBLEBUFFER;
    pfd.iPixelType = PFD_TYPE_RGBA;
    pfd.cColorBits = 24;
    pf := ChoosePixelFormat(bootstrap_dc, *pfd);
    if !pf || !SetPixelFormat(bootstrap_dc, pf, *pfd) return false;

    bootstrap_context := wglCreateContext(bootstrap_dc);
    if !bootstrap_context return false;
    defer {
        if !success wglMakeCurrent(null, null);
        wglDeleteContext(bootstrap_context);
    }
    if !wglMakeCurrent(bootstrap_dc, bootstrap_context) return false;

    create_context: (dc: HDC, share: HGLRC, attributes: *s32) -> HGLRC #c_call;
    choose_format: (dc: HDC, attributes: *s32, float_attributes: *float, max_formats: u32, formats: *s32, count: *u32) -> BOOL #c_call;
    create_context = xx wglGetProcAddress("wglCreateContextAttribsARB");
    choose_format = xx wglGetProcAddress("wglChoosePixelFormatARB");
    if !create_context || !choose_format {
        gaco_error("Required WGL context creation extensions are unavailable.");
        return false;
    }

    dc := bootstrap_dc;
    if window {
        dc = GetDC(window);
        if !dc return false;
    }
    defer if !success && window ReleaseDC(window, dc);

    if window {
        // MSAA is handled by Gaco's offscreen framebuffer.
        attributes := s32.[
            WGL_DRAW_TO_WINDOW_ARB, 1,
            WGL_SUPPORT_OPENGL_ARB, 1,
            WGL_DOUBLE_BUFFER_ARB, 1,
            WGL_ACCELERATION_ARB, WGL_FULL_ACCELERATION_ARB,
            WGL_PIXEL_TYPE_ARB, WGL_TYPE_RGBA_ARB,
            WGL_COLOR_BITS_ARB, 24,
            WGL_DEPTH_BITS_ARB, 24,
            WGL_FRAMEBUFFER_SRGB_CAPABLE_ARB, 1,
            WGL_SAMPLE_BUFFERS_ARB, 0,
            0
        ];
        count: u32;
        if !choose_format(dc, attributes.data, null, 1, *pf, *count) || count == 0 {
            gaco_error("No suitable WGL pixel format is available.");
            return false;
        }
        if !DescribePixelFormat(dc, pf, size_of(PIXELFORMATDESCRIPTOR), *pfd) return false;
        if !SetPixelFormat(dc, pf, *pfd) return false;
    }

    profile_bit := cast(s32) (ifx is_gles then WGL_CONTEXT_ES2_PROFILE_BIT_EXT else WGL_CONTEXT_CORE_PROFILE_BIT_ARB);
    attributes := s32.[
        WGL_CONTEXT_MAJOR_VERSION_ARB, major,
        WGL_CONTEXT_MINOR_VERSION_ARB, minor,
        WGL_CONTEXT_PROFILE_MASK_ARB, profile_bit,
        WGL_CONTEXT_FLAGS_ARB, cast(s32) (ifx debug then WGL_CONTEXT_DEBUG_BIT_ARB else 0),
        0
    ];
    gl_context := create_context(dc, null, attributes.data);
    if !gl_context return false;
    if !wglMakeCurrent(dc, gl_context) {
        wglDeleteContext(gl_context);
        return false;
    }
    success = true;
    if !window wgl_compute_window = bootstrap_window;
    return true;
}

get_dimensions :: (hwnd: HWND) -> (x: s32, y: s32, width: s32, height: s32) {
    local_rect: RECT;
    screen_rect: RECT;

    GetWindowRect(hwnd, *screen_rect);
    GetClientRect(hwnd, *local_rect);

    dx := local_rect.right  - local_rect.left;
    dy := local_rect.bottom - local_rect.top;
    x0 := screen_rect.left;
    return x0 + local_rect.left, screen_rect.top + local_rect.top, dx, dy;
}

}
else #if OS == .LINUX {

egl_create_context :: (window: Window_Type, major: s32, minor: s32, debug: bool, is_gles := false) -> bool {
    init_global_display();
    egl_display = eglGetPlatformDisplay(EGL_PLATFORM_X11_KHR, x_global_display, EGLAttrib.[EGL_NONE].data);

    if egl_display == EGL_NO_DISPLAY {
        gaco_error("Failed to get EGL display. Error: 0x%", formatInt(eglGetError(), 16));
        return false;
    }

    egl_major, egl_minor: EGLint;
    if !eglInitialize(egl_display, *egl_major, *egl_minor) {
        gaco_error("Failed to initialize EGL. Error: 0x%", formatInt(eglGetError(), 16));
        return false;
    }

    api := cast(EGLenum) (ifx is_gles then EGL_OPENGL_ES_API else EGL_OPENGL_API);
    if !eglBindAPI(api) {
        gaco_error("Failed to bind EGL API. Error: 0x%", formatInt(eglGetError(), 16));
        return false;
    }

    renderable_bit := cast(EGLint) (ifx is_gles then EGL_OPENGL_ES3_BIT else EGL_OPENGL_BIT);
    attribs := EGLint.[
        EGL_SURFACE_TYPE,    EGL_WINDOW_BIT,
        EGL_RENDERABLE_TYPE, renderable_bit,
        EGL_RED_SIZE,        8,
        EGL_GREEN_SIZE,      8,
        EGL_BLUE_SIZE,       8,
        EGL_DEPTH_SIZE,      24,
        EGL_NONE
    ];

    chosen_config: EGLConfig;
    num_configs: EGLint;
    if !eglChooseConfig(egl_display, attribs.data, *chosen_config, 1, *num_configs) || num_configs == 0 {
        gaco_error("Failed to choose EGLConfig.");
        return false;
    }

    target_window := cast(Window) window;

    if window {
        egl_visual_id: EGLint;
        eglGetConfigAttrib(egl_display, chosen_config, EGL_NATIVE_VISUAL_ID, *egl_visual_id);

        win_attrs: XWindowAttributes;
        XGetWindowAttributes(x_global_display, target_window, *win_attrs);

        // Only create a child window when the parent window's visual doesn't match the EGL config;
        // Jai's Window_Creation uses glXChooseVisual which seems to make the context creation fail
        // on NVIDIA drivers.

        if win_attrs.visual.visualid != cast(VisualID) egl_visual_id {
            vinfo_template: XVisualInfo;
            vinfo_template.visualid = cast(VisualID) egl_visual_id;
            num_visuals: s32;
            VisualIDMask :: 0x1;
            vinfo := XGetVisualInfo(x_global_display, VisualIDMask, *vinfo_template, *num_visuals);

            if !vinfo {
                gaco_error("Failed to get XVisualInfo for EGL Visual ID 0x%.", formatInt(egl_visual_id, 16));
                return false;
            }

            swa: XSetWindowAttributes;
            swa.colormap = XCreateColormap(x_global_display, target_window, vinfo.visual, AllocNone);
            swa.event_mask = NoEventMask;

            egl_child_window = XCreateWindow(
                x_global_display,
                target_window,
                0, 0,
                cast(u32) win_attrs.width,
                cast(u32) win_attrs.height,
                0,
                vinfo.depth,
                InputOutput,
                vinfo.visual,
                cast(u64) (CWColormap | CWEventMask),
                *swa
            );

            XMapWindow(x_global_display, egl_child_window);
            XFree(vinfo);

            target_window = egl_child_window;
        }
    }

    context_attribs: [9] EGLint;
    idx := 0;

    context_attribs[idx] = EGL_CONTEXT_MAJOR_VERSION;            idx += 1;
    context_attribs[idx] = major;                                idx += 1;
    context_attribs[idx] = EGL_CONTEXT_MINOR_VERSION;            idx += 1;
    context_attribs[idx] = minor;                                idx += 1;

    if !is_gles {
        context_attribs[idx] = EGL_CONTEXT_OPENGL_PROFILE_MASK;      idx += 1;
        context_attribs[idx] = EGL_CONTEXT_OPENGL_CORE_PROFILE_BIT;  idx += 1;
    }

    if debug {
        context_attribs[idx] = EGL_CONTEXT_FLAGS_KHR;             idx += 1;
        context_attribs[idx] = EGL_CONTEXT_OPENGL_DEBUG_BIT_KHR;  idx += 1;
    }

    context_attribs[idx] = EGL_NONE;

    egl_context := eglCreateContext(egl_display, chosen_config, EGL_NO_CONTEXT, context_attribs.data);
    if !egl_context {
        gaco_error("Failed to create EGL context. Error: 0x%", formatInt(eglGetError(), 16));
        return false;
    }

    egl_surface = EGL_NO_SURFACE;
    if window {
        egl_surface = eglCreateWindowSurface(egl_display, chosen_config, cast(EGLNativeWindowType) target_window, null);
        if !egl_surface {
            gaco_error("Failed to create window egl_surface. Error: 0x%", formatInt(eglGetError(), 16));
            return false;
        }
    }

    if !eglMakeCurrent(egl_display, egl_surface, egl_surface, egl_context) {
        gaco_error("Failed to make EGL context current. Error: 0x%", formatInt(eglGetError(), 16));
        return false;
    }
    return true;
}

get_dimensions :: (win: Window) -> (x: s32, y: s32, width: s32, height: s32) {
    xwa: XWindowAttributes;
    XGetWindowAttributes(x_global_display, win, *xwa);

    return xwa.x, xwa.y, xwa.width, xwa.height;
}

}

#load "gl_procs.jai";

#if OS == .WINDOWS {
    #import "Windows";
}
else #if OS == .LINUX {
    #import "X11";
}

#import "Window_Type";
