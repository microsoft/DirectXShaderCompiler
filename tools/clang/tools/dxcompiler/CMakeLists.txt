# Copyright (C) Microsoft Corporation. All rights reserved.
# This file is distributed under the University of Illinois Open Source License.
# See LICENSE.TXT for details.

add_hlsl_hctgen(DxcDisassembler OUTPUT DxcDisassembler.inc BUILD_DIR)

set(LLVM_LINK_COMPONENTS
  ${LLVM_TARGETS_TO_BUILD}
  analysis
  asmparser
#  asmprinter # no support for LLVM codegen
  bitreader
  bitwriter
#  codegen # no support for LLVM codegen
  core
#  debuginfodwarf # no support for DWARF files (IR debug info is OK)
#  debuginfopdb # no support for PDB files
  dxcsupport
  dxil
  dxilcontainer
  dxilpixpasses # for DxcOptimizerPass
  dxilrootsignature
  dxcbindingtable
  hlsl
  instcombine
  ipa
  ipo
  irreader
#  libdriver
#  lineeditor
  linker
#  lto
#  mirparser # no support for LLVM codegen
  mssupport
#  object # no support for object files (coff, elf)
  option
#  passes
  profiledata
  scalaropts
#  selectiondag # no support for LLVM codegen
  support
  target
  transformutils
  vectorize
  dxilcompression
  passprinters
  )

if (WIN32)
set(SOURCES
  dxcapi.cpp
  dxcassembler.cpp
  dxclibrary.cpp
  dxcompilerobj.cpp
  dxcvalidator.cpp
  DXCompiler.cpp
  DXCompiler.rc
  DXCompiler.def
  dxcfilesystem.cpp
  dxcutil.cpp
  dxcdisassembler.cpp
  dxcpdbutils.cpp
  dxclinker.cpp
  dxcshadersourceinfo.cpp
)
else ()
set(SOURCES
  dxcapi.cpp
  dxcassembler.cpp
  dxclibrary.cpp
  dxcompilerobj.cpp
  DXCompiler.cpp
  dxcfilesystem.cpp
  dxcutil.cpp
  dxcdisassembler.cpp
  dxcpdbutils.cpp
  dxcvalidator.cpp
  dxclinker.cpp
  dxcshadersourceinfo.cpp
)
set (HLSL_IGNORE_SOURCES
  dxcdia.cpp
)
endif(WIN32)

set(LIBRARIES
  clangIndex
#  clangARCMigrate
  clangRewrite
  clangCodeGen
  clangRewriteFrontend
  clangFrontend
  clangDriver
#  clangSerialization
  clangSema
  clangEdit
  clangAST
  clangCodeGen
  clangLex
  clangTooling
  clangBasic
  libclang
  dxcvalidator
  )

if(WIN32)
  set(LIBRARIES
    ${LIBRARIES} 
    LLVMDxilDia)
endif(WIN32)

set(GENERATED_HEADERS
  ClangAttrClasses
  ClangAttrList
  ClangAttrParsedAttrList
  ClangCommentNodes
  ClangDiagnosticCommon
  ClangDiagnosticFrontend
  ClangDeclNodes
  ClangStmtNodes
  )

if (MSVC)
  find_package(DiaSDK REQUIRED) # Used for constants and declarations.
endif (MSVC)

add_clang_library(dxcompiler SHARED ${SOURCES})
add_dependencies(dxcompiler TablegenHLSLOptions) 
if (MSVC)
  # No DxcEtw on non-Windows platforms.
  add_dependencies(dxcompiler DxcEtw)
endif()
target_link_libraries(dxcompiler PRIVATE ${LIBRARIES})
if (ENABLE_SPIRV_CODEGEN)
  target_link_libraries(dxcompiler PRIVATE clangSPIRV)
endif (ENABLE_SPIRV_CODEGEN)
if (ENABLE_METAL_CODEGEN)
  target_link_libraries(dxcompiler PRIVATE ${MetalIRConverter_LIB})
  target_include_directories(dxcompiler PRIVATE ${MetalIRConverter_INCLUDE_DIR})

  get_filename_component(MetalIRConverter_LIB_DIR ${MetalIRConverter_LIB} DIRECTORY CACHE)
  set_property(TARGET dxcompiler APPEND_STRING
               PROPERTY LINK_FLAGS " -Wl,-rpath,${MetalIRConverter_LIB_DIR}")
endif (ENABLE_METAL_CODEGEN)
include_directories(AFTER ${LLVM_INCLUDE_DIR}/dxc/Tracing ${DIASDK_INCLUDE_DIRS} ${HLSL_VERSION_LOCATION})
include_directories(${LLVM_SOURCE_DIR}/tools/clang/tools/dxcvalidator)

# Optional static library. It is built from the same sources, minus the DLL
# resource and export files. DXC_STATIC_LIB replaces DllMain/the ELF
# constructor with one-time initialization on the first DxcCreateInstance call,
# and leaves the global allocator alone.
if (DXC_BUILD_STATIC_LIB)
  set(STATIC_SOURCES ${SOURCES})
  list(REMOVE_ITEM STATIC_SOURCES DXCompiler.rc DXCompiler.def)
  add_clang_library(dxcompiler_static STATIC ${STATIC_SOURCES})
  add_dependencies(dxcompiler_static TablegenHLSLOptions)
  if (MSVC)
    add_dependencies(dxcompiler_static DxcEtw)
  endif()
  target_compile_definitions(dxcompiler_static PRIVATE DXC_STATIC_LIB)
  target_link_libraries(dxcompiler_static PRIVATE ${LIBRARIES})
  if (ENABLE_SPIRV_CODEGEN)
    target_link_libraries(dxcompiler_static PRIVATE clangSPIRV)
  endif (ENABLE_SPIRV_CODEGEN)
  if (ENABLE_METAL_CODEGEN)
    target_link_libraries(dxcompiler_static PRIVATE ${MetalIRConverter_LIB})
    target_include_directories(dxcompiler_static PRIVATE ${MetalIRConverter_INCLUDE_DIR})
  endif (ENABLE_METAL_CODEGEN)
endif (DXC_BUILD_STATIC_LIB)

set_target_properties(dxcompiler
  PROPERTIES
  OUTPUT_NAME "dxcompiler"
  VERSION ${LIBCLANG_LIBRARY_VERSION}
  DEFINE_SYMBOL _CINDEX_LIB_)

if (WIN32)
  set(install_dest RUNTIME DESTINATION bin)
else()
  set(install_dest LIBRARY DESTINATION lib${LLVM_LIBDIR_SUFFIX})
endif()

install(TARGETS dxcompiler
  ${install_dest}
  COMPONENT dxcompiler)

if (NOT WIN32)
  target_include_directories(dxcompiler INTERFACE
    $<BUILD_INTERFACE:${LLVM_MAIN_INCLUDE_DIR}>
    $<BUILD_INTERFACE:${LLVM_MAIN_INCLUDE_DIR}/dxc>
    $<BUILD_INTERFACE:${LLVM_INCLUDE_DIR}>
    $<BUILD_INTERFACE:${LLVM_INCLUDE_DIR}/dxc>
    $<BUILD_INTERFACE:${DIRECTX_HEADER_INCLUDE_DIR}>
    $<BUILD_INTERFACE:${DIRECTX_HEADER_INCLUDE_DIR}/wsl/stubs>)
endif()

add_custom_target(install-dxcompiler
  DEPENDS dxcompiler
  COMMAND "${CMAKE_COMMAND}"
          -DCMAKE_INSTALL_COMPONENT=dxcompiler
          -P "${CMAKE_BINARY_DIR}/cmake_install.cmake")
