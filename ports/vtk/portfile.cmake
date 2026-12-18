set(VTK_SHORT_VERSION 9.7)

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO Kitware/VTK
    REF v9.7.2
    SHA512 81f44fb811d76dd1c3871866441e58fda7b02fa572126e92e935f895184fbab6cff8169bd8a9756591bb1a224ebfb143924a110dc81861705093ee7d7426bbeb
    HEAD_REF master
)

vcpkg_check_features(OUT_FEATURE_OPTIONS VTK_FEATURE_OPTIONS
    FEATURES
        opengl  VTK_MODULE_ENABLE_VTK_RenderingOpenGL2
        opengl  VTK_MODULE_ENABLE_VTK_ImagingOpenGL2
        opengl  VTK_MODULE_ENABLE_VTK_RenderingGL2PSOpenGL2
        opengl  VTK_MODULE_ENABLE_VTK_RenderingVolumeOpenGL2
        opengl  VTK_MODULE_ENABLE_VTK_RenderingContextOpenGL2
        opengl  VTK_MODULE_ENABLE_VTK_RenderingLICOpenGL2
        opengl  VTK_MODULE_ENABLE_VTK_RenderingAnnotation
        opengl  VTK_MODULE_ENABLE_VTK_DomainsChemistryOpenGL2
        opengl  VTK_MODULE_ENABLE_VTK_FiltersParallelDIY2
        tbb     VTK_SMP_ENABLE_TBB
)
list(TRANSFORM VTK_FEATURE_OPTIONS REPLACE "=ON" "=YES")
list(TRANSFORM VTK_FEATURE_OPTIONS REPLACE "=OFF" "=DONT_WANT")

set(ADDITIONAL_OPTIONS "")
if("tbb" IN_LIST FEATURES)
    list(APPEND ADDITIONAL_OPTIONS -DVTK_SMP_IMPLEMENTATION_TYPE=TBB)
endif()

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        ${VTK_FEATURE_OPTIONS}
        ${ADDITIONAL_OPTIONS}
        -DBUILD_TESTING=OFF
        -DVTK_BUILD_TESTING=OFF
        -DVTK_BUILD_EXAMPLES=OFF
        -DVTK_BUILD_DOCUMENTATION=OFF
        -DVTK_ENABLE_REMOTE_MODULES=OFF
        # VTK 9.7 会检查所有第三方外部包，vcpkg registry 并未全覆盖；
        # 先改用 VTK 内置子树，避免逐包缺失导致的配置失败。
        -DVTK_USE_EXTERNAL=OFF
        # scn/token 只随 VTK 内置子树提供，vcpkg registry 没有对应 port；
        # 与官方 vtk port 的处理一致，改用内置版本。
        -DVTK_MODULE_USE_EXTERNAL_VTK_scn:BOOL=OFF
        -DVTK_MODULE_USE_EXTERNAL_VTK_token:BOOL=OFF
        # 这些模块依赖 vcpkg 未提供的库，直接关闭。
        -DVTK_MODULE_ENABLE_VTK_CommonArchive=NO
        -DVTK_MODULE_ENABLE_VTK_fides=NO
        -DVTK_MODULE_ENABLE_VTK_xdmf3=NO
        -DVTK_WRAP_PYTHON=OFF
        -DVTK_USE_TK=OFF
        -DVTK_ENABLE_OSPRAY=OFF
        -DVTK_GROUP_ENABLE_StandAlone=YES
        -DVTK_GROUP_ENABLE_Rendering=YES
        -DVTK_GROUP_ENABLE_Views=YES
        -DVTK_VERSIONED_INSTALL=ON
        -DVTK_RELOCATABLE_INSTALL=ON
        -DCMAKE_FIND_PACKAGE_TARGETS_GLOBAL=ON
        -DCMAKE_POLICY_DEFAULT_CMP0174=NEW
        -DCMAKE_POLICY_DEFAULT_CMP0177=NEW
    MAYBE_UNUSED_VARIABLES
        ADDITIONAL_OPTIONS
        VTK_ENABLE_OSPRAY
)

vcpkg_cmake_install()
vcpkg_copy_pdbs()

vcpkg_cmake_config_fixup(CONFIG_PATH lib/cmake/vtk-${VTK_SHORT_VERSION})

# 与官方 port 一致：把随库安装的工具移到 tools/vtk，并清理 Debug 工具。
function(_vtk_remove_debug_tool TOOL_NAME)
    set(filename "${CURRENT_PACKAGES_DIR}/debug/bin/${TOOL_NAME}${VCPKG_TARGET_EXECUTABLE_SUFFIX}")
    if(EXISTS "${filename}")
        file(REMOVE "${filename}")
    endif()
    set(filename "${CURRENT_PACKAGES_DIR}/debug/bin/${TOOL_NAME}d${VCPKG_TARGET_EXECUTABLE_SUFFIX}")
    if(EXISTS "${filename}")
        file(REMOVE "${filename}")
    endif()
    # VTK 生成的 Debug targets 指向 tools/vtk/<tool>d.exe；这些 Debug 工具不单独
    # 安装，改为指向已安装的 Release 工具，避免 find_package(VTK) 校验失败。
    if(NOT VCPKG_BUILD_TYPE OR VCPKG_BUILD_TYPE STREQUAL debug)
        set(_vtk_targets "${CURRENT_PACKAGES_DIR}/share/vtk/VTK-targets-debug.cmake")
        if(EXISTS "${_vtk_targets}")
            file(READ "${_vtk_targets}" _vtk_targets_content)
            string(REPLACE "debug/bin/${TOOL_NAME}" "tools/vtk/${TOOL_NAME}" _vtk_targets_content "${_vtk_targets_content}")
            string(REPLACE "tools/vtk/${TOOL_NAME}d" "tools/vtk/${TOOL_NAME}" _vtk_targets_content "${_vtk_targets_content}")
            file(WRITE "${_vtk_targets}" "${_vtk_targets_content}")
        endif()
    endif()
endfunction()

function(_vtk_move_release_tool TOOL_NAME)
    set(old_filename "${CURRENT_PACKAGES_DIR}/bin/${TOOL_NAME}${VCPKG_TARGET_EXECUTABLE_SUFFIX}")
    if(EXISTS "${old_filename}")
        file(INSTALL "${old_filename}" DESTINATION "${CURRENT_PACKAGES_DIR}/tools/vtk" USE_SOURCE_PERMISSIONS)
        file(REMOVE "${old_filename}")
    endif()
endfunction()

set(VTK_TOOLS
    vtkEncodeString-${VTK_SHORT_VERSION}
    vtkHashSource-${VTK_SHORT_VERSION}
    vtkWrapTclInit-${VTK_SHORT_VERSION}
    vtkWrapTcl-${VTK_SHORT_VERSION}
    vtkWrapPythonInit-${VTK_SHORT_VERSION}
    vtkWrapPython-${VTK_SHORT_VERSION}
    vtkWrapJava-${VTK_SHORT_VERSION}
    vtkWrapJavaScript-${VTK_SHORT_VERSION}
    vtkWrapSerDes-${VTK_SHORT_VERSION}
    vtkWrapHierarchy-${VTK_SHORT_VERSION}
    vtkParseJava-${VTK_SHORT_VERSION}
    vtkParseOGLExt-${VTK_SHORT_VERSION}
    vtkProbeOpenGLVersion-${VTK_SHORT_VERSION}
    vtkTestOpenGLVersion-${VTK_SHORT_VERSION}
    vtkpython
    pvtkpython
)
foreach(TOOL_NAME IN LISTS VTK_TOOLS)
    _vtk_remove_debug_tool("${TOOL_NAME}")
    _vtk_move_release_tool("${TOOL_NAME}")
endforeach()

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")
file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/share")

vcpkg_copy_tool_dependencies("${CURRENT_PACKAGES_DIR}/tools/vtk")

# 可搬迁安装的前缀修正。
set(filenames_fix_prefix vtk-prefix VTK-vtk-module-properties vtk-python)
foreach(name IN LISTS filenames_fix_prefix)
    if(EXISTS "${CURRENT_PACKAGES_DIR}/share/vtk/${name}.cmake")
        file(READ "${CURRENT_PACKAGES_DIR}/share/vtk/${name}.cmake" _contents)
        string(REPLACE
[[set(_vtk_module_import_prefix "${CMAKE_CURRENT_LIST_DIR}")
get_filename_component(_vtk_module_import_prefix "${_vtk_module_import_prefix}" DIRECTORY)]]
[[set(_vtk_module_import_prefix "${CMAKE_CURRENT_LIST_DIR}")]] _contents "${_contents}")
        file(WRITE "${CURRENT_PACKAGES_DIR}/share/vtk/${name}.cmake" "${_contents}")
    endif()
endforeach()

if(EXISTS "${CURRENT_PACKAGES_DIR}/share/vtk/VTK-vtk-module-properties.cmake")
    file(READ "${CURRENT_PACKAGES_DIR}/share/vtk/VTK-vtk-module-properties.cmake" _contents)
    string(REPLACE "/lib/vtk-9.3/hierarchy" "/lib/vtk-9.7/hierarchy" _contents "${_contents}")
    file(WRITE "${CURRENT_PACKAGES_DIR}/share/vtk/VTK-vtk-module-properties.cmake" "${_contents}")
endif()

file(REMOVE "${CURRENT_PACKAGES_DIR}/share/${PORT}/FindEXPAT.cmake")

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/Copyright.txt" COMMENT [[
This file presents the top-level Copyright.txt.
Additional licenses and notes are located in the licenses directory.
]])
