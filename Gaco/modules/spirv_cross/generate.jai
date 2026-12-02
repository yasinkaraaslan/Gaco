AT_COMPILE_TIME :: true;

INCLUDE_PATH :: "include";
LIB_PATH     :: "lib";

#if AT_COMPILE_TIME {
    #run,stallable {
        set_build_options_dc(.{do_output=false});
        if !generate_bindings() {
            compiler_set_workspace_status(.FAILED);
        }
    }
} else {
    #import "System";

    main :: () {
        set_working_directory(path_strip_filename(get_path_of_running_executable()));
        if !generate_bindings() {
            exit(1);
        }
    }
}

generate_bindings :: () -> bool {
    output_filename := "bindings.jai";
    options: Generate_Bindings_Options;
    {
        using options;

        #if OS == .WINDOWS {
            os = .WINDOWS;
            array_add(*library_search_paths, tprint("%/windows", LIB_PATH));
            array_add(*libraries, .{filename="spirv_cross", identifier="spirv_cross"});
        } else #if OS == .MACOS {
            os = .MACOS;
            array_add(*library_search_paths, tprint("%/macos", LIB_PATH));
            array_add(*libraries, .{filename="libspirv_cross", identifier="spirv_cross"});
        } else {
            os = .LINUX;
            array_add(*library_search_paths, tprint("%/linux", LIB_PATH));
            array_add(*libraries, .{filename="libspirv_cross", identifier="spirv_cross"});
        }

        array_add(*include_paths, INCLUDE_PATH);
        array_add(*source_files, tprint("%/spirv_cross_c.h", INCLUDE_PATH));

        array_add(*extra_clang_arguments, "-x", "c");

        alias_original_enum_names = false;
        generate_library_declarations = false;
        generate_compile_time_struct_checks = false;
        log_stripped_declarations = false;
        footer = SPIRV_CROSS_FOOTER;
    }

    return generate_bindings(options, output_filename);
}

#scope_file

SPIRV_CROSS_FOOTER :: #string END
#if OS == .WINDOWS {
    spirv_cross :: #library "lib/windows/spirv_cross";
} else #if OS == .LINUX {
    spirv_cross :: #library "lib/linux/libspirv_cross";
    // We have to specify the version because jai doesn't look inside certain directories where non-versioned stubs are found...
    libstdcpp   :: #system_library,link_always "libstdc++.so.6";
    libgcc_s    :: #system_library,link_always "libgcc_s.so.1";
} else #if OS == .MACOS {
    spirv_cross :: #library "lib/macos/libspirv_cross";
    libcpp      :: #system_library,link_always "c++";
}
END

#import "Basic";
#import "Bindings_Generator";
#import "Compiler";
#import "File";
#import "String";
