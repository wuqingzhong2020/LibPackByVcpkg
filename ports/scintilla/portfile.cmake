vcpkg_check_linkage(ONLY_DYNAMIC_LIBRARY)
vcpkg_download_distfile(ARCHIVE URLS "https://www.scintilla.org/scintilla569.zip" FILENAME "scintilla569.zip"
    SHA512 f88d50f6a4381f0fcb035342822e91bc165c31bf325432a35aec6d5f684ebe439b529382de0164231c911e384b542bf2f1e1de69d99943b0ae27c5fef205255f)
# Keep the upstream Qt control, using its UTF-8 paths without Qt5Compat codecs.
vcpkg_extract_source_archive(SOURCE_PATH ARCHIVE "${ARCHIVE}" PATCHES utf8-only.patch)
file(COPY "${CMAKE_CURRENT_LIST_DIR}/CMakeLists.txt" "${CMAKE_CURRENT_LIST_DIR}/ScintillaConfig.cmake.in" DESTINATION "${SOURCE_PATH}")
vcpkg_cmake_configure(SOURCE_PATH "${SOURCE_PATH}")
vcpkg_cmake_install()
vcpkg_cmake_config_fixup(PACKAGE_NAME Scintilla CONFIG_PATH lib/cmake/Scintilla)
vcpkg_copy_pdbs()
file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include" "${CURRENT_PACKAGES_DIR}/debug/share")
vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/License.txt")
