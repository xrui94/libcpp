# cckit vcpkg portfile
# 参考: https://learn.microsoft.com/zh-cn/vcpkg/consume/install-locally-modified-package

vcpkg_check_linkage(ONLY_STATIC_LIBRARY)

# 生成唯一的时间戳来强制重新构建
# string(TIMESTAMP DEV_TS "%Y%m%d@%H:->%M:->@%S")

# 对于本地 overlay 端口，直接使用源代码路径
# 注意：CMAKE_CURRENT_LIST_DIR 指向项目根目录
# set(SOURCE_PATH "${CMAKE_CURRENT_LIST_DIR}/../../../../extern/cckit")

# vcpkg_from_github(
#     OUT_SOURCE_PATH SOURCE_PATH
#     REPO xrui94/cckit
#     REF f9aac5993d2f81c32e6eb0fe2224aeb4992a82d2
#     SHA512 2ab1111d1b6038731b17fba91367c4adb6284d5587a6735c2c40d78ea3ec951382bc0b6f7ecb61aa0978f67936385da9f482f59c8a1de29bc54e56ec91c2a316
#     HEAD_REF main
# )

vcpkg_from_git(
    OUT_SOURCE_PATH SOURCE_PATH
    URL https://github.com/xrui94/cckit
    REF c2188f920d0d765ade8fddedccf2e67975bf8991
    SHA512 0
    HEAD_REF main
)

# 确保源代码目录存在
if(NOT EXISTS "${SOURCE_PATH}/CMakeLists.txt")
    message(FATAL_ERROR "cckit source directory not found: ${SOURCE_PATH}")
endif()

# 配置 + 构建 + 安装
vcpkg_configure_cmake(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        -DCCKIT_BUILD_SHARED=OFF
        -DCCKIT_BUILD_TESTS=OFF
        -DCCKIT_BUILD_EXAMPLES=OFF
        -DCCKIT_BUILD_ALL=ON
        # -DCCKIT_DEV_TS=${DEV_TS}
)

vcpkg_install_cmake()  # 构建 + 安装

vcpkg_fixup_cmake_targets(CONFIG_PATH lib/cmake/cckit) # 修复 cmake config

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")
file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/share")

# 安装许可证（如果存在）
if(EXISTS "${SOURCE_PATH}/LICENSE")
    file(INSTALL "${SOURCE_PATH}/LICENSE"
         DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}"
         RENAME copyright)
endif()
