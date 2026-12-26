cmake_minimum_required(VERSION 3.28)
project(lukos-store LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 23)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)
add_compile_options(-Wall -Wextra -Werror)
add_compile_definitions(QT_NO_CAST_FROM_ASCII QT_NO_KEYWORDS)

find_package(Qt6 6.8 REQUIRED COMPONENTS Core Gui Qml Quick QuickControls2 Test)
find_package(KF6I18n REQUIRED)
find_package(AppStreamQt 1.0 REQUIRED)
find_package(PkgConfig REQUIRED)
pkg_check_modules(FLATPAK REQUIRED IMPORTED_TARGET flatpak>=1.14)
include(GNUInstallDirs)
qt_standard_project_setup(REQUIRES 6.8)

add_library(permissions STATIC src/permissions.cpp src/permissions.h)
target_link_libraries(permissions PUBLIC Qt6::Core PRIVATE PkgConfig::FLATPAK)

qt_add_executable(lukos-store src/main.cpp)
qt_add_qml_module(lukos-store
    URI org.lukos.store
    SOURCES
        src/catalogue.cpp src/catalogue.h
        src/developer.cpp src/developer.h
        src/flathub.cpp src/flathub.h
        src/store.cpp src/store.h
    QML_FILES
        qml/Main.qml
        qml/AppActions.qml
        qml/AppCard.qml
        qml/AppGrid.qml
        qml/AppIcon.qml
        qml/AppPage.qml
        qml/DeveloperPage.qml
        qml/DiscoverPage.qml
        qml/InstalledPage.qml
        qml/ListPage.qml
        qml/ToolActions.qml
)
target_include_directories(lukos-store PRIVATE src)
target_link_libraries(lukos-store PRIVATE
    permissions AppStreamQt PkgConfig::FLATPAK
    Qt6::Gui Qt6::Qml Qt6::Quick Qt6::QuickControls2 KF6::I18n KF6::I18nQml)

install(TARGETS lukos-store)
install(PROGRAMS developer/lukos-developer DESTINATION ${CMAKE_INSTALL_LIBEXECDIR})
install(DIRECTORY developer/python DESTINATION ${CMAKE_INSTALL_DATADIR}/lukos/examples)
install(FILES org.lukos.store.desktop DESTINATION ${CMAKE_INSTALL_DATADIR}/applications)

enable_testing()
qt_add_executable(test-permissions tests/test_permissions.cpp)
target_link_libraries(test-permissions PRIVATE permissions Qt6::Test)
add_test(NAME permissions COMMAND test-permissions)
