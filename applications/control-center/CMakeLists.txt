cmake_minimum_required(VERSION 3.28)
project(lukos-control-center LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 23)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)
add_compile_options(-Wall -Wextra -Werror)
add_compile_definitions(QT_NO_CAST_FROM_ASCII QT_NO_KEYWORDS)

find_package(Qt6 6.8 REQUIRED COMPONENTS Core DBus Gui Qml Quick QuickControls2 Test)
find_package(KF6I18n REQUIRED)
include(GNUInstallDirs)
qt_standard_project_setup(REQUIRES 6.8)

add_library(readings STATIC src/readings.cpp src/readings.h)
target_link_libraries(readings PUBLIC Qt6::Core)

qt_add_executable(lukos-control-center src/main.cpp)
qt_add_qml_module(lukos-control-center
    URI org.lukos.controlcenter
    SOURCES
        src/gaming.cpp src/gaming.h
        src/nvidia.cpp src/nvidia.h
        src/security.cpp src/security.h
        src/sensors.cpp src/sensors.h
        src/updates.cpp src/updates.h
    QML_FILES
        qml/Main.qml
        qml/Card.qml
        qml/GamingPage.qml
        qml/InfoRow.qml
        qml/Meter.qml
        qml/NavigationItem.qml
        qml/Note.qml
        qml/OverviewPage.qml
        qml/Page.qml
        qml/PerformancePage.qml
        qml/SecurityItem.qml
        qml/SecurityPage.qml
        qml/UpdatesPage.qml
)
target_include_directories(lukos-control-center PRIVATE src)
target_link_libraries(lukos-control-center PRIVATE
    readings Qt6::DBus Qt6::Gui Qt6::Qml Qt6::Quick Qt6::QuickControls2 KF6::I18n KF6::I18nQml)

install(TARGETS lukos-control-center)
install(FILES org.lukos.controlcenter.desktop DESTINATION ${CMAKE_INSTALL_DATADIR}/applications)

enable_testing()
qt_add_executable(test-readings tests/test_readings.cpp)
target_link_libraries(test-readings PRIVATE readings Qt6::Test)
add_test(NAME readings COMMAND test-readings)
