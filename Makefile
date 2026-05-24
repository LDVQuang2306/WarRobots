ARCHS = arm64
DEBUG = 0
FINALPACKAGE = 1
FOR_RELEASE = 1
IGNORE_WARNINGS = 1
TARGET = iphone:clang:latest:14.0

include $(THEOS)/makefiles/common.mk

# Macro để chọn mode: 1 cho tweak, 2 cho framework
BUILD_MODE = 1

# Tên chung cho tweak hoặc framework
COMMON_NAME = ABC

$(COMMON_NAME)_FRAMEWORKS = Metal MetalKit UIKit Foundation Security QuartzCore CoreGraphics CoreText AVFoundation Accelerate GLKit SystemConfiguration GameController IOKit AudioToolbox

$(COMMON_NAME)_CFLAGS = -fobjc-arc -Wall -Wno-deprecated-declarations -Wno-unused-variable -Wno-unused-value -Wno-unused-function -I$(PWD)/libhook -I$(PWD)/core
$(COMMON_NAME)_CCFLAGS = -w -std=gnu++17 -fno-rtti -fno-exceptions -DNDEBUG -Wno-module-import-in-extern-c -fvisibility=hidden -fvisibility-inlines-hidden -fno-unwind-tables -fno-asynchronous-unwind-tables -I$(PWD)/libhook -I$(PWD)/core

$(COMMON_NAME)_FILES = main/main.mm loader/init.mm libhook/Il2cpp.mm libhook/MonoString.cpp libhook/fishhook.c libhook/hook.c libhook/mach_excServer.c private/MemoryWR.mm 

$(COMMON_NAME)_LDFLAGS += -lobjc -lz



# Logic chọn mode
ifeq ($(BUILD_MODE),1)
    TWEAK_NAME = $(COMMON_NAME)
    include $(THEOS_MAKE_PATH)/tweak.mk
else ifeq ($(BUILD_MODE),2)
    FRAMEWORK_NAME = $(COMMON_NAME)
    include $(THEOS_MAKE_PATH)/framework.mk
else
    $(error BUILD_MODE phải là 1 (tweak) hoặc 2 (framework))
endif
