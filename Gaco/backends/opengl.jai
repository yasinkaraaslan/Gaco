init :: (window: Window_Type) -> bool {
    TARGET_MAJOR :: 4;
    TARGET_MINOR :: 5;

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
            // setenv("__EGL_VENDOR_LIBRARY_FILENAMES", "/usr/share/glvnd/egl_vendor.d/10_nvidia.json", 1);
            // setenv("__NV_PRIME_RENDER_OFFLOAD_PROVIDER","NVIDIA-G0", 1);
        }
    }

    #if OS == .WINDOWS {
        if !wgl_create_context(window, TARGET_MAJOR, TARGET_MINOR, DEBUG) return false;
    }
    else {
        // Mesa has a bug. We can't enable debug it until it's fixed.
        // https://gitlab.freedesktop.org/mesa/mesa/-/work_items/16043
        if !egl_create_context(window, TARGET_MAJOR, TARGET_MINOR, debug=false) return false;
    }

    if !load_gl() return false;
    major, minor := gl_get_version();

    // We support 4.5 and require SPIR-V extension.
    if major < TARGET_MAJOR || (major == TARGET_MAJOR && minor < TARGET_MINOR) {
        gaco_error("Unsupported OpenGL version: %.%, need at least %.%", major, minor, TARGET_MAJOR, TARGET_MINOR);
        return false;
    }

    SPIRV_EXT_NAME :: "GL_ARB_gl_spirv";
    if !gl_supports_extension(SPIRV_EXT_NAME) {
        gaco_error("Required OpenGL extension '%' is not supported by this machine.", SPIRV_EXT_NAME);
        return false;
    }

    #if DEBUG {
        glEnable(GL_DEBUG_OUTPUT);
        glEnable(GL_DEBUG_OUTPUT_SYNCHRONOUS);
        glDebugMessageCallback(gl_debug_callback, null);
    }

    glCreateProgramPipelines(1, *global_pipeline);
    glBindProgramPipeline(global_pipeline);

    // Compute-only program
    if window == INVALID_WINDOW return true;

    #if DEBUG {
        renderer_name := glGetString(GL_RENDERER);
        log("[Gaco] OpenGL Renderer: %", to_string(renderer_name));
    }

    main_window = window;

    // NOTE(Yasin): Setting this on its own just makes the output upside down so
    // we reinvert it when blitting our custom framebuffer to the backbuffer. (check present())
    //
    // So why set this then? Because otherwise, if you draw to a texture and try to read it from
    // cpu or sample it from gpu, the memory layout would be different between D3D11 and OpenGL, which is annoying.
    //
    // Now everything seems to work correctly with our trick, but if a library directly plugs into OpenGL (such as ImGui)
    // and assumes GL_UPPER_LEFT means the screen is upside down, we might get unwanted effects.
    // You have to make sure the library doesn't depend on this value or better yet, maybe not plug something directly to
    // a backend since the purpose of this module is to abstract away all the weird differences and annoyances.
    glClipControl(GL_UPPER_LEFT, GL_ZERO_TO_ONE);

    glEnable(GL_SAMPLE_MASK);
    glEnable(GL_FRAMEBUFFER_SRGB);
    glEnable(GL_TEXTURE_CUBE_MAP_SEAMLESS);
    glEnable(GL_PRIMITIVE_RESTART_FIXED_INDEX);
    glDisable(GL_DITHER);

    glProvokingVertex(GL_FIRST_VERTEX_CONVENTION);
    glPixelStorei(GL_PACK_ALIGNMENT, 1);
    glPixelStorei(GL_UNPACK_ALIGNMENT, 1);

    // So we can bind vertex buffers without setting a shader.
    glCreateVertexArrays(1, *empty_stupid_vao);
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

    glCreateBuffers(1, *buffer.object);

    storage_flags: GLbitfield;
    #if type == .Copy {
        storage_flags |= GL_MAP_READ_BIT | GL_CLIENT_STORAGE_BIT;
    }
    else if usage == .Default {
        storage_flags |= GL_DYNAMIC_STORAGE_BIT;
    }

    if usage == .Dynamic {
        storage_flags |= GL_MAP_WRITE_BIT;
    }

    glNamedBufferStorage(buffer.object, buffer.size, data, storage_flags);
    if debug_name  gl_set_debug_name(buffer.object, GL_BUFFER, debug_name);

    return buffer;
}

// You can ignore 'busy' if you didn't specify .Non_Blocking
map_buffer :: (buffer: *Buffer, flags: Map_Flags) -> *void, busy: bool {
    data, busy := gl_map_buffer(buffer.object, buffer.size, flags, buffer.type == .Copy, buffer.fence);
    return data, busy;
}

unmap_buffer :: (buffer: *Buffer) {
    if glUnmapNamedBuffer(buffer.object) == GL_FALSE {
        log_error("[Gaco] Couldn't unmap buffer!");
    }

    if buffer.fence {
        glDeleteSync(buffer.fence);
        buffer.fence = 0;
    }
}

// This is actually here for api compatibility with D3D11.
// The 'Texture' we have here is a pixel buffer object. So we assert that before doing anything.
// You can ignore 'busy' if you didn't specify .Non_Blocking
map_texture :: (texture: *Texture, flags: Map_Flags, subresource: u32 = 0) -> *void, busy: bool {
    assert(texture.flags & .Copy != 0, "[Gaco] Only copy textures can be mapped to read.");
    offset := gl_pbo_subresource_offset(texture, subresource);
    mip, _ := unpack_subresource(subresource, texture.mip_levels);
    data, busy := gl_map_buffer(texture.object, gl_pbo_mip_size(texture, cast(u32)mip), flags, true, texture.fence, offset);
    return data, busy;
}

unmap_texture :: (texture: *Texture, subresource: u32 = 0) {
    assert(texture.flags & .Copy != 0);
    if glUnmapNamedBuffer(texture.object) == GL_FALSE {
        log_error("[Gaco] Couldn't unmap texture!");
    }

    if texture.fence {
        glDeleteSync(texture.fence);
        texture.fence = 0;
    }
}

update_buffer :: (buffer: *Buffer, data: *void) {
    glNamedBufferSubData(buffer.object, 0, buffer.size, data);
}

update_texture :: (texture: *Texture, data: *void, rect: Rect, subresource: u32 = 0) {
    mip, layer := unpack_subresource(subresource, texture.mip_levels);

    is_layered := texture.flags & .Is_3D || texture.flags & .Cubemap || texture.depth > 1;
    gl_info := GL_TEXTURE_MAP_ARRAY[texture.format];

    if is_block_compression(texture.format) {
        block_width  := (cast(u32)rect.width + 3) / 4;
        block_height := (cast(u32)rect.height + 3) / 4;
        image_size := cast(u32)(block_width * block_height * texture.stride);

        if is_layered {
            glCompressedTextureSubImage3D(texture.object, mip,
                rect.x, rect.y, layer, cast(u32)rect.width, cast(u32)rect.height, 1,
                gl_info.internal_format, image_size, data);
        } else {
            glCompressedTextureSubImage2D(texture.object, mip,
                rect.x, rect.y, cast(u32)rect.width, cast(u32)rect.height,
                gl_info.internal_format, image_size, data);
        }
    }
    else {
        if is_layered {
            glTextureSubImage3D(texture.object, mip,
                rect.x, rect.y, layer, cast(u32)rect.width, cast(u32)rect.height, 1,
                gl_info.pixel_format, gl_info.pixel_type, data);
        } else {
            glTextureSubImage2D(texture.object, mip,
                rect.x, rect.y, cast(u32)rect.width, cast(u32)rect.height,
                gl_info.pixel_format, gl_info.pixel_type, data);
        }
    }
}

update_texture :: (texture: *Texture, data: *void, box: Box, subresource: u32 = 0) {
    gl_info := GL_TEXTURE_MAP_ARRAY[texture.format];

    if is_block_compression(texture.format) {
        block_width  := (cast(u32)box.width + 3) / 4;
        block_height := (cast(u32)box.height + 3) / 4;
        image_size   := cast(u32)(block_width * block_height * texture.stride * cast(u32)box.depth);

        glCompressedTextureSubImage3D(
            texture.object, cast(s32)subresource,
            box.x, box.y, box.z,
            cast(u32)box.width, cast(u32)box.height, cast(u32)box.depth,
            gl_info.internal_format, image_size, data
        );
    }
    else {
        glTextureSubImage3D(
            texture.object, cast(s32)subresource,
            box.x, box.y, box.z,
            cast(u32)box.width, cast(u32)box.height, cast(u32)box.depth,
            gl_info.pixel_format, gl_info.pixel_type, data
        );
    }
}

write_buffer :: (buffer: *Buffer, data: *void, size: int) {
    mapped := glMapNamedBufferRange(buffer.object, 0, size, GL_MAP_WRITE_BIT | GL_MAP_INVALIDATE_BUFFER_BIT);
    memcpy(mapped, data, size);
    glUnmapNamedBuffer(buffer.object);
}

copy_buffer :: (from: Buffer, to: *Buffer) {
    glCopyNamedBufferSubData(from.object, to.object, 0, 0, from.size);

    #if to.type == .Copy {
        if to.fence glDeleteSync(to.fence);
        to.fence = glFenceSync(GL_SYNC_GPU_COMMANDS_COMPLETE, 0);
    }
}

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

    compile :: (entry_point: string, shader_type: Shader_Type) -> string #expand {
        `args.entry_point = entry_point;

        // Convert to DXC shader type
        if shader_type == {
        case .Vertex;   `args.shader_type = .Vertex;
        case .Fragment; `args.shader_type = .Fragment;
        case .Compute;  `args.shader_type = .Compute;
        }

        extra_args: [..]string;
        extra_args.allocator = temp;


        // array_add(*extra_args, "-fspv-flatten-resource-arrays");
        // array_add(*extra_args, "-fvk-auto-shift-bindings");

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
        new_bytecode := build_combined_image_samplers(cast(string)result, shader_type, *sampler_mappings);
        return new_bytecode;
    }

    if type & .Vertex {
        bytecode.vs = compile(VS_ENTRY_POINT, .Vertex);
        if bytecode.vs
            bytecode.input_layout = reflect_input_layout(bytecode.vs);
    }
    if type & .Fragment {
        bytecode.fs = compile(FS_ENTRY_POINT, .Fragment);
    }
    if type & .Compute {
        bytecode.cs = compile(CS_ENTRY_POINT, .Compute);
    }
    bytecode.mappings = array_copy(sampler_mappings);
    return bytecode, true;
}

load_shader_from_bytecode :: (bytecode: Shader_Bytecode, type: Shader_Type, debug_name := "") -> Shader {
    shader: Shader;
    load :: (shader_type: GLenum, binary: string, entry_point: string) -> GLuint #expand {
        program := glCreateProgram();
        glProgramParameteri(program, GL_PROGRAM_SEPARABLE, 1);
        if `debug_name  gl_set_debug_name(program, GL_PROGRAM, `debug_name);

        shader := glCreateShader(shader_type);
        defer if shader glDeleteShader(shader);

        glShaderBinary(1, *shader, GL_SHADER_BINARY_FORMAT_SPIR_V, binary.data, cast(u32)binary.count);
        glSpecializeShader(shader, entry_point, 0, null, null);
        is_compiled: GLint;
        glGetShaderiv(shader, GL_COMPILE_STATUS, *is_compiled);
        if is_compiled == 0 {
            info_len: GLint;
            glGetShaderiv(shader, GL_INFO_LOG_LENGTH, *info_len);
            if info_len > 0 {
                info_log := alloc(info_len,, temp);
                glGetShaderInfoLog(shader, cast(GLsizei)info_len, null, info_log);
                gaco_error("Shader compilation failed: %", to_string(info_log));
            }
            else {
                gaco_error("Shader compilation failed with no info log.");
            }
            gaco_error("Shader loading failed.");
            return,invoker .{};
        }

        glAttachShader(program, shader);
        glLinkProgram(program);
        is_linked: GLint;
        glGetProgramiv(program, GL_LINK_STATUS, *is_linked);
        if is_linked == 0 {
            info_len: GLint;
            glGetProgramiv(program, GL_INFO_LOG_LENGTH, *info_len);

            if info_len > 0 {
                info_log := alloc(info_len,, temp);
                glGetProgramInfoLog(program, cast(GLsizei)info_len, null, info_log);
                gaco_error("Shader linking failed: %", to_string(info_log));
            } else {
                gaco_error("Shader linking failed with no info log.");
            }
            glDeleteProgram(program);
            return,invoker .{};
        }
        return program;
    }

    if type & .Vertex {
        shader.input_vao = get_input_vao(bytecode.input_layout);
        if debug_name gl_set_debug_name(shader.input_vao, GL_VERTEX_ARRAY, debug_name);
        shader.vs_program = load(GL_VERTEX_SHADER, bytecode.vs, VS_ENTRY_POINT);
    }
    if type & .Fragment {
        shader.fs_program = load(GL_FRAGMENT_SHADER, bytecode.fs, FS_ENTRY_POINT);
    }
    if type & .Compute {
        shader.cs_program = load(GL_COMPUTE_SHADER, bytecode.cs, CS_ENTRY_POINT);
    }

    shader.type = type;
    shader.mappings = array_copy(bytecode.mappings);

    return shader;
}

clear :: inline (color: Vector4, depth := 1.0, stencil: u8 = 0, $flags: Clear_Flags = .Color | .Depth | .Stencil) {
    window_render_target := Render_Target.{custom_fbo, 1};

    clear(window_render_target, color, depth, stencil, flags);

    // Commented code clears the currently bound framebuffer.

    // glClearColor(r,g,b,a);
    // glClearDepthf(depth);
    // glClearStencil(cast(GLint)stencil);

    // mask: GLbitfield;
    // #if flags & .Color
    //     mask |= GL_COLOR_BUFFER_BIT;
    // #if flags & .Depth
    //     mask |= GL_DEPTH_BUFFER_BIT;
    // #if flags & .Stencil
    //     mask |= GL_STENCIL_BUFFER_BIT;
    // glClear(mask);
}

clear :: (render_target: Render_Target, color: Vector4, depth := 1.0, stencil: u8 = 0, $flags: Clear_Flags = .Color | .Depth | .Stencil) {
    #if flags & .Color {
        if render_target.color_view_count > 0 {
            for 0..render_target.color_view_count - 1 {
                glClearNamedFramebufferfv(render_target.framebuffer, GL_COLOR, cast(s32)it, color.component.data);
            }
        }
    }

    #if (flags & .Depth) && (flags & .Stencil) {
        glClearNamedFramebufferfi(render_target.framebuffer, GL_DEPTH_STENCIL, 0, depth, cast(s32)stencil);
    }
    else #if flags & .Depth {
        glClearNamedFramebufferfv(render_target.framebuffer, GL_DEPTH, 0, *depth);
    }
    else #if flags & .Stencil {
        val := cast(s32)stencil;
        glClearNamedFramebufferiv(render_target.framebuffer, GL_STENCIL, 0, *val);
    }
}

draw_instanced :: ($indexed: bool, count: u32, instance_count: u32, first: u32 = 0, first_instance: u32 = 0, base_vertex: s32 = 0) {
    flush_graphics_bindings();
    format := ifx current_index_stride == 4 cast(u32)GL_UNSIGNED_INT else cast(u32)GL_UNSIGNED_SHORT;
    #if indexed {
        glDrawElementsInstancedBaseVertexBaseInstance(current_primitive_mode, count, format, cast(*void)(current_index_stride * first), instance_count, base_vertex, first_instance);
    }
    else {
        glDrawArraysInstancedBaseInstance(current_primitive_mode, first, count, instance_count, first_instance);
    }
}

present :: (interval: u32 = 1) {
    if xx interval != current_swap_interval {
        set_swap_interval(xx interval);
    }

    current_fbo: GLuint;
    glGetIntegerv(GL_FRAMEBUFFER_BINDING, cast(*s32)*current_fbo);
    glBindFramebuffer(GL_FRAMEBUFFER, 0);
    defer glBindFramebuffer(GL_FRAMEBUFFER, current_fbo);

    // Disable when blitting to avoid unwanted gamma correction.
    glDisable(GL_FRAMEBUFFER_SRGB);

    if current_msaa == 1 || (internal_width == window_width && internal_height == window_height) {
        glBlitNamedFramebuffer(
            custom_fbo, 0,
            0, 0, internal_width, internal_height,
            0, window_height, window_width, 0,
            GL_COLOR_BUFFER_BIT,
            ifx current_msaa == 1 then cast(u32)GL_LINEAR else GL_NEAREST
        );
    }
    else { // Slow path if you are rendering at a different resolution with msaa
        glBlitNamedFramebuffer(
            custom_fbo, resolve_fbo,
            0, 0, internal_width, internal_height,
            0, 0, internal_width, internal_height,
            GL_COLOR_BUFFER_BIT,
            GL_NEAREST
        );

        glBlitNamedFramebuffer(
            resolve_fbo, 0,
            0, 0, internal_width, internal_height,
            0, window_height, window_width, 0,
            GL_COLOR_BUFFER_BIT,
            GL_LINEAR
        );
    }

    glEnable(GL_FRAMEBUFFER_SRGB);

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

    draw_buffers := NewArray(color_textures.count, GLenum,, temp);
    glCreateFramebuffers(1, *render_target.framebuffer);

    for color_textures {
        if !(it.flags & .Render_Target) {
            gaco_error("Color texture used for creating a render target must have Render_Target flag.");
            return .{};
        }

        attachment := GL_COLOR_ATTACHMENT0 + cast(u32)it_index;
        glNamedFramebufferTexture(render_target.framebuffer, attachment, it.object, 0);
        draw_buffers[it_index] = attachment;
    }

    if is_valid(depth_stencil_texture) {
        attachment : GLenum = GL_DEPTH_ATTACHMENT;
        gl_info := GL_TEXTURE_MAP_ARRAY[depth_stencil_texture.format];
        if gl_info.pixel_format == GL_DEPTH_STENCIL {
            attachment = GL_DEPTH_STENCIL_ATTACHMENT;
        }
        glNamedFramebufferTexture(render_target.framebuffer, attachment, depth_stencil_texture.object, 0);
    }

    render_target.color_view_count = cast(u32)draw_buffers.count;
    glNamedFramebufferDrawBuffers(render_target.framebuffer, cast(u32)draw_buffers.count, draw_buffers.data);

    status := glCheckNamedFramebufferStatus(render_target.framebuffer, GL_FRAMEBUFFER);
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

    glCreateFramebuffers(1, *custom_fbo);

    color_info := GL_TEXTURE_MAP_ARRAY[color_format];
    depth_info := GL_TEXTURE_MAP_ARRAY[depth_format];

    if msaa > 1 {
        glCreateTextures(GL_TEXTURE_2D_MULTISAMPLE, 1, *custom_color_texture);
        glTextureStorage2DMultisample(custom_color_texture, msaa, color_info.internal_format, xx width, xx height, GL_TRUE);
    }
    else {
        glCreateTextures(GL_TEXTURE_2D, 1, *custom_color_texture);
        glTextureStorage2D(custom_color_texture, 1, color_info.internal_format, xx width, xx height);
    }

    glNamedFramebufferTexture(custom_fbo, GL_COLOR_ATTACHMENT0, custom_color_texture, 0);

    glCreateRenderbuffers(1, *custom_rbo);
    depth_attachment : GLenum = GL_DEPTH_ATTACHMENT;
    if depth_info.pixel_format == GL_DEPTH_STENCIL {
        depth_attachment = GL_DEPTH_STENCIL_ATTACHMENT;
    }
    glNamedRenderbufferStorageMultisample(custom_rbo, msaa, depth_info.internal_format, xx width, xx height);
    glNamedFramebufferRenderbuffer(custom_fbo, depth_attachment, GL_RENDERBUFFER, custom_rbo);

    glCreateFramebuffers(1, *resolve_fbo);
    glCreateTextures(GL_TEXTURE_2D, 1, *resolve_color_texture);
    glTextureStorage2D(resolve_color_texture, 1, color_info.internal_format, xx width, xx height);
    glNamedFramebufferTexture(resolve_fbo, GL_COLOR_ATTACHMENT0, resolve_color_texture, 0);
    #if DEBUG {
        status := glCheckNamedFramebufferStatus(custom_fbo, GL_FRAMEBUFFER);
        if status != GL_FRAMEBUFFER_COMPLETE {
            log_error("[Gaco] Custom FBO is incomplete! Status: 0x%", formatInt(status, 16));
        }
        status = glCheckNamedFramebufferStatus(resolve_fbo, GL_FRAMEBUFFER);
        if status != GL_FRAMEBUFFER_COMPLETE {
            log_error("[Gaco] Resolve FBO is incomplete! Status: 0x%", formatInt(status, 16));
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
        glCreateBuffers(1, *texture.object);
        glNamedBufferStorage(texture.object, size, null, GL_MAP_READ_BIT | GL_MAP_WRITE_BIT | GL_CLIENT_STORAGE_BIT);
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
    glCreateTextures(target, 1, *texture.object);

    if flags & .Multisample {
        if is_array {
            glTextureStorage3DMultisample(texture.object, mip_levels_or_msaa, gl_info.internal_format, width, height, texture.depth, GL_TRUE);
        } else {
            glTextureStorage2DMultisample(texture.object, mip_levels_or_msaa, gl_info.internal_format, width, height, GL_TRUE);
        }
    }
    else {
        if target == GL_TEXTURE_3D || target == GL_TEXTURE_2D_ARRAY || target == GL_TEXTURE_CUBE_MAP_ARRAY {
            glTextureStorage3D(texture.object, mip_levels, gl_info.internal_format, width, height, texture.depth);
        }
        else {
            // GL_TEXTURE_2D, GL_TEXTURE_1D, and GL_TEXTURE_CUBE_MAP use 2D storage
            glTextureStorage2D(texture.object, mip_levels, gl_info.internal_format, width, height);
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
                        glCompressedTextureSubImage2D(texture.object, cast(s32)mip, 0, 0, mip_width, mip_height, gl_info.internal_format, image_size, pixels);
                    }
                    else {
                        glCompressedTextureSubImage3D(texture.object, cast(s32)mip, 0, 0, cast(s32)zoffset, mip_width, mip_height, depth_arg, gl_info.internal_format, image_size, pixels);
                    }
                }
                else {
                    if target == GL_TEXTURE_2D {
                        glTextureSubImage2D(texture.object, cast(s32)mip, 0, 0, mip_width, mip_height, gl_info.pixel_format, gl_info.pixel_type, pixels);
                    }
                    else {
                        glTextureSubImage3D(texture.object, cast(s32)mip, 0, 0, cast(s32)zoffset, mip_width, mip_height, depth_arg, gl_info.pixel_format, gl_info.pixel_type, pixels);
                    }
                }
            }
        }
    }

    glTextureParameteri(texture.object, GL_TEXTURE_MAX_LEVEL, cast(s32)(mip_levels - 1));

    if generate_mips {
        glGenerateTextureMipmap(texture.object);
    }

    if debug_name  gl_set_debug_name(texture.object, GL_TEXTURE, debug_name);

    return texture;
}

bind_texture :: (texture: Texture, slot: u32, bind_to := Shader_Type.Fragment) {
    if texture.flags & .Compute_RW {
        // Compute UAVs don't use samplers so no need to map
        gl_info := GL_TEXTURE_MAP_ARRAY[texture.format];
        is_layered := texture.flags & .Is_3D || texture.flags & .Cubemap || texture.depth > 1;
        glBindImageTexture(slot, texture.object, 0, is_layered, 0, GL_READ_WRITE, gl_info.internal_format);
        return;
    }

    assert(texture.flags & .Sampled != 0, "[Gaco] Texture must have Sampled flag to be bound to a shader.");

    if bind_to & .Vertex   bound_textures[slot + VS_SHIFT] = texture.object;
    if bind_to & .Fragment bound_textures[slot + FS_SHIFT] = texture.object;
    if bind_to & .Compute  bound_textures[slot + CS_SHIFT] = texture.object;
}


copy_texture :: (from: Texture, to: *Texture) {
    assert(from.width == to.width && from.height == to.height && from.depth == to.depth);
    assert(from.format == to.format && from.mip_levels == to.mip_levels);

    from_pbo := (from.flags & .Copy) != 0;
    to_pbo := (to.flags & .Copy) != 0;

    if from_pbo && to_pbo {
        glCopyNamedBufferSubData(from.object, to.object, 0, 0, from.pbo_size);
    }
    else if to_pbo {
        glBindBuffer(GL_PIXEL_PACK_BUFFER, to.object);
        layers := ifx from.flags & .Is_3D 1 else from.depth;
        for layer: 0..layers - 1 {
            for mip: 0..from.mip_levels - 1 {
                width  := mip_size(from.width, mip);
                height := mip_size(from.height, mip);
                depth  := ifx from.flags & .Is_3D mip_size(from.depth, mip) else 1;
                subresource := mip + layer * from.mip_levels;
                offset := gl_pbo_subresource_offset(to, subresource);
                gl_info := GL_TEXTURE_MAP_ARRAY[from.format];

                if is_block_compression(from.format) {
                    glGetCompressedTextureSubImage(from.object, xx mip, 0, 0, xx layer, width, height, depth,
                        gl_pbo_mip_size(from, mip), cast(*void)offset);
                } else {
                    glGetTextureSubImage(from.object, xx mip, 0, 0, xx layer, width, height, depth,
                        gl_info.pixel_format, gl_info.pixel_type, gl_pbo_mip_size(from, mip), cast(*void)offset);
                }
            }
        }
    }
    else if from_pbo {
        glBindBuffer(GL_PIXEL_UNPACK_BUFFER, from.object);
        layers := ifx to.flags & .Is_3D 1 else to.depth;
        for layer: 0..layers - 1 {
            for mip: 0..to.mip_levels - 1 {
                width  := mip_size(to.width, mip);
                height := mip_size(to.height, mip);
                depth  := ifx to.flags & .Is_3D mip_size(to.depth, mip) else 1;

                subresource := mip + layer * to.mip_levels;
                offset := gl_pbo_subresource_offset(from, subresource);
                gl_info := GL_TEXTURE_MAP_ARRAY[to.format];
                layered := to.flags & .Is_3D || to.flags & .Cubemap || to.depth > 1;

                if is_block_compression(to.format) {
                    if layered {
                        glCompressedTextureSubImage3D(to.object, xx mip, 0, 0, xx layer, width, height, depth,
                            gl_info.internal_format, gl_pbo_mip_size(to, mip), cast(*void)offset);
                    } else {
                        glCompressedTextureSubImage2D(to.object, xx mip, 0, 0, width, height,
                            gl_info.internal_format, gl_pbo_mip_size(to, mip), cast(*void)offset);
                    }
                } else {
                    if layered {
                        glTextureSubImage3D(to.object, xx mip, 0, 0, xx layer, width, height, depth,
                            gl_info.pixel_format, gl_info.pixel_type, cast(*void)offset);
                    } else {
                        glTextureSubImage2D(to.object, xx mip, 0, 0, width, height,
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
            glCopyNamedBufferSubData(from.object, to.object, 0, 0, size);
            if to.fence glDeleteSync(to.fence);
            to.fence = glFenceSync(GL_SYNC_GPU_COMMANDS_COMPLETE, 0);
        } else {
            glBindBuffer(GL_PIXEL_UNPACK_BUFFER, from.object);
            update_texture(to, null, Rect.{0, 0, source_rect.width, source_rect.height});
        }
        return;
    }

    source_mip, source_layer := unpack_subresource(source_subresource, from.mip_levels);
    if to.flags & .Copy {
        gl_info := GL_TEXTURE_MAP_ARRAY[from.format];

        glBindBuffer(GL_PIXEL_PACK_BUFFER, to.object);

        if is_block_compression(from.format) {
            glGetCompressedTextureSubImage(
                from.object, source_mip,
                source_rect.x, source_rect.y, source_layer,
                cast(u32)source_rect.width, cast(u32)source_rect.height, 1,
                to.pbo_size, null
            );
        }
        else {
            glGetTextureSubImage(from.object, source_mip,
                source_rect.x, source_rect.y, source_layer,
                cast(u32)source_rect.width, cast(u32)source_rect.height, 1,
                gl_info.pixel_format, gl_info.pixel_type,
                to.pbo_size, null
            );
        }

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
            glCopyNamedBufferSubData(from.object, to.object, 0, 0, size);
            if to.fence glDeleteSync(to.fence);
            to.fence = glFenceSync(GL_SYNC_GPU_COMMANDS_COMPLETE, 0);
        } else {
            glBindBuffer(GL_PIXEL_UNPACK_BUFFER, from.object);
            update_texture(to, null, Box.{0, 0, 0, source_box.width, source_box.height, source_box.depth});
        }
        return;
    }

    if to.flags & .Copy {
        gl_info := GL_TEXTURE_MAP_ARRAY[from.format];

        glBindBuffer(GL_PIXEL_PACK_BUFFER, to.object);

        if is_block_compression(from.format) {
            glGetCompressedTextureSubImage(
                from.object, cast(s32)source_subresource,
                source_box.x, source_box.y, source_box.z,
                cast(u32)source_box.width, cast(u32)source_box.height, cast(u32)source_box.depth,
                to.pbo_size, null
            );
        }
        else {
            glGetTextureSubImage(
                from.object, cast(s32)source_subresource,
                source_box.x, source_box.y, source_box.z,
                cast(u32)source_box.width, cast(u32)source_box.height, cast(u32)source_box.depth,
                gl_info.pixel_format, gl_info.pixel_type,
                to.pbo_size, null
            );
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
    src_tex: GLuint = 0;
    samples: GLint = 1;

    if render_target.framebuffer == custom_fbo {
        src_tex = custom_color_texture;
        samples = cast(GLint) current_msaa;
    }
    else {
        attachment := GL_COLOR_ATTACHMENT0 + index;
        glGetNamedFramebufferAttachmentParameteriv(render_target.framebuffer, attachment, GL_FRAMEBUFFER_ATTACHMENT_OBJECT_NAME, xx *src_tex);
        glGetTextureLevelParameteriv(src_tex, 0, GL_TEXTURE_SAMPLES, *samples);
    }

    needs_resolve := samples > 1;

    final_tex := src_tex;
    temp_fbo: GLuint;

    if needs_resolve {
        glCreateFramebuffers(1, *temp_fbo);
        glCreateTextures(GL_TEXTURE_2D, 1, *final_tex);

        gl_info := GL_TEXTURE_MAP_ARRAY[to.format];
        glTextureStorage2D(final_tex, 1, gl_info.internal_format, to.width, to.height);
        glNamedFramebufferTexture(temp_fbo, GL_COLOR_ATTACHMENT0, final_tex, 0);

        glNamedFramebufferReadBuffer(render_target.framebuffer, GL_COLOR_ATTACHMENT0 + index);

        glBlitNamedFramebuffer(
            render_target.framebuffer, temp_fbo,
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
        glBindBuffer(GL_PIXEL_PACK_BUFFER, to.object);

        glGetTextureSubImage(
            final_tex, 0,
            0, 0, 0,
            to.width, to.height, 1,
            gl_info.pixel_format, gl_info.pixel_type,
            to.pbo_size, null
        );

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
    glCreateSamplers(1, *sampler.object);

    if compare_op != .None {
        glSamplerParameteri(sampler.object, GL_TEXTURE_COMPARE_MODE, GL_COMPARE_REF_TO_TEXTURE);
        glSamplerParameteri(sampler.object, GL_TEXTURE_COMPARE_FUNC, xx GL_COMPARISON_MAP[compare_op]);
    }

    /*
      GL_NEAREST                :: 0x2600;
      GL_LINEAR                 :: 0x2601;

      GL_NEAREST_MIPMAP_NEAREST :: 0x2700;
      GL_LINEAR_MIPMAP_NEAREST  :: 0x2701;
      GL_NEAREST_MIPMAP_LINEAR  :: 0x2702;
      GL_LINEAR_MIPMAP_LINEAR   :: 0x2703;
    */

    gl_min := cast(GLint) GL_NEAREST_MIPMAP_NEAREST;
    gl_mag := cast(GLint) GL_NEAREST;

    if min_filtering == .Linear gl_min += 1;
    if mag_filtering == .Linear gl_mag += 1;

    if mip_filtering == .Linear gl_min += 2;

    glSamplerParameteri(sampler.object, GL_TEXTURE_MIN_FILTER, gl_min);
    glSamplerParameteri(sampler.object, GL_TEXTURE_MAG_FILTER, gl_mag);
    glSamplerParameterf(sampler.object, GL_TEXTURE_MAX_ANISOTROPY, cast(float) max_anisotropy);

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
    glCreateQueries(GL_TIMESTAMP, timer.queries.count, timer.queries.data);
    if debug_name {
        gl_set_debug_name(timer.start_query, GL_QUERY, tprint("%_Start", debug_name));
        gl_set_debug_name(timer.end_query, GL_QUERY, tprint("%_End", debug_name));
    }

    return timer;
}

start_timer :: (timer: *Timer) {
    timer.recording = true;
    glQueryCounter(timer.start_query, GL_TIMESTAMP);
}

stop_timer :: (timer:  *Timer) {
    glQueryCounter(timer.end_query, GL_TIMESTAMP);
}

timer_get_ms :: (timer: *Timer) -> ready: bool, float {
    if !timer.recording return true, 0.0;

    start_timestamp: u64;
    end_timestamp: u64;

    available: GLint = 0;
    glGetQueryObjectiv(timer.end_query, GL_QUERY_RESULT_AVAILABLE, *available);

    if !available return false, 0.0;

    timer.recording = false;
    glGetQueryObjectui64v(timer.start_query, GL_QUERY_RESULT_NO_WAIT, *start_timestamp);
    glGetQueryObjectui64v(timer.end_query, GL_QUERY_RESULT_NO_WAIT, *end_timestamp);

    return true, cast(float)((end_timestamp - start_timestamp).(float64) / 1000000.0);
}

#scope_module
backend_set_viewport :: (using desc: Viewport_Desc) {
    glViewportIndexedf(0, x, y, width, height);
    glDepthRangef(near_depth, far_depth);
}

backend_set_rasterizer_state :: (desc: Rasterizer_Desc) {
    glPolygonMode(GL_FRONT_AND_BACK, GL_FILL_MODE_MAP[desc.fill_mode]);

    if desc.cull_mode == .None {
        glDisable(GL_CULL_FACE);
    } else {
        glEnable(GL_CULL_FACE);
        glCullFace(GL_CULL_MODE_MAP[desc.cull_mode]);
    }

    front_face := ifx desc.front_counter_clockwise then cast(u32)GL_CCW else GL_CW;
    glFrontFace(front_face);

    if desc.depth_bias != 0 || desc.slope_scaled_depth_bias != 0.0 {
        glEnable(GL_POLYGON_OFFSET_FILL);
        glEnable(GL_POLYGON_OFFSET_LINE);

        glPolygonOffsetClamp(desc.slope_scaled_depth_bias, cast(float) desc.depth_bias, desc.depth_bias_clamp);
    } else {
        glDisable(GL_POLYGON_OFFSET_FILL);
        glDisable(GL_POLYGON_OFFSET_LINE);
    }

    if desc.depth_clip_enable {
        glDisable(GL_DEPTH_CLAMP);
    } else {
        glEnable(GL_DEPTH_CLAMP);
    }

    if desc.scissor_enable {
        glEnable(GL_SCISSOR_TEST);
    } else {
        glDisable(GL_SCISSOR_TEST);
    }

    if desc.antialiased_line_enable {
        glEnable(GL_LINE_SMOOTH);
    } else {
        glDisable(GL_LINE_SMOOTH);
    }
}

#scope_file

get_input_vao :: (layout: Input_Layout) -> GLuint {
    input_vao: GLuint;
    glCreateVertexArrays(1, *input_vao);

    for layout.elements {
        type, attrib_type, component_count := input_format_to_gl(it.format);
        if type == 0 {
            glDeleteVertexArrays(1, *input_vao);
            return 0;
        }

        slot := cast(GLuint)it.input_slot;
        if it.input_slot == 1 {
            glVertexArrayBindingDivisor(input_vao, slot, it.step_rate);
        }

        scalar_bytes := format_scalar_bytes(it.format);
        for j: 0..it.row_count - 1 {
            loc    := cast(GLuint)it.location + cast(GLuint)j;
            offset := cast(u32)it.offset + cast(u32)j * cast(u32)component_count * scalar_bytes;

            glEnableVertexArrayAttrib(input_vao, loc);
            if attrib_type == {
                case .Float;      glVertexArrayAttribFormat(input_vao, loc, cast(s32)component_count, type, GL_FALSE, offset);
                case .Normalized; glVertexArrayAttribFormat(input_vao, loc, cast(s32)component_count, type, GL_TRUE, offset);
                case .Int;        glVertexArrayAttribIFormat(input_vao, loc, cast(s32)component_count, type, offset);
                case .Double;     glVertexArrayAttribLFormat(input_vao, loc, cast(s32)component_count, type, offset);
            }

            glVertexArrayAttribBinding(input_vao, loc, slot);
        }
    }

    return input_vao;
}

// I had to reimplement this function from spirv-opt because OpenGL...
build_combined_image_samplers :: (bytecode: string, stage: Shader_Type, mappings: *[..]Texture_Sampler_Mapping) -> new_bytecode: string {
    if bytecode.count < 20 return "";

    words := cast(*u32) bytecode.data;
    num_words := bytecode.count / 4;

    // Word 3 in the header is the "ID Bound".
    // All SPIR-V IDs are guaranteed to be strictly less than this number.
    // This lets us use simple arrays for lookups.

    id_bound := words[3];

    bindings      := NewArray(id_bound, u32,, temp);       // Result ID -> Binding value
    loads         := NewArray(id_bound, u32,, temp);       // Result ID -> Variable ID it loaded from
    image_types   := NewArray(id_bound, u32,, temp);       // Combined image variable -> original image type
    id_remap      := NewArray(id_bound, u32,, temp);       // Old ID -> New ID to replace it with
    deleted_ids   := NewArray(id_bound, bool,, temp);      // IDs marked for deletion
    inst_ptrs     := NewArray(id_bound, [..]u32,, temp);  // ID -> Pointer to instruction data
    binding_insts := NewArray(id_bound, [..]u32,, temp);

    for i: 0..id_bound-1 {
        bindings[i] = 0xFFFF_FFFF;
        loads[i]    = 0;
        id_remap[i] = 0;
        deleted_ids[i] = false;
    }

    instructions: [..] [..]u32;
    instructions.allocator = temp;

    // Parsing the instructions
    i := 5;
    while i < num_words {
        count := words[i] >> 16;
        inst := [..]u32.{allocator=temp};
        array_reserve(*inst, count);
        for w: 0..count-1 array_add(*inst, words[i + w]);

        op := cast(SpvOp) (inst[0] & 0xFFFF);
        if op == {
            case .Decorate;
                decoration := cast(SpvDecoration) inst[2];
                if decoration == .Binding {
                    bindings[inst[1]] = inst[3];
                    binding_insts[inst[1]] = inst; // Save the instruction pointer to edit later
                }

                // SPIR-V produced with spirv_target_env=vulkan1.1 uses VertexIndex/InstanceIndex,
                // but GL_ARB_gl_spirv expects VertexId/InstanceId.
                else if decoration == .BuiltIn {
                    builtin_value := cast(*SpvBuiltIn)*inst[3];
                    if builtin_value.* == .VertexIndex {
                        builtin_value.* = .VertexId;
                    }
                    else if builtin_value.* == .InstanceIndex {
                        builtin_value.* = .InstanceId;
                    }
                }
            case .Load;
                loads[inst[2]] = inst[3];
                inst_ptrs[inst[2]] = inst;
            case .Variable;
                inst_ptrs[inst[2]] = inst;
            case .TypePointer; #through;
            case .TypeImage;
                inst_ptrs[inst[1]] = inst;
        }

        array_add(*instructions, inst);
        i += count;
    }

    // Helper: Find an existing Pointer type for our combined SampledImage, or inject a new one.
    get_or_create_ptr_type :: (type_id: u32, insts: *[..] [..]u32, bound: *u32) -> u32 {
        for inst: insts.* {
            op := cast(SpvOp) (inst[0] & 0xFFFF);
            if op == .TypePointer {
                if inst[2] == 0 && inst[3] == type_id return inst[1];
            }
        }
        new_id := bound.*;
        bound.* += 1;
        new_inst := [..]u32.{allocator=temp};
        array_add(*new_inst, (4 << 16) | cast(u32) SpvOp.TypePointer);
        array_add(*new_inst, new_id);
        array_add(*new_inst, 0);
        array_add(*new_inst, type_id);

        insert_idx := insts.count;
        for idx: 0..insts.count-1 {
            op := cast(SpvOp) (insts.*[idx][0] & 0xFFFF);
            if op == .Variable || op == .Function {
                insert_idx = idx;
                break;
            }
        }
        array_insert_at(insts, new_inst, insert_idx);
        return new_id;
    }

    Combine_Op :: struct {
        inst:             [..]u32;
        sampled_img_type: u32;
        sampled_img_id:   u32;
        image_var_id:     u32;
        sampler_var_id:   u32;
        image_load_id:    u32;
        sampler_load_id:  u32;
    }

    combines: [..]Combine_Op;
    combines.allocator = temp;

    for inst: instructions {
        op := cast(SpvOp) (inst[0] & 0xFFFF);
        if op != .SampledImage continue;

        c: Combine_Op;
        c.inst             = inst;
        c.sampled_img_type = inst[1];
        c.sampled_img_id   = inst[2];
        c.image_load_id    = inst[3];
        c.sampler_load_id  = inst[4];
        c.image_var_id     = loads[c.image_load_id];
        c.sampler_var_id   = loads[c.sampler_load_id];
        array_add(*combines, c);
    }

    for c: combines {
        img_binding  := bindings[c.image_var_id];
        samp_binding := bindings[c.sampler_var_id];

        assert(img_binding != 0xFFFF_FFFF && samp_binding != 0xFFFF_FFFF,
            "[Gaco] build_combined_image_samplers: couldn't resolve texture/sampler variable behind OpSampledImage (id %, stage %)",
            c.sampled_img_id, stage);

        mapped_idx: u8;
        found := false;
        for m: mappings.* {
            if m.texture_index == cast(u8)img_binding && m.sampler_index == cast(u8)samp_binding {
                mapped_idx = m.mapped_index;
                found = true;
                break;
            }
        }

        if !found {
            mapped_idx = cast(u8) mappings.count;
            mapping: Texture_Sampler_Mapping;
            mapping.mapped_index  = mapped_idx;
            mapping.texture_index = cast(u8) img_binding;
            mapping.sampler_index = cast(u8) samp_binding;
            mapping.stage         = stage;
            array_add(mappings, mapping);
        }

        decorate_inst := binding_insts[c.image_var_id];
        if decorate_inst {
            decorate_inst[3] = cast(u32) mapped_idx;
        }

        if image_types[c.image_var_id] == 0
            image_types[c.image_var_id] = inst_ptrs[c.image_load_id][1];

        id_remap[c.sampled_img_id] = c.image_load_id;

        ptr_type := get_or_create_ptr_type(c.sampled_img_type, *instructions, *id_bound);
        var_inst := inst_ptrs[c.image_var_id];
        if var_inst var_inst[1] = ptr_type;

        for ptr: instructions {
            if cast(SpvOp) (ptr[0] & 0xFFFF) == .Load {
                if ptr[3] == c.image_var_id ptr[1] = c.sampled_img_type;
            }
        }

        c.inst[0] = 0;
        if c.sampler_var_id   && inst_ptrs[c.sampler_var_id]   inst_ptrs[c.sampler_var_id][0] = 0;
        if c.sampler_load_id  && inst_ptrs[c.sampler_load_id]  inst_ptrs[c.sampler_load_id][0] = 0;

        deleted_ids[c.sampler_var_id]  = true;
        deleted_ids[c.sampler_load_id] = true;
    }

    // If we leave OpNames or OpDecorates pointing to deleted samplers, validation will fail.
    for inst: instructions {
        op := cast(SpvOp) (inst[0] & 0xFFFF);

        if op == .Name || op == .Decorate {
            target_id := inst[1];
            if target_id < deleted_ids.count && deleted_ids[target_id] {
                inst[0] = 0; // Nop it out
            }
        }
    }

    // OpenGL requires combined image variables even for samplerless texel fetches.
    for variable_id: 0..inst_ptrs.count-1 {
        variable := inst_ptrs[variable_id];
        if !variable || cast(SpvOp)(variable[0] & 0xFFFF) != .Variable continue;
        if variable[3] != 0 || image_types[variable_id] != 0 continue;
        if variable[1] >= inst_ptrs.count continue;
        pointer_type := inst_ptrs[variable[1]];
        if !pointer_type continue;
        image_type_id := pointer_type[3];
        image_type := inst_ptrs[image_type_id];
        if !image_type || cast(SpvOp)(image_type[0] & 0xFFFF) != .TypeImage continue;
        if image_type[7] != 1 continue; // Storage images keep their image bindings.

        sampled_type_id: u32;
        for inst: instructions {
            if cast(SpvOp)(inst[0] & 0xFFFF) == .TypeSampledImage && inst[2] == image_type_id {
                sampled_type_id = inst[1];
                break;
            }
        }
        if sampled_type_id == 0 {
            sampled_type_id = id_bound;
            id_bound += 1;
            type_inst := [..]u32.{allocator=temp};
            array_add(*type_inst, (3 << 16) | cast(u32)SpvOp.TypeSampledImage, sampled_type_id, image_type_id);
            for inst, index: instructions {
                if cast(SpvOp)(inst[0] & 0xFFFF) == .Variable {
                    array_insert_at(*instructions, type_inst, index);
                    break;
                }
            }
        }
        variable[1] = get_or_create_ptr_type(sampled_type_id, *instructions, *id_bound);
        image_types[variable_id] = image_type_id;
        for inst: instructions {
            if cast(SpvOp)(inst[0] & 0xFFFF) == .Load && inst[3] == variable_id
                inst[1] = sampled_type_id;
        }

        mapping := Texture_Sampler_Mapping.{
            mapped_index = cast(u8)mappings.count,
            texture_index = cast(u8)bindings[variable_id],
            sampler_index = Texture_Sampler_Mapping.NO_SAMPLER,
            stage = stage,
        };
        binding_insts[variable_id][3] = mapping.mapped_index;
        array_add(mappings, mapping);
    }

    // Reconstruct the flat bytecode, skipping Nops and rewiring usages.
    out: [..]u32;
    for w: 0..4 array_add(*out, words[w]);

    for inst: instructions {
        op := cast(SpvOp) (inst[0] & 0xFFFF);

        if op == .Nop continue;

        // Fetches and size queries take the image extracted from a combined value.
        if op == .ImageFetch || op == .ImageQuerySizeLod || op == .ImageQuerySize
            || op == .ImageQueryLevels || op == .ImageQuerySamples {
            image_id := inst[3];
            image_type := image_types[loads[image_id]];
            if image_type != 0 {
                extracted_id := id_bound;
                id_bound += 1;
                array_add(*out, (4 << 16) | cast(u32)SpvOp.Image, image_type, extracted_id, image_id);
                inst[3] = extracted_id;
            }
        }

        // Safely remap IDs only where we guarantee they are IDs, not literal numbers.
        // For texture sampling, Word 3 is always the target SampledImage ID.
        if (op >= .ImageSampleImplicitLod && op <= .ImageDrefGather) || op == .Image {
            if inst.count > 3 {
                id := inst[3];
                if id < id_remap.count && id_remap[id] != 0 {
                    inst[3] = id_remap[id];
                }
            }
        }

        for w: 0..inst.count-1 array_add(*out, inst[w]);
    }

    out[3] = id_bound;

    new_bytecode: string;
    new_bytecode.data  = cast(*u8) out.data;
    new_bytecode.count = out.count * size_of(u32);

    return new_bytecode;
}

#scope_module
flush_resource_bindings :: (mappings: []Texture_Sampler_Mapping, stage: Shader_Type) {
    for mappings {
        if it.stage != stage continue;

        unit := it.mapped_index;

        texture_object := bound_textures[it.texture_index];

        glBindTextureUnit(cast(GLuint)unit, texture_object);

        if it.sampler_index != Texture_Sampler_Mapping.NO_SAMPLER {
            sampler_object := bound_samplers[it.sampler_index];

            // Use the default sampler if the user didn't specify it
            if sampler_object == 0
                sampler_object = default_sampler.object;

            glBindSampler(cast(GLuint)unit, sampler_object);
        } else {
            glBindSampler(cast(GLuint)unit, 0);
        }
    }
}

#scope_file

gl_map_buffer :: inline (object: GLuint, size: u32, flags: Map_Flags, $copy: bool, fence: GLsync, offset: u32 = 0) -> *void, busy: bool {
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

    ptr := glMapNamedBufferRange(object, offset, size, access);
    if !ptr {
        gaco_error("Couldn't map object!");
        return null, false;
    }

    return ptr, false;
}

#load "gl_common.jai";
