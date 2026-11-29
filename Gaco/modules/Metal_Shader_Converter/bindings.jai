//
// This file was auto-generated using the following command:
//
// jai generate.jai
//



IR_VERSION_MAJOR :: 4;
IR_VERSION_MINOR :: 0;
IR_VERSION_PATCH :: 3;

IRDescriptorRangeOffsetAppend :: 0xFFFFFFFF;

IRIntrinsicMaskClosestHitAll :: 0x7FFFFFFF;
IRIntrinsicMaskMissShaderAll :: 0x7FFF;
IRIntrinsicMaskCallableShaderAll :: 0x703F;
IRIntrinsicMaskAnyHitShaderAll :: cast,trunc(u64) -1;
IRRayTracingUnlimitedRecursionDepth :: -1;

IRComparisonFunction :: enum u32 {
    Never        :: 1;
    Less         :: 2;
    Equal        :: 3;
    LessEqual    :: 4;
    Greater      :: 5;
    NotEqual     :: 6;
    GreaterEqual :: 7;
    Always       :: 8;
}

IRDescriptorRangeFlags :: enum u32 {
    None                                       :: 0;
    DescriptorsVolatile                        :: 1;
    DataVolatile                               :: 2;
    DataStaticWhileSetAtExecute                :: 4;
    DataStatic                                 :: 8;
    DescriptorsStaticKeepingBufferBoundsChecks :: 65536;
}

IRFilter :: enum u32 {
    MinMagMipPoint                       :: 0;
    MinMagPointMipLinear                 :: 1;
    MinPointMagLinearMipPoint            :: 4;
    MinPointMagMipLinear                 :: 5;
    MinLinearMagMipPoint                 :: 16;
    MinLinearMagPointMipLinear           :: 17;
    MinMagLinearMipPoint                 :: 20;
    MinMagMipLinear                      :: 21;
    Anisotropic                          :: 85;
    ComparisonMinMagMipPoint             :: 128;
    ComparisonMinMagPointMipLinear       :: 129;
    ComparisonMinPointMagLinearMipPoint  :: 132;
    ComparisonMinPointMagMipLinear       :: 133;
    ComparisonMinLinearMagMipPoint       :: 144;
    ComparisonMinLinearMagPointMipLinear :: 145;
    ComparisonMinMagLinearMipPoint       :: 148;
    ComparisonMinMagMipLinear            :: 149;
    ComparisonAnisotropic                :: 213;
    MinimumMinMagMipPoint                :: 256;
    MinimumMinMagPointMipLinear          :: 257;
    MinimumMinPointMagLinearMipPoint     :: 260;
    MinimumMinPointMagMipLinear          :: 261;
    MinimumMinLinearMagMipPoint          :: 272;
    MinimumMinLinearMagPointMipLinear    :: 273;
    MinimumMinMagLinearMipPoint          :: 276;
    MinimumMinMagMipLinear               :: 277;
    MinimumAnisotropic                   :: 341;
    MaximumMinMagMipPoint                :: 384;
    MaximumMinMagPointMipLinear          :: 385;
    MaximumMinPointMagLinearMipPoint     :: 388;
    MaximumMinPointMagMipLinear          :: 389;
    MaximumMinLinearMagMipPoint          :: 400;
    MaximumMinLinearMagPointMipLinear    :: 401;
    MaximumMinMagLinearMipPoint          :: 404;
    MaximumMinMagMipLinear               :: 405;
    MaximumAnisotropic                   :: 469;
}

IRFormat :: enum u32 {
    Unknown                            :: 0;
    R32G32B32A32Typeless               :: 1;
    R32G32B32A32Float                  :: 2;
    R32G32B32A32Uint                   :: 3;
    R32G32B32A32Sint                   :: 4;
    R32G32B32Typeless                  :: 5;
    R32G32B32Float                     :: 6;
    R32G32B32Uint                      :: 7;
    R32G32B32Sint                      :: 8;
    R16G16B16A16Typeless               :: 9;
    R16G16B16A16Float                  :: 10;
    R16G16B16A16Unorm                  :: 11;
    R16G16B16A16Uint                   :: 12;
    R16G16B16A16Snorm                  :: 13;
    R16G16B16A16Sint                   :: 14;
    R32G32Typeless                     :: 15;
    R32G32Float                        :: 16;
    R32G32Uint                         :: 17;
    R32G32Sint                         :: 18;
    R32G8X24Typeless                   :: 19;
    D32FloatS8X24Uint                  :: 20;
    R32FloatX8X24Typeless              :: 21;
    X32TypelessG8X24Uint               :: 22;
    R10G10B10A2Typeless                :: 23;
    R10G10B10A2Unorm                   :: 24;
    R10G10B10A2Uint                    :: 25;
    R11G11B10Float                     :: 26;
    R8G8B8A8Typeless                   :: 27;
    R8G8B8A8Unorm                      :: 28;
    R8G8B8A8Unorm_sRGB                 :: 29;
    R8G8B8A8Uint                       :: 30;
    R8G8B8A8Snorm                      :: 31;
    R8G8B8A8Sint                       :: 32;
    R16G16Typeless                     :: 33;
    R16G16Float                        :: 34;
    R16G16Unorm                        :: 35;
    R16G16Uint                         :: 36;
    R16G16Snorm                        :: 37;
    R16G16Sint                         :: 38;
    R32Typeless                        :: 39;
    D32Float                           :: 40;
    R32Float                           :: 41;
    R32Uint                            :: 42;
    R32Sint                            :: 43;
    R24G8Typeless                      :: 44;
    D24UnormS8Uint                     :: 45;
    R24UnormX8Typeless                 :: 46;
    X24TypelessG8Uint                  :: 47;
    R8G8Typeless                       :: 48;
    R8G8Unorm                          :: 49;
    R8G8Uint                           :: 50;
    R8G8Snorm                          :: 51;
    R8G8Sint                           :: 52;
    R16Typeless                        :: 53;
    R16Float                           :: 54;
    D16Unorm                           :: 55;
    R16Unorm                           :: 56;
    R16Uint                            :: 57;
    R16Snorm                           :: 58;
    R16Sint                            :: 59;
    R8Typeless                         :: 60;
    R8Unorm                            :: 61;
    R8Uint                             :: 62;
    R8Snorm                            :: 63;
    R8Sint                             :: 64;
    A8Unorm                            :: 65;
    R1Unorm                            :: 66;
    R9G9B9E5Sharedexp                  :: 67;
    R8G8B8G8Unorm                      :: 68;
    G8R8G8B8Unorm                      :: 69;
    BC1Typeless                        :: 70;
    BC1Unorm                           :: 71;
    BC1Unorm_sRGB                      :: 72;
    BC2Typeless                        :: 73;
    BC2Unorm                           :: 74;
    BC2Unorm_sRGB                      :: 75;
    BC3Typeless                        :: 76;
    BC3Unorm                           :: 77;
    BC3Unorm_sRGB                      :: 78;
    BC4Typeless                        :: 79;
    BC4Unorm                           :: 80;
    BC4Snorm                           :: 81;
    BC5Typeless                        :: 82;
    BC5Unorm                           :: 83;
    BC5Snorm                           :: 84;
    B5G6R5Unorm                        :: 85;
    B5G5R5A1Unorm                      :: 86;
    B8G8R8A8Unorm                      :: 87;
    B8G8R8X8Unorm                      :: 88;
    R10G10B10XRBiasA2Unorm             :: 89;
    B8G8R8A8Typeless                   :: 90;
    B8G8R8A8Unorm_sRGB                 :: 91;
    B8G8R8X8Typeless                   :: 92;
    B8G8R8X8Unorm_sRGB                 :: 93;
    BC6HTypeless                       :: 94;
    BC6HUf16                           :: 95;
    BC6HSf16                           :: 96;
    BC7Typeless                        :: 97;
    BC7Unorm                           :: 98;
    BC7Unorm_sRGB                      :: 99;
    AYUV                               :: 100;
    Y410                               :: 101;
    Y416                               :: 102;
    NV12                               :: 103;
    P010                               :: 104;
    P016                               :: 105;
    _420Opaque                         :: 106;
    YUY2                               :: 107;
    Y210                               :: 108;
    Y216                               :: 109;
    NV11                               :: 110;
    AI44                               :: 111;
    IA44                               :: 112;
    P8                                 :: 113;
    A8P8                               :: 114;
    B4G4R4A4Unorm                      :: 115;
    P208                               :: 130;
    V208                               :: 131;
    V408                               :: 132;
    SamplerFeedbackMinMipOpaque        :: 189;
    SamplerFeedbackMipRegionUsedOpaque :: 190;
    ForceUint                          :: 4294967295;
}

IRInputClassification :: enum u32 {
    PerVertexData   :: 0;
    PerInstanceData :: 1;
}

IRInputPrimitive :: enum u32 {
    Undefined            :: 0;
    Point                :: 1;
    Line                 :: 2;
    Triangle             :: 3;
    LineAdj              :: 6;
    TriangleAdj          :: 7;
    _1ControlPointPatch  :: 8;
    _2ControlPointPatch  :: 9;
    _3ControlPointPatch  :: 10;
    _4ControlPointPatch  :: 11;
    _5ControlPointPatch  :: 12;
    _6ControlPointPatch  :: 13;
    _7ControlPointPatch  :: 14;
    _8ControlPointPatch  :: 15;
    _9ControlPointPatch  :: 16;
    _10ControlPointPatch :: 17;
    _11ControlPointPatch :: 18;
    _12ControlPointPatch :: 19;
    _13ControlPointPatch :: 20;
    _14ControlPointPatch :: 21;
    _15ControlPointPatch :: 22;
    _16ControlPointPatch :: 23;
    _17ControlPointPatch :: 24;
    _18ControlPointPatch :: 25;
    _19ControlPointPatch :: 26;
    _20ControlPointPatch :: 27;
    _21ControlPointPatch :: 28;
    _22ControlPointPatch :: 29;
    _23ControlPointPatch :: 30;
    _24ControlPointPatch :: 31;
    _25ControlPointPatch :: 32;
    _26ControlPointPatch :: 33;
    _27ControlPointPatch :: 34;
    _28ControlPointPatch :: 35;
    _29ControlPointPatch :: 36;
    _30ControlPointPatch :: 37;
    _31ControlPointPatch :: 38;
    _32ControlPointPatch :: 39;
}

IRInputTopology :: enum u32 {
    Undefined :: 0;
    Point     :: 1;
    Line      :: 2;
    Triangle  :: 3;
    Patch     :: 4;
}

IRTessellatorOutputPrimitive :: enum u32 {
    Undefined   :: 0;
    Point       :: 1;
    Line        :: 2;
    TriangleCW  :: 3;
    TriangleCCW :: 4;
}

IRRootDescriptorFlags :: enum u32 {
    None                        :: 0;
    DataVolatile                :: 2;
    DataStaticWhileSetAtExecute :: 4;
    DataStatic                  :: 8;
}

IRRootSignatureFlags :: enum u32 {
    None                              :: 0;
    AllowInputAssemblerInputLayout    :: 1;
    DenyVertexShaderRootAccess        :: 2;
    DenyHullShaderRootAccess          :: 4;
    DenyDomainShaderRootAccess        :: 8;
    DenyGeometryShaderRootAccess      :: 16;
    DenyPixelShaderRootAccess         :: 32;
    AllowStreamOutput                 :: 64;
    LocalRootSignature                :: 128;
    DenyAmplificationShaderRootAccess :: 256;
    DenyMeshShaderRootAccess          :: 512;
    CBVSRVUAVHeapDirectlyIndexed      :: 1024;
    SamplerHeapDirectlyIndexed        :: 2048;
}

IRShaderVisibility :: enum u32 {
    All           :: 0;
    Vertex        :: 1;
    Hull          :: 2;
    Domain        :: 3;
    Geometry      :: 4;
    Pixel         :: 5;
    Amplification :: 6;
    Mesh          :: 7;
}

IRTessellatorDomain :: enum u32 {
    Undefined :: 0;
    Isoline   :: 1;
    Tri       :: 2;
    Quad      :: 3;
}

IRTessellatorPartitioning :: enum u32 {
    Undefined      :: 0;
    Integer        :: 1;
    Pow2           :: 2;
    FractionalOdd  :: 3;
    FractionalEven :: 4;
}

IRTextureAddressMode :: enum u32 {
    Wrap       :: 1;
    Mirror     :: 2;
    Clamp      :: 3;
    Border     :: 4;
    MirrorOnce :: 5;
}

IRCompiler :: struct {}
IRObject :: struct {}
IRRootSignature :: struct {}
IRMetalLibBinary :: struct {}
IRShaderReflection :: struct {}
IRError :: struct {}
IRRayTracingPipelineConfiguration :: struct {}

IRShaderStage :: enum u32 {
    Invalid       :: 0;
    Vertex        :: 1;
    Fragment      :: 2;
    Hull          :: 3;
    Domain        :: 4;
    Mesh          :: 5;
    Amplification :: 6;
    Geometry      :: 7;
    Compute       :: 8;
    ClosestHit    :: 9;
    Intersection  :: 10;
    AnyHit        :: 11;
    Miss          :: 12;
    RayGeneration :: 13;
    Callable      :: 14;
    StreamOut     :: 15;
    StageIn       :: 16;
}

IRObjectType :: enum u32 {
    DXILBytecode  :: 0;
    MetalIRObject :: 1;
}

IRResourceType :: enum u32 {
    Table    :: 0;
    Constant :: 1;
    CBV      :: 2;
    SRV      :: 3;
    UAV      :: 4;
    Sampler  :: 5;
    Invalid  :: 6;
}

IRDescriptorRangeType :: enum u32 {
    SRV     :: 0;
    UAV     :: 1;
    CBV     :: 2;
    Sampler :: 3;
}

IRDescriptorRange :: struct {
    RangeType:                         IRDescriptorRangeType;
    NumDescriptors:                    u32;
    BaseShaderRegister:                u32;
    RegisterSpace:                     u32;
    OffsetInDescriptorsFromTableStart: u32;
}

IRRootDescriptorTable :: struct {
    NumDescriptorRanges: u32;
    pDescriptorRanges:   *IRDescriptorRange;
}

IRVertexInputTable :: struct {
    NumDescriptorRanges: u32;
    pDescriptorRanges:   *IRDescriptorRange;
}

IRRootConstants :: struct {
    ShaderRegister: u32;
    RegisterSpace:  u32;
    Num32BitValues: u32;
}

IRRootDescriptor :: struct {
    ShaderRegister: u32;
    RegisterSpace:  u32;
}

IRStripCutIndex :: enum u32 {
    Disabled    :: 0;
    _0xFFFF     :: 1;
    _0xFFFFFFFF :: 2;
}

IRRootParameterType :: enum u32 {
    DescriptorTable :: 0;
    _32BitConstants :: 1;
    CBV             :: 2;
    SRV             :: 3;
    UAV             :: 4;
}

IRRootParameter :: struct {
    ParameterType:    IRRootParameterType;
    struct {
        DescriptorTable: IRRootDescriptorTable;

        #overlay (DescriptorTable) Constants:  IRRootConstants;
        #overlay (DescriptorTable) Descriptor: IRRootDescriptor;
    }

    ShaderVisibility: IRShaderVisibility;
}

IRStaticBorderColor :: enum u32 {
    TransparentBlack :: 0;
    OpaqueBlack      :: 1;
    OpaqueWhite      :: 2;
}

IRCompatibilityFlags :: enum u32 {
    None                              :: 0;
    BoundsCheck                       :: 1;
    VertexPositionInfToNan            :: 2;
    TextureMinLODClamp                :: 4;
    SamplerLODBias                    :: 8;
    PositionInvariance                :: 16;
    SampleNanToZero                   :: 32;
    TexWriteRoundingRTZ               :: 64;
    Suppress2DComputeDerivativeErrors :: 128;
    ForceTextureArray                 :: 256;
    DisableNanInfOptimization         :: 512;
    EnsureTGMemoryCoherency           :: 1024;
}

IRStaticSamplerDescriptor :: struct {
    Filter:           IRFilter;
    AddressU:         IRTextureAddressMode;
    AddressV:         IRTextureAddressMode;
    AddressW:         IRTextureAddressMode;
    MipLODBias:       float;
    MaxAnisotropy:    u32;
    ComparisonFunc:   IRComparisonFunction;
    BorderColor:      IRStaticBorderColor;
    MinLOD:           float;
    MaxLOD:           float;
    ShaderRegister:   u32;
    RegisterSpace:    u32;
    ShaderVisibility: IRShaderVisibility;
}

IRRootSignatureVersion :: enum u32 {
    _1   :: 1;
    _1_0 :: 1;
    _1_1 :: 2;
}

IRRootSignatureDescriptor :: struct {
    NumParameters:     u32;
    pParameters:       *IRRootParameter;
    NumStaticSamplers: u32;
    pStaticSamplers:   *IRStaticSamplerDescriptor;
    Flags:             IRRootSignatureFlags;
}

IRDescriptorRange1 :: struct {
    RangeType:                         IRDescriptorRangeType;
    NumDescriptors:                    u32;
    BaseShaderRegister:                u32;
    RegisterSpace:                     u32;
    Flags:                             IRDescriptorRangeFlags;
    OffsetInDescriptorsFromTableStart: u32;
}

IRRootDescriptorTable1 :: struct {
    NumDescriptorRanges: u32;
    pDescriptorRanges:   *IRDescriptorRange1;
}

IRRootDescriptor1 :: struct {
    ShaderRegister: u32;
    RegisterSpace:  u32;
    Flags:          IRRootDescriptorFlags;
}

IRRootParameter1 :: struct {
    ParameterType:    IRRootParameterType;
    struct {
        DescriptorTable: IRRootDescriptorTable1;

        #overlay (DescriptorTable) Constants:  IRRootConstants;
        #overlay (DescriptorTable) Descriptor: IRRootDescriptor1;
    }

    ShaderVisibility: IRShaderVisibility;
}

IRRootSignatureDescriptor1 :: struct {
    NumParameters:     u32;
    pParameters:       *IRRootParameter1;
    NumStaticSamplers: u32;
    pStaticSamplers:   *IRStaticSamplerDescriptor;
    Flags:             IRRootSignatureFlags;
}

IRVersionedRootSignatureDescriptor :: struct {
    version: IRRootSignatureVersion;
    struct {
        desc_1_0: IRRootSignatureDescriptor;

        #overlay (desc_1_0) desc_1_1: IRRootSignatureDescriptor1;
    }
}

IRInputElementDescriptor1 :: struct {
    semanticIndex:        u32;
    format:               IRFormat;
    inputSlot:            u32;
    alignedByteOffset:    u32;
    instanceDataStepRate: u32;
    inputSlotClass:       IRInputClassification;
}

IRInputLayoutDescriptor1 :: struct {
    semanticNames:     [31] *u8;
    inputElementDescs: [31] IRInputElementDescriptor1;
    numElements:       u32;
}

IRInputLayoutDescriptorVersion :: enum u32 {
    _1 :: 1;
}

IRVersionedInputLayoutDescriptor :: struct {
    version: IRInputLayoutDescriptorVersion;
    struct {
        desc_1_0: IRInputLayoutDescriptor1;
    }
}

// From d3d12.h
IRHitGroupType :: enum u32 {
    Triangles           :: 0;
    ProceduralPrimitive :: 1;
}

// From d3d12.h
IRRaytracingPipelineFlags :: enum u32 {
    None                     :: 0;
    SkipTriangles            :: 256;
    SkipProceduralPrimitives :: 512;
}

IRRayGenerationCompilationMode :: enum u32 {
    Kernel          :: 0;
    VisibleFunction :: 1;
}

IRIntersectionFunctionCompilationMode :: enum u32 {
    VisibleFunction                    :: 0;
    IntersectionFunction               :: 1;
    IntersectionFunctionBufferFunction :: 2;
}

IRErrorCode :: enum u32 {
    NoError                                        :: 0;
    ShaderRequiresRootSignature                    :: 1;
    UnrecognizedRootSignatureDescriptor            :: 2;
    UnrecognizedParameterTypeInRootSignature       :: 3;
    ResourceNotReferencedByRootSignature           :: 4;
    ShaderIncompatibleWithDualSourceBlending       :: 5;
    UnsupportedWaveSize                            :: 6;
    UnsupportedInstruction                         :: 7;
    CompilationError                               :: 8;
    FailedToSynthesizeStageInFunction              :: 9;
    FailedToSynthesizeStreamOutFunction            :: 10;
    FailedToSynthesizeIndirectIntersectionFunction :: 11;
    UnableToVerifyModule                           :: 12;
    UnableToLinkModule                             :: 13;
    UnrecognizedDXILHeader                         :: 14;
    InvalidRaytracingAttribute                     :: 15;
    NullHullShaderInputOutputMismatch              :: 16;
    InvalidRaytracingUserAttributeSize             :: 17;
    IncorrectHitgroupType                          :: 18;
    FP64Usage                                      :: 19;

    Unknown                                        :: 2147483647;
}

/**
* Obtain the error code of an error.
* @param error error object to query.
* @return error code.
*/
IRErrorGetCode :: (error: *IRError) -> u32 #foreign metalirconverter;

/**
* Obtain any payload associated with an error.
* @param error error object to query.
* @return error payload. You must cast this pointer to the appropriate error payload struct for the error code.
*/
IRErrorGetPayload :: (error: *IRError) -> *void #foreign metalirconverter;

/**
* Release resources associated with an error object.
* @param error error objects for which to release its associated resources.
*/
IRErrorDestroy :: (error: *IRError) -> void #foreign metalirconverter;

/**
* Create a new root signature from its descriptor.
* @param descriptor description of the root signature to create.
* @param error on return, if the compiler generates any errors, this optional out parameter contains error information. If an error occurs and this parameter is non-NULL, you must free it by calling IRErrorDestroy.
* @return a new root signature suitable for configuring the top-level argument buffer layout of the produced MetalIR, or NULL upon encountering an error. You must destroy this object by calling IRRootSignatureDestroy.
*/
IRRootSignatureCreateFromDescriptor :: (descriptor: *IRVersionedRootSignatureDescriptor, error: **IRError) -> *IRRootSignature #foreign metalirconverter;

/**
* Destroy a root signature object.
* @param sig root signature object to destroy.
*/
IRRootSignatureDestroy :: (sig: *IRRootSignature) -> void #foreign metalirconverter;

IRBytecodeOwnership :: enum u32 {
    None :: 0;

    Copy :: 1;
}

/**
* Create a DXIL object from DXIL bytecode.
* @param bytecode bytecode representing legal DXIL. When using IRBytecodeOwnershipNone, you must ensure this buffer is not freed while the returned object is in use.
* @param size size of the bytecode in bytes.
* @param bytecodeOwnership determine whether the IRObject shall copy the bytecode or just hold a weak reference.
* @return a new DXIL object representing the DXIL shader. You must destroy this object by calling IRObjectDestroy.
*/
IRObjectCreateFromDXIL :: (bytecode: *u8, size: u64, bytecodeOwnership: IRBytecodeOwnership) -> *IRObject #foreign metalirconverter;

/**
* Destroy a IRObject.
* @param object IRObject to destroy.
*/
IRObjectDestroy :: (object: *IRObject) -> void #foreign metalirconverter;

/**
* Query a IRObject's type.
* @param object IRObject to query.
* @return IRObjectTypeDXILBytecode if the object represents DXIL bytecode, IRObjectTypeMetalIRObject if the object represents MetalIR bytecode.
*/
IRObjectGetType :: (object: *IRObject) -> IRObjectType #foreign metalirconverter;

/**
* Query the shader stage of this IRObject.
* @param object IRObject to query.
* @return the shader stage of this IRObject.
*/
IRObjectGetMetalIRShaderStage :: (object: *IRObject) -> IRShaderStage #foreign metalirconverter;

IRCompilerValidationFlags :: enum s32 {
    None                      :: 0;
    ValidateRawRootResources  :: 1;
    ValidateAllResourcesBound :: 2;
    ValidateDXIL              :: 4;
    All                       :: -1;
}

/**
* Set a compiler's compile-time validation flags.
* @param compiler compiler for which to set the flags.
* @param validationFlags validation flags denoting the checks the compiler performs.
*/
IRCompilerSetValidationFlags :: (compiler: *IRCompiler, validationFlags: IRCompilerValidationFlags) -> void #foreign metalirconverter;

/**
* Create a new compiler instance.
* @return a new compiler instance. You must destroy this object by calling IRCompilerDestroy.
*/
IRCompilerCreate :: () -> *IRCompiler #foreign metalirconverter;

/**
* Destroy a compiler instance.
* @param compiler compiler to destroy.
*/
IRCompilerDestroy :: (compiler: *IRCompiler) -> void #foreign metalirconverter;

/**
* Allocate a new object and populate it with the results of compiling and linking IR bytecode.
* @note Prior calls to `IRCompilerSetHitgroupType`, `IRCompilerSetRayTracingPipelineConfiguration`, `IRCompilerSetGlobalRootSignature`, `IRCompilerSetLocalRootSignature` influence the bytecode this function produces.
* @note you need to call `IRCompilerSetRayTracingPipelineConfiguration` before compiling ray tracing shaders.
* @param compiler compiler to use for the translation process.
* @param entryPointName optional entry point name to compile when converting a library with multiple entry points.
* @param input input IR object.
* @param error on return, if the compiler generates any errors, this optional out parameter contains error information. If an error occurs and this parameter is non-NULL, you must free it by calling IRErrorDestroy.
* @return an IR Object containing MetalIR compiled and linked from the input IR, or NULL if an error occurs. You must destroy this object by calling IRObjectDestroy.
*/
IRCompilerAllocCompileAndLink :: (compiler: *IRCompiler, entryPointName: *u8, input: *IRObject, error: **IRError) -> *IRObject #foreign metalirconverter;

/**
* Allocate a new object and populate with the results of combining, compiling, and linking IR bytecode of an intersection and an any-hit function.
* This function allows representing the interactions between intersection and any-hit shaders on Metal, where these functions are fused together.
* @warning Ensure you call `IRCompilerSetHitgroupType` prior to this function to specify the intersection type.
* @note One of parameters `intersectionFunctionBytecode` and `anyHitFunctionBytecode` needs to be non-NULL.
* @note If both parameters are non-NULL, this function uses the `anyHitFunctionBytecode` the latter references.
* @note Prior calls to `IRCompilerSetHitgroupType`, `IRCompilerSetRayTracingPipelineConfiguration`, `IRCompilerSetGlobalRootSignature`, `IRCompilerSetLocalRootSignature` influence the bytecode this function produces.
* @note Call `IRCompilerSetRayTracingPipelineConfiguration` before compiling ray tracing shaders.
* @param compiler compiler to use for the translation process.
* @param intersectionFunctionEntryPointName optional entry point name corresponding to the intersection function.
* @param intersectionFunctionBytecode optional input bytecode that provides the intersection function bytecode.
* @param anyHitFunctionEntryPointName optional entry point name corresponding to the any-hit function.
* @param anyHitFunctionBytecode optional input bytecode that provides the any-hit function
* @param error on return, if the compiler generates any errors, this optional out parameter contains error information. If an error occurs and this parameter is non-NULL, you must free it by calling IRErrorDestroy.
* @return an IR Object containing MetalIR compiled from the input IR, or NULL if an error occurs. You must destroy this object by calling IRObjectDestroy.
*/
IRCompilerAllocCombineCompileAndLink :: (compiler: *IRCompiler, intersectionFunctionEntryPointName: *u8, intersectionFunctionBytecode: *IRObject, anyHitFunctionEntryPointName: *u8, anyHitFunctionBytecode: *IRObject, error: **IRError) -> *IRObject #foreign metalirconverter;

/**
* Copy the metallib binary, containing MetalIR bytecode.
* @param obj MetalIR object containing the bytecode from where to copy.
* @param stage shader stage to copy.
* @param lib metallib binary into which to copy the metallib.
* @return true if the metallib binary contains bytecode for this shader stage, false otherwise.
*/
IRObjectGetMetalLibBinary :: (obj: *IRObject, stage: IRShaderStage, lib: *IRMetalLibBinary) -> bool #foreign metalirconverter;

IRStageInCodeGenerationMode :: enum u32 {
    UseMetalVertexFetch        :: 0;
    UseSeparateStageInFunction :: 1;
}

/**
* Configure whether the compiler should generate a Metal vertex fetch, or allow synthesizing a separate stage-in function.
* Use Metal vertex fetch to specify a MTLVertexDescriptor to your pipelines at runtime. Request a separate stage-in function to link vertex fetch as a Metal linked function.
* Using a separate stage-in function provides your shader with more flexibility to perform type conversions, however, it requires more work to set up.
* @param compiler compiler to configure.
* @param stageInCodeGenerationMode code generation mode for the stage-in function.
*/
IRCompilerSetStageInGenerationMode :: (compiler: *IRCompiler, stageInCodeGenerationMode: IRStageInCodeGenerationMode) -> void #foreign metalirconverter;

/**
* Synthesize a stage in function.
* @param compiler compiler configuration to use.
* @param vertexShaderReflection reflection object of a vertex stage containing the inputs used as a base for synthesis.
* @param layout vertex input layout descriptor.
* @param binary pointer to a binary into which to write the synthesized MetalIR.
* @return true if the stageIn function could be successfully created, false otherwise.
*/
IRMetalLibSynthesizeStageInFunction :: (compiler: *IRCompiler, vertexShaderReflection: *IRShaderReflection, layout: *IRVersionedInputLayoutDescriptor, binary: *IRMetalLibBinary) -> bool #foreign metalirconverter;

/**
* Copy reflection data stemming from the process of compiling DXIL to MetalIR.
* @param obj MetalIR object containing the metadata to copy.
* @param stage shader stage from where to obtain the reflection.
* @param reflection reflection object into which to copy the reflection data.
* @return true if the metallib binary contains bytecode for this shader stage, false otherwise.
*/
IRObjectGetReflection :: (obj: *IRObject, stage: IRShaderStage, reflection: *IRShaderReflection) -> bool #foreign metalirconverter;

/**
* Configure a compiler to emit a shader that consumes a top-level Argument Buffer layout matching a specific root signature.
* @param compiler compiler to configure.
* @param rootSignature root signature that defines the layout of the top-level Argument Buffer for any shaders you compile with this compiler.
* Pass in NULL (the default) to have the compiler generate a linear resource layout instead. If you provide a non-NULL rootSignature, you must ensure it is not destroyed before the compiler.
*/
IRCompilerSetGlobalRootSignature :: (compiler: *IRCompiler, rootSignature: *IRRootSignature) -> void #foreign metalirconverter;

/**
* Configure a compiler to produce a shader that consumes a local root signature matching a specific layout.
* @param compiler compiler to configure.
* @param rootSignature If you provide a non-NULL rootSignature, you must ensure it is not destroyed before the compiler.
*/
IRCompilerSetLocalRootSignature :: (compiler: *IRCompiler, rootSignature: *IRRootSignature) -> void #foreign metalirconverter;

/**
* Configure the hit group type for all subsequent shaders a compiler compiles.
* @param compiler compiler to configure
* @param hitGroupType type of hitgroup the shader expects
*/
IRCompilerSetHitgroupType :: (compiler: *IRCompiler, hitGroupType: IRHitGroupType) -> void #foreign metalirconverter;

/**
* Analyze an input IR and produce a mask representing all ray tracing intrinsics it references.
* Use this function to gather all intrinsics for your closest hit, any hit, intersection, and callable shaders and produce optimal hit group arguments.
*/
IRObjectGatherRaytracingIntrinsics :: (input: *IRObject, entryPoint: *u8) -> u64 #foreign metalirconverter;

/**
* Configure a compiler with upfront information to generate an optimal interface between ray tracing functions.
* Calling this function is optional, but when omitted, the compiler assumes a worst-case scenario, affecting runtime performance.
* Use function `IRObjectGatherRaytracingIntrinsics` to collect the intrinsic usage mask for all closest hit, any hit, intersection, and callable shaders in the pipeline to build.
* After calling this function, all subsequent shaders compiled need to conform to the masks provided, otherwise undefined behavior occurs.
* Specifying a mask and then adding additional shaders to a pipeline that don't conform to it causes undefined behavior.
* @param compiler compiler to configure
* @param maxAttributeSizeInBytes the maximum number of ray tracing attributes (in bytes) that a pipeline consisting of these shaders uses.
* @param raytracingPipelineFlags flags for the ray tracing pipeline your application builds from these shaders.
* @param chs bitwise OR mask of all closest hit shaders for a ray tracing pipeline your application builds using subsequent converted shaders (defaults to `IRIntrinsicMaskClosestHitAll`). The value must match across all functions of all types used in this RT pipeline.
* @param miss bitwise OR mask of all miss shaders for a ray tracing pipeline your application builds using subsequent converted shaders (defaults to `IRIntrinsicMaskMissShaderAll`). The value must match across all functions of all types used in this RT pipeline.
* @param anyHit bitwise OR mask of all any hit shaders for a ray tracing pipeline your application builds using subsequent converted shaders (defaults to `IRIntrinsicMaskAnyHitShaderAll`). The value must match across all functions of all types used in this RT pipeline.
* @param callableArgs bitwise OR mask of all callable shaders for a ray tracing pipeline your application builds using subsequent converted shaders (defaults to `IRIntrinsicMaskCallableShaderAll`). The value must match across all functions of all types used in this RT pipeline.
* @param maxRecursiveDepth stop point for recursion. Pass `IRRayTracingUnlimitedRecursionDepth` for no limit.
* @param rayGenerationCompilationMode set the ray-generation shader compilation mode to compile either as a compute kernel, or as a visible function for a shader binding table.
* @warning providing mask values other than the defaults or those returned by `IRObjectGatherRaytracingIntrinsics` may cause subsequent shader compilations to fail.
*/
IRCompilerSetRayTracingPipelineArguments :: (compiler: *IRCompiler, maxAttributeSizeInBytes: u32, raytracingPipelineFlags: IRRaytracingPipelineFlags, chs: u64, miss: u64, anyHit: u64, callableArgs: u64, maxRecursiveDepth: s32, rayGenerationCompilationMode: IRRayGenerationCompilationMode, intersectionFunctionCompilationMode: IRIntersectionFunctionCompilationMode) -> void #foreign metalirconverter;

/**
* Create a new instance of a ray tracing pipeline configuration.
* @return a newly-allocated IRRayTracingPipelineConfiguration instance.
* @note call `IRRayTracingPipelineConfigurationDestroy` to release the instance's memory.
*/
IRRayTracingPipelineConfigurationCreate :: () -> *IRRayTracingPipelineConfiguration #foreign metalirconverter;

/**
* Destroy an instance of a ray tracing pipeline configuration.
* @param configuration configuration object to destroy.
* @note allocate the instance by calling `IRRayTracingPipelineConfigurationCreate`.
*/
IRRayTracingPipelineConfigurationDestroy :: (configuration: *IRRayTracingPipelineConfiguration) -> void #foreign metalirconverter;

/**
* Set the maximum attribute size in bytes for a ray tracing pipeline configuration object.
* @param configuration configuration object to modify.
* @param maxAttributeSizeInBytes the maximum number of ray tracing attributes (in bytes) that a pipeline consisting of these shaders uses (defaults to 16).
*/
IRRayTracingPipelineConfigurationSetMaxAttributeSizeInBytes :: (configuration: *IRRayTracingPipelineConfiguration, maxAttributeSizeInBytes: u32) -> void #foreign metalirconverter;

/**
* Set ray tracing pipeline flags for a ray tracing pipeline configuration object.
* @param configuration configuration object to update.
* @param raytracingPipelineFlags flags the compiler specifies for the subsequent compiled ray tracing pipelines (defaults to `IRRaytracingPipelineFlagNone`).
*/
IRRayTracingPipelineConfigurationSetPipelineFlags :: (configuration: *IRRayTracingPipelineConfiguration, raytracingPipelineFlags: IRRaytracingPipelineFlags) -> void #foreign metalirconverter;

/**
* Set the intrinsic masks to generate an optimized interface between ray tracing functions.
* Calling this function is optional, but when omitted, the compiler assumes a worst-case scenario, affecting runtime performance.
* After calling this function, all subsequent shaders compiled need to conform to the masks provided, otherwise undefined behavior occurs.
* Use function `IRObjectGatherRaytracingIntrinsics` to collect the intrinsic usage mask for all closest hit, any hit, intersection, and callable shaders in the pipeline to build.
* @param configuration configuration object to modify.
* @param chs bitwise OR mask of all closest hit shaders for a ray tracing pipeline your application builds using subsequent converted shaders (defaults to `IRIntrinsicMaskClosestHitAll`). The value must match across all functions of all types used in this RT pipeline.
* @param miss bitwise OR mask of all miss shaders for a ray tracing pipeline your application builds using subsequent converted shaders (defaults to `IRIntrinsicMaskMissShaderAll`). The value must match across all functions of all types used in this RT pipeline.
* @param anyHit bitwise OR mask of all any hit shaders for a ray tracing pipeline your application builds using subsequent converted shaders (defaults to `IRIntrinsicMaskAnyHitShaderAll`). The value must match across all functions of all types used in this RT pipeline.
* @param callableArgs bitwise OR mask of all callable shaders for a ray tracing pipeline your application builds using subsequent converted shaders (defaults to `IRIntrinsicMaskCallableShaderAll`). The value must match across all functions of all types used in this RT pipeline.
* @warning providing mask values other than the defaults or those returned by `IRObjectGatherRaytracingIntrinsics` may cause subsequent shader compilations to fail.
*/
IRRayTracingPipelineConfigurationSetIntrinsicMasks :: (configuration: *IRRayTracingPipelineConfiguration, chs: u64, miss: u64, anyHit: u64, callableArgs: u64) -> void #foreign metalirconverter;

/**
* Specify the stop point for recursion when compiling shaders for a ray tracing pipeline.
* @param configuration configuration object to modify.
* @param maxRecursiveDepth stop point for recursion. Pass `IRRayTracingUnlimitedRecursionDepth` for no limit (default).
*/
IRRayTracingPipelineConfigurationSetMaxRecursiveDepth :: (configuration: *IRRayTracingPipelineConfiguration, maxRecursiveDepth: s32) -> void #foreign metalirconverter;

/**
* Set the compilation mode for ray generation functions.
* @param configuration configuration object to modify.
* @param rayGenMode compilation mode for ray generation functions.
*/
IRRayTracingPipelineConfigurationSetRayGenerationCompilationMode :: (configuration: *IRRayTracingPipelineConfiguration, rayGenMode: IRRayGenerationCompilationMode) -> void #foreign metalirconverter;

/**
* Set the compilation mode for ray tracing intersection functions.
* @param configuration configuration object to modify.
* @param intersectionFunctionMode compilation mode for intersection functions.
*/
IRRayTracingPipelineConfigurationSetIntersectionFunctionCompilationMode :: (configuration: *IRRayTracingPipelineConfiguration, intersectionFunctionMode: IRIntersectionFunctionCompilationMode) -> void #foreign metalirconverter;

/**
* Enable the compiler to annotate converted shaders with function group information, potentially accelerating ray tracing function calling.
* @param configuration configuration object to modify.
* @param enableIntersectionFunctionGroups set to true to enable emitting annotations, false to disable it.
*/
IRRayTracingPipelineConfigurationEnableIntersectionFunctionGroups :: (configuration: *IRRayTracingPipelineConfiguration, enableIntersectionFunctionGroups: bool) -> void #foreign metalirconverter;

/**
* Enable converted shaders to directly access ray intersection results from memory.
* @param configuration configuration object to modify.
* @param enableDirectStateAccess set to true to enable compiled shaders to directly fetch intersection result data from memory,
* false to access data via parameter passing.
* @note this feature requires the converted shader pipeline to run on macOS 15, iOS 18, or later.
*/
IRRayTracingPipelineConfigurationEnableDirectStateAccess :: (configuration: *IRRayTracingPipelineConfiguration, enableDirectStateAccess: bool) -> void #foreign metalirconverter;

/**
* Set the ray tracing pipeline configuration preferences for a compiler.
* All subsequent shaders this compiler converts use this configuration.
* @param compiler compiler object to configure.
* @param configuration configuration to establish.
* @note the configuration should remain consistent across all shaders that form a single ray tracing pipeline, otherwise
* undefined behavior may occur.
*/
IRCompilerSetRayTracingPipelineConfiguration :: (compiler: *IRCompiler, configuration: *IRRayTracingPipelineConfiguration) -> void #foreign metalirconverter;

/**
* Configure compiler compatibility flags.
* Compatibility flags allow you to tailor code generation to the specific requirements of your shaders.
* You typically enable compatibility flags to support a broader set of features and behaviors (such as out-of-bounds reads) when your shader needs them to operate correctly.
* These flags, however, carry a performance cost.
* Always use the minimum set of compatibility flags your shader needs to attain the highest runtime performance for IR code you compile.
* @param compiler the compiler to configure
* @param flags bitmask of compatibility flags to enable.
*/
IRCompilerSetCompatibilityFlags :: (compiler: *IRCompiler, flags: IRCompatibilityFlags) -> void #foreign metalirconverter;

/**
* Set primitive input topology
* Provides the compiler with information about input topology this shader will be used with.
* This information is required to correctly compile shaders that will render point primitive and may be used for other optimizations.
* @param compiler the compiler to configure
* @param inputTopology input topology
*/
IRCompilerSetInputTopology :: (compiler: *IRCompiler, inputTopology: IRInputTopology) -> void #foreign metalirconverter;

/**
* Enable geometry and tessellation emulation.
* @param compiler compiler to configure with geometry and tessellation emulation.
* @param enable pass in true to enable geometry and tessellation emulation, false to disable it.
*/
IRCompilerEnableGeometryAndTessellationEmulation :: (compiler: *IRCompiler, enable: bool) -> void #foreign metalirconverter;

IRDualSourceBlendingConfiguration :: enum u32 {
    DecideAtRuntime :: 0;
    ForceEnabled    :: 1;
    ForceDisabled   :: 2;
}

/**
* Enable dual-source blending support.
* When the configuration parameter is set to `IRDualSourceBlendingConfigurationDecideAtRuntime`, you must provide a function constant named "`dualSourceBlendingEnabled`" of type `uint8_t` at
* pipeline creation time, specifying whether to enable dual source blending.
* @param compiler compiler to configure.
* @param configuration set to enabled or disable to enable and disable support. Set to decide-at-runtime to control support at PSO-creation time via function constants.
* This parameter is reset after each compilation.
*/
IRCompilerSetDualSourceBlendingConfiguration :: (compiler: *IRCompiler, configuration: IRDualSourceBlendingConfiguration) -> void #foreign metalirconverter;

IRDepthFeedbackConfiguration :: enum u32 {
    DecideAtRuntime :: 0;
    ForceEnabled    :: 1;
    ForceDisabled   :: 2;
}

/**
* Enable depth feedback support.
* When the configuration parameter is set to `IRDepthWriteConfigurationDecideAtRuntime`, you must provide a function constant named "`depthFeedbackEnabled`" of type `uint8_t` at
* pipeline creation time, specifying whether to enable depth feedback.
* @param compiler compiler to configure.
* @param configuration set to enabled or disable to enable and disable support. Set to decide-at-runtime to control support at PSO-creation time via function constants.
* This parameter is reset after each compilation.
*/
IRCompilerSetDepthFeedbackConfiguration :: (compiler: *IRCompiler, configuration: IRDepthFeedbackConfiguration) -> void #foreign metalirconverter;

/**
* Set Int compatible render target mask.
* Inform the compiler if the underlying render target is int compatible or not. The compiler will inject appropriate bitcast.
* @param compiler compiler to configure.
* @param intRTMask bitmask for each render target - 0 means that the RT is float compatible - 1 means that the RT is int compatible
* This parameter is reset after each compilation.
*/
IRCompilerSetIntRTMask :: (compiler: *IRCompiler, intRTMask: u8) -> void #foreign metalirconverter;

/**
* Set fragment shader output sample mask.
* @param compiler compiler to configure.
* @param sampleMask bitmask to inform which samples get updated in active render targets. Defaults to 0xffffffff to update all samples
* This parameter is reset after each compilation.
*/
IRCompilerSetSampleMask :: (compiler: *IRCompiler, sampleMask: u32) -> void #foreign metalirconverter;

/**
* Synthesize an ray dispatch function that indirectly dispatches ray generation shaders.
* @param compiler compiler configuration to use.
* @param binary pointer to a binary into which to write the synthesized MetalIR.
* @return true if the intersection function could be successfully synthesized, false otherwise.
*/
IRMetalLibSynthesizeIndirectRayDispatchFunction :: (compiler: *IRCompiler, binary: *IRMetalLibBinary) -> bool #foreign metalirconverter;

/**
* Synthesize a Metal ray tracing intersection function that calls into a visible function representing
* a custom intersection function.
* @param compiler compiler configuration to use. Current hit group and ray tracing configuration influences code generation.
* @param binary pointer to a binary into which to write the synthesized MetalIR.
* @return true if the intersection function could be successfully synthesized, false otherwise.
*/
IRMetalLibSynthesizeIndirectIntersectionFunction :: (compiler: *IRCompiler, binary: *IRMetalLibBinary) -> bool #foreign metalirconverter;

/**
* Customize the name of the entry point functions generated by a compiler.
* @param compiler compiler to configure.
* @param newName name IRConverter assigns to the emitted entry point.
*/
IRCompilerSetEntryPointName :: (compiler: *IRCompiler, newName: *u8) -> void #foreign metalirconverter;

IRGPUFamily :: enum u32 {
    Apple6  :: 1006;
    Apple7  :: 1007;
    Apple8  :: 1008;
    Apple9  :: 1009;
    Apple10 :: 1010;

    Metal3  :: 5001;
}

/**
* Set the minimum GPU deployment target for MetalIR code generation.
* Targeting a newer family may enable the compiler to emit MetalIR further optimized for newer GPUs, but may render it incompatible with older models.
* @param compiler compiler to configure.
* @param family minimum GPU family supported by code generation.
*/
IRCompilerSetMinimumGPUFamily :: (compiler: *IRCompiler, family: IRGPUFamily) -> void #foreign metalirconverter;

/**
* Set compiler settings to ignore root signature when needed
* @param compiler compiler for which to set the flags.
* @param ignoreEmbeddedRootSignature whether embeddedRootSignature should be ignored
*/
IRCompilerIgnoreRootSignature :: (compiler: *IRCompiler, ignoreEmbeddedRootSignature: bool) -> void #foreign metalirconverter;

/**
* Set compiler settings to ignore debug information.
* @param compiler compiler for which to set the flags.
* @param ignoreDebugInformation whether dxil debug information should be ignored. Defaults to false.
*/
IRCompilerIgnoreDebugInformation :: (compiler: *IRCompiler, ignoreDebugInformation: bool) -> void #foreign metalirconverter;

IROperatingSystem :: enum u32 {
    macOS        :: 0;
    iOS          :: 1;
    tvOS         :: 2;
    iOSSimulator :: 3;
}

/**
* Set the minimum operating system software version target for Metal IR code generation.
* Targeting a newer software version may enable the compiler to emi MetalIR further optimized for newer macOS and iOS releases, but it may render it incompatible with older operating system versions.
* Setting a minimum deployment target newer than your SDK may produce an `IRErrorCodeUnableToLinkModule` error.
* @param compiler compiler to configure.
* @param operatingSystem operating system name.
* @param version operating system version, such as "13.0.0" or "16.0.0".
*/
IRCompilerSetMinimumDeploymentTarget :: (compiler: *IRCompiler, operatingSystem: IROperatingSystem, version: *u8) -> void #foreign metalirconverter;

/**
* Set the register space that all function constant resources will use in the shader.
* Any cbuffer CBV defined within this space is treated as a function constant of size uint4 and with the name "FunctionConstant\_regN" where "N" is the register index
* These resources do not need to be present in the root signature, if they are present in the root signature the root signature properties for that resource are ignored
* @param compiler compiler to configure.
* @param spaceValue the register space that function constant cbuffer resources are defined in, set to UINT32_MAX to disable
*/
IRCompilerSetFunctionConstantResourceSpace :: (compiler: *IRCompiler, spaceValue: u32) -> void #foreign metalirconverter;

/**
* Set the register space that all framebuffer fetch resources will use in the shader.
* Any Texture2D SRV defined within this space is treated as a framebuffer fetch input to the pixel shader, where the register index indicates the framebuffer attachment index
* These resources do not need to be present in the root signature, if they are present in the root signature the root signature properties for that resource are ignored
* @param compiler compiler to configure.
* @param spaceValue the register space that framebuffer fetch texture2d resources are defined in, set to UINT32_MAX to disable
*/
IRCompilerSetFramebufferFetchResourceSpace :: (compiler: *IRCompiler, spaceValue: u32) -> void #foreign metalirconverter;

/**
* Create an empty metallib binary.
* @return a new, empty metallib binary.
*/
IRMetalLibBinaryCreate :: () -> *IRMetalLibBinary #foreign metalirconverter;

/**
* Destroy a metallib binary.
* @param lib library to destroy.
*/
IRMetalLibBinaryDestroy :: (lib: *IRMetalLibBinary) -> void #foreign metalirconverter;

/**
* Copy the bytecode from a metallib library into a byte array.
* @param lib metallib library from where to copy the bytecode.
* @param outBytecode into which to write the bytecode. This parameter must be an array of at least IRMetalLibGetBytecodeSize bytes.
* @return number of bytes written.
*/
IRMetalLibGetBytecode :: (lib: *IRMetalLibBinary, outBytecode: *u8) -> u64 #foreign metalirconverter;

/**
* Obtain the number of bytes needed to store the bytecode in a metallib.
* @param lib metallib to query.
* @return size in bytes needed to store the metallib's bytecode.
*/
IRMetalLibGetBytecodeSize :: (lib: *IRMetalLibBinary) -> u64 #foreign metalirconverter;

/**
* Serialize a MetalIR object's shader bytecode to disk.
* @param outputPath path into which to write the serialized MetalIR.
* @param obj IRObject containing the bytecode to serialize.
* @param stage shader stage to serialize.
*/
IRObjectSerialize :: (outputPath: *u8, obj: *IRObject, stage: IRShaderStage) -> bool #foreign metalirconverter;

/**
* Create an empty reflection object.
* @return a new empty reflection object.
*/
IRShaderReflectionCreate :: () -> *IRShaderReflection #foreign metalirconverter;

/**
* Release a reflection object.
* @param reflection reflection object to release.
*/
IRShaderReflectionDestroy :: (reflection: *IRShaderReflection) -> void #foreign metalirconverter;

/**
* Obtain the name of the entry point from a reflection object.
* @return pointer to the name of the entry point. Do not free this pointer, its lifecycle is managed by, and coincides with, the reflection object's.
*/
IRShaderReflectionGetEntryPointFunctionName :: (reflection: *IRShaderReflection) -> *u8 #foreign metalirconverter;

/**
* Determine whether the shader requires supplemental information to operate correctly.
* @param reflection reflection object to evaluate.
* @return true if the compiled shader requires supplemental information in the form of function constants, false otherwise.
**/
IRShaderReflectionNeedsFunctionConstants :: (reflection: *IRShaderReflection) -> bool #foreign metalirconverter;

/**
* Obtain the number of function constants in the reflection object.
* @param reflection reflection object to query.
* @return function constant count. May be zero if the shader stage to which this reflection corresponds has no function constants.
**/
IRShaderReflectionGetFunctionConstantCount :: (reflection: *IRShaderReflection) -> u64 #foreign metalirconverter;

/**
* Function constant types. Values match MTLDataType enum.
*/
IRFunctionConstantType :: enum u32 {
    Bool  :: 53;
    Int   :: 29;
    Int4  :: 32;
    Float :: 3;
}

IRFunctionConstant :: struct {
    name: *u8;
    type: IRFunctionConstantType;
}

/**
* Copy function constant reflection data from a reflection object to an array.
* You are responsible for calling IRShaderReflectionReleaseFunctionConstants on the array to ensure copied function constant reflection data are released.
* @param reflection reflection object to query.
* @param functionConstants function constants array into which to write the reflection data. This object needs to be able to store at least
* IRShaderReflectionFunctionConstantCount function constants.
**/
IRShaderReflectionCopyFunctionConstants :: (reflection: *IRShaderReflection, functionConstants: *IRFunctionConstant) -> void #foreign metalirconverter;

/**
* Release function constant data.
* @param functionConstants array of function constants.
* @param functionConstantCount number of function constants in the array.
*/
IRShaderReflectionReleaseFunctionConstants :: (functionConstants: *IRFunctionConstant, functionConstantCount: u64) -> void #foreign metalirconverter;

IRReflectionVersion :: enum u32 {
    _1_0 :: 1;
}

// Compute stage info
IRCSInfo_1_0 :: struct {
    tg_size: [3] u32;
}

IRVersionedCSInfo :: struct {
    version: IRReflectionVersion;
    struct {
        info_1_0: IRCSInfo_1_0;
    }
}

// Vertex stage info
IRVertexInputInfo_1_0 :: struct {
    name:           *u8;
    attributeIndex: u8;
}

IRVSInfo_1_0 :: struct {
    instance_id_index:           s32;
    vertex_id_index:             s32;
    vertex_output_size_in_bytes: u32;
    needs_draw_params:           bool;
    vertex_inputs:               *IRVertexInputInfo_1_0;
    num_vertex_inputs:           u64;
}

IRVersionedVSInfo :: struct {
    version: IRReflectionVersion;
    struct {
        info_1_0: IRVSInfo_1_0;
    }
}

// Fragment stage info
IRFSInfo_1_0 :: struct {
    num_render_targets: s32;
    rt_index_int:       u8;
    discards:           bool;
}

IRVersionedFSInfo :: struct {
    version: IRReflectionVersion;
    struct {
        info_1_0: IRFSInfo_1_0;
    }
}

// Geometry stage info
IRVertexOutputInfo_1_0 :: struct {
    name:           *u8;
    attributeIndex: u8;
}

IRGSInfo_1_0 :: struct {
    vertex_outputs:                            *IRVertexOutputInfo_1_0;
    num_vertex_outputs:                        u64;

    is_passthrough:                            bool;

    //Only valid if the GS shader is passthrough
    rt_array_index_record_id:                  s32;
    viewport_array_index_record_id:            s32;

    input_primitive:                           IRInputPrimitive;
    max_input_primitives_per_mesh_threadgroup: u32;
    max_payload_size_in_bytes:                 u32;
    instance_count:                            u32;
}

IRVersionedGSInfo :: struct {
    version: IRReflectionVersion;
    struct {
        info_1_0: IRGSInfo_1_0;
    }
}

// Hull stage info
IRHSInfo_1_0 :: struct {
    max_patches_per_object_threadgroup: u32;
    max_object_threads_per_patch:       u32;
    patch_constants_size:               u32;
    patch_constant_function:            *u8;
    static_payload_size:                u32;
    payload_size_per_patch:             u32;

    input_control_point_count:          u32;
    output_control_point_count:         u32;
    output_control_point_size:          u32;

    tessellator_domain:                 IRTessellatorDomain;
    tessellator_partitioning:           IRTessellatorPartitioning;
    tessellator_output_primitive:       IRTessellatorOutputPrimitive;

    tessellation_type_half:             bool;
    max_tessellation_factor:            float;
}

IRVersionedHSInfo :: struct {
    version: IRReflectionVersion;
    struct {
        info_1_0: IRHSInfo_1_0;
    }
}

// Domain stage info
IRDSInfo_1_0 :: struct {
    tessellator_domain:                   IRTessellatorDomain;
    max_input_prims_per_mesh_threadgroup: u32;
    input_control_point_count:            u32;
    input_control_point_size:             u32;
    patch_constants_size:                 u32;
    tessellation_type_half:               bool;
}

IRVersionedDSInfo :: struct {
    version: IRReflectionVersion;
    struct {
        info_1_0: IRDSInfo_1_0;
    }
}

// Mesh stage info
IRMeshShaderPrimitiveTopology :: enum u32 {
    Point     :: 0;
    Line      :: 1;
    Triangle  :: 2;
    Undefined :: 3;
}

IRMSInfo_1_0 :: struct {
    max_vertex_output_count:    u32;
    max_primitive_output_count: u32;
    primitive_topology:         IRMeshShaderPrimitiveTopology;
    max_payload_size_in_bytes:  u32;
    num_threads:                [3] u32;
}

IRVersionedMSInfo :: struct {
    version: IRReflectionVersion;
    struct {
        info_1_0: IRMSInfo_1_0;
    }
}

// Amplification stage info
IRASInfo_1_0 :: struct {
    num_threads:               [3] u32;
    max_payload_size_in_bytes: u32;
}

IRVersionedASInfo :: struct {
    version: IRReflectionVersion;
    struct {
        info_1_0: IRASInfo_1_0;
    }
}

IRRTInfo_1_0 :: struct {
    is_indirect_intersection_function: bool;
}

// Ray tracing stage info
IRVersionedRTInfo :: struct {
    version: IRReflectionVersion;
    struct {
        info_1_0: IRRTInfo_1_0;
    }
}

/**
* Copy shader reflection for a compute stage.
* @param reflection reflection object to query.
* @param version version of the reflection data to obtain.
* @param csinfo pointer to a versioned CS Info struct into which to copy the reflection data for the stage. You must release the contents of this stuct by calling IRShaderReflectionReleaseComputeInfo.
* @return true if the reflection object contains compute reflection information for the specified version.
*/
IRShaderReflectionCopyComputeInfo :: (reflection: *IRShaderReflection, version: IRReflectionVersion, csinfo: *IRVersionedCSInfo) -> bool #foreign metalirconverter;

/**
* Copy shader reflection for a vertex stage.
* @param reflection reflection object to query.
* @param version version of the reflection data to obtain.
* @param vsinfo pointer to a versioned VS Info struct into which to copy the reflection data for the stage.  You must release the contents of this stuct by calling IRShaderReflectionReleaseVertexInfo.
* @return true if the reflection object contains vertex stage reflection information for the specified version.
*/
IRShaderReflectionCopyVertexInfo :: (reflection: *IRShaderReflection, version: IRReflectionVersion, vsinfo: *IRVersionedVSInfo) -> bool #foreign metalirconverter;

/**
* Copy shader reflection for a fragment stage.
* @param reflection reflection object to query.
* @param version version of the reflection data to obtain.
* @param fsinfo pointer to a versioned FS Info struct into which to copy the reflection data for the stage.  You must release the contents of this stuct by calling IRShaderReflectionReleaseFragmentInfo.
* @return true if the reflection object contains fragment stage reflection information for the specified version.
*/
IRShaderReflectionCopyFragmentInfo :: (reflection: *IRShaderReflection, version: IRReflectionVersion, fsinfo: *IRVersionedFSInfo) -> bool #foreign metalirconverter;

/**
* Copy shader reflection for a geometry stage.
* @param reflection reflection object to query.
* @param version version of the reflection data to obtain.
* @param gsinfo pointer to a versioned GS Info struct into which to copy the reflection data for the stage. You must release the contents of this stuct by calling IRShaderReflectionReleaseGeometryInfo.
* @return true if the reflection object contains geometry stage reflection information for the specified version.
*/
IRShaderReflectionCopyGeometryInfo :: (reflection: *IRShaderReflection, version: IRReflectionVersion, gsinfo: *IRVersionedGSInfo) -> bool #foreign metalirconverter;

/**
* Copy shader reflection for a hull shader stage.
* @param reflection reflection object to query.
* @param version version of the reflection data to obtain.
* @param hsinfo pointer to a versioned HS Info struct into which to copy the reflection data for the stage. You must release the contents of this stuct by calling IRShaderReflectionReleaseHullInfo.
* @return true if the reflection object contains hull shader stage reflection information for the specified version.
*/
IRShaderReflectionCopyHullInfo :: (reflection: *IRShaderReflection, version: IRReflectionVersion, hsinfo: *IRVersionedHSInfo) -> bool #foreign metalirconverter;

/**
* Copy shader reflection for a domain shader stage.
* @param reflection reflection object to query.
* @param version version of the reflection data to obtain.
* @param dsinfo pointer to a versioned DS Info struct into which to copy the reflection data for the stage.  You must release the contents of this stuct by calling IRShaderReflectionReleaseDomainInfo.
* @return true if the reflection object contains domain shader stage reflection information for the specified version.
*/
IRShaderReflectionCopyDomainInfo :: (reflection: *IRShaderReflection, version: IRReflectionVersion, dsinfo: *IRVersionedDSInfo) -> bool #foreign metalirconverter;

/**
* Copy shader reflection for a mesh shader stage.
* @param reflection reflection object to query.
* @param version version of the reflection data to obtain.
* @param msinfo pointer to a versioned MS Info struct into which to copy the reflection data for the stage.  You must release the contents of this stuct by calling IRShaderReflectionReleaseMeshInfo.
* @return true if the reflection object contains domain shader stage reflection information for the specified version.
*/
IRShaderReflectionCopyMeshInfo :: (reflection: *IRShaderReflection, version: IRReflectionVersion, msinfo: *IRVersionedMSInfo) -> bool #foreign metalirconverter;

/**
* Copy shader reflection for an amplification shader stage.
* @param reflection reflection object to query.
* @param version version of the reflection data to obtain.
* @param asinfo pointer to a versioned AS Info struct into which to copy the reflection data for the stage.  You must release the contents of this stuct by calling IRShaderReflectionReleaseAmplificationInfo.
* @return true if the reflection object contains domain shader stage reflection information for the specified version.
*/
IRShaderReflectionCopyAmplificationInfo :: (reflection: *IRShaderReflection, version: IRReflectionVersion, asinfo: *IRVersionedASInfo) -> bool #foreign metalirconverter;

/**
* Copy shader reflection for a ray tracing shader stage.
* @param reflection reflection object to query.
* @param version version of the reflection data to obtain.
* @param rtinfo pointer to a versioned RT Info struct into which to copy the reflection data for the stage.  You must release the contents of this struct by calling IRShaderReflectionReleaseRaytracingInfo.
* @return true if the reflection object contains reflection for a ray tracing stage for the specified version.
*/
IRShaderReflectionCopyRaytracingInfo :: (reflection: *IRShaderReflection, version: IRReflectionVersion, rtinfo: *IRVersionedRTInfo) -> bool #foreign metalirconverter;

/**
* Release versioned compute information.
* @param csinfo pointer to the compute shader reflection information to release.
* @return false if the csinfo version is an unrecognized version or the csinfo pointer is null.
*/
IRShaderReflectionReleaseComputeInfo :: (csinfo: *IRVersionedCSInfo) -> bool #foreign metalirconverter;

/**
* Release versioned vertex stage information.
* @param vsinfo pointer to the vertex shader reflection information to release.
* @return false if the vsinfo version is an unrecognized version or the vsinfo pointer is null.
*/
IRShaderReflectionReleaseVertexInfo :: (vsinfo: *IRVersionedVSInfo) -> bool #foreign metalirconverter;

/**
* Release versioned fragment stage information.
* @param fsinfo pointer to the fragment shader reflection information to release.
* @return false if the fsinfo version is an unrecognized version or the fsinfo pointer is null.
*/
IRShaderReflectionReleaseFragmentInfo :: (fsinfo: *IRVersionedFSInfo) -> bool #foreign metalirconverter;

/**
* Release versioned geometry stage information.
* @param gsinfo pointer to the geometry shader reflection information to release.
* @return false if the gsinfo version is an unrecognized version or the gsinfo pointer is null.
*/
IRShaderReflectionReleaseGeometryInfo :: (gsinfo: *IRVersionedGSInfo) -> bool #foreign metalirconverter;

/**
* Release versioned hull stage information.
* @param hsinfo pointer to the hull shader reflection information to release.
* @return false if the hsinfo version is an unrecognized version or the hsinfo pointer is null.
*/
IRShaderReflectionReleaseHullInfo :: (hsinfo: *IRVersionedHSInfo) -> bool #foreign metalirconverter;

/**
* Release versioned domain stage information.
* @param dsinfo pointer to the domain shader reflection information to release.
* @return false if the dsinfo version is an unrecognized version or the dsinfo pointer is null.
*/
IRShaderReflectionReleaseDomainInfo :: (dsinfo: *IRVersionedDSInfo) -> bool #foreign metalirconverter;

/**
* Release versioned mesh stage information.
* @param msinfo pointer to the mesh shader reflection information to release.
* @return false if the msinfo version is an unrecognized version or the msinfo pointer is null.
*/
IRShaderReflectionReleaseMeshInfo :: (msinfo: *IRVersionedMSInfo) -> bool #foreign metalirconverter;

/**
* Release versioned amplification stage information.
* @param asinfo pointer to the amplification shader reflection information to release.
* @return false if the asinfo version is an unrecognized version or the asinfo pointer is null.
*/
IRShaderReflectionReleaseAmplificationInfo :: (asinfo: *IRVersionedASInfo) -> bool #foreign metalirconverter;

/**
* Release versioned ray tracing stage information.
* @param rtinfo pointer to the ray tracing shader reflection information to release.
* @return false if the rtinfo version is an unrecognized version or the rtinfo pointer is null.
*/
IRShaderReflectionReleaseRaytracingInfo :: (rtinfo: *IRVersionedRTInfo) -> bool #foreign metalirconverter;

/**
* Represents a shader resource location from reflection data.
*/
IRResourceLocation :: struct {
    resourceType:   IRResourceType; /**< Resource type. */
    space:          u32; /**< DXIL space of this resource. */
    slot:           u32; /**< DXIL slot of this resource. */
    topLevelOffset: u32; /**< Offset in bytes into the top-level argument buffer. */
    sizeBytes:      u64; /**< Size of the entry in the argument buffer in bytes. */
    resourceName:   *u8; /**< Name of the resource. String is non-owned and points into the parent reflection object. May be NULL. */
}

/**
* Obtain the number of resources referenced by the top-level argument buffer
* @param reflection the reflection object for which to obtain the resource count.
* @return number of resources the top-level argument buffer references.
*/
IRShaderReflectionGetResourceCount :: (reflection: *IRShaderReflection) -> u64 #foreign metalirconverter;

/**
* Get the locations within the top-level Argument Buffer for all top-level resources.
* @param reflection the reflection object resulting from the compilation process.
* @param resourceLocations parameter into which to write resource locations. This array must contain enough storage to write IRShaderReflectionGetResourceCount() elements.
* @note string references within the resource locations are pointers into the reflection object. The reflection object's lifecycle must be preserved while accessing these strings. Names may be NULL.
*/
IRShaderReflectionGetResourceLocations :: (reflection: *IRShaderReflection, resourceLocations: *IRResourceLocation) -> void #foreign metalirconverter;

/**
* Obtain the number of resources referenced in a top-level Argument Buffer using a hierarchical layout.
* @param rootSignature root signature corresponding to the hierarchical layout definition.
* @return number of resources the top-level argument buffer references.
*/
IRRootSignatureGetResourceCount :: (rootSignature: *IRRootSignature) -> u64 #foreign metalirconverter;

/**
* Get the locations of resources in the top-level Argument Buffer.
* @param rootSignature root signature corresponding to the hierarchical layout definition.
* @param resourceLocations parameter into which to write resource locations. This array must contain enough storage to write IRRootSignatureGetResourceCount() elements.
*/
IRRootSignatureGetResourceLocations :: (rootSignature: *IRRootSignature, resourceLocations: *IRResourceLocation) -> void #foreign metalirconverter;

/**
* Serialize reflection information into JSON.
* @param reflection reflection object.
* @return null-terminated string containing JSON. You need to release this string by calling IRShaderReflectionFreeString.
* @deprecated use IRShaderReflectionCopyJSONString instead.
*/
IRShaderReflectionAllocStringAndSerialize :: (reflection: *IRShaderReflection) -> *u8 #foreign metalirconverter;

/**
* Serialize reflection information into JSON.
* @param reflection reflection object.
* @return null-terminated string containing JSON. You need to release this string by calling IRShaderReflectionFreeString.
*/
IRShaderReflectionCopyJSONString :: (reflection: *IRShaderReflection) -> *u8 #foreign metalirconverter;

/**
* Release a string allocated by IRShaderReflectionAllocStringAndSerialize.
* @param serialized string to release.
* @deprecated use IRShaderReflectionReleaseString instead.
*/
IRShaderReflectionFreeString :: (serialized: *u8) -> void #foreign metalirconverter;

/**
* Release a string allocated by IRShaderReflectionAllocStringAndSerialize.
* @param serialized string to release.
*/
IRShaderReflectionReleaseString :: (serialized: *u8) -> void #foreign metalirconverter;

/**
* Deserialize a JSON string into a reflection object.
* @param blob null-terminated JSON string containing reflection information.
* @param reflection reflection object into which to deserialize.
* @deprecated use IRShaderReflectionCreateFromJSON instead.
*/
IRShaderReflectionDeserialize :: (blob: *u8, reflection: *IRShaderReflection) -> void #foreign metalirconverter;

/**
* Deserialize a JSON string into a reflection object.
* @param json null-terminated JSON string containing reflection information.
* @return a newly-allocated shader reflection object that you need to release by calling IRShaderReflectionDestroy,
* or NULL on error.
*/
IRShaderReflectionCreateFromJSON :: (json: *u8) -> *IRShaderReflection #foreign metalirconverter;

/**
* Serialize a root signature descriptor into a string representation.
* @param rootSignatureDescriptor root signature descriptor to serialize.
* @return a string representation of the root signature descriptor. You need to release this string by calling IRVersionedRootSignatureDescriptorFreeString.
* @deprecated use IRVersionedRootSignatureDescriptorCopyJSONString instead.
*/
IRVersionedRootSignatureDescriptorAllocStringAndSerialize :: (rootSignatureDescriptor: *IRVersionedRootSignatureDescriptor) -> *u8 #foreign metalirconverter;

/**
* Serialize a root signature descriptor into a string representation.
* @param rootSignatureDescriptor root signature descriptor to serialize.
* @return a string representation of the root signature descriptor. You need to release this string by calling IRVersionedRootSignatureDescriptorFreeString.
*/
IRVersionedRootSignatureDescriptorCopyJSONString :: (rootSignatureDescriptor: *IRVersionedRootSignatureDescriptor) -> *u8 #foreign metalirconverter;

/**
* Release a string allocated by IRVersionedRootSignatureDescriptorAllocStringAndSerialize.
* @param serialized string to release.
* @deprecated use IRVersionedRootSignatureDescriptorReleaseString instead.
*/
IRVersionedRootSignatureDescriptorFreeString :: (serialized: *u8) -> void #foreign metalirconverter;

/**
* Release a string allocated by IRVersionedRootSignatureDescriptorAllocStringAndSerialize.
* @param serialized string to release.
*/
IRVersionedRootSignatureDescriptorReleaseString :: (serialized: *u8) -> void #foreign metalirconverter;

/**
* Deserialize a string representation of a root signature into a root signature object.
* @param serialized a string representation of a root signature.
* @param rootSignatureDescriptor root signature object into which to deserialize the root signature.
* @return true if deserialization is successful, false otherwise.
* @warning this function may allocate memory, call IRVersionedRootSignatureDescriptorReleaseArrays to deallocate any allocated memory.
* @deprecated use IRVersionedRootSignatureDescriptorCreateFromJSON instead.
*/
IRVersionedRootSignatureDescriptorDeserialize :: (serialized: *u8, rootSignatureDescriptor: *IRVersionedRootSignatureDescriptor) -> bool #foreign metalirconverter;

/**
* Deserialize a string representation of a root signature into a root signature object.
* @param serialized a string representation of a root signature.
* @return a newly-allocated root signature object that you need to release, or NULL on error.
*/
IRVersionedRootSignatureDescriptorCreateFromJSON :: (serialized: *u8) -> *IRVersionedRootSignatureDescriptor #foreign metalirconverter;

/**
* Deserialize a versioned root signature descriptor from an array of bytes (blob).
* @param blob an array of bytes. This can correspond to a DXIL container, or a raw versioned root signature descriptor.
* @param blobSize number of bytes in the blob.
* @param error optional out parameter containing details about any deserialization errors.
* @return a deserialized versioned root signature descriptor, or NULL in case of an error.
* @note you need to release the returned instance by calling IRVersionedRootSignatureDescriptorRelease.
*/
IRVersionedRootSignatureDescriptorCreateFromBlob :: (blob: *u8, blobSize: u32, error: **IRError) -> *IRVersionedRootSignatureDescriptor #foreign metalirconverter;

/**
* Release any arrays allocated by IRVersionedRootSignatureDescriptorDeserialize.
* @param rootSignatureDescriptor root signature descriptor to release.
*/
IRVersionedRootSignatureDescriptorRelease :: (rootSignatureDescriptor: *IRVersionedRootSignatureDescriptor) -> void #foreign metalirconverter;

/**
* Serialize an input layout descriptor version 1 into a string.
* @param inputLayoutDescriptor descriptor to serialize.
* @return a string representation of the input layout descriptor. You need to release this string by calling IRInputLayoutDescriptor1FreeString.
*/
IRInputLayoutDescriptor1CopyJSONString :: (inputLayoutDescriptor: *IRInputLayoutDescriptor1) -> *u8 #foreign metalirconverter;

/**
* Release a string allocated by IRInputLayoutDescriptor1CopyJSONString.
* @param serialized string to release.
*/
IRInputLayoutDescriptor1ReleaseString :: (serialized: *u8) -> void #foreign metalirconverter;

/**
* Deserialize a string representation of an input layout descriptor version 1 into an IRInputLayoutDescriptor1 structure.
* @param serialized a string representation of an input layout descriptor version 1.
* @return a newly-allocated input layout descriptor version 1 object that you need to release by calling IRInputLayoutDescriptor1Release,
* NULL if an error occurs.
*/
IRInputLayoutDescriptor1CreateFromJSON :: (serialized: *u8) -> *IRInputLayoutDescriptor1 #foreign metalirconverter;

/**
* Release an IRInputDescriptor1 instance allocated by IRInputLayoutDescriptor1CreateFromJSON.
* @param inputLayoutDescriptor input layout descriptor to release.
*/
IRInputLayoutDescriptor1Release :: (inputLayoutDescriptor: *IRInputLayoutDescriptor1) -> void #foreign metalirconverter;

#scope_file

#if OS == .WINDOWS {
    metalirconverter :: #library "lib/metalirconverter";
} else #if OS == .MACOS {
    metalirconverter :: #library "lib/libmetalirconverter";
}
