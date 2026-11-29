AT_COMPILE_TIME :: true;

INCLUDE_PATH :: "include/metal_irconverter";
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
            array_add(*libraries, .{filename="metalirconverter", identifier="metalirconverter"});
        } else #if OS == .MACOS {
            os = .MACOS;
            array_add(*libraries, .{filename="libmetalirconverter", identifier="metalirconverter"});
        } else {
            os = .WINDOWS;
            cpu = .X64;
            shared_library_suffix = ".dll";
            static_library_suffix = ".lib";
            array_add(*libraries, .{filename="metalirconverter", identifier="metalirconverter"});
            array_add(*system_include_paths, ..get_default_system_include_paths(.LINUX));
        }

        array_add(*library_search_paths, LIB_PATH);
        array_add(*include_paths, INCLUDE_PATH);
        array_add(*source_files, tprint("%/metal_irconverter.h", INCLUDE_PATH));

        // Parse as C and undefine __APPLE__ so Objective-C <dispatch/dispatch.h> isn't pulled in,
        // keeping the generated bindings.jai identical across Windows and macOS.
        array_add(*extra_clang_arguments, "-x", "c", "-U__APPLE__");

        alias_original_enum_names = false;
        generate_library_declarations = false;
        generate_compile_time_struct_checks = false;
        log_stripped_declarations = false;
        footer = METAL_IRCONVERTER_FOOTER;
    }

    return generate_bindings(options, output_filename);
}

#scope_file

METAL_IRCONVERTER_FOOTER :: #string END
#if OS == .WINDOWS {
    metalirconverter :: #library "lib/metalirconverter";
} else #if OS == .MACOS {
    metalirconverter :: #library "lib/libmetalirconverter";
}
END

#import "Basic";
#import "Bindings_Generator";
#import "Compiler";
#import "File";
#import "String";
