export ARCHS = arm64 arm64e
export TARGET = iphone:clang:16.5:15.0
export THEOS_PACKAGE_SCHEME ?= rootless
INSTALL_TARGET_PROCESSES = Preferences

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = Hide5G
Hide5G_FILES = Tweak.x
Hide5G_CFLAGS = -fobjc-arc

include $(THEOS_MAKE_PATH)/tweak.mk
