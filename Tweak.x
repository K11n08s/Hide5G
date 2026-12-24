// Hide5G - Hides the 5G options in Settings for all carriers.
// With Turkish carriers, Settings looks like it did before iOS 16.4.
// Runs only inside com.apple.Preferences. It does not touch CommCenter, carrier
// bundles or any file, and it never writes a cellular setting.

#import <Foundation/Foundation.h>
#import <objc/runtime.h>
#import <dlfcn.h>
#import <substrate.h>
#import <Preferences/PSSpecifier.h>

@interface PSSpecifier (Hide5G)
@property (nonatomic, retain) NSArray *values;
@end

@interface PSUIVoiceAndDataSpecifier : PSSpecifier
@end

static const void *kHiddenKey = &kHiddenKey;     // hidden 5G values
static const void *kFallbackKey = &kFallbackKey; // value shown instead (LTE)

// "5G", "5G On", "5G Auto" -> YES.  "4.5G" / "4,5G" / "LTE" -> NO.
// (Turkish carriers brand LTE as 4.5G, so the two must be told apart.)
static BOOL Mentions5G(id text) {
    if ([text isKindOfClass:[NSAttributedString class]]) text = [text string];
    if (![text isKindOfClass:[NSString class]]) return NO;
    return [text rangeOfString:@"(?<![0-9.,])5G"
                       options:NSRegularExpressionSearch].location != NSNotFound;
}

// Removes footer texts that mention 5G.
static void StripFooters(NSArray *specifiers) {
    if (![specifiers isKindOfClass:[NSArray class]]) return;
    for (PSSpecifier *s in specifiers) {
        if (Mentions5G([s propertyForKey:@"footerText"]))
            [s removePropertyForKey:@"footerText"];
    }
}

// ---- Voice & Data: "5G Auto" / "5G On" rows ----
%group VoiceAndData
%hook PSUIVoiceAndDataSpecifier

- (void)setUpRATSpecifers { // the typo is Apple's
    %orig;
    objc_setAssociatedObject(self, kHiddenKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, kFallbackKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);

    NSArray *values = self.values;
    NSDictionary *titles = self.titleDictionary;
    NSMutableArray *kept = [NSMutableArray array];
    NSMutableArray *hidden = [NSMutableArray array];
    id before = nil, after = nil; // neighbours of the 5G block
    for (id v in values) {
        if (Mentions5G(titles[v])) { [hidden addObject:v]; continue; }
        [kept addObject:v];
        if (!hidden.count) before = v;
        else if (!after) after = v;
    }
    if (!hidden.count || !kept.count) return; // nothing to hide, or the list would end up empty

    NSMutableDictionary *newTitles = [titles mutableCopy];
    [newTitles removeObjectsForKeys:hidden];
    NSMutableDictionary *newShort = [self.shortTitleDictionary mutableCopy];
    [newShort removeObjectsForKeys:hidden];
    self.values = kept;
    self.titleDictionary = newTitles;
    if (newShort) self.shortTitleDictionary = newShort;

    objc_setAssociatedObject(self, kHiddenKey, hidden, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, kFallbackKey, after ?: before, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

// If the phone is actually in a 5G mode, show LTE in the row (display only).
- (id)getRATMode {
    id mode = %orig;
    NSArray *hidden = objc_getAssociatedObject(self, kHiddenKey);
    if (mode && [hidden containsObject:mode])
        return objc_getAssociatedObject(self, kFallbackKey);
    return mode;
}

%end
%end

// ---- "5G Standalone" (SA) and VoNR switches ----
%group Switches
%hook PSUIVoiceAndDataDrillDownSwitchSpecifiersFactory
+ (BOOL)shouldShow5GSASwitchForSubscriptionContext:(id)context RATMode:(int)mode { return NO; }
+ (BOOL)shouldShowVoNRSwitchForSubscriptionContext:(id)context RATMode:(int)mode { return NO; }
%end
%end

// ---- 5G footers on the Voice & Data screen ----
%group DrillDown
%hook PSUIVoiceAndDataDrillDownController
- (id)specifiers {
    id result = %orig;
    StripFooters(result);
    return result;
}
- (void)setRATGroupFooterText {
    %orig;
    // Calling [self specifiers] here could recurse, so read the ivar directly.
    Ivar ivar = class_getInstanceVariable(object_getClass(self), "_specifiers");
    if (ivar) StripFooters(object_getIvar(self, ivar));
}
%end
%end

// ---- "Data Mode > Allow More Data on 5G" ----
// Returning NO makes Settings show the plain "Low Data Mode" switch instead.
%group DataMode
%hook PSUIDataModeSpecifier
- (BOOL)isHighDataModeSupported { return NO; }
%end
%end

static BOOL HasMethods(Class cls, NSArray<NSString *> *names) {
    if (!cls) return NO;
    for (NSString *n in names)
        if (!class_getInstanceMethod(cls, NSSelectorFromString(n))) return NO;
    return YES;
}

%ctor {
    @autoreleasepool {
        // Settings may load this framework lazily; make sure the classes exist.
        dlopen("/System/Library/PrivateFrameworks/SettingsCellularUI.framework/SettingsCellularUI", RTLD_LAZY);

        // If a class or method is missing on this iOS version, its hook is skipped.
        if (HasMethods(objc_getClass("PSUIVoiceAndDataSpecifier"), @[@"setUpRATSpecifers", @"getRATMode"])) {
            %init(VoiceAndData);
        }
        Class factory = objc_getClass("PSUIVoiceAndDataDrillDownSwitchSpecifiersFactory");
        if (factory && HasMethods(object_getClass(factory),
                @[@"shouldShow5GSASwitchForSubscriptionContext:RATMode:",
                  @"shouldShowVoNRSwitchForSubscriptionContext:RATMode:"])) {
            %init(Switches);
        }
        if (HasMethods(objc_getClass("PSUIVoiceAndDataDrillDownController"), @[@"specifiers", @"setRATGroupFooterText"])) {
            %init(DrillDown);
        }
        if (HasMethods(objc_getClass("PSUIDataModeSpecifier"), @[@"isHighDataModeSupported"])) {
            %init(DataMode);
        }
    }
}
