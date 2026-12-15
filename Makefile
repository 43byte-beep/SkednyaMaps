export THEOS = /mnt/big_storage/theos
export ARCHS = armv7
export TARGET = iphone:clang:6.1:6.1

include $(THEOS)/makefiles/common.mk

APPLICATION_NAME = SkednyaMaps
SkednyaMaps_FILES = $(wildcard App/*.m)
SkednyaMaps_FRAMEWORKS = UIKit Foundation CoreGraphics CoreLocation OpenGLES QuartzCore AudioToolbox
SkednyaMaps_CFLAGS = -Wno-deprecated-declarations
SkednyaMaps_RESOURCE_DIRS = Resources

include $(THEOS)/makefiles/application.mk
