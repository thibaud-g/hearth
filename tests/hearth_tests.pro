QT += core gui quick quickcontrols2 testlib network
CONFIG += c++17 testcase
TARGET = hearth_tests
TEMPLATE = app

INCLUDEPATH += ../src

HEADERS += ../src/backend.h ../src/character.h ../src/config.h ../src/theme.h ../src/translator.h
SOURCES += hearth_tests.cpp ../src/backend.cpp ../src/character.cpp ../src/config.cpp ../src/theme.cpp ../src/translator.cpp
