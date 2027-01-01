TARGET := iphone:clang:16.5:15.0
ARCHS = arm64 arm64e

TWEAK_NAME = TermiusZh
TermiusZh_FILES = Tweak.m
TermiusZh_CFLAGS = -fobjc-arc -Wno-deprecated-declarations

include $(THEOS)/makefiles/common.mk
include $(THEOS_MAKE_PATH)/tweak.mk
