QT += core gui qml quick quickcontrols2 network

CONFIG += c++17 release
TARGET = hearth
TEMPLATE = app

HEADERS += \
    src/backend.h \
    src/character.h \
    src/config.h \
    src/theme.h \
    src/translator.h

SOURCES += \
    src/main.cpp \
    src/backend.cpp \
    src/character.cpp \
    src/config.cpp \
    src/theme.cpp \
    src/translator.cpp

RESOURCES += src/resources.qrc
