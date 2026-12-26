cmake_minimum_required(VERSION 3.28)
project(lukos-installer LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 23)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)
add_compile_options(-Wall -Wextra -Werror)
add_compile_definitions(QT_NO_CAST_FROM_ASCII QT_NO_KEYWORDS)

find_package(Qt6 6.8 REQUIRED COMPONENTS Core DBus Gui Qml Quick QuickControls2 QuickTest Test)
find_package(KF6I18n REQUIRED)
include(GNUInstallDirs)
qt_standard_project_setup(REQUIRES 6.8)

add_library(names STATIC src/names.cpp src/names.h)
target_include_directories(names PUBLIC src)
target_link_libraries(names PUBLIC Qt6::Core)

# A library, so that the test opens the same window as the application.
qt_add_library(wizard STATIC)
qt_add_qml_module(wizard
    URI org.lukos.installer
    SOURCES
        src/installer.cpp src/installer.h
    QML_FILES
        qml/Main.qml
        qml/AccountPage.qml
        qml/DiskPage.qml
        qml/EncryptionPage.qml
        qml/Field.qml
        qml/FinishedPage.qml
        qml/ProgressPage.qml
        qml/RegionPage.qml
        qml/SummaryPage.qml
        qml/Wizard.qml
)
target_include_directories(wizard PUBLIC src)
target_link_libraries(wizard PUBLIC
    names Qt6::DBus Qt6::Gui Qt6::Qml Qt6::Quick Qt6::QuickControls2 KF6::I18n KF6::I18nQml)

qt_add_executable(lukos-installer src/main.cpp)
target_link_libraries(lukos-installer PRIVATE wizard wizardplugin)

install(TARGETS lukos-installer)
install(FILES org.lukos.installer.desktop DESTINATION ${CMAKE_INSTALL_DATADIR}/applications)

enable_testing()
qt_add_executable(test-names tests/test_names.cpp)
target_link_libraries(test-names PRIVATE names Qt6::Test)
add_test(NAME names COMMAND test-names)

qt_add_executable(test-wizard tests/test_wizard.cpp)
target_link_libraries(test-wizard PRIVATE wizard wizardplugin Qt6::QuickTest)
add_test(NAME wizard COMMAND test-wizard -input ${CMAKE_CURRENT_SOURCE_DIR}/tests)
set_tests_properties(wizard PROPERTIES ENVIRONMENT
    "QT_QPA_PLATFORM=offscreen;QT_QUICK_BACKEND=software;LANG=en_US.UTF-8;LANGUAGE=en")
