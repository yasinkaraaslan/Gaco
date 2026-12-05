init :: (window: Window_Type) -> bool {
    TARGET_MAJOR :: 3;
    TARGET_MINOR :: 2;

    // If we were to use GLX, this wouldn't work since it'd have to be called before 'create_window'
    #if REQUEST_HIGH_PERFORMANCE_GPU && OS == .LINUX {
        #import "POSIX";
        #import "File_Utilities";

        // Request dGPU from Mesa
        setenv("DRI_PRIME", "1", 0);
        // Request dGPU from Nvidia proprietary drivers
        if file_exists("/sys/module/nvidia") {
            setenv("__NV_PRIME_RENDER_OFFLOAD", "1", 0);
            setenv("__GLX_VENDOR_LIBRARY_NAME", "nvidia", 0);
        }
    }

    #if OS == .WINDOWS {
        if !wgl_create_context(window, TARGET_MAJOR, TARGET_MINOR, DEBUG, is_gles=true) return false;
    }
    else #if OS == .LINUX {
        // Mesa has a bug. We can't enable debug until it's fixed.
        // https://gitlab.freedesktop.org/mesa/mesa/-/work_items/16043
        if !egl_create_context(window, TARGET_MAJOR, TARGET_MINOR, debug=false, is_gles=true) return false;
    }

    if !load_gl() return false;
    major, minor := gl_get_version();

    if major < TARGET_MAJOR || (major == TARGET_MAJOR && minor < TARGET_MINOR) {
        gaco_error("Unsupported OpenGL ES version: %.%, need at least %.%", major, minor, TARGET_MAJOR, TARGET_MINOR);
        return false;
    }

    // Optional extensions
    has_anisotropy         = gl_supports_extension("GL_EXT_texture_filter_anisotropic");
    has_srgb_write_control = gl_supports_extension("GL_EXT_sRGB_write_control");

    if gl_supports_extension("GL_EXT_disjoint_timer_query") {
        glQueryCounterEXT         = xx gl_get_proc_address("glQueryCounterEXT");
        glGetQueryObjectui64vEXT  = xx gl_get_proc_address("glGetQueryObjectui64vEXT");
        has_timer_query           = glQueryCounterEXT != null && glGetQueryObjectui64vEXT != null;
    }

    if gl_supports_extension("GL_EXT_base_instance") {
        glDrawArraysInstancedBaseInstanceEXT             = xx gl_get_proc_address("glDrawArraysInstancedBaseInstanceEXT");
        glDrawElementsInstancedBaseVertexBaseInstanceEXT = xx gl_get_proc_address("glDrawElementsInstancedBaseVertexBaseInstanceEXT");
        has_base_instance = glDrawArraysInstancedBaseInstanceEXT != null && glDrawElementsInstancedBaseVertexBaseInstanceEXT != null;
    }

    if gl_supports_extension("GL_EXT_polygon_offset_clamp") {
        glPolygonOffsetClampEXT  = xx gl_get_proc_address("glPolygonOffsetClampEXT");
        has_polygon_offset_clamp = glPolygonOffsetClampEXT != null;
    }

    #if DEBUG {
        glEnable(GL_DEBUG_OUTPUT);
        glEnable(GL_DEBUG_OUTPUT_SYNCHRONOUS);
        glDebugMessageCallback(gl_debug_callback, null);
    }

    glGenProgramPipelines(1, *global_pipeline);
    glBindProgramPipeline(global_pipeline);

    // Compute-only program
    if window == INVALID_WINDOW return true;

    #if DEBUG {
        renderer_name := glGetString(GL_RENDERER);
        log("[Gaco] OpenGL ES %.% Renderer: %", major, minor, to_string(renderer_name));
    }

    main_window = window;

    // Depth [0, 1] -> [-1, 1] and Y-flip (equivalent to glClipControl(GL_UPPER_LEFT, GL_ZERO_TO_ONE))
    // are handled in the vertex shader by SPIRV-Cross, and present() flips the final blit to the backbuffer.
    glEnable(GL_SAMPLE_MASK);
    glEnable(GL_PRIMITIVE_RESTART_FIXED_INDEX);
    glDisable(GL_DITHER);

    glPixelStorei(GL_PACK_ALIGNMENT, 1);
    glPixelStorei(GL_UNPACK_ALIGNMENT, 1);

    // So we can bind vertex buffers without setting a shader.
    glGenVertexArrays(1, *empty_stupid_vao);
    glBindVertexArray(empty_stupid_vao);

    backend_set_blend_state(.{});
    backend_set_depth_stencil_state(.{});
    backend_set_rasterizer_state(.{});

    set_primitive_type(.Triangle_List);
    set_swap_interval(0);

    _, _, window_width, window_height = get_dimensions(main_window);

    default_sampler = create_sampler();
    return true;
}

create_buffer :: (data: *void, count: u32, stride: u32, $type: Buffer_Type, usage := Buffer_Usage.Default, debug_name := "") -> Buffer(type) {
    buffer: Buffer(type);
    buffer.size = count * stride;
    buffer.stride = stride;

    if buffer.size == 0 {
        gaco_error("Creating a buffer with size 0 is not permitted.");
        return .{};
    }

    #if type == .Constant if stride % 16 != 0 {
        gaco_error("Buffer creation failed: Constant buffers must be 16-byte aligned (stride is %).", stride);
        return .{};
    }

    gl_usage: GLenum = GL_DYNAMIC_DRAW;
    #if type == .Copy {
        gl_usage = GL_STREAM_READ;
    }
    else if usage == .Immutable {
        gl_usage = GL_STATIC_DRAW;
    }
    else if usage == .Dynamic {
        gl_usage = GL_STREAM_DRAW;
    }

    glGenBuffers(1, *buffer.object);
    glBindBuffer(GL_COPY_WRITE_BUFFER, buffer.object);
    glBufferData(GL_COPY_WRITE_BUFFER, buffer.size, data, gl_usage);
    glBindBuffer(GL_COPY_WRITE_BUFFER, 0);

    if debug_name  gl_set_debug_name(buffer.object, GL_BUFFER, debug_name);

    return buffer;
}

// You can ignore 'busy' if you didn't specify .Non_Blocking
map_buffer :: (buffer: *Buffer, flags: Map_Flags) -> *void, busy: bool {
    data, busy := gles_map_buffer(buffer.object, buffer.size, flags, buffer.type == .Copy, buffer.fence);
    return data, busy;
}

unmap_buffer :: (buffer: *Buffer) {
    glBindBuffer(GL_COPY_WRITE_BUFFER, buffer.object);
    if glUnmapBuffer(GL_COPY_WRITE_BUFFER) == GL_FALSE {
        log_error("[Gaco] Couldn't unmap buffer!");
    }
    glBindBuffer(GL_COPY_WRITE_BUFFER, 0);

    if buffer.fence {
        glDeleteSync(buffer.fence);
        buffer.fence = 0;
    }
}

map_texture :: (texture: *Texture, flags: Map_Flags, subresource: u32 = 0) -> *void, busy: bool {
    assert(texture.flags & .Copy != 0, "[Gaco] Only copy textures can be mapped to read.");
    offset := gl_pbo_subresource_offset(texture, subresource);
    mip, _ := unpack_subresource(subresource, texture.mip_levels);
    data, busy := gles_map_buffer(texture.object, gl_pbo_mip_size(texture, cast(u32)mip), flags, true, texture.fence, offset);
    return data, busy;
}

unmap_texture :: (texture: *Texture, subresource: u32 = 0) {
    assert(texture.flags & .Copy != 0);
    glBindBuffer(GL_COPY_WRITE_BUFFER, texture.object);
    if glUnmapBuffer(GL_COPY_WRITE_BUFFER) == GL_FALSE {
        log_error("[Gaco] Couldn't unmap texture!");
    }
    glBindBuffer(GL_COPY_WRITE_BUFFER, 0);

    if texture.fence {
        glDeleteSync(texture.fence);
        texture.fence = 0;
    }
}

update_buffer :: (buffer: *Buffer, data: *void) {
    glBindBuffer(GL_COPY_WRITE_BUFFER, buffer.object);
    glBufferSubData(GL_COPY_WRITE_BUFFER, 0, buffer.size, data);
    glBindBuffer(GL_COPY_WRITE_BUFFER, 0);
}

update_texture :: (texture: *Texture, data: *void, rect: Rect, subresource: u32 = 0) {
    mip, layer := unpack_subresource(subresource, texture.mip_levels);

    gl_info := GL_TEXTURE_MAP_ARRAY[texture.format];
    glBindTexture(texture.target, texture.object);
    defer glBindTexture(texture.target, 0);

    if is_block_compression(texture.format) {
        block_width  := (cast(u32)rect.width + 3) / 4;
        block_height := (cast(u32)rect.height + 3) / 4;
        image_size := cast(u32)(block_width * block_height * texture.stride);

        if texture.target == GL_TEXTURE_CUBE_MAP {
            glCompressedTexSubImage2D(GL_TEXTURE_CUBE_MAP_POSITIVE_X + cast(GLenum)layer, mip,
                rect.x, rect.y, cast(u32)rect.width, cast(u32)rect.height,
                gl_info.internal_format, image_size, data);
        } else if texture.target == GL_TEXTURE_2D {
            glCompressedTexSubImage2D(GL_TEXTURE_2D, mip,
                rect.x, rect.y, cast(u32)rect.width, cast(u32)rect.height,
                gl_info.internal_format, image_size, data);
        } else {
            glCompressedTexSubImage3D(texture.target, mip,
                rect.x, rect.y, layer, cast(u32)rect.width, cast(u32)rect.height, 1,
                gl_info.internal_format, image_size, data);
        }
    }
    else {
        if texture.target == GL_TEXTURE_CUBE_MAP {
            glTexSubImage2D(GL_TEXTURE_CUBE_MAP_POSITIVE_X + cast(GLenum)layer, mip,
                rect.x, rect.y, cast(u32)rect.width, cast(u32)rect.height,
                gl_info.pixel_format, gl_info.pixel_type, data);
        } else if texture.target == GL_TEXTURE_2D {
            glTexSubImage2D(GL_TEXTURE_2D, mip,
                rect.x, rect.y, cast(u32)rect.width, cast(u32)rect.height,
                gl_info.pixel_format, gl_info.pixel_type, data);
        } else {
            glTexSubImage3D(texture.target, mip,
                rect.x, rect.y, layer, cast(u32)rect.width, cast(u32)rect.height, 1,
                gl_info.pixel_format, gl_info.pixel_type, data);
        }
    }
}

update_texture :: (texture: *Texture, data: *void, box: Box, subresource: u32 = 0) {
    gl_info := GL_TEXTURE_MAP_ARRAY[texture.format];
    glBindTexture(texture.target, texture.object);
    defer glBindTexture(texture.target, 0);

    if is_block_compression(texture.format) {
        block_width  := (cast(u32)box.width + 3) / 4;
        block_height := (cast(u32)box.height + 3) / 4;
        image_size   := cast(u32)(block_width * block_height * texture.stride * cast(u32)box.depth);

        glCompressedTexSubImage3D(
            texture.target, cast(s32)subresource,
            box.x, box.y, box.z,
            cast(u32)box.width, cast(u32)box.height, cast(u32)box.depth,
            gl_info.internal_format, image_size, data
        );
    }
    else {
        glTexSubImage3D(
            texture.target, cast(s32)subresource,
            box.x, box.y, box.z,
            cast(u32)box.width, cast(u32)box.height, cast(u32)box.depth,
            gl_info.pixel_format, gl_info.pixel_type, data
        );
    }
}

write_buffer :: (buffer: *Buffer, data: *void, size: int) {
    glBindBuffer(GL_COPY_WRITE_BUFFER, buffer.object);
    mapped := glMapBufferRange(GL_COPY_WRITE_BUFFER, 0, size, GL_MAP_WRITE_BIT | GL_MAP_INVALIDATE_BUFFER_BIT);
    if mapped {
        memcpy(mapped, data, size);
        glUnmapBuffer(GL_COPY_WRITE_BUFFER);
    }
    glBindBuffer(GL_COPY_WRITE_BUFFER, 0);
}

copy_buffer :: (from: Buffer, to: *Buffer) {
    glBindBuffer(GL_COPY_READ_BUFFER, from.object);
    glBindBuffer(GL_COPY_WRITE_BUFFER, to.object);
    glCopyBufferSubData(GL_COPY_READ_BUFFER, GL_COPY_WRITE_BUFFER, 0, 0, from.size);
    glBindBuffer(GL_COPY_READ_BUFFER, 0);
    glBindBuffer(GL_COPY_WRITE_BUFFER, 0);

    #if to.type == .Copy {
        if to.fence glDeleteSync(to.fence);
        to.fence = glFenceSync(GL_SYNC_GPU_COMMANDS_COMPLETE, 0);
    }
}

// I don't think spirv-cross is the best solution here...
// We can use this if it's mature enough and starts supporting DXBC: https://shokado.org/
compile_shader_to_bytecode :: (source: string, type: Shader_Type, file_name: string, defines := string.[]) -> Shader_Bytecode, bool {
    bytecode: Shader_Bytecode;

    args: DXC.Dxc_Shader_Compiler_Args;
    args.shader_name = file_name;
    args.shader_model_version = "6_0";
    args.shader_source = source;

    args.add_debug_info = DEBUG;
    args.spirv_target_env = "vulkan1.1";
    args.defines = defines;

    args.spirv_generate_non_semanantic_debug_info = false;

    sampler_mappings := [..]Texture_Sampler_Mapping.{allocator=temp};

    compile :: (entry_point: string, shader_type: Shader_Type) -> spirv: string, glsl: string #expand {
        `args.entry_point = entry_point;

        if shader_type == {
        case .Vertex;   `args.shader_type = .Vertex;
        case .Fragment; `args.shader_type = .Fragment;
        case .Compute;  `args.shader_type = .Compute;
        }

        extra_args: [..]string;
        extra_args.allocator = temp;

        array_add(*extra_args, "-fspv-preserve-interface");

        t_shift := "0";
        b_shift := "0";
        s_shift := "0";

        if shader_type == {
        case .Vertex;
            t_shift = VS_SHIFT_STR;
            b_shift = VS_SHIFT_STR;
            s_shift = VS_SHIFT_STR;
        case .Fragment;
            t_shift = FS_SHIFT_STR;
            b_shift = FS_SHIFT_STR;
            s_shift = FS_SHIFT_STR;
        case .Compute;
            t_shift = CS_SHIFT_STR;
            b_shift = CS_SHIFT_STR;
            s_shift = CS_SHIFT_STR;
        }

        shift_args := string.[
            "-fvk-t-shift", t_shift, "all",
            "-fvk-b-shift", b_shift, "all",
            "-fvk-s-shift", s_shift, "all",
        ];
        array_add(*extra_args, ..shift_args);
        `args.extra_args = extra_args;

        result := DXC.DXC_Compile(`args,, temp);
        if !result {
            return,invoker .{}, false;
        }

        spirv_str := cast(string) result;
        glsl_src, ok := spirv_to_glsl_es(spirv_str, shader_type, *sampler_mappings);
        if !ok {
            return,invoker .{}, false;
        }
        return spirv_str, glsl_src;
    }

    if type & .Vertex {
        spirv, glsl := compile(VS_ENTRY_POINT, .Vertex);
        bytecode.vs = glsl;
        if spirv
            bytecode.input_layout = reflect_input_layout(spirv);
    }
    if type & .Fragment {
        _, bytecode.fs = compile(FS_ENTRY_POINT, .Fragment);
    }
    if type & .Compute {
        _, bytecode.cs = compile(CS_ENTRY_POINT, .Compute);
    }
    bytecode.mappings = array_copy(sampler_mappings);
    return bytecode, true;
}

load_shader_from_bytecode :: (bytecode: Shader_Bytecode, type: Shader_Type, debug_name := "") -> Shader {
    shader: Shader;
    load :: (shader_type: GLenum, source: string) -> GLuint #expand {
        program := glCreateProgram();
        glProgramParameteri(program, GL_PROGRAM_SEPARABLE, 1);
        if `debug_name  gl_set_debug_name(program, GL_PROGRAM, `debug_name);

        shader_obj := glCreateShader(shader_type);
        defer if shader_obj glDeleteShader(shader_obj);

        src_ptr := source.data;
        src_len := cast(GLint) source.count;
        glShaderSource(shader_obj, 1, *src_ptr, *src_len);
        glCompileShader(shader_obj);

        is_compiled: GLint;
        glGetShaderiv(shader_obj, GL_COMPILE_STATUS, *is_compiled);
        if is_compiled == 0 {
            info_len: GLint;
            glGetShaderiv(shader_obj, GL_INFO_LOG_LENGTH, *info_len);
            if info_len > 0 {
                info_log := alloc(info_len,, temp);
                glGetShaderInfoLog(shader_obj, cast(GLsizei)info_len, null, info_log);
                gaco_error("GLES shader compilation failed: %\nSource:\n%", to_string(info_log), source);
            }
            else {
                gaco_error("GLES shader compilation failed with no info log.");
            }
            glDeleteProgram(program);
            return,invoker .{};
        }

        glAttachShader(program, shader_obj);
        glLinkProgram(program);
        is_linked: GLint;
        glGetProgramiv(program, GL_LINK_STATUS, *is_linked);
        if is_linked == 0 {
            info_len: GLint;
            glGetProgramiv(program, GL_INFO_LOG_LENGTH, *info_len);

            if info_len > 0 {
                info_log := alloc(info_len,, temp);
                glGetProgramInfoLog(program, cast(GLsizei)info_len, null, info_log);
                gaco_error("GLES shader linking failed: %", to_string(info_log));
            } else {
                gaco_error("GLES shader linking failed with no info log.");
            }
            glDeleteProgram(program);
            return,invoker .{};
        }
        return program;
    }

    if type & .Vertex {
        shader.input_vao = get_input_vao(bytecode.input_layout);
        if debug_name gl_set_debug_name(shader.input_vao, GL_VERTEX_ARRAY, debug_name);
        shader.vs_program = load(GL_VERTEX_SHADER, bytecode.vs);
    }
    if type & .Fragment {
        shader.fs_program = load(GL_FRAGMENT_SHADER, bytecode.fs);
    }
    if type & .Compute {
        shader.cs_program = load(GL_COMPUTE_SHADER, bytecode.cs);
    }

    shader.type = type;
    shader.mappings = array_copy(bytecode.mappings);

    return shader;
}

clear :: inline (color: Vector4, depth := 1.0, stencil: u8 = 0, $flags: Clear_Flags = .Color | .Depth | .Stencil) {
    window_render_target := Render_Target.{custom_fbo, 1};
    clear(window_render_target, color, depth, stencil, flags);
}

clear :: (render_target: Render_Target, color: Vector4, depth := 1.0, stencil: u8 = 0, $flags: Clear_Flags = .Color | .Depth | .Stencil) {
    prev_fbo: GLint;
    glGetIntegerv(GL_FRAMEBUFFER_BINDING, *prev_fbo);
    if cast(GLuint)prev_fbo != render_target.framebuffer {
        glBindFramebuffer(GL_FRAMEBUFFER, render_target.framebuffer);
    }
    defer if cast(GLuint)prev_fbo != render_target.framebuffer {
        glBindFramebuffer(GL_FRAMEBUFFER, cast(GLuint)prev_fbo);
    }

    #if flags & .Color {
        if render_target.color_view_count > 0 {
            for 0..render_target.color_view_count - 1 {
                glClearBufferfv(GL_COLOR, cast(s32)it, color.component.data);
            }
        }
    }

    #if (flags & .Depth) && (flags & .Stencil) {
        glClearBufferfi(GL_DEPTH_STENCIL, 0, depth, cast(s32)stencil);
    }
    else #if flags & .Depth {
        glClearBufferfv(GL_DEPTH, 0, *depth);
    }
    else #if flags & .Stencil {
        val := cast(s32)stencil;
        glClearBufferiv(GL_STENCIL, 0, *val);
    }
}

draw_instanced :: ($indexed: bool, count: u32, instance_count: u32, first: u32 = 0, first_instance: u32 = 0, base_vertex: s32 = 0) {
    flush_graphics_bindings();
    format := ifx current_index_stride == 4 cast(u32)GL_UNSIGNED_INT else cast(u32)GL_UNSIGNED_SHORT;
    #if indexed {
        if first_instance != 0 && has_base_instance {
            glDrawElementsInstancedBaseVertexBaseInstanceEXT(current_primitive_mode, count, format, cast(*void)(current_index_stride * first), instance_count, base_vertex, first_instance);
        } else {
            if first_instance != 0 {
                gaco_error("Non-zero first_instance (%) requires GL_EXT_base_instance on OpenGL ES.", first_instance);
            }
            glDrawElementsInstancedBaseVertex(current_primitive_mode, count, format, cast(*void)(current_index_stride * first), instance_count, base_vertex);
        }
    }
    else {
        if first_instance != 0 && has_base_instance {
            glDrawArraysInstancedBaseInstanceEXT(current_primitive_mode, cast(GLint)first, count, instance_count, first_instance);
        } else {
            if first_instance != 0 {
                gaco_error("Non-zero first_instance (%) requires GL_EXT_base_instance on OpenGL ES.", first_instance);
            }
            glDrawArraysInstanced(current_primitive_mode, cast(GLint)first, count, instance_count);
        }
    }
}

present :: (interval: u32 = 1) {
    if xx interval != current_swap_interval {
        set_swap_interval(xx interval);
    }

    current_fbo: GLuint;
    glGetIntegerv(GL_FRAMEBUFFER_BINDING, cast(*s32)*current_fbo);
    defer glBindFramebuffer(GL_FRAMEBUFFER, current_fbo);

    // Disable sRGB write conversion during blit if supported.
    if has_srgb_write_control glDisable(GL_FRAMEBUFFER_SRGB);

    // In OpenGL ES, blitting a multisampled framebuffer cannot flip coordinates or scale,
    // so always resolve custom_fbo -> resolve_fbo first when MSAA > 1.
    if current_msaa <= 1 {
        glBindFramebuffer(GL_READ_FRAMEBUFFER, custom_fbo);
        glBindFramebuffer(GL_DRAW_FRAMEBUFFER, 0);
        glBlitFramebuffer(
            0, 0, internal_width, internal_height,
            0, window_height, window_width, 0,
            GL_COLOR_BUFFER_BIT,
            GL_LINEAR
        );
    }
    else {
        glBindFramebuffer(GL_READ_FRAMEBUFFER, custom_fbo);
        glBindFramebuffer(GL_DRAW_FRAMEBUFFER, resolve_fbo);
        glBlitFramebuffer(
            0, 0, internal_width, internal_height,
            0, 0, internal_width, internal_height,
            GL_COLOR_BUFFER_BIT,
            GL_NEAREST
        );

        glBindFramebuffer(GL_READ_FRAMEBUFFER, resolve_fbo);
        glBindFramebuffer(GL_DRAW_FRAMEBUFFER, 0);
        glBlitFramebuffer(
            0, 0, internal_width, internal_height,
            0, window_height, window_width, 0,
            GL_COLOR_BUFFER_BIT,
            GL_LINEAR
        );
    }

    if has_srgb_write_control glEnable(GL_FRAMEBUFFER_SRGB);

    #if OS == .WINDOWS {
        dc := wglGetCurrentDC();
        SwapBuffers(dc);
    }
    else #if OS == .LINUX {
        eglSwapBuffers(egl_display, egl_surface);
    }
}

create_render_target :: (color_textures: []Texture, depth_stencil_texture: Texture, debug_name := "") -> Render_Target {
    render_target: Render_Target;

    prev_fbo: GLint;
    glGetIntegerv(GL_FRAMEBUFFER_BINDING, *prev_fbo);
    defer glBindFramebuffer(GL_FRAMEBUFFER, cast(GLuint)prev_fbo);

    draw_buffers := NewArray(color_textures.count, GLenum,, temp);
    glGenFramebuffers(1, *render_target.framebuffer);
    glBindFramebuffer(GL_FRAMEBUFFER, render_target.framebuffer);

    for color_textures {
        if !(it.flags & .Render_Target) {
            gaco_error("Color texture used for creating a render target must have Render_Target flag.");
            return .{};
        }

        attachment := GL_COLOR_ATTACHMENT0 + cast(u32)it_index;
        glFramebufferTexture2D(GL_FRAMEBUFFER, attachment, it.target, it.object, 0);
        draw_buffers[it_index] = attachment;
    }

    if is_valid(depth_stencil_texture) {
        attachment : GLenum = GL_DEPTH_ATTACHMENT;
        gl_info := GL_TEXTURE_MAP_ARRAY[depth_stencil_texture.format];
        if gl_info.pixel_format == GL_DEPTH_STENCIL {
            attachment = GL_DEPTH_STENCIL_ATTACHMENT;
        }
        glFramebufferTexture2D(GL_FRAMEBUFFER, attachment, depth_stencil_texture.target, depth_stencil_texture.object, 0);
    }

    render_target.color_view_count = cast(u32)draw_buffers.count;
    glDrawBuffers(cast(u32)draw_buffers.count, draw_buffers.data);

    status := glCheckFramebufferStatus(GL_FRAMEBUFFER);
    if status != GL_FRAMEBUFFER_COMPLETE {
        gaco_error("Unable to create render target! Status: 0x%", formatInt(status, 16));
        return .{};
    }

    if debug_name  gl_set_debug_name(render_target.framebuffer, GL_FRAMEBUFFER, debug_name);

    return render_target;
}

resize :: (width: int, height: int, msaa: u32 = 4, color_format := Format.RGBA8, depth_format := Format.D24S8) -> render_target: Render_Target {
    if custom_fbo != 0 {
        glDeleteFramebuffers(1, *custom_fbo);
        glDeleteTextures(1, *custom_color_texture);
        glDeleteRenderbuffers(1, *custom_rbo);

        glDeleteFramebuffers(1, *resolve_fbo);
        glDeleteTextures(1, *resolve_color_texture);
    }

    glGenFramebuffers(1, *custom_fbo);
    glBindFramebuffer(GL_FRAMEBUFFER, custom_fbo);

    color_info := GL_TEXTURE_MAP_ARRAY[color_format];
    depth_info := GL_TEXTURE_MAP_ARRAY[depth_format];

    glGenTextures(1, *custom_color_texture);
    if msaa > 1 {
        glBindTexture(GL_TEXTURE_2D_MULTISAMPLE, custom_color_texture);
        glTexStorage2DMultisample(GL_TEXTURE_2D_MULTISAMPLE, msaa, color_info.internal_format, xx width, xx height, GL_TRUE);
        glBindTexture(GL_TEXTURE_2D_MULTISAMPLE, 0);
        glFramebufferTexture2D(GL_FRAMEBUFFER, GL_COLOR_ATTACHMENT0, GL_TEXTURE_2D_MULTISAMPLE, custom_color_texture, 0);
    }
    else {
        glBindTexture(GL_TEXTURE_2D, custom_color_texture);
        glTexStorage2D(GL_TEXTURE_2D, 1, color_info.internal_format, xx width, xx height);
        glBindTexture(GL_TEXTURE_2D, 0);
        glFramebufferTexture2D(GL_FRAMEBUFFER, GL_COLOR_ATTACHMENT0, GL_TEXTURE_2D, custom_color_texture, 0);
    }

    glGenRenderbuffers(1, *custom_rbo);
    glBindRenderbuffer(GL_RENDERBUFFER, custom_rbo);
    depth_attachment : GLenum = GL_DEPTH_ATTACHMENT;
    if depth_info.pixel_format == GL_DEPTH_STENCIL {
        depth_attachment = GL_DEPTH_STENCIL_ATTACHMENT;
    }
    rbo_samples := ifx msaa > 1 then msaa else 0;
    glRenderbufferStorageMultisample(GL_RENDERBUFFER, rbo_samples, depth_info.internal_format, xx width, xx height);
    glBindRenderbuffer(GL_RENDERBUFFER, 0);
    glFramebufferRenderbuffer(GL_FRAMEBUFFER, depth_attachment, GL_RENDERBUFFER, custom_rbo);

    #if DEBUG {
        status := glCheckFramebufferStatus(GL_FRAMEBUFFER);
        if status != GL_FRAMEBUFFER_COMPLETE {
            log_error("[Gaco] Custom FBO is incomplete! Status: 0x%", formatInt(status, 16));
        }
    }

    glGenFramebuffers(1, *resolve_fbo);
    glBindFramebuffer(GL_FRAMEBUFFER, resolve_fbo);
    glGenTextures(1, *resolve_color_texture);
    glBindTexture(GL_TEXTURE_2D, resolve_color_texture);
    glTexStorage2D(GL_TEXTURE_2D, 1, color_info.internal_format, xx width, xx height);
    glBindTexture(GL_TEXTURE_2D, 0);
    glFramebufferTexture2D(GL_FRAMEBUFFER, GL_COLOR_ATTACHMENT0, GL_TEXTURE_2D, resolve_color_texture, 0);

    #if DEBUG {
        resolve_status := glCheckFramebufferStatus(GL_FRAMEBUFFER);
        if resolve_status != GL_FRAMEBUFFER_COMPLETE {
            log_error("[Gaco] Resolve FBO is incomplete! Status: 0x%", formatInt(resolve_status, 16));
        }
    }

    glBindFramebuffer(GL_FRAMEBUFFER, custom_fbo);

    gaco_state.render_target = .{custom_fbo, 1};
    set_viewport(.{
        width = cast(float)width,
        height = cast(float)height,
        near_depth = 0.0,
        far_depth = 1.0
    });

    internal_width = xx width;
    internal_height = xx height;
    _, _, window_width, window_height = get_dimensions(main_window);

    #if OS == .LINUX {
        if egl_child_window {
            XResizeWindow(x_global_display, egl_child_window, xx window_width, xx window_height);
        }
    }

    current_msaa = msaa;

    return .{custom_fbo, 1};
}

create_texture :: (data: []*u8, width: u32, height: u32, array_count_or_depth: u32 = 1, mip_levels_or_msaa: u32 = 1, format := Format.RGBA8, flags := Texture_Flags.Sampled, debug_name := "") -> Texture {
    generate_mips := (flags & .Generate_Mips) && mip_levels_or_msaa != 1;

    gl_info := GL_TEXTURE_MAP_ARRAY[format];
    if gl_info.internal_format == 0 {
        gaco_error("Couldn't create texture: Format % is Unknown or unsupported.", format);
        return .{};
    }

    bytes_per_block := TEXTURE_BYTES_PER_BLOCK[format];

    texture := Texture.{
        width  = width,
        height = height,
        depth  = ifx flags & .Cubemap array_count_or_depth * 6 else array_count_or_depth,
        stride = bytes_per_block,
        format = format,
        flags  = flags,
    };

    mip_levels := ifx flags & .Multisample 1 else mip_levels_or_msaa;
    if mip_levels == 0 && generate_mips
        mip_levels = max_mip_levels(width, height);
    texture.mip_levels = mip_levels;

    if flags & .Copy {
        layers := ifx flags & .Is_3D 1 else texture.depth;
        size: u32 = 0;
        for 0..layers - 1 {
            for mip: 0..mip_levels - 1
                size += gl_pbo_mip_size(texture, mip);
        }
        glGenBuffers(1, *texture.object);
        glBindBuffer(GL_PIXEL_PACK_BUFFER, texture.object);
        glBufferData(GL_PIXEL_PACK_BUFFER, size, null, GL_STREAM_READ);
        glBindBuffer(GL_PIXEL_PACK_BUFFER, 0);
        texture.pbo_size = size;
        return texture;
    }

    target: GLenum = GL_TEXTURE_2D;

    is_array := ifx flags & .Cubemap  texture.depth > 6 else texture.depth > 1;

    if flags & .Is_3D {
        assert(!flags & .Multisample, "[Gaco] MSAA 3D textures are not supported.");
        target = GL_TEXTURE_3D;
    }
    else if flags & .Cubemap {
        if is_array target = GL_TEXTURE_CUBE_MAP_ARRAY;
        else        target = GL_TEXTURE_CUBE_MAP;
    }
    else if is_array {
        if flags & .Multisample target = GL_TEXTURE_2D_MULTISAMPLE_ARRAY;
        else       target = GL_TEXTURE_2D_ARRAY;
    }
    else {
        if flags & .Multisample target = GL_TEXTURE_2D_MULTISAMPLE;
        else       target = GL_TEXTURE_2D;
    }

    texture.target = target;
    glGenTextures(1, *texture.object);
    glBindTexture(target, texture.object);
    defer glBindTexture(target, 0);

    if flags & .Multisample {
        if is_array {
            glTexStorage3DMultisample(target, mip_levels_or_msaa, gl_info.internal_format, width, height, texture.depth, GL_TRUE);
        } else {
            glTexStorage2DMultisample(target, mip_levels_or_msaa, gl_info.internal_format, width, height, GL_TRUE);
        }
    }
    else {
        if target == GL_TEXTURE_3D || target == GL_TEXTURE_2D_ARRAY || target == GL_TEXTURE_CUBE_MAP_ARRAY {
            glTexStorage3D(target, mip_levels, gl_info.internal_format, width, height, texture.depth);
        }
        else {
            glTexStorage2D(target, mip_levels, gl_info.internal_format, width, height);
        }
    }

    if data && !flags & .Multisample {
        mips_to_upload := ifx generate_mips 1 else mip_levels;
        array_count    := ifx flags & .Is_3D 1 else texture.depth;

        expected_count := array_count * mips_to_upload;
        if data.count < expected_count {
            gaco_error("Error while creating texture: Incomplete data array. Expected count %, got %.", expected_count, data.count);
            return .{};
        }

        for 0..array_count-1 {
            for mip: 0..mips_to_upload-1 {
                data_index := mip + it * mip_levels;
                pixels := data[data_index];
                if !pixels continue;

                mip_width  := mip_size(width, mip);
                mip_height := mip_size(height, mip);
                mip_depth  := ifx flags & .Is_3D mip_size(texture.depth, mip) else 1;

                zoffset   := ifx flags & .Is_3D then 0 else it;
                depth_arg := ifx flags & .Is_3D then mip_depth else 1;

                if is_block_compression(format) {
                    block_width := (mip_width + 3) / 4;
                    block_height := (mip_height + 3) / 4;
                    image_size := cast(u32)(block_width * block_height * bytes_per_block * mip_depth);

                    if target == GL_TEXTURE_2D {
                        glCompressedTexSubImage2D(GL_TEXTURE_2D, cast(s32)mip, 0, 0, mip_width, mip_height, gl_info.internal_format, image_size, pixels);
                    }
                    else if target == GL_TEXTURE_CUBE_MAP {
                        glCompressedTexSubImage2D(GL_TEXTURE_CUBE_MAP_POSITIVE_X + cast(GLenum)it, cast(s32)mip, 0, 0, mip_width, mip_height, gl_info.internal_format, image_size, pixels);
                    }
                    else {
                        glCompressedTexSubImage3D(target, cast(s32)mip, 0, 0, cast(s32)zoffset, mip_width, mip_height, depth_arg, gl_info.internal_format, image_size, pixels);
                    }
                }
                else {
                    if target == GL_TEXTURE_2D {
                        glTexSubImage2D(GL_TEXTURE_2D, cast(s32)mip, 0, 0, mip_width, mip_height, gl_info.pixel_format, gl_info.pixel_type, pixels);
                    }
                    else if target == GL_TEXTURE_CUBE_MAP {
                        glTexSubImage2D(GL_TEXTURE_CUBE_MAP_POSITIVE_X + cast(GLenum)it, cast(s32)mip, 0, 0, mip_width, mip_height, gl_info.pixel_format, gl_info.pixel_type, pixels);
                    }
                    else {
                        glTexSubImage3D(target, cast(s32)mip, 0, 0, cast(s32)zoffset, mip_width, mip_height, depth_arg, gl_info.pixel_format, gl_info.pixel_type, pixels);
                    }
                }
            }
        }
    }

    if !(flags & .Multisample) {
        glTexParameteri(target, GL_TEXTURE_MAX_LEVEL, cast(s32)(mip_levels - 1));
    }

    if generate_mips {
        glGenerateMipmap(target);
    }

    if debug_name  gl_set_debug_name(texture.object, GL_TEXTURE, debug_name);

    return texture;
}

bind_texture :: (texture: Texture, slot: u32, bind_to := Shader_Type.Fragment) {
    if texture.flags & .Compute_RW {
        gl_info := GL_TEXTURE_MAP_ARRAY[texture.format];
        is_layered := texture.flags & .Is_3D || texture.flags & .Cubemap || texture.depth > 1;
        glBindImageTexture(slot, texture.object, 0, is_layered, 0, GL_READ_WRITE, gl_info.internal_format);
        return;
    }

    assert(texture.flags & .Sampled != 0, "[Gaco] Texture must have Sampled flag to be bound to a shader.");

    entry := GL_State.Bound_Texture.{texture.object, texture.target};
    if bind_to & .Vertex   bound_textures[slot + VS_SHIFT] = entry;
    if bind_to & .Fragment bound_textures[slot + FS_SHIFT] = entry;
    if bind_to & .Compute  bound_textures[slot + CS_SHIFT] = entry;
}

copy_texture :: (from: Texture, to: *Texture) {
    assert(from.width == to.width && from.height == to.height && from.depth == to.depth);
    assert(from.format == to.format && from.mip_levels == to.mip_levels);

    from_pbo := (from.flags & .Copy) != 0;
    to_pbo := (to.flags & .Copy) != 0;

    if from_pbo && to_pbo {
        glBindBuffer(GL_COPY_READ_BUFFER, from.object);
        glBindBuffer(GL_COPY_WRITE_BUFFER, to.object);
        glCopyBufferSubData(GL_COPY_READ_BUFFER, GL_COPY_WRITE_BUFFER, 0, 0, from.pbo_size);
        glBindBuffer(GL_COPY_READ_BUFFER, 0);
        glBindBuffer(GL_COPY_WRITE_BUFFER, 0);
    }
    else if to_pbo {
        if is_block_compression(from.format) {
            gaco_error("Reading back block-compressed textures is not supported on OpenGL ES.");
            return;
        }
        layers := ifx from.flags & .Is_3D 1 else from.depth;
        for layer: 0..layers - 1 {
            for mip: 0..from.mip_levels - 1 {
                width  := mip_size(from.width, mip);
                height := mip_size(from.height, mip);
                depth  := ifx from.flags & .Is_3D mip_size(from.depth, mip) else 1;
                subresource := mip + layer * from.mip_levels;
                offset := gl_pbo_subresource_offset(to, subresource);

                for z: 0..depth - 1 {
                    slice_offset := offset + z * width * height * from.stride;
                    slice_layer := ifx from.flags & .Is_3D then cast(s32)z else cast(s32)layer;
                    gles_read_texture_to_pbo(from, to.object, cast(s32)mip, slice_layer, 0, 0, width, height, slice_offset);
                }
            }
        }
    }
    else if from_pbo {
        glBindBuffer(GL_PIXEL_UNPACK_BUFFER, from.object);
        defer glBindBuffer(GL_PIXEL_UNPACK_BUFFER, 0);
        glBindTexture(to.target, to.object);
        defer glBindTexture(to.target, 0);

        layers := ifx to.flags & .Is_3D 1 else to.depth;
        for layer: 0..layers - 1 {
            for mip: 0..to.mip_levels - 1 {
                width  := mip_size(to.width, mip);
                height := mip_size(to.height, mip);
                depth  := ifx to.flags & .Is_3D mip_size(to.depth, mip) else 1;

                subresource := mip + layer * to.mip_levels;
                offset := gl_pbo_subresource_offset(from, subresource);
                gl_info := GL_TEXTURE_MAP_ARRAY[to.format];

                if is_block_compression(to.format) {
                    if to.target == GL_TEXTURE_2D {
                        glCompressedTexSubImage2D(GL_TEXTURE_2D, xx mip, 0, 0, width, height,
                            gl_info.internal_format, gl_pbo_mip_size(to, mip), cast(*void)offset);
                    } else if to.target == GL_TEXTURE_CUBE_MAP {
                        glCompressedTexSubImage2D(GL_TEXTURE_CUBE_MAP_POSITIVE_X + cast(GLenum)layer, xx mip, 0, 0, width, height,
                            gl_info.internal_format, gl_pbo_mip_size(to, mip), cast(*void)offset);
                    } else {
                        glCompressedTexSubImage3D(to.target, xx mip, 0, 0, xx layer, width, height, depth,
                            gl_info.internal_format, gl_pbo_mip_size(to, mip), cast(*void)offset);
                    }
                } else {
                    if to.target == GL_TEXTURE_2D {
                        glTexSubImage2D(GL_TEXTURE_2D, xx mip, 0, 0, width, height,
                            gl_info.pixel_format, gl_info.pixel_type, cast(*void)offset);
                    } else if to.target == GL_TEXTURE_CUBE_MAP {
                        glTexSubImage2D(GL_TEXTURE_CUBE_MAP_POSITIVE_X + cast(GLenum)layer, xx mip, 0, 0, width, height,
                            gl_info.pixel_format, gl_info.pixel_type, cast(*void)offset);
                    } else {
                        glTexSubImage3D(to.target, xx mip, 0, 0, xx layer, width, height, depth,
                            gl_info.pixel_format, gl_info.pixel_type, cast(*void)offset);
                    }
                }
            }
        }
    }
    else {
        for mip: 0..from.mip_levels - 1 {
            mip_width  := mip_size(from.width, mip);
            mip_height := mip_size(from.height, mip);
            mip_depth  := ifx from.flags & .Is_3D mip_size(from.depth, mip) else from.depth;

            glCopyImageSubData(from.object, from.target, cast(s32)mip, 0, 0, 0,
                to.object, to.target, cast(s32)mip, 0, 0, 0, mip_width, mip_height, mip_depth);
        }
    }

    if to_pbo {
        if to.fence glDeleteSync(to.fence);
        to.fence = glFenceSync(GL_SYNC_GPU_COMMANDS_COMPLETE, 0);
    }
}

copy_texture :: (from: Texture, to: *Texture, source_rect: Rect, source_subresource: u32 = 0) {
    if from.flags & .Copy {
        assert(from.format == to.format);
        block_width, block_height := block_size(cast(u32)source_rect.width, cast(u32)source_rect.height, from.format);
        size := block_width * block_height * from.stride;
        if to.flags & .Copy {
            assert(size <= from.pbo_size && size <= to.pbo_size);
            glBindBuffer(GL_COPY_READ_BUFFER, from.object);
            glBindBuffer(GL_COPY_WRITE_BUFFER, to.object);
            glCopyBufferSubData(GL_COPY_READ_BUFFER, GL_COPY_WRITE_BUFFER, 0, 0, size);
            glBindBuffer(GL_COPY_READ_BUFFER, 0);
            glBindBuffer(GL_COPY_WRITE_BUFFER, 0);
            if to.fence glDeleteSync(to.fence);
            to.fence = glFenceSync(GL_SYNC_GPU_COMMANDS_COMPLETE, 0);
        } else {
            glBindBuffer(GL_PIXEL_UNPACK_BUFFER, from.object);
            update_texture(to, null, Rect.{0, 0, source_rect.width, source_rect.height});
            glBindBuffer(GL_PIXEL_UNPACK_BUFFER, 0);
        }
        return;
    }

    source_mip, source_layer := unpack_subresource(source_subresource, from.mip_levels);
    if to.flags & .Copy {
        if is_block_compression(from.format) {
            gaco_error("Reading back block-compressed textures is not supported on OpenGL ES.");
            return;
        }
        gles_read_texture_to_pbo(from, to.object, source_mip, source_layer, source_rect.x, source_rect.y, cast(u32)source_rect.width, cast(u32)source_rect.height, 0);

        if to.fence glDeleteSync(to.fence);
        to.fence = glFenceSync(GL_SYNC_GPU_COMMANDS_COMPLETE, 0);
    }
    else {
        glCopyImageSubData(from.object, from.target, source_mip,
            source_rect.x, source_rect.y, source_layer,
            to.object, to.target, 0,
            0, 0, 0,
            cast(u32)source_rect.width, cast(u32)source_rect.height, 1);
    }
}

copy_texture :: (from: Texture, to: *Texture, source_box: Box, source_subresource: u32 = 0) {
    if from.flags & .Copy {
        assert(from.format == to.format);
        block_width, block_height := block_size(cast(u32)source_box.width, cast(u32)source_box.height, from.format);
        size := block_width * block_height * cast(u32)source_box.depth * from.stride;
        if to.flags & .Copy {
            assert(size <= from.pbo_size && size <= to.pbo_size);
            glBindBuffer(GL_COPY_READ_BUFFER, from.object);
            glBindBuffer(GL_COPY_WRITE_BUFFER, to.object);
            glCopyBufferSubData(GL_COPY_READ_BUFFER, GL_COPY_WRITE_BUFFER, 0, 0, size);
            glBindBuffer(GL_COPY_READ_BUFFER, 0);
            glBindBuffer(GL_COPY_WRITE_BUFFER, 0);
            if to.fence glDeleteSync(to.fence);
            to.fence = glFenceSync(GL_SYNC_GPU_COMMANDS_COMPLETE, 0);
        } else {
            glBindBuffer(GL_PIXEL_UNPACK_BUFFER, from.object);
            update_texture(to, null, Box.{0, 0, 0, source_box.width, source_box.height, source_box.depth});
            glBindBuffer(GL_PIXEL_UNPACK_BUFFER, 0);
        }
        return;
    }

    if to.flags & .Copy {
        if is_block_compression(from.format) {
            gaco_error("Reading back block-compressed textures is not supported on OpenGL ES.");
            return;
        }
        slice_size := cast(u32)source_box.width * cast(u32)source_box.height * from.stride;
        for z: 0..source_box.depth - 1 {
            gles_read_texture_to_pbo(from, to.object, cast(s32)source_subresource, source_box.z + z,
                source_box.x, source_box.y, cast(u32)source_box.width, cast(u32)source_box.height, cast(u32)z * slice_size);
        }

        if to.fence glDeleteSync(to.fence);
        to.fence = glFenceSync(GL_SYNC_GPU_COMMANDS_COMPLETE, 0);
    }
    else {
        glCopyImageSubData(
            from.object, from.target, cast(s32)source_subresource,
            source_box.x, source_box.y, source_box.z,
            to.object, to.target, 0,
            0, 0, 0,
            cast(u32)source_box.width, cast(u32)source_box.height, cast(u32)source_box.depth
        );
    }
}

copy_from_render_target :: (render_target: Render_Target, to: *Texture, index: u32 = 0) {
    prev_fbo: GLint;
    glGetIntegerv(GL_FRAMEBUFFER_BINDING, *prev_fbo);
    defer glBindFramebuffer(GL_FRAMEBUFFER, cast(GLuint)prev_fbo);

    src_tex: GLuint = 0;
    samples: GLint = 1;

    if render_target.framebuffer == custom_fbo {
        src_tex = custom_color_texture;
        samples = cast(GLint) current_msaa;
    }
    else {
        attachment := GL_COLOR_ATTACHMENT0 + index;
        glBindFramebuffer(GL_FRAMEBUFFER, render_target.framebuffer);
        glGetFramebufferAttachmentParameteriv(GL_FRAMEBUFFER, attachment, GL_FRAMEBUFFER_ATTACHMENT_OBJECT_NAME, xx *src_tex);
        glGetIntegerv(GL_SAMPLES, *samples);
    }

    needs_resolve := samples > 1;

    final_tex := src_tex;
    temp_fbo: GLuint;

    if needs_resolve {
        glGenFramebuffers(1, *temp_fbo);
        glGenTextures(1, *final_tex);

        gl_info := GL_TEXTURE_MAP_ARRAY[to.format];
        glBindTexture(GL_TEXTURE_2D, final_tex);
        glTexStorage2D(GL_TEXTURE_2D, 1, gl_info.internal_format, to.width, to.height);
        glBindTexture(GL_TEXTURE_2D, 0);

        glBindFramebuffer(GL_DRAW_FRAMEBUFFER, temp_fbo);
        glFramebufferTexture2D(GL_DRAW_FRAMEBUFFER, GL_COLOR_ATTACHMENT0, GL_TEXTURE_2D, final_tex, 0);

        glBindFramebuffer(GL_READ_FRAMEBUFFER, render_target.framebuffer);
        glReadBuffer(GL_COLOR_ATTACHMENT0 + index);

        glBlitFramebuffer(
            0, 0, xx to.width, xx to.height,
            0, 0, xx to.width, xx to.height,
            GL_COLOR_BUFFER_BIT,
            GL_NEAREST
        );
    }

    defer if needs_resolve {
        glDeleteFramebuffers(1, *temp_fbo);
        glDeleteTextures(1, *final_tex);
    }

    if to.flags & .Copy {
        gl_info := GL_TEXTURE_MAP_ARRAY[to.format];
        read_fbo := ifx needs_resolve then temp_fbo else render_target.framebuffer;
        glBindFramebuffer(GL_READ_FRAMEBUFFER, read_fbo);
        glReadBuffer(ifx needs_resolve then cast(GLenum)GL_COLOR_ATTACHMENT0 else GL_COLOR_ATTACHMENT0 + index);
        if !gles_can_read_pixels(gl_info.pixel_format, gl_info.pixel_type) {
            gaco_error("Format % cannot be read back via glReadPixels on this OpenGL ES driver.", to.format);
            return;
        }
        glBindBuffer(GL_PIXEL_PACK_BUFFER, to.object);
        glReadPixels(0, 0, to.width, to.height, gl_info.pixel_format, gl_info.pixel_type, null);
        glBindBuffer(GL_PIXEL_PACK_BUFFER, 0);

        if to.fence glDeleteSync(to.fence);
        to.fence = glFenceSync(GL_SYNC_GPU_COMMANDS_COMPLETE, 0);
    }
    else {
        glCopyImageSubData(
            final_tex, GL_TEXTURE_2D, 0, 0, 0, 0,
            to.object, to.target, 0, 0, 0, 0,
            to.width, to.height, 1
        );
    }
}

create_sampler :: (min_filtering: Sampler_Filtering, mag_filtering: Sampler_Filtering, mip_filtering: Sampler_Filtering,
                   u_handling: Sampler_Edge_Handling, v_handling: Sampler_Edge_Handling, w_handling: Sampler_Edge_Handling,
                   border_color := Vector4.{0,0,0,0}, max_anisotropy: u32 = 1, compare_op := Compare_Op.None, debug_name := "") -> Sampler {
    sampler: Sampler;
    glGenSamplers(1, *sampler.object);

    if compare_op != .None {
        glSamplerParameteri(sampler.object, GL_TEXTURE_COMPARE_MODE, GL_COMPARE_REF_TO_TEXTURE);
        glSamplerParameteri(sampler.object, GL_TEXTURE_COMPARE_FUNC, xx GL_COMPARISON_MAP[compare_op]);
    }

    gl_min := cast(GLint) GL_NEAREST_MIPMAP_NEAREST;
    gl_mag := cast(GLint) GL_NEAREST;

    if min_filtering == .Linear gl_min += 1;
    if mag_filtering == .Linear gl_mag += 1;
    if mip_filtering == .Linear gl_min += 2;

    glSamplerParameteri(sampler.object, GL_TEXTURE_MIN_FILTER, gl_min);
    glSamplerParameteri(sampler.object, GL_TEXTURE_MAG_FILTER, gl_mag);
    if has_anisotropy && max_anisotropy > 1 {
        glSamplerParameterf(sampler.object, GL_TEXTURE_MAX_ANISOTROPY, cast(float) max_anisotropy);
    }

    WRAP_TABLE :: GLint.[GL_REPEAT, GL_MIRRORED_REPEAT, GL_CLAMP_TO_EDGE, GL_CLAMP_TO_BORDER];
    glSamplerParameteri(sampler.object, GL_TEXTURE_WRAP_S, WRAP_TABLE[u_handling]);
    glSamplerParameteri(sampler.object, GL_TEXTURE_WRAP_T, WRAP_TABLE[v_handling]);
    glSamplerParameteri(sampler.object, GL_TEXTURE_WRAP_R, WRAP_TABLE[w_handling]);

    glSamplerParameterfv(sampler.object, GL_TEXTURE_BORDER_COLOR, border_color.component.data);

    if debug_name  gl_set_debug_name(sampler.object, GL_SAMPLER, debug_name);

    return sampler;
}

create_timer :: (debug_name := "") -> Timer {
    timer: Timer;
    if !has_timer_query return timer;

    glGenQueries(timer.queries.count, timer.queries.data);
    if debug_name {
        gl_set_debug_name(timer.start_query, GL_QUERY, tprint("%_Start", debug_name));
        gl_set_debug_name(timer.end_query, GL_QUERY, tprint("%_End", debug_name));
    }

    return timer;
}

start_timer :: (timer: *Timer) {
    if !has_timer_query return;
    timer.recording = true;
    glQueryCounterEXT(timer.start_query, GL_TIMESTAMP);
}

stop_timer :: (timer: *Timer) {
    if !has_timer_query return;
    glQueryCounterEXT(timer.end_query, GL_TIMESTAMP);
}

timer_get_ms :: (timer: *Timer) -> ready: bool, float {
    if !has_timer_query || !timer.recording return true, 0.0;

    start_timestamp: u64;
    end_timestamp: u64;

    available: GLuint = 0;
    glGetQueryObjectuiv(timer.end_query, GL_QUERY_RESULT_AVAILABLE, *available);

    if !available return false, 0.0;

    timer.recording = false;
    glGetQueryObjectui64vEXT(timer.start_query, GL_QUERY_RESULT, *start_timestamp);
    glGetQueryObjectui64vEXT(timer.end_query, GL_QUERY_RESULT, *end_timestamp);

    return true, cast(float)((end_timestamp - start_timestamp).(float64) / 1000000.0);
}

#scope_module

backend_set_viewport :: (using desc: Viewport_Desc) {
    glViewport(cast(GLint)x, cast(GLint)y, cast(GLsizei)width, cast(GLsizei)height);
    glDepthRangef(near_depth, far_depth);
}

backend_set_rasterizer_state :: (desc: Rasterizer_Desc) {
    // Wireframe (glPolygonMode), GL_DEPTH_CLAMP, and GL_LINE_SMOOTH are not core in OpenGL ES 3.2.
    if desc.cull_mode == .None {
        glDisable(GL_CULL_FACE);
    } else {
        glEnable(GL_CULL_FACE);
        glCullFace(GL_CULL_MODE_MAP[desc.cull_mode]);
    }

    // Because vertex shaders flip gl_Position.y (matching glClipControl(GL_UPPER_LEFT)),
    // window-space triangle winding is inverted relative to desktop GL.
    front_face := ifx desc.front_counter_clockwise then cast(u32)GL_CW else GL_CCW;
    glFrontFace(front_face);

    if desc.depth_bias != 0 || desc.slope_scaled_depth_bias != 0.0 {
        glEnable(GL_POLYGON_OFFSET_FILL);
        if has_polygon_offset_clamp {
            glPolygonOffsetClampEXT(desc.slope_scaled_depth_bias, cast(float) desc.depth_bias, desc.depth_bias_clamp);
        } else {
            glPolygonOffset(desc.slope_scaled_depth_bias, cast(float) desc.depth_bias);
        }
    } else {
        glDisable(GL_POLYGON_OFFSET_FILL);
    }

    if desc.scissor_enable {
        glEnable(GL_SCISSOR_TEST);
    } else {
        glDisable(GL_SCISSOR_TEST);
    }
}

#scope_file

has_anisotropy: bool;
has_srgb_write_control: bool;
has_timer_query: bool;
has_base_instance: bool;
has_polygon_offset_clamp: bool;

glQueryCounterEXT: (id: GLuint, target: GLenum) #c_call;
glGetQueryObjectui64vEXT: (id: GLuint, pname: GLenum, params: *GLuint64) #c_call;
glDrawArraysInstancedBaseInstanceEXT: (mode: GLenum, first: GLint, count: GLsizei, instancecount: GLsizei, baseinstance: GLuint) #c_call;
glDrawElementsInstancedBaseVertexBaseInstanceEXT: (mode: GLenum, count: GLsizei, type: GLenum, indices: *void, instancecount: GLsizei, basevertex: GLint, baseinstance: GLuint) #c_call;
glPolygonOffsetClampEXT: (factor: GLfloat, units: GLfloat, clamp: GLfloat) #c_call;

spirv_to_glsl_es :: (spirv: string, stage: Shader_Type, mappings: *[..]Texture_Sampler_Mapping) -> string, bool {
    SPVC :: #import,dir "../modules/spirv_cross";
    using SPVC;

    if spirv.count < 20 || spirv.count % 4 != 0 {
        gaco_error("Invalid SPIR-V bytecode size: %", spirv.count);
        return "", false;
    }

    ctx: spvc_context;
    if spvc_context_create(*ctx) != .SUCCESS {
        gaco_error("Failed to create SPIRV-Cross context.");
        return "", false;
    }
    defer spvc_context_destroy(ctx);

    parsed_ir: spvc_parsed_ir;
    if spvc_context_parse_spirv(ctx, cast(*u32) spirv.data, cast(u64)(spirv.count / 4), *parsed_ir) != .SUCCESS {
        gaco_error("SPIRV-Cross failed to parse SPIR-V: %", to_string(spvc_context_get_last_error_string(ctx)));
        return "", false;
    }

    compiler: spvc_compiler;
    if spvc_context_create_compiler(ctx, .GLSL, parsed_ir, .TAKE_OWNERSHIP, *compiler) != .SUCCESS {
        gaco_error("SPIRV-Cross failed to create GLSL compiler: %", to_string(spvc_context_get_last_error_string(ctx)));
        return "", false;
    }

    dummy_sampler_id: spvc_variable_id;
    spvc_compiler_build_dummy_sampler_for_combined_images(compiler, *dummy_sampler_id);

    if spvc_compiler_build_combined_image_samplers(compiler) != .SUCCESS {
        gaco_error("SPIRV-Cross failed to build combined image samplers: %", to_string(spvc_context_get_last_error_string(ctx)));
        return "", false;
    }

    combined_ptr: *spvc_combined_image_sampler;
    combined_count: u64;
    if spvc_compiler_get_combined_image_samplers(compiler, *combined_ptr, *combined_count) != .SUCCESS {
        gaco_error("SPIRV-Cross failed to get combined image samplers: %", to_string(spvc_context_get_last_error_string(ctx)));
        return "", false;
    }

    for i: 0..cast(s64)combined_count - 1 {
        c := combined_ptr[i];
        img_binding := spvc_compiler_get_decoration(compiler, c.image_id, .Binding);
        samp_binding: u8;
        if c.sampler_id == dummy_sampler_id {
            samp_binding = Texture_Sampler_Mapping.NO_SAMPLER;
        } else {
            samp_binding = cast(u8) spvc_compiler_get_decoration(compiler, c.sampler_id, .Binding);
        }

        mapped_idx: u8;
        found := false;
        for m: mappings.* {
            if m.texture_index == cast(u8)img_binding && m.sampler_index == samp_binding && m.stage == stage {
                mapped_idx = m.mapped_index;
                found = true;
                break;
            }
        }

        if !found {
            mapped_idx = cast(u8) mappings.count;
            mapping := Texture_Sampler_Mapping.{
                mapped_index  = mapped_idx,
                texture_index = cast(u8) img_binding,
                sampler_index = samp_binding,
                stage         = stage,
            };
            array_add(mappings, mapping);
        }

        spvc_compiler_set_decoration(compiler, c.combined_id, .Binding, cast(u32) mapped_idx);
    }

    options: spvc_compiler_options;
    if spvc_compiler_create_compiler_options(compiler, *options) != .SUCCESS {
        gaco_error("SPIRV-Cross failed to create compiler options.");
        return "", false;
    }

    spvc_compiler_options_set_uint(options, .GLSL_VERSION, 320);
    spvc_compiler_options_set_bool(options, .GLSL_ES, 1);
    spvc_compiler_options_set_bool(options, .GLSL_SEPARATE_SHADER_OBJECTS, 1);
    spvc_compiler_options_set_bool(options, .GLSL_ENABLE_420PACK_EXTENSION, 0);
    spvc_compiler_options_set_bool(options, .GLSL_ES_DEFAULT_FLOAT_PRECISION_HIGHP, 1);
    spvc_compiler_options_set_bool(options, .GLSL_ES_DEFAULT_INT_PRECISION_HIGHP, 1);
    spvc_compiler_options_set_bool(options, .GLSL_SUPPORT_NONZERO_BASE_INSTANCE, 0);

    if stage == .Vertex {
        spvc_compiler_options_set_bool(options, .FIXUP_DEPTH_CONVENTION, 1);
        spvc_compiler_options_set_bool(options, .FLIP_VERTEX_Y, 1);
    }

    spvc_compiler_install_compiler_options(compiler, options);

    glsl_cstr: *u8;
    if spvc_compiler_compile(compiler, *glsl_cstr) != .SUCCESS {
        gaco_error("SPIRV-Cross GLSL ES compilation failed: %", to_string(spvc_context_get_last_error_string(ctx)));
        return "", false;
    }

    return copy_string(to_string(glsl_cstr)), true;
}

get_input_vao :: (layout: Input_Layout) -> GLuint {
    prev_vao: GLint;
    glGetIntegerv(GL_VERTEX_ARRAY_BINDING, *prev_vao);
    defer glBindVertexArray(cast(GLuint)prev_vao);

    input_vao: GLuint;
    glGenVertexArrays(1, *input_vao);
    glBindVertexArray(input_vao);

    for layout.elements {
        type, attrib_type, component_count := input_format_to_gl(it.format);
        if type == 0 {
            glDeleteVertexArrays(1, *input_vao);
            return 0;
        }

        slot := cast(GLuint)it.input_slot;
        if it.input_slot == 1 {
            glVertexBindingDivisor(slot, it.step_rate);
        }

        scalar_bytes := format_scalar_bytes(it.format);
        for j: 0..it.row_count - 1 {
            loc    := cast(GLuint)it.location + cast(GLuint)j;
            offset := cast(u32)it.offset + cast(u32)j * cast(u32)component_count * scalar_bytes;

            glEnableVertexAttribArray(loc);
            if attrib_type == {
                case .Float;      glVertexAttribFormat(loc, cast(s32)component_count, type, GL_FALSE, offset);
                case .Normalized; glVertexAttribFormat(loc, cast(s32)component_count, type, GL_TRUE, offset);
                case .Int;        glVertexAttribIFormat(loc, cast(s32)component_count, type, offset);
                case .Double;     glVertexAttribFormat(loc, cast(s32)component_count, type, GL_FALSE, offset);
            }

            glVertexAttribBinding(loc, slot);
        }
    }

    return input_vao;
}

#scope_module
flush_resource_bindings :: (mappings: []Texture_Sampler_Mapping, stage: Shader_Type) {
    for mappings {
        if it.stage != stage continue;

        unit := it.mapped_index;
        tex := bound_textures[it.texture_index];

        glActiveTexture(GL_TEXTURE0 + cast(GLenum)unit);
        if tex.object != 0 {
            glBindTexture(tex.target, tex.object);
        }

        if it.sampler_index != Texture_Sampler_Mapping.NO_SAMPLER {
            sampler_object := bound_samplers[it.sampler_index];
            if sampler_object == 0
                sampler_object = default_sampler.object;

            glBindSampler(cast(GLuint)unit, sampler_object);
        } else {
            glBindSampler(cast(GLuint)unit, 0);
        }
    }
}

#scope_file

gles_map_buffer :: inline (object: GLuint, size: u32, flags: Map_Flags, $copy: bool, fence: GLsync, offset: u32 = 0) -> *void, busy: bool {
    if flags & .Non_Blocking && fence {
        status := glClientWaitSync(fence, 0, 0);
        if status == GL_TIMEOUT_EXPIRED {
            return null, true;
        }
        if status == GL_WAIT_FAILED {
            gaco_error("glClientWaitSync failed.");
            return null, false;
        }
    }

    access: GLbitfield;
    if flags & .Read  access |= GL_MAP_READ_BIT;
    if flags & .Write {
        access |= GL_MAP_WRITE_BIT;
        if flags & .Non_Blocking access |= GL_MAP_UNSYNCHRONIZED_BIT;
        #if !copy access |= GL_MAP_INVALIDATE_BUFFER_BIT;
    }

    glBindBuffer(GL_COPY_WRITE_BUFFER, object);
    ptr := glMapBufferRange(GL_COPY_WRITE_BUFFER, offset, size, access);
    glBindBuffer(GL_COPY_WRITE_BUFFER, 0);
    if !ptr {
        gaco_error("Couldn't map object!");
        return null, false;
    }

    return ptr, false;
}

gles_can_read_pixels :: (pixel_format: GLenum, pixel_type: GLenum) -> bool {
    if pixel_format == GL_RGBA && (pixel_type == GL_UNSIGNED_BYTE || pixel_type == GL_FLOAT) return true;
    if pixel_format == GL_RGBA_INTEGER && (pixel_type == GL_INT || pixel_type == GL_UNSIGNED_INT) return true;

    impl_format, impl_type: GLint;
    glGetIntegerv(GL_IMPLEMENTATION_COLOR_READ_FORMAT, *impl_format);
    glGetIntegerv(GL_IMPLEMENTATION_COLOR_READ_TYPE, *impl_type);
    return pixel_format == cast(GLenum)impl_format && pixel_type == cast(GLenum)impl_type;
}

gles_read_texture_to_pbo :: (from: Texture, pbo: GLuint, mip: s32, layer: s32, x: s32, y: s32, width: u32, height: u32, pbo_offset: u32) {
    prev_fbo: GLint;
    glGetIntegerv(GL_FRAMEBUFFER_BINDING, *prev_fbo);

    temp_fbo: GLuint;
    glGenFramebuffers(1, *temp_fbo);
    glBindFramebuffer(GL_READ_FRAMEBUFFER, temp_fbo);

    if from.target == GL_TEXTURE_2D {
        glFramebufferTexture2D(GL_READ_FRAMEBUFFER, GL_COLOR_ATTACHMENT0, GL_TEXTURE_2D, from.object, mip);
    } else if from.target == GL_TEXTURE_CUBE_MAP {
        glFramebufferTexture2D(GL_READ_FRAMEBUFFER, GL_COLOR_ATTACHMENT0, GL_TEXTURE_CUBE_MAP_POSITIVE_X + cast(GLenum)layer, from.object, mip);
    } else {
        glFramebufferTextureLayer(GL_READ_FRAMEBUFFER, GL_COLOR_ATTACHMENT0, from.object, mip, layer);
    }

    gl_info := GL_TEXTURE_MAP_ARRAY[from.format];
    if gles_can_read_pixels(gl_info.pixel_format, gl_info.pixel_type) {
        glBindBuffer(GL_PIXEL_PACK_BUFFER, pbo);
        glReadPixels(x, y, width, height, gl_info.pixel_format, gl_info.pixel_type, cast(*void)cast(u64)pbo_offset);
        glBindBuffer(GL_PIXEL_PACK_BUFFER, 0);
    } else {
        gaco_error("Format % cannot be read back via glReadPixels on this OpenGL ES driver.", from.format);
    }

    glBindFramebuffer(GL_FRAMEBUFFER, cast(GLuint)prev_fbo);
    glDeleteFramebuffers(1, *temp_fbo);
}

#load "gl_common.jai";
