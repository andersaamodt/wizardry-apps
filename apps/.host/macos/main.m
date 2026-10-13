#include "../shared/app-action.h"
#include "../shared/monitor-worker.h"
// Wizardry Desktop Host - macOS native WebView wrapper
// Minimal Objective-C implementation using Cocoa + WebKit
// Build: clang -O2 -fobjc-arc -fmodules main.m -o wizardry-host -framework Cocoa -framework WebKit -framework Carbon

@import Cocoa;
@import WebKit;
@import Carbon;
@import QuartzCore;
#include <math.h>

@interface WizardryDragStripView : NSView
@end

@implementation WizardryDragStripView
- (BOOL)mouseDownCanMoveWindow {
    return YES;
}

- (void)mouseDown:(NSEvent *)event {
    NSWindow *window = [self window];
    if (window) {
        [window performWindowDragWithEvent:event];
        return;
    }
    [super mouseDown:event];
}
@end

static CGPathRef WizardryCreateAppleSquirclePath(CGRect rect, NSUInteger steps) {
    if (steps < 16) {
        steps = 16;
    }
    const CGFloat appleSuperellipseExponent = 5.0;
    const CGFloat appleRadiusFactor = (1872.0 / 2048.0);
    CGMutablePathRef path = CGPathCreateMutable();
    CGFloat halfWidth = CGRectGetWidth(rect) * 0.5 * appleRadiusFactor;
    CGFloat halfHeight = CGRectGetHeight(rect) * 0.5 * appleRadiusFactor;
    CGFloat centerX = CGRectGetMidX(rect);
    CGFloat centerY = CGRectGetMidY(rect);
    for (NSUInteger index = 0; index < steps; index += 1) {
        double theta = (-M_PI_2) + ((double)index / (double)steps) * (M_PI * 2.0);
        double unitX = cos(theta);
        double unitY = sin(theta);
        CGFloat pointX = centerX + halfWidth * copysign(pow(fabs(unitX), 2.0 / appleSuperellipseExponent), unitX);
        CGFloat pointY = centerY + halfHeight * copysign(pow(fabs(unitY), 2.0 / appleSuperellipseExponent), unitY);
        if (index == 0) {
            CGPathMoveToPoint(path, NULL, pointX, pointY);
        } else {
            CGPathAddLineToPoint(path, NULL, pointX, pointY);
        }
    }
    CGPathCloseSubpath(path);
    return path;
}

@interface WizardrySquircleImageView : NSImageView
@end

@implementation WizardrySquircleImageView
- (void)layout {
    [super layout];
    if (!self.layer) {
        return;
    }
    CGRect bounds = self.bounds;
    if (CGRectGetWidth(bounds) <= 0.0 || CGRectGetHeight(bounds) <= 0.0) {
        return;
    }
    CAShapeLayer *maskLayer = (CAShapeLayer *)self.layer.mask;
    if (![maskLayer isKindOfClass:[CAShapeLayer class]]) {
        maskLayer = [CAShapeLayer layer];
        self.layer.mask = maskLayer;
    }
    maskLayer.frame = bounds;
    CGPathRef path = WizardryCreateAppleSquirclePath(bounds, 256);
    maskLayer.path = path;
    CGPathRelease(path);
}
@end

@class AppDelegate;

@interface WizardryForgeWebView : WKWebView <NSDraggingDestination>
@property (weak) AppDelegate *appDelegate;
@property (assign) BOOL nativeFileDragActive;
@property (copy) NSString *nativeFileDragTarget;
@end

@interface WizardrySimulatedDraggingInfo : NSObject
@property (strong) NSPasteboard *pasteboard;
@property (assign) NSPoint windowPoint;
@end

@interface AppDelegate : NSObject <NSApplicationDelegate, WKScriptMessageHandler, NSWindowDelegate, WKUIDelegate>
@property (strong) NSWindow *window;
@property (strong) WKWebView *webView;
@property (strong) NSMutableArray<NSWindow *> *auxWindows;
@property (strong) NSView *hostRootView;
@property (strong) NSString *appPath;
@property (strong) NSString *appSlug;
@property (strong) NSImage *appIconImage;
@property (strong) NSView *nativeBootSplashView;
@property (strong) NSColor *prioritiesBootBgColor;
@property (strong) NSColor *prioritiesBootTextColor;
@property (assign) BOOL enableNativeViewMenu;
@property (assign) BOOL enableNativeBootSplash;
@property (assign) BOOL enableForgeAppMenu;
@property (assign) BOOL prefersWideDragStrip;
@property (assign) BOOL enableHeaderDragHoles;
@property (assign) BOOL prefersLeftOnlyHeaderDragArea;
@property (assign) CGFloat bootSplashLogoSize;
@property (strong) NSView *prioritiesTopDragStrip;
@property (strong) NSView *prioritiesLeftHeaderDragStrip;
@property (strong) NSView *prioritiesRightHeaderDragStrip;
@property (assign) CGFloat prioritiesTitleHoleLeftWidth;
@property (assign) CGFloat prioritiesTitleHoleRightWidth;
@property (assign) CGFloat prioritiesRightControlsReservedWidth;
@property (assign) CGFloat forgeWorkspaceDropZoneLeft;
@property (assign) CGFloat forgeWorkspaceDropZoneTop;
@property (assign) CGFloat forgeWorkspaceDropZoneRight;
@property (assign) CGFloat forgeWorkspaceDropZoneBottom;
@property (assign) BOOL forgeWorkspaceDropZoneActive;
@property (assign) CGFloat forgeIconDropZoneLeft;
@property (assign) CGFloat forgeIconDropZoneTop;
@property (assign) CGFloat forgeIconDropZoneRight;
@property (assign) CGFloat forgeIconDropZoneBottom;
@property (assign) BOOL forgeIconDropZoneActive;
@property (strong) NSString *forgeIconDropRootHint;
@property (strong) NSString *forgeIconDropItemKey;
@property (strong) NSString *forgeIconDropTargetKind;
@property (strong) NSString *forgeIconDropTargetValue;
@property (strong) NSString *forgeIconDropShapeMode;
@property (assign) BOOL forgeIconDropBusy;
@property (assign) EventHotKeyRef favoriteTrackHotKeyRef;
@property (assign) EventHandlerRef favoriteTrackHotKeyHandlerRef;
@property (assign) BOOL keepRunningInBackground;
@property (assign) BOOL showStatusItem;
@property (assign) BOOL hostHiddenStartMode;
@property (assign) BOOL explicitQuitRequested;
@property (assign) BOOL systemTerminationRequested;
@property (strong) NSStatusItem *statusItem;
@property (assign) NSInteger statusItemRepairAttempts;
@property (strong) NSDictionary<NSString *, NSString *> *stonrStatusSnapshot;
@property (strong) NSDictionary<NSString *, id> *artificerStatusSnapshot;
@property (strong) NSDictionary<NSString *, id> *matchbookStatusSnapshot;
@property (assign) BOOL stonrStatusCommandInFlight;
@property (strong) NSString *stonrStatusCommandLabel;
- (BOOL)hostStartHiddenModeEnabled;
- (NSString *)hostTestQueryString;
- (BOOL)hostArgumentsRequestStartHidden:(NSArray<NSString *> *)args;
- (void)emitGlobalFavoriteTrackHotkey;
- (NSDictionary<NSString *, NSString *> *)resolvedCommandEnvironment;
- (NSString *)normalizedCommandPath;
- (NSString *)resolvedWizardryAppsRoot;
- (NSString *)resolvedSharedThemeFileForTheme:(NSString *)themeName;
- (void)loadSerenityBootPalette;
- (void)addResolvedDraggedPathCandidate:(NSString *)candidate
                                toPaths:(NSMutableArray<NSString *> *)paths
                                   seen:(NSMutableSet<NSString *> *)seen;
- (void)addResolvedDraggedPathsFromRawString:(NSString *)rawValue
                                     toPaths:(NSMutableArray<NSString *> *)paths
                                        seen:(NSMutableSet<NSString *> *)seen;
- (NSArray<NSString *> *)filePathsFromDraggingInfo:(id<NSDraggingInfo>)draggingInfo;
- (BOOL)draggingInfoContainsImagePayload:(id<NSDraggingInfo>)draggingInfo;
- (NSString *)stagedImagePathFromDraggingInfo:(id<NSDraggingInfo>)draggingInfo;
- (NSString *)forgeDropTargetAtDomX:(CGFloat)domX domY:(CGFloat)domY paths:(NSArray<NSString *> *)paths hasImagePayload:(BOOL)hasImagePayload;
- (void)dispatchForgeFileDragPhase:(NSString *)phase target:(NSString *)target domX:(CGFloat)domX domY:(CGFloat)domY paths:(NSArray<NSString *> *)paths hasImagePayload:(BOOL)hasImagePayload nativeHandled:(BOOL)nativeHandled;
- (void)dispatchForgeHostCallbackNamed:(NSString *)functionName payload:(NSDictionary *)payload toWebView:(WKWebView *)targetWebView;
- (BOOL)dispatchSimulatedFileDropPhase:(NSString *)phase domX:(CGFloat)domX domY:(CGFloat)domY paths:(NSArray<NSString *> *)paths errorMessage:(NSString **)errorMessage;
- (NSArray<NSString *> *)forgeIconDropCommandArgumentsForPath:(NSString *)imagePath;
- (void)runForgeIconDropForPath:(NSString *)imagePath fromWebView:(WKWebView *)sourceWebView;
- (WKWebView *)createAuxWindowWithConfiguration:(WKWebViewConfiguration *)configuration
                                         request:(NSURLRequest *)request
                                     windowTitle:(NSString *)windowTitle
                                          width:(CGFloat)width
                                         height:(CGFloat)height;
- (void)applyBackgroundModeEnabled:(BOOL)enabled showStatusItem:(BOOL)showStatusItem;
- (void)updateStatusItemVisibility;
- (NSImage *)renderedStatusItemImageForRelayState:(NSString *)relayState busy:(BOOL)busy;
- (NSImage *)artificerStatusItemBaseImageForSide:(CGFloat)side alpha:(CGFloat)alpha;
- (NSString *)writePNGPreviewForImage:(NSImage *)image prefix:(NSString *)prefix preferredPath:(NSString *)preferredPath;
- (BOOL)isStatusItemRendered;
- (BOOL)handleDuplicateLaunchByActivatingExistingInstance;
- (void)handleDistributedShowWindowRequest:(NSNotification *)notification;
- (void)syncStonrActivationPolicy;
- (BOOL)syncBellheimBackgroundModeFromConfig;
- (BOOL)syncHeadquartersBackgroundModeFromConfig;
- (void)showMainWindow;
- (void)safelyShowMainWindowActivatingApp:(BOOL)activateApp orderRegardless:(BOOL)orderRegardless;
- (void)openMainWindowFromStatusItem:(id)sender;
- (void)toggleMainWindowFromStatusItem:(id)sender;
- (void)quitFromAppMenu:(id)sender;
- (void)quitFromStatusItem:(id)sender;
- (void)handleWorkspaceWillPowerOff:(NSNotification *)notification;
- (BOOL)isSystemTerminationRequest;
- (BOOL)isStonrApp;
- (BOOL)isArtificerApp;
- (BOOL)isOpenCodeDesktopApp;
- (BOOL)isMatchbookApp;
- (BOOL)isBellheimApp;
- (BOOL)isHeadquartersApp;
- (NSString *)stonrBackendScriptPath;
- (NSString *)matchbookPrefsPath;
- (NSDictionary<NSString *, NSString *> *)dictionaryFromKeyValueBlob:(NSString *)blob;
- (void)nativeOpenCodePreferences:(id)sender;
- (int)runCommandWithLaunchPath:(NSString *)launchPath
                       arguments:(NSArray<NSString *> *)arguments
                          stdout:(NSString **)stdout
                          stderr:(NSString **)stderr;
- (NSDictionary<NSString *, NSString *> *)stonrRelayStatusSnapshot;
- (void)runStonrBackendCommandAsync:(NSString *)command actionLabel:(NSString *)actionLabel;
- (void)dispatchStonrMenuAction:(NSString *)actionName;
- (void)dispatchArtificerMenuAction:(NSString *)actionName payload:(NSDictionary *)payload;
- (void)dispatchMatchbookMenuAction:(NSString *)actionName;
- (void)nativeStonrToggleRelayFromStatusItem:(id)sender;
- (void)nativeStonrOpenStoreRootFromStatusItem:(id)sender;
- (void)nativeStonrOpenLogFromStatusItem:(id)sender;
- (void)nativeArtificerPauseResumeFromStatusItem:(id)sender;
- (void)nativeArtificerTerminateFromStatusItem:(id)sender;
- (void)nativeArtificerOpenRecentTasksFromStatusItem:(id)sender;
- (void)nativeArtificerOpenTaskFromStatusItem:(id)sender;
- (void)nativeArtificerOpenLogFromStatusItem:(id)sender;
- (void)nativeMatchbookToggleMatchingFromStatusItem:(id)sender;
- (void)nativeMatchbookPauseResumeFromStatusItem:(id)sender;
- (void)nativeMatchbookOpenLogFromStatusItem:(id)sender;
@end

static NSString *const WizardryHostShowWindowNotification = @"com.wizardry.host.show-window";
static NSString *const WizardryHostShowWindowSlugKey = @"slug";

static BOOL wizardryPrefBoolFromEnvFile(NSString *filePath, NSString *key, BOOL *found) {
    if (found) {
        *found = NO;
    }
    if (!filePath.length || !key.length) {
        return NO;
    }
    NSString *content = [NSString stringWithContentsOfFile:filePath encoding:NSUTF8StringEncoding error:nil];
    if (!content.length) {
        return NO;
    }
    NSString *prefix = [key stringByAppendingString:@"="];
    NSArray<NSString *> *lines = [content componentsSeparatedByCharactersInSet:[NSCharacterSet newlineCharacterSet]];
    for (NSString *line in lines) {
        if (![line hasPrefix:prefix]) {
            continue;
        }
        NSString *rawValue = [[line substringFromIndex:[prefix length]] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        NSString *normalized = [rawValue lowercaseString];
        if (found) {
            *found = YES;
        }
        return [@[@"1", @"true", @"yes", @"on"] containsObject:normalized];
    }
    return NO;
}

static NSString *wizardryMatchbookPrefsPath(void) {
    NSString *home = NSHomeDirectory();
    NSString *storageRoot = [home stringByAppendingPathComponent:@".matchbook"];
    NSString *pointerPath = [storageRoot stringByAppendingPathComponent:@"settings.conf"];
    NSString *pointerContent = [NSString stringWithContentsOfFile:pointerPath encoding:NSUTF8StringEncoding error:nil];
    if (pointerContent.length) {
        NSArray<NSString *> *lines = [pointerContent componentsSeparatedByCharactersInSet:[NSCharacterSet newlineCharacterSet]];
        for (NSString *line in lines) {
            if (![line hasPrefix:@"storageRoot="]) {
                continue;
            }
            NSString *candidate = [[line substringFromIndex:[@"storageRoot=" length]] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
            if (candidate.length) {
                storageRoot = [candidate stringByExpandingTildeInPath];
                break;
            }
        }
    }
    return [storageRoot stringByAppendingPathComponent:@"ui-prefs.conf"];
}

static BOOL wizardryTruthyObject(id value) {
    if (!value || value == [NSNull null]) {
        return NO;
    }
    if ([value isKindOfClass:[NSNumber class]]) {
        return [(NSNumber *)value boolValue];
    }
    NSString *normalized = [[[NSString stringWithFormat:@"%@", value] lowercaseString] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    return [@[@"1", @"true", @"yes", @"on", @"enabled"] containsObject:normalized];
}

static OSStatus WizardryHandleGlobalHotKey(EventHandlerCallRef nextHandler, EventRef event, void *userData) {
    (void)nextHandler;
    if (!userData) return noErr;
    AppDelegate *delegate = (__bridge AppDelegate *)userData;
    EventHotKeyID hotKeyID;
    OSStatus status = GetEventParameter(event,
                                        kEventParamDirectObject,
                                        typeEventHotKeyID,
                                        NULL,
                                        sizeof(hotKeyID),
                                        NULL,
                                        &hotKeyID);
    if (status != noErr) return status;
    if (hotKeyID.signature == 'WSHK' && hotKeyID.id == 1) {
        [delegate emitGlobalFavoriteTrackHotkey];
    }
    return noErr;
}

@implementation WizardryForgeWebView

- (NSDragOperation)draggingEntered:(id<NSDraggingInfo>)sender {
    NSArray<NSString *> *paths = [self.appDelegate filePathsFromDraggingInfo:sender];
    BOOL hasImagePayload = [self.appDelegate draggingInfoContainsImagePayload:sender];
    NSPoint localPoint = [self convertPoint:[sender draggingLocation] fromView:nil];
    CGFloat domX = localPoint.x;
    CGFloat domY = self.bounds.size.height - localPoint.y;
    NSString *target = [self.appDelegate forgeDropTargetAtDomX:domX domY:domY paths:paths hasImagePayload:hasImagePayload];
    if (target.length) {
        self.nativeFileDragActive = YES;
        self.nativeFileDragTarget = target;
        [self.appDelegate dispatchForgeFileDragPhase:@"enter" target:target domX:domX domY:domY paths:paths hasImagePayload:hasImagePayload nativeHandled:NO];
        return NSDragOperationCopy;
    }
    return [super draggingEntered:sender];
}

- (NSDragOperation)draggingUpdated:(id<NSDraggingInfo>)sender {
    NSArray<NSString *> *paths = [self.appDelegate filePathsFromDraggingInfo:sender];
    BOOL hasImagePayload = [self.appDelegate draggingInfoContainsImagePayload:sender];
    NSPoint localPoint = [self convertPoint:[sender draggingLocation] fromView:nil];
    CGFloat domX = localPoint.x;
    CGFloat domY = self.bounds.size.height - localPoint.y;
    NSString *target = [self.appDelegate forgeDropTargetAtDomX:domX domY:domY paths:paths hasImagePayload:hasImagePayload];
    if (target.length) {
        NSString *phase = self.nativeFileDragActive ? @"update" : @"enter";
        self.nativeFileDragActive = YES;
        self.nativeFileDragTarget = target;
        [self.appDelegate dispatchForgeFileDragPhase:phase target:target domX:domX domY:domY paths:paths hasImagePayload:hasImagePayload nativeHandled:NO];
        return NSDragOperationCopy;
    }
    if (self.nativeFileDragActive) {
        self.nativeFileDragActive = NO;
        [self.appDelegate dispatchForgeFileDragPhase:@"leave" target:(self.nativeFileDragTarget ?: @"") domX:domX domY:domY paths:@[] hasImagePayload:NO nativeHandled:NO];
        self.nativeFileDragTarget = nil;
    }
    return [super draggingUpdated:sender];
}

- (void)draggingExited:(id<NSDraggingInfo>)sender {
    if (self.nativeFileDragActive) {
        NSPoint localPoint = [self convertPoint:[sender draggingLocation] fromView:nil];
        CGFloat domX = localPoint.x;
        CGFloat domY = self.bounds.size.height - localPoint.y;
        self.nativeFileDragActive = NO;
        [self.appDelegate dispatchForgeFileDragPhase:@"leave" target:(self.nativeFileDragTarget ?: @"") domX:domX domY:domY paths:@[] hasImagePayload:NO nativeHandled:NO];
        self.nativeFileDragTarget = nil;
    }
    [super draggingExited:sender];
}

- (BOOL)performDragOperation:(id<NSDraggingInfo>)sender {
    NSArray<NSString *> *paths = [self.appDelegate filePathsFromDraggingInfo:sender];
    BOOL hasImagePayload = [self.appDelegate draggingInfoContainsImagePayload:sender];
    NSPoint localPoint = [self convertPoint:[sender draggingLocation] fromView:nil];
    CGFloat domX = localPoint.x;
    CGFloat domY = self.bounds.size.height - localPoint.y;
    NSString *target = [self.appDelegate forgeDropTargetAtDomX:domX domY:domY paths:paths hasImagePayload:hasImagePayload];
    if (target.length) {
        BOOL usedStagedImagePath = NO;
        NSArray<NSString *> *dispatchPaths = paths;
        if ([target isEqualToString:@"icon"] && !paths.count && hasImagePayload) {
            NSString *stagedImagePath = [self.appDelegate stagedImagePathFromDraggingInfo:sender];
            if (stagedImagePath.length) {
                paths = @[stagedImagePath];
                usedStagedImagePath = YES;
            }
        }
        self.nativeFileDragActive = NO;
        [self.appDelegate dispatchForgeFileDragPhase:@"drop" target:target domX:domX domY:domY paths:dispatchPaths hasImagePayload:hasImagePayload nativeHandled:([target isEqualToString:@"icon"] && !usedStagedImagePath)];
        self.nativeFileDragTarget = nil;
        if ([target isEqualToString:@"icon"] && !usedStagedImagePath) {
            NSString *imagePath = @"";
            for (NSString *path in paths) {
                BOOL isDirectory = NO;
                if ([[NSFileManager defaultManager] fileExistsAtPath:path isDirectory:&isDirectory] && !isDirectory) {
                    imagePath = path;
                    break;
                }
            }
            [self.appDelegate runForgeIconDropForPath:imagePath fromWebView:self];
        }
        return YES;
    }
    if (self.nativeFileDragActive) {
        self.nativeFileDragActive = NO;
        [self.appDelegate dispatchForgeFileDragPhase:@"leave" target:(self.nativeFileDragTarget ?: @"") domX:domX domY:domY paths:@[] hasImagePayload:NO nativeHandled:NO];
        self.nativeFileDragTarget = nil;
    }
    return [super performDragOperation:sender];
}

@end

@implementation WizardrySimulatedDraggingInfo

- (NSPasteboard *)draggingPasteboard {
    return self.pasteboard;
}

- (NSPoint)draggingLocation {
    return self.windowPoint;
}

@end

@implementation AppDelegate

- (NSString *)desktopBridgeBootstrapSource {
    NSMutableString *source = [NSMutableString stringWithString:
           @"(function () {"
           @"  window.__wizardry_callbacks = window.__wizardry_callbacks || {};"
           @"  function nextId() { return Math.random().toString(36).slice(2); }"
           @"  function post(message) {"
           @"    if (window.webkit && window.webkit.messageHandlers && window.webkit.messageHandlers.wizardry) {"
           @"      window.webkit.messageHandlers.wizardry.postMessage(message);"
           @"      return true;"
           @"    }"
           @"    if (window.WizardryBridge && typeof window.WizardryBridge.postMessage === 'function') {"
           @"      window.WizardryBridge.postMessage(JSON.stringify(message));"
           @"      return true;"
           @"    }"
           @"    return false;"
           @"  }"
           @"  function execCommand(argv) {"
           @"    if (!Array.isArray(argv)) {"
           @"      return Promise.reject(new Error('argv must be an array'));"
           @"    }"
           @"    return new Promise(function (resolve) {"
           @"      var id = nextId();"
           @"      window.__wizardry_callbacks[id] = function (payload) {"
           @"        resolve(payload || { stdout: '', stderr: '', exit_code: 0, error: null });"
           @"      };"
           @"      if (!post({ id: id, command: argv })) {"
           @"        setTimeout(function () {"
           @"          if (window.__wizardry_callbacks[id]) {"
           @"            window.__wizardry_callbacks[id]({ stdout: '', stderr: 'native bridge unavailable', exit_code: 1, error: null });"
           @"            delete window.__wizardry_callbacks[id];"
           @"          }"
           @"        }, 0);"
           @"      }"
           @"    });"
           @"  }"
           @"  function rpcBridge(method, payload) {"
           @"    if (method !== 'bridge.exec') {"
           @"      return Promise.reject(new Error('unsupported rpc method: ' + String(method || '')));"
           @"    }"
           @"    var argv = payload;"
           @"    if (payload && typeof payload === 'object' && Array.isArray(payload.argv)) {"
           @"      argv = payload.argv;"
           @"    }"
           @"    return execCommand(argv);"
           @"  }"
           @"  window.wizardry = window.wizardry || {};"
           @"  if (typeof window.wizardry.exec !== 'function') {"
           @"    window.wizardry.exec = execCommand;"
           @"  }"
           @"  if (typeof window.wizardry.rpc !== 'function') {"
           @"    window.wizardry.rpc = rpcBridge;"
           @"  }"
           @"})();"];
    if ([self isOpenCodeDesktopApp]) {
        [source appendString:
           @"(function () {"
           @"  function opencodeDesktopHostedPage() {"
           @"    var host = (window.location && window.location.hostname) ? String(window.location.hostname).toLowerCase() : '';"
           @"    return host === '127.0.0.1' || host === 'localhost' || host === 'opencode.local';"
           @"  }"
           @"  function opencodeDesktopAppBase() {"
           @"    var marker = '__opencode_desktop_app_base__=';"
           @"    var name = String(window.name || '');"
           @"    var index = name.indexOf(marker);"
           @"    var value = '';"
           @"    if (index < 0) {"
           @"      return '';"
           @"    }"
           @"    value = name.slice(index + marker.length).split('\n')[0];"
           @"    if (!value) {"
           @"      return '';"
           @"    }"
           @"    try {"
           @"      return decodeURIComponent(value);"
           @"    } catch (error) {"
           @"      return value;"
           @"    }"
           @"  }"
           @"  function opencodeDesktopOpenPreferences() {"
           @"    var base = opencodeDesktopAppBase();"
           @"    var preferencesUrl = '';"
           @"    if (!base || !window.wizardry || typeof window.wizardry.exec !== 'function') {"
           @"      return;"
           @"    }"
           @"    try {"
           @"      preferencesUrl = new URL('preferences.html', base).href;"
           @"    } catch (error) {"
           @"      return;"
           @"    }"
           @"    window.wizardry.exec(['__wizardry_host_open_window', preferencesUrl, 'OpenCode Preferences', '920', '760']).catch(function () {});"
           @"  }"
           @"  function opencodeDesktopMountPreferencesButton() {"
           @"    var button;"
           @"    if (!opencodeDesktopHostedPage() || !document.body) {"
           @"      return;"
           @"    }"
           @"    button = document.getElementById('opencode-desktop-preferences-btn');"
           @"    if (button) {"
           @"      return;"
           @"    }"
           @"    button = document.createElement('button');"
           @"    button.id = 'opencode-desktop-preferences-btn';"
           @"    button.type = 'button';"
           @"    button.textContent = 'Preferences';"
           @"    button.setAttribute('aria-label', 'Open OpenCode Preferences');"
           @"    button.style.position = 'fixed';"
           @"    button.style.top = '18px';"
           @"    button.style.right = '18px';"
           @"    button.style.zIndex = '2147483647';"
           @"    button.style.padding = '10px 14px';"
           @"    button.style.borderRadius = '999px';"
           @"    button.style.border = '1px solid rgba(27, 31, 36, 0.12)';"
           @"    button.style.background = 'rgba(255, 250, 243, 0.94)';"
           @"    button.style.backdropFilter = 'blur(12px)';"
           @"    button.style.color = '#1f1a16';"
           @"    button.style.font = '600 13px -apple-system, BlinkMacSystemFont, Segoe UI, sans-serif';"
           @"    button.style.boxShadow = '0 12px 32px rgba(31, 26, 22, 0.18)';"
           @"    button.style.cursor = 'pointer';"
           @"    button.addEventListener('click', function (event) {"
           @"      event.preventDefault();"
           @"      opencodeDesktopOpenPreferences();"
           @"    });"
           @"    document.body.appendChild(button);"
           @"  }"
           @"  function opencodeDesktopInstallShortcut() {"
           @"    if (!opencodeDesktopHostedPage() || window.__opencodeDesktopPrefsShortcutInstalled) {"
           @"      return;"
           @"    }"
           @"    window.__opencodeDesktopPrefsShortcutInstalled = true;"
           @"    window.addEventListener('keydown', function (event) {"
           @"      var key = String(event.key || '').toLowerCase();"
           @"      if ((event.metaKey || event.ctrlKey) && !event.altKey && !event.shiftKey && key === ',') {"
           @"        event.preventDefault();"
           @"        opencodeDesktopOpenPreferences();"
           @"      }"
           @"    }, true);"
           @"  }"
           @"  function opencodeDesktopApplyInset() {"
           @"    var SAFE_LEFT;"
           @"    var root;"
           @"    var candidates;"
           @"    var button;"
           @"    var wrapper;"
           @"    var wrapperRect;"
           @"    var parent;"
           @"    var target;"
           @"    var targetRect;"
           @"    var minLeft;"
           @"    var delta;"
           @"    var basePadding;"
           @"    var baseMargin;"
           @"    if (!opencodeDesktopHostedPage()) {"
           @"      return;"
           @"    }"
           @"    SAFE_LEFT = 88;"
           @"    root = document.documentElement;"
           @"    candidates = Array.prototype.filter.call(document.querySelectorAll('button, [role=\"button\"]'), function (node) {"
           @"      var rect;"
           @"      var style;"
           @"      if (!node || typeof node.getBoundingClientRect !== 'function') {"
           @"        return false;"
           @"      }"
           @"      rect = node.getBoundingClientRect();"
           @"      if (!rect || rect.width < 14 || rect.height < 14) {"
           @"        return false;"
           @"      }"
           @"      if (rect.top < -4 || rect.top > 92 || rect.left > 168 || rect.right < 0) {"
           @"        return false;"
           @"      }"
           @"      style = window.getComputedStyle ? window.getComputedStyle(node) : null;"
           @"      if (style && (style.visibility === 'hidden' || style.display === 'none' || style.pointerEvents === 'none')) {"
           @"        return false;"
           @"      }"
           @"      return true;"
           @"    });"
           @"    candidates.sort(function (a, b) {"
           @"      var rectA = a.getBoundingClientRect();"
           @"      var rectB = b.getBoundingClientRect();"
           @"      if (Math.abs(rectA.top - rectB.top) > 6) {"
           @"        return rectA.top - rectB.top;"
           @"      }"
           @"      return rectA.left - rectB.left;"
           @"    });"
           @"    button = candidates.length ? candidates[0] : null;"
           @"    if (!root || !button || !button.parentElement) {"
           @"      return;"
           @"    }"
           @"    if (root.style && typeof root.style.setProperty === 'function') {"
           @"      root.style.setProperty('--dialog-left-margin', String(SAFE_LEFT) + 'px');"
           @"      root.style.setProperty('--sidebar-left-offset', String(SAFE_LEFT) + 'px');"
           @"      root.style.setProperty('--safe-area-left', String(SAFE_LEFT) + 'px');"
           @"    }"
           @"    wrapper = button.parentElement;"
           @"    wrapperRect = wrapper.getBoundingClientRect ? wrapper.getBoundingClientRect() : null;"
           @"    target = wrapper;"
           @"    parent = wrapper.parentElement;"
           @"    while (parent && parent !== document.body && parent !== document.documentElement) {"
           @"      targetRect = parent.getBoundingClientRect ? parent.getBoundingClientRect() : null;"
           @"      if (!targetRect) {"
           @"        break;"
           @"      }"
           @"      if (targetRect.top > 96 || targetRect.height > 120) {"
           @"        break;"
           @"      }"
           @"      if (wrapperRect && targetRect.width >= wrapperRect.width + 40 && targetRect.left <= wrapperRect.left + 6) {"
           @"        target = parent;"
           @"      }"
           @"      parent = parent.parentElement;"
           @"    }"
           @"    targetRect = target.getBoundingClientRect ? target.getBoundingClientRect() : null;"
           @"    minLeft = SAFE_LEFT;"
           @"    delta = targetRect ? Math.ceil(minLeft - targetRect.left) : 0;"
           @"    if (!(delta > 0)) {"
           @"      return;"
           @"    }"
           @"    if (target === wrapper && wrapper.style) {"
           @"      if (!wrapper.dataset.opencodeDesktopBaseMarginLeft) {"
           @"        baseMargin = window.getComputedStyle ? parseFloat(window.getComputedStyle(wrapper).marginLeft || '0') : 0;"
           @"        if (!isFinite(baseMargin)) {"
           @"          baseMargin = 0;"
           @"        }"
           @"        wrapper.dataset.opencodeDesktopBaseMarginLeft = String(baseMargin);"
           @"      }"
           @"      baseMargin = parseFloat(wrapper.dataset.opencodeDesktopBaseMarginLeft || '0');"
           @"      if (!isFinite(baseMargin)) {"
           @"        baseMargin = 0;"
           @"      }"
           @"      wrapper.style.marginLeft = String(baseMargin + delta) + 'px';"
           @"      return;"
           @"    }"
           @"    if (target.style) {"
           @"      if (!target.dataset.opencodeDesktopBasePaddingLeft) {"
           @"        basePadding = window.getComputedStyle ? parseFloat(window.getComputedStyle(target).paddingLeft || '0') : 0;"
           @"        if (!isFinite(basePadding)) {"
           @"          basePadding = 0;"
           @"        }"
           @"        target.dataset.opencodeDesktopBasePaddingLeft = String(basePadding);"
           @"      }"
           @"      basePadding = parseFloat(target.dataset.opencodeDesktopBasePaddingLeft || '0');"
           @"      if (!isFinite(basePadding)) {"
           @"        basePadding = 0;"
           @"      }"
           @"      target.style.paddingLeft = String(basePadding + delta) + 'px';"
           @"    }"
           @"  }"
           @"  function opencodeDesktopRefreshHostUi() {"
           @"    opencodeDesktopInstallShortcut();"
           @"    opencodeDesktopMountPreferencesButton();"
           @"    opencodeDesktopApplyInset();"
           @"  }"
           @"  if (window.MutationObserver) {"
           @"    var opencodeDesktopObserver;"
           @"    var opencodeDesktopStartObserver;"
           @"    var opencodeDesktopRefreshSafe = function () {"
           @"      try {"
           @"        opencodeDesktopRefreshHostUi();"
           @"      } catch (error) {"
           @"      }"
           @"    };"
           @"    if (document.readyState === 'loading') {"
           @"      document.addEventListener('DOMContentLoaded', opencodeDesktopRefreshSafe, { once: true });"
           @"    } else {"
           @"      opencodeDesktopRefreshSafe();"
           @"    }"
           @"    opencodeDesktopObserver = new MutationObserver(opencodeDesktopRefreshSafe);"
           @"    opencodeDesktopStartObserver = function () {"
           @"      var attempts;"
           @"      var timer;"
           @"      if (!document.documentElement) {"
           @"        return;"
           @"      }"
           @"      opencodeDesktopObserver.observe(document.documentElement, { childList: true, subtree: true });"
           @"      attempts = 0;"
           @"      timer = setInterval(function () {"
           @"        opencodeDesktopRefreshSafe();"
           @"        attempts += 1;"
           @"        if (attempts >= 120) {"
           @"          clearInterval(timer);"
           @"        }"
           @"      }, 250);"
           @"    };"
           @"    if (document.documentElement) {"
           @"      opencodeDesktopStartObserver();"
           @"    } else {"
           @"      document.addEventListener('DOMContentLoaded', opencodeDesktopStartObserver, { once: true });"
           @"    }"
           @"  }"
           @"})();"];
    }
    return source;
}

- (void)webView:(WKWebView *)webView
runJavaScriptAlertPanelWithMessage:(NSString *)message
initiatedByFrame:(WKFrameInfo *)frame
completionHandler:(void (^)(void))completionHandler {
    (void)webView;
    (void)frame;
    dispatch_async(dispatch_get_main_queue(), ^{
        NSAlert *alert = [[NSAlert alloc] init];
        [alert setAlertStyle:NSAlertStyleInformational];
        [alert setMessageText:@"Priorities"];
        [alert setInformativeText:(message.length ? message : @" ")];
        [alert addButtonWithTitle:@"OK"];
        [alert beginSheetModalForWindow:self.window completionHandler:^(__unused NSModalResponse returnCode) {
            if (completionHandler) {
                completionHandler();
            }
        }];
    });
}

- (void)webView:(WKWebView *)webView
runJavaScriptConfirmPanelWithMessage:(NSString *)message
initiatedByFrame:(WKFrameInfo *)frame
completionHandler:(void (^)(BOOL result))completionHandler {
    (void)webView;
    (void)frame;
    dispatch_async(dispatch_get_main_queue(), ^{
        NSAlert *alert = [[NSAlert alloc] init];
        [alert setAlertStyle:NSAlertStyleWarning];
        [alert setMessageText:@"Confirm"];
        [alert setInformativeText:(message.length ? message : @"Are you sure?")];
        [alert addButtonWithTitle:@"OK"];
        [alert addButtonWithTitle:@"Cancel"];
        [alert beginSheetModalForWindow:self.window completionHandler:^(NSModalResponse returnCode) {
            BOOL confirmed = (returnCode == NSAlertFirstButtonReturn);
            if (completionHandler) {
                completionHandler(confirmed);
            }
        }];
    });
}

- (WKWebView *)createAuxWindowWithConfiguration:(WKWebViewConfiguration *)configuration
                                         request:(NSURLRequest *)request
                                     windowTitle:(NSString *)windowTitle
                                           width:(CGFloat)width
                                          height:(CGFloat)height
{
    WKWebViewConfiguration *resolvedConfiguration = configuration ?: [[WKWebViewConfiguration alloc] init];
    if (resolvedConfiguration.preferences) {
        resolvedConfiguration.preferences.javaScriptCanOpenWindowsAutomatically = YES;
    }
    WKUserContentController *contentController = resolvedConfiguration.userContentController;
    if (!contentController) {
        contentController = [[WKUserContentController alloc] init];
        resolvedConfiguration.userContentController = contentController;
    }
    @try {
        [contentController addScriptMessageHandler:self name:@"wizardry"];
    } @catch (NSException *exception) {
        (void)exception;
    }
    WKUserScript *bridgeBootstrap =
        [[WKUserScript alloc] initWithSource:[self desktopBridgeBootstrapSource]
                               injectionTime:WKUserScriptInjectionTimeAtDocumentStart
                            forMainFrameOnly:YES];
    [contentController addUserScript:bridgeBootstrap];

    CGFloat resolvedWidth = MAX(420.0, width);
    CGFloat resolvedHeight = MAX(320.0, height);
    NSRect frame = NSMakeRect(0.0, 0.0, resolvedWidth, resolvedHeight);
    NSWindowStyleMask styleMask = NSWindowStyleMaskTitled |
                                   NSWindowStyleMaskClosable |
                                   NSWindowStyleMaskMiniaturizable |
                                   NSWindowStyleMaskResizable |
                                   NSWindowStyleMaskFullSizeContentView;
    NSWindow *childWindow = [[NSWindow alloc] initWithContentRect:frame
                                                         styleMask:styleMask
                                                           backing:NSBackingStoreBuffered
                                                             defer:NO];
    childWindow.delegate = self;
    [childWindow setMinSize:NSMakeSize(380.0, 260.0)];
    [childWindow setTitle:(windowTitle.length ? windowTitle : @"Wizardry")];
    [childWindow setTitlebarAppearsTransparent:YES];
    [childWindow setTitleVisibility:NSWindowTitleHidden];
    [childWindow setBackgroundColor:[NSColor colorWithSRGBRed:0.93 green:0.95 blue:0.98 alpha:1.0]];
    if (@available(macOS 11.0, *)) {
        [childWindow setToolbarStyle:NSWindowToolbarStyleUnified];
        [childWindow setTitlebarSeparatorStyle:NSTitlebarSeparatorStyleNone];
    }

    WKWebView *childWebView = [[WKWebView alloc] initWithFrame:frame configuration:resolvedConfiguration];
    childWebView.UIDelegate = self;
    @try {
        [childWebView setValue:@NO forKey:@"drawsBackground"];
    } @catch (NSException *exception) {
        (void)exception;
    }
    if (@available(macOS 11.0, *)) {
        NSColor *childPageBackingColor = self.prioritiesBootBgColor ?: childWindow.backgroundColor ?: [NSColor colorWithSRGBRed:0.93 green:0.95 blue:0.98 alpha:1.0];
        childWebView.underPageBackgroundColor = childPageBackingColor;
    }
    [childWebView setAutoresizingMask:(NSViewWidthSizable | NSViewHeightSizable)];
    [childWindow setContentView:childWebView];

    [childWindow makeKeyAndOrderFront:nil];
    [childWindow orderFrontRegardless];
    if (!self.auxWindows) {
        self.auxWindows = [NSMutableArray array];
    }
    [self.auxWindows addObject:childWindow];

    if (request) {
        NSURL *url = request.URL;
        if (url.isFileURL) {
            NSURL *allowDir = [NSURL fileURLWithPath:@"/" isDirectory:YES];
            [childWebView loadFileURL:url allowingReadAccessToURL:allowDir];
        } else {
            [childWebView loadRequest:request];
        }
    }

    return childWebView;
}

- (WKWebView *)webView:(WKWebView *)webView
createWebViewWithConfiguration:(WKWebViewConfiguration *)configuration
forNavigationAction:(WKNavigationAction *)navigationAction
windowFeatures:(WKWindowFeatures *)windowFeatures {
    (void)webView;
    if (navigationAction.targetFrame && navigationAction.targetFrame.isMainFrame) {
        return nil;
    }
    CGFloat width = windowFeatures.width ? MAX(420.0, windowFeatures.width.doubleValue) : 980.0;
    CGFloat height = windowFeatures.height ? MAX(320.0, windowFeatures.height.doubleValue) : 720.0;
    NSString *title = self.window ? self.window.title : @"Wizardry";
    return [self createAuxWindowWithConfiguration:configuration
                                          request:navigationAction.request
                                      windowTitle:title
                                            width:width
                                           height:height];
}

- (void)windowDidResize:(NSNotification *)notification {
    (void)notification;
    [self layoutPrioritiesDragStrips];
}

- (void)layoutPrioritiesDragStrips {
    if (!self.enableHeaderDragHoles || !self.hostRootView || !self.window) {
        return;
    }
    NSRect frame = [self.window frame];
    CGFloat dragStripHeight = 44.0;
    CGFloat topStripHeight = 18.0;
    CGFloat titleHoleLeftWidth = self.prioritiesTitleHoleLeftWidth > 0.0 ? self.prioritiesTitleHoleLeftWidth : 36.0;
    CGFloat titleHoleRightWidth = self.prioritiesTitleHoleRightWidth > 0.0 ? self.prioritiesTitleHoleRightWidth : 10.0;
    CGFloat rightControlsReservedWidth = self.prioritiesRightControlsReservedWidth > 0.0 ? self.prioritiesRightControlsReservedWidth : 168.0;

    CGFloat centerX = floor(frame.size.width / 2.0);
    CGFloat holeStartX = centerX - titleHoleLeftWidth;
    CGFloat holeEndX = centerX + titleHoleRightWidth;
    if (holeStartX < 0.0) {
        holeStartX = 0.0;
    }
    if (holeEndX > frame.size.width) {
        holeEndX = frame.size.width;
    }
    CGFloat leftStripWidth = holeStartX;
    if (leftStripWidth < 0.0) {
        leftStripWidth = 0.0;
    }
    CGFloat rightStripX = holeEndX;
    CGFloat rightStripWidth = frame.size.width - rightStripX - rightControlsReservedWidth;
    if (rightStripWidth < 0.0) {
        rightStripWidth = 0.0;
    }

    if (self.prioritiesTopDragStrip) {
        CGFloat topStripWidth = self.prefersLeftOnlyHeaderDragArea ? leftStripWidth : frame.size.width;
        [self.prioritiesTopDragStrip setFrame:NSMakeRect(0.0,
                                                         frame.size.height - topStripHeight,
                                                         topStripWidth,
                                                         topStripHeight)];
        [self.prioritiesTopDragStrip setHidden:(topStripWidth <= 0.0)];
    }
    if (self.prioritiesLeftHeaderDragStrip) {
        [self.prioritiesLeftHeaderDragStrip setFrame:NSMakeRect(0.0,
                                                                frame.size.height - dragStripHeight,
                                                                leftStripWidth,
                                                                dragStripHeight)];
        [self.prioritiesLeftHeaderDragStrip setHidden:(leftStripWidth <= 0.0)];
    }
    if (self.prioritiesRightHeaderDragStrip) {
        [self.prioritiesRightHeaderDragStrip setFrame:NSMakeRect(rightStripX,
                                                                 frame.size.height - dragStripHeight,
                                                                 rightStripWidth,
                                                                 dragStripHeight)];
        [self.prioritiesRightHeaderDragStrip setHidden:(rightStripWidth <= 0.0)];
    }
}

- (void)emitGlobalFavoriteTrackHotkey {
    if (!self.webView) return;
    NSString *js = @"if (window.__serenity_on_global_favorite_hotkey) { window.__serenity_on_global_favorite_hotkey(); } "
                   @"if (window.__wizardry_emit) { window.__wizardry_emit('host.global_hotkey', { id: 'serenity.favoriteTrack' }); }";
    [self.webView evaluateJavaScript:js completionHandler:^(id result, NSError *error) {
        (void)result;
        if (error) {
            NSLog(@"Global hotkey emit error: %@", error);
        }
    }];
}

- (NSString *)normalizedCommandPath {
    NSMutableArray<NSString *> *components = [NSMutableArray array];
    NSString *currentPath = [[[NSProcessInfo processInfo] environment] objectForKey:@"PATH"] ?: @"";
    if (currentPath.length) {
        [components addObjectsFromArray:[currentPath componentsSeparatedByString:@":"]];
    }

    NSString *homeDir = NSHomeDirectory();
    NSArray<NSString *> *fallbacks = @[
        @"/opt/homebrew/bin",
        @"/opt/homebrew/sbin",
        @"/usr/local/bin",
        @"/usr/local/sbin",
        @"/usr/bin",
        @"/bin",
        @"/usr/sbin",
        @"/sbin",
        [homeDir stringByAppendingPathComponent:@".local/bin"],
        [homeDir stringByAppendingPathComponent:@"bin"],
        [homeDir stringByAppendingPathComponent:@".cargo/bin"]
    ];
    [components addObjectsFromArray:fallbacks];

    NSMutableArray<NSString *> *deduped = [NSMutableArray array];
    NSMutableSet<NSString *> *seen = [NSMutableSet set];
    for (NSString *entry in components) {
        NSString *path = [[NSString stringWithFormat:@"%@", entry ?: @""] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        if (!path.length || [seen containsObject:path]) {
            continue;
        }
        [seen addObject:path];
        [deduped addObject:path];
    }
    return [deduped componentsJoinedByString:@":"];
}

- (NSDictionary<NSString *, NSString *> *)resolvedCommandEnvironment {
    NSMutableDictionary<NSString *, NSString *> *environment = [NSMutableDictionary dictionaryWithDictionary:[[NSProcessInfo processInfo] environment]];
    environment[@"PATH"] = [self normalizedCommandPath];
    environment[@"WIZARDRY_MONITOR_RUNNER"] = [[NSBundle mainBundle] executablePath];
    return environment;
}

- (BOOL)hostStartHiddenModeEnabled {
    NSArray<NSString *> *keys = @[@"WIZARDRY_HOST_START_HIDDEN", @"WIZARDRY_HOST_TEST_HIDDEN"];
    for (NSString *key in keys) {
        NSString *raw = [[[[NSProcessInfo processInfo] environment] objectForKey:key] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        if (!raw.length) {
            continue;
        }
        NSString *lower = [raw lowercaseString];
        return !([lower isEqualToString:@"0"] ||
                 [lower isEqualToString:@"false"] ||
                 [lower isEqualToString:@"no"] ||
                 [lower isEqualToString:@"off"]);
    }
    return NO;
}

- (BOOL)hostArgumentsRequestStartHidden:(NSArray<NSString *> *)args {
    for (NSUInteger index = 1; index < args.count; index += 1) {
        NSString *arg = [[NSString stringWithFormat:@"%@", args[index] ?: @""] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        if ([arg isEqualToString:@"--wizardry-start-hidden"]) {
            return YES;
        }
    }
    return NO;
}

- (NSString *)hostTestQueryString {
    NSString *raw = [[[[NSProcessInfo processInfo] environment] objectForKey:@"WIZARDRY_HOST_TEST_QUERY"] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (!raw.length) {
        return @"";
    }
    if ([raw hasPrefix:@"?"]) {
        return [raw substringFromIndex:1];
    }
    return raw;
}

- (void)addResolvedDraggedPathCandidate:(NSString *)candidate
                                toPaths:(NSMutableArray<NSString *> *)paths
                                   seen:(NSMutableSet<NSString *> *)seen
{
    NSString *trimmed = [[NSString stringWithString:(candidate ?: @"")] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (!trimmed.length) {
        return;
    }

    NSString *resolvedPath = @"";
    if ([trimmed hasPrefix:@"file://"]) {
        NSURL *fileURL = [NSURL URLWithString:trimmed];
        if (fileURL && [fileURL isFileURL]) {
            resolvedPath = [fileURL path] ?: @"";
        }
    } else if ([trimmed hasPrefix:@"/"] || [trimmed hasPrefix:@"~"]) {
        resolvedPath = [trimmed stringByExpandingTildeInPath];
    }

    resolvedPath = [[resolvedPath stringByStandardizingPath] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (!resolvedPath.length || [seen containsObject:resolvedPath]) {
        return;
    }

    if (![[NSFileManager defaultManager] fileExistsAtPath:resolvedPath]) {
        return;
    }

    [seen addObject:resolvedPath];
    [paths addObject:resolvedPath];
}

- (void)addResolvedDraggedPathsFromRawString:(NSString *)rawValue
                                     toPaths:(NSMutableArray<NSString *> *)paths
                                        seen:(NSMutableSet<NSString *> *)seen
{
    NSString *raw = [NSString stringWithString:(rawValue ?: @"")];
    if (!raw.length) {
        return;
    }

    NSArray<NSString *> *lines = [raw componentsSeparatedByCharactersInSet:[NSCharacterSet newlineCharacterSet]];
    for (NSString *line in lines) {
        NSString *candidate = [[line stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]] stringByReplacingOccurrencesOfString:@"\0" withString:@""];
        if (!candidate.length || [candidate hasPrefix:@"#"]) {
            continue;
        }
        [self addResolvedDraggedPathCandidate:candidate toPaths:paths seen:seen];
    }
}

- (NSArray<NSString *> *)filePathsFromDraggingInfo:(id<NSDraggingInfo>)draggingInfo {
    if (!draggingInfo) {
        return @[];
    }
    NSPasteboard *pasteboard = [draggingInfo draggingPasteboard];
    if (!pasteboard) {
        return @[];
    }
    NSMutableArray<NSString *> *paths = [NSMutableArray array];
    NSMutableSet<NSString *> *seen = [NSMutableSet set];

    NSDictionary *options = @{ NSPasteboardURLReadingFileURLsOnlyKey: @YES };
    NSArray<NSURL *> *urls = [pasteboard readObjectsForClasses:@[[NSURL class]] options:options];
    for (NSURL *url in urls) {
        if (![url isFileURL]) {
            continue;
        }
        [self addResolvedDraggedPathCandidate:[url path] toPaths:paths seen:seen];
    }

    NSArray<NSString *> *pasteboardTypes = @[
        NSPasteboardTypeFileURL,
        @"public.file-url",
        @"text/uri-list",
        NSPasteboardTypeString,
        @"public.utf8-plain-text"
    ];
    for (NSString *type in pasteboardTypes) {
        NSString *raw = [pasteboard stringForType:type];
        if (raw.length) {
            [self addResolvedDraggedPathsFromRawString:raw toPaths:paths seen:seen];
        }
    }

    id fileNamesProperty = [pasteboard propertyListForType:NSFilenamesPboardType];
    if ([fileNamesProperty isKindOfClass:[NSArray class]]) {
        for (id entry in (NSArray *)fileNamesProperty) {
            if ([entry isKindOfClass:[NSString class]]) {
                [self addResolvedDraggedPathCandidate:(NSString *)entry toPaths:paths seen:seen];
            }
        }
    }

    for (NSPasteboardItem *item in [pasteboard pasteboardItems]) {
        for (NSString *type in pasteboardTypes) {
            NSString *raw = [item stringForType:type];
            if (raw.length) {
                [self addResolvedDraggedPathsFromRawString:raw toPaths:paths seen:seen];
                continue;
            }
            NSData *data = [item dataForType:type];
            if (data.length) {
                NSString *decoded = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
                if (decoded.length) {
                    [self addResolvedDraggedPathsFromRawString:decoded toPaths:paths seen:seen];
                }
            }
        }
        id legacyFileNames = [item propertyListForType:NSFilenamesPboardType];
        if ([legacyFileNames isKindOfClass:[NSArray class]]) {
            for (id entry in (NSArray *)legacyFileNames) {
                if ([entry isKindOfClass:[NSString class]]) {
                    [self addResolvedDraggedPathCandidate:(NSString *)entry toPaths:paths seen:seen];
                }
            }
        }
    }

    return paths;
}

- (BOOL)draggingInfoContainsImagePayload:(id<NSDraggingInfo>)draggingInfo {
    if (!draggingInfo) {
        return NO;
    }
    NSPasteboard *pasteboard = [draggingInfo draggingPasteboard];
    if (!pasteboard) {
        return NO;
    }
    return [NSImage canInitWithPasteboard:pasteboard];
}

- (NSString *)stagedImagePathFromDraggingInfo:(id<NSDraggingInfo>)draggingInfo {
    if (!draggingInfo) {
        return @"";
    }
    NSPasteboard *pasteboard = [draggingInfo draggingPasteboard];
    if (!pasteboard || ![NSImage canInitWithPasteboard:pasteboard]) {
        return @"";
    }
    NSImage *image = [[NSImage alloc] initWithPasteboard:pasteboard];
    if (!image) {
        return @"";
    }

    NSBitmapImageRep *bitmapRep = nil;
    for (NSImageRep *candidate in [image representations]) {
        if ([candidate isKindOfClass:[NSBitmapImageRep class]]) {
            bitmapRep = (NSBitmapImageRep *)candidate;
            break;
        }
    }
    if (!bitmapRep) {
        NSData *tiffData = [image TIFFRepresentation];
        if (tiffData.length) {
            bitmapRep = [NSBitmapImageRep imageRepWithData:tiffData];
        }
    }
    if (!bitmapRep) {
        return @"";
    }

    NSData *pngData = [bitmapRep representationUsingType:NSBitmapImageFileTypePNG properties:@{}];
    if (!pngData.length) {
        return @"";
    }

    NSString *tempDir = NSTemporaryDirectory();
    if (!tempDir.length) {
        tempDir = @"/tmp";
    }
    NSString *fileName = [NSString stringWithFormat:@"wizardry-forge-drop-%@.png", [[NSUUID UUID] UUIDString]];
    NSString *path = [tempDir stringByAppendingPathComponent:fileName];
    NSError *writeError = nil;
    if (![pngData writeToFile:path options:NSDataWritingAtomic error:&writeError]) {
        NSLog(@"Forge staged image write failed: %@", writeError);
        return @"";
    }
    return path;
}

- (NSString *)writePNGPreviewForImage:(NSImage *)image prefix:(NSString *)prefix preferredPath:(NSString *)preferredPath {
    if (!image) {
        return @"";
    }

    NSBitmapImageRep *bitmapRep = nil;
    for (NSImageRep *candidate in [image representations]) {
        if ([candidate isKindOfClass:[NSBitmapImageRep class]]) {
            bitmapRep = (NSBitmapImageRep *)candidate;
            break;
        }
    }
    if (!bitmapRep) {
        NSData *tiffData = [image TIFFRepresentation];
        if (tiffData.length) {
            bitmapRep = [NSBitmapImageRep imageRepWithData:tiffData];
        }
    }
    if (!bitmapRep) {
        return @"";
    }

    NSData *pngData = [bitmapRep representationUsingType:NSBitmapImageFileTypePNG properties:@{}];
    if (!pngData.length) {
        return @"";
    }

    NSString *requestedPath = preferredPath ?: @"";
    NSString *path = [requestedPath stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (!path.length) {
        NSString *tempDir = NSTemporaryDirectory();
        if (!tempDir.length) {
            tempDir = @"/tmp";
        }
        NSString *safePrefix = prefix.length ? prefix : @"wizardry-status-item";
        NSString *fileName = [NSString stringWithFormat:@"%@-%@.png", safePrefix, [[NSUUID UUID] UUIDString]];
        path = [tempDir stringByAppendingPathComponent:fileName];
    }

    NSError *writeError = nil;
    if (![pngData writeToFile:path options:NSDataWritingAtomic error:&writeError]) {
        NSLog(@"Status item preview write failed: %@", writeError);
        return @"";
    }
    return path;
}

- (NSString *)forgeDropTargetAtDomX:(CGFloat)domX domY:(CGFloat)domY paths:(NSArray<NSString *> *)paths hasImagePayload:(BOOL)hasImagePayload {
    if (!self.enableForgeAppMenu) {
        return @"";
    }

    if (self.forgeIconDropZoneActive &&
        !self.forgeIconDropBusy &&
        domX >= self.forgeIconDropZoneLeft &&
        domX <= self.forgeIconDropZoneRight &&
        domY >= self.forgeIconDropZoneTop &&
        domY <= self.forgeIconDropZoneBottom) {
        if (!paths.count && hasImagePayload) {
            return @"icon";
        }
        for (NSString *path in paths) {
            BOOL isDirectory = NO;
            if (![[NSFileManager defaultManager] fileExistsAtPath:path isDirectory:&isDirectory] || isDirectory) {
                continue;
            }
            NSString *ext = [[[path pathExtension] lowercaseString] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
            if ([@[@"png", @"jpg", @"jpeg", @"webp", @"gif", @"bmp", @"tif", @"tiff", @"svg", @"heic", @"heif", @"avif", @"icns"] containsObject:ext]) {
                return @"icon";
            }
        }
    }

    if (self.forgeWorkspaceDropZoneActive &&
        domX >= self.forgeWorkspaceDropZoneLeft &&
        domX <= self.forgeWorkspaceDropZoneRight &&
        domY >= self.forgeWorkspaceDropZoneTop &&
        domY <= self.forgeWorkspaceDropZoneBottom) {
        for (NSString *path in paths) {
            BOOL isDirectory = NO;
            if ([[NSFileManager defaultManager] fileExistsAtPath:path isDirectory:&isDirectory] && isDirectory) {
                return @"workspace";
            }
        }
    }

    return @"";
}

- (void)dispatchForgeFileDragPhase:(NSString *)phase target:(NSString *)target domX:(CGFloat)domX domY:(CGFloat)domY paths:(NSArray<NSString *> *)paths hasImagePayload:(BOOL)hasImagePayload nativeHandled:(BOOL)nativeHandled {
    if (!self.enableForgeAppMenu || !self.webView || !phase.length) {
        return;
    }

    NSDictionary *payload = @{
        @"phase": phase,
        @"target": target ?: @"",
        @"nativeHandled": @(nativeHandled),
        @"hasImagePayload": @(hasImagePayload),
        @"clientX": @(domX),
        @"clientY": @(domY),
        @"paths": paths ?: @[]
    };
    [self dispatchForgeHostCallbackNamed:@"forgeHostFileDrag" payload:payload toWebView:self.webView];
}

- (void)dispatchForgeHostCallbackNamed:(NSString *)functionName payload:(NSDictionary *)payload toWebView:(WKWebView *)targetWebView {
    WKWebView *resolvedTarget = targetWebView ?: self.webView;
    if (!self.enableForgeAppMenu || !resolvedTarget || !functionName.length || !payload) {
        return;
    }

    NSError *jsonError = nil;
    NSData *jsonData = [NSJSONSerialization dataWithJSONObject:payload options:0 error:&jsonError];
    if (!jsonData || jsonError) {
        NSLog(@"Forge host callback payload serialization error: %@", jsonError);
        return;
    }
    NSString *payloadJSON = [[NSString alloc] initWithData:jsonData encoding:NSUTF8StringEncoding];
    if (!payloadJSON.length) {
        return;
    }

    NSString *js = [NSString stringWithFormat:@"if (window && typeof window.%@ === 'function') { window.%@(%@); }", functionName, functionName, payloadJSON];
    dispatch_async(dispatch_get_main_queue(), ^{
        [resolvedTarget evaluateJavaScript:js completionHandler:^(id result, NSError *error) {
            (void)result;
            if (error) {
                NSLog(@"Forge host callback dispatch error: %@", error);
            }
        }];
    });
}

- (BOOL)dispatchSimulatedFileDropPhase:(NSString *)phase domX:(CGFloat)domX domY:(CGFloat)domY paths:(NSArray<NSString *> *)paths errorMessage:(NSString **)errorMessage {
    NSString *normalizedPhase = [[[NSString stringWithFormat:@"%@", phase ?: @""] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]] lowercaseString];
    if (normalizedPhase.length == 0) {
        if (errorMessage) {
            *errorMessage = @"missing drag phase";
        }
        return NO;
    }
    if (!([normalizedPhase isEqualToString:@"enter"] ||
          [normalizedPhase isEqualToString:@"update"] ||
          [normalizedPhase isEqualToString:@"leave"] ||
          [normalizedPhase isEqualToString:@"drop"])) {
        if (errorMessage) {
            *errorMessage = [NSString stringWithFormat:@"unsupported drag phase: %@", normalizedPhase];
        }
        return NO;
    }
    NSArray<NSString *> *safePaths = paths ?: @[];
    if (!self.webView || ![self.webView isKindOfClass:[WizardryForgeWebView class]]) {
        if (errorMessage) {
            *errorMessage = @"native workspace drop simulation requires a forge web view";
        }
        return NO;
    }

    WizardryForgeWebView *forgeWebView = (WizardryForgeWebView *)self.webView;
    NSPasteboard *pasteboard = [NSPasteboard pasteboardWithUniqueName];
    [pasteboard clearContents];
    NSMutableArray<NSURL *> *fileURLs = [NSMutableArray array];
    for (NSString *candidatePath in safePaths) {
        NSString *trimmedPath = [[NSString stringWithFormat:@"%@", candidatePath ?: @""] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        if (!trimmedPath.length) {
            continue;
        }
        BOOL isDirectory = NO;
        [[NSFileManager defaultManager] fileExistsAtPath:trimmedPath isDirectory:&isDirectory];
        [fileURLs addObject:[NSURL fileURLWithPath:trimmedPath isDirectory:isDirectory]];
    }
    if (fileURLs.count) {
        [pasteboard writeObjects:fileURLs];
    }

    NSPoint localPoint = NSMakePoint(domX, forgeWebView.bounds.size.height - domY);
    NSPoint windowPoint = [forgeWebView convertPoint:localPoint toView:nil];
    WizardrySimulatedDraggingInfo *draggingInfo = [[WizardrySimulatedDraggingInfo alloc] init];
    draggingInfo.pasteboard = pasteboard;
    draggingInfo.windowPoint = windowPoint;

    if (![normalizedPhase isEqualToString:@"leave"]) {
        NSArray<NSString *> *resolvedPaths = [self filePathsFromDraggingInfo:(id<NSDraggingInfo>)draggingInfo];
        NSString *target = [self forgeDropTargetAtDomX:domX domY:domY paths:resolvedPaths hasImagePayload:NO];
        if (!target.length) {
            if (errorMessage) {
                NSMutableArray<NSString *> *pathStates = [NSMutableArray array];
                for (NSString *candidatePath in resolvedPaths.count ? resolvedPaths : safePaths) {
                    BOOL isDirectory = NO;
                    BOOL exists = [[NSFileManager defaultManager] fileExistsAtPath:candidatePath isDirectory:&isDirectory];
                    [pathStates addObject:[NSString stringWithFormat:@"%@ exists=%@ dir=%@",
                                           candidatePath,
                                           (exists ? @"yes" : @"no"),
                                           (isDirectory ? @"yes" : @"no")]];
                }
                *errorMessage = [NSString stringWithFormat:@"simulated drop point (%.1f, %.1f) is outside the active native drop zone [%.1f, %.1f, %.1f, %.1f] active=%@ paths=%@",
                                 domX,
                                 domY,
                                 self.forgeWorkspaceDropZoneLeft,
                                 self.forgeWorkspaceDropZoneTop,
                                 self.forgeWorkspaceDropZoneRight,
                                 self.forgeWorkspaceDropZoneBottom,
                                 (self.forgeWorkspaceDropZoneActive ? @"yes" : @"no"),
                                 [pathStates componentsJoinedByString:@"; "]];
            }
            return NO;
        }
    }

    if ([normalizedPhase isEqualToString:@"enter"]) {
        return [forgeWebView draggingEntered:(id<NSDraggingInfo>)draggingInfo] != NSDragOperationNone;
    }
    if ([normalizedPhase isEqualToString:@"update"]) {
        return [forgeWebView draggingUpdated:(id<NSDraggingInfo>)draggingInfo] != NSDragOperationNone;
    }
    if ([normalizedPhase isEqualToString:@"leave"]) {
        [forgeWebView draggingExited:(id<NSDraggingInfo>)draggingInfo];
        return YES;
    }
    return [forgeWebView performDragOperation:(id<NSDraggingInfo>)draggingInfo];
}

- (NSArray<NSString *> *)forgeIconDropCommandArgumentsForPath:(NSString *)imagePath {
    NSString *trimmedPath = [[NSString stringWithString:(imagePath ?: @"")] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    NSString *backendScript = [[self.appPath stringByAppendingPathComponent:@"scripts"] stringByAppendingPathComponent:@"forge-backend.sh"];
    NSString *shapeMode = [[NSString stringWithString:(self.forgeIconDropShapeMode ?: @"squircle")] lowercaseString];
    NSString *targetKind = [[NSString stringWithString:(self.forgeIconDropTargetKind ?: @"")] lowercaseString];
    NSString *targetValue = [NSString stringWithString:(self.forgeIconDropTargetValue ?: @"")];
    NSString *rootHint = [NSString stringWithString:(self.forgeIconDropRootHint ?: @"")];

    if (!trimmedPath.length || !backendScript.length || ![[NSFileManager defaultManager] fileExistsAtPath:backendScript]) {
        return nil;
    }
    if (![shapeMode isEqualToString:@"plain"]) {
        shapeMode = @"squircle";
    }
    if ([targetKind isEqualToString:@"builtin"] && targetValue.length) {
        return @[backendScript, @"set-app-icon-file", rootHint, targetValue, trimmedPath, shapeMode];
    }
    if ([targetKind isEqualToString:@"workspace"] && targetValue.length) {
        return @[backendScript, @"set-workspace-icon-file", rootHint, targetValue, trimmedPath, shapeMode];
    }
    return nil;
}

- (void)runForgeIconDropForPath:(NSString *)imagePath fromWebView:(WKWebView *)sourceWebView {
    WKWebView *resolvedTarget = sourceWebView ?: self.webView;
    NSString *itemKey = [NSString stringWithString:(self.forgeIconDropItemKey ?: @"")];
    NSString *trimmedPath = [[NSString stringWithString:(imagePath ?: @"")] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    NSArray<NSString *> *commandArgs = [self forgeIconDropCommandArgumentsForPath:trimmedPath];
    if (!trimmedPath.length || !commandArgs.count) {
        NSDictionary *payload = @{
            @"ok": @NO,
            @"itemKey": itemKey ?: @"",
            @"imagePath": trimmedPath ?: @"",
            @"stdout": @"",
            @"stderr": @"",
            @"exitCode": @1,
            @"error": @"Forge icon drop target is not ready."
        };
        [self dispatchForgeHostCallbackNamed:@"forgeHostIconDropResult" payload:payload toWebView:resolvedTarget];
        return;
    }

    self.forgeIconDropBusy = YES;
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        NSTask *task = [[NSTask alloc] init];
        task.launchPath = @"/bin/sh";
        task.arguments = commandArgs;
        task.environment = [self resolvedCommandEnvironment];

        NSPipe *outPipe = [NSPipe pipe];
        NSPipe *errPipe = [NSPipe pipe];
        task.standardOutput = outPipe;
        task.standardError = errPipe;
        dispatch_semaphore_t doneSemaphore = dispatch_semaphore_create(0);
        task.terminationHandler = ^(NSTask *finishedTask) {
            (void)finishedTask;
            dispatch_semaphore_signal(doneSemaphore);
        };

        @try {
            [task launch];
        } @catch (NSException *exception) {
            NSDictionary *payload = @{
                @"ok": @NO,
                @"itemKey": itemKey ?: @"",
                @"imagePath": trimmedPath ?: @"",
                @"stdout": @"",
                @"stderr": @"",
                @"exitCode": @1,
                @"error": [NSString stringWithFormat:@"Failed to launch icon drop command: %@", exception.reason ?: @"unknown error"]
            };
            dispatch_async(dispatch_get_main_queue(), ^{
                self.forgeIconDropBusy = NO;
                [self dispatchForgeHostCallbackNamed:@"forgeHostIconDropResult" payload:payload toWebView:resolvedTarget];
            });
            return;
        }

        dispatch_semaphore_wait(doneSemaphore, DISPATCH_TIME_FOREVER);

        NSData *outData = [[outPipe fileHandleForReading] readDataToEndOfFile];
        NSData *errData = [[errPipe fileHandleForReading] readDataToEndOfFile];
        NSString *stdout = [[NSString alloc] initWithData:outData encoding:NSUTF8StringEncoding] ?: @"";
        NSString *stderr = [[NSString alloc] initWithData:errData encoding:NSUTF8StringEncoding] ?: @"";
        int exitCode = [task terminationStatus];

        NSMutableDictionary *payload = [@{
            @"ok": @(exitCode == 0),
            @"itemKey": itemKey ?: @"",
            @"imagePath": trimmedPath ?: @"",
            @"stdout": stdout,
            @"stderr": stderr,
            @"exitCode": @(exitCode)
        } mutableCopy];
        if (exitCode != 0) {
            NSString *errorMessage = stderr.length ? stderr : (stdout.length ? stdout : @"Icon drop failed.");
            payload[@"error"] = errorMessage;
        }

        dispatch_async(dispatch_get_main_queue(), ^{
            self.forgeIconDropBusy = NO;
            [self dispatchForgeHostCallbackNamed:@"forgeHostIconDropResult" payload:payload toWebView:resolvedTarget];
        });
    });
}

- (void)clearFavoriteTrackHotkeyRegistration {
    if (self.favoriteTrackHotKeyRef) {
        UnregisterEventHotKey(self.favoriteTrackHotKeyRef);
        self.favoriteTrackHotKeyRef = NULL;
    }
}

- (BOOL)registerFavoriteTrackHotkey:(NSString *)hotkey errorMessage:(NSString **)errorMessage {
    [self clearFavoriteTrackHotkeyRegistration];
    NSString *trimmed = [[NSString stringWithString:(hotkey ?: @"")] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (trimmed.length == 0) {
        return YES;
    }

    if (!self.favoriteTrackHotKeyHandlerRef) {
        EventTypeSpec eventType;
        eventType.eventClass = kEventClassKeyboard;
        eventType.eventKind = kEventHotKeyPressed;
        OSStatus installStatus = InstallEventHandler(GetApplicationEventTarget(),
                                                     WizardryHandleGlobalHotKey,
                                                     1,
                                                     &eventType,
                                                     (__bridge void *)self,
                                                     &_favoriteTrackHotKeyHandlerRef);
        if (installStatus != noErr) {
            if (errorMessage) {
                *errorMessage = [NSString stringWithFormat:@"InstallEventHandler failed (%d)", (int)installStatus];
            }
            return NO;
        }
    }

    NSMutableArray<NSString *> *tokens = [NSMutableArray array];
    for (NSString *part in [trimmed componentsSeparatedByString:@"+"]) {
        NSString *token = [[part stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]] uppercaseString];
        if (token.length) [tokens addObject:token];
    }
    if (tokens.count == 0) {
        if (errorMessage) *errorMessage = @"Hotkey is empty";
        return NO;
    }

    static NSDictionary<NSString *, NSNumber *> *keyMap;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        keyMap = @{
            @"A": @0, @"S": @1, @"D": @2, @"F": @3, @"H": @4, @"G": @5, @"Z": @6, @"X": @7, @"C": @8, @"V": @9, @"B": @11,
            @"Q": @12, @"W": @13, @"E": @14, @"R": @15, @"Y": @16, @"T": @17,
            @"1": @18, @"2": @19, @"3": @20, @"4": @21, @"6": @22, @"5": @23, @"=": @24, @"9": @25, @"7": @26, @"-": @27, @"8": @28, @"0": @29,
            @"]": @30, @"O": @31, @"U": @32, @"[": @33, @"I": @34, @"P": @35, @"ENTER": @36, @"RETURN": @36,
            @"L": @37, @"J": @38, @"'": @39, @"K": @40, @";": @41, @"\\": @42, @",": @43, @"/": @44, @"N": @45, @"M": @46, @".": @47,
            @"TAB": @48, @"SPACE": @49, @"`": @50, @"BACKSPACE": @51, @"DELETE": @51, @"ESCAPE": @53, @"ESC": @53,
            @"F1": @122, @"F2": @120, @"F3": @99, @"F4": @118, @"F5": @96, @"F6": @97, @"F7": @98, @"F8": @100, @"F9": @101, @"F10": @109, @"F11": @103, @"F12": @111
        };
    });

    UInt32 modifiers = 0;
    NSString *keyToken = @"";
    for (NSString *token in tokens) {
        if ([token isEqualToString:@"CMD"] || [token isEqualToString:@"COMMAND"] || [token isEqualToString:@"META"]) {
            modifiers |= cmdKey;
            continue;
        }
        if ([token isEqualToString:@"CTRL"] || [token isEqualToString:@"CONTROL"]) {
            modifiers |= controlKey;
            continue;
        }
        if ([token isEqualToString:@"ALT"] || [token isEqualToString:@"OPTION"] || [token isEqualToString:@"OPT"]) {
            modifiers |= optionKey;
            continue;
        }
        if ([token isEqualToString:@"SHIFT"]) {
            modifiers |= shiftKey;
            continue;
        }
        keyToken = token;
    }

    if (modifiers == 0 || keyToken.length == 0) {
        if (errorMessage) *errorMessage = @"Hotkey must include at least one modifier and one key";
        return NO;
    }

    NSNumber *keyCodeNumber = keyMap[keyToken];
    if (!keyCodeNumber) {
        if (errorMessage) *errorMessage = [NSString stringWithFormat:@"Unsupported hotkey key '%@'", keyToken];
        return NO;
    }

    EventHotKeyID hotKeyID;
    hotKeyID.signature = 'WSHK';
    hotKeyID.id = 1;
    OSStatus registerStatus = RegisterEventHotKey((UInt32)[keyCodeNumber unsignedIntValue],
                                                  modifiers,
                                                  hotKeyID,
                                                  GetApplicationEventTarget(),
                                                  0,
                                                  &_favoriteTrackHotKeyRef);
    if (registerStatus != noErr) {
        if (errorMessage) {
            *errorMessage = [NSString stringWithFormat:@"RegisterEventHotKey failed (%d)", (int)registerStatus];
        }
        return NO;
    }

    return YES;
}

- (NSString *)readConfigValueForKey:(NSString *)key fromFile:(NSString *)filePath {
    if (!key.length || !filePath.length) {
        return @"";
    }
    NSError *error = nil;
    NSString *content = [NSString stringWithContentsOfFile:filePath encoding:NSUTF8StringEncoding error:&error];
    if (!content.length || error) {
        return @"";
    }
    NSArray<NSString *> *lines = [content componentsSeparatedByCharactersInSet:[NSCharacterSet newlineCharacterSet]];
    NSString *prefix = [key stringByAppendingString:@"="];
    for (NSString *line in lines) {
        if ([line hasPrefix:prefix]) {
            return [line substringFromIndex:prefix.length];
        }
    }
    return @"";
}

- (NSString *)resolvedWizardryAppsRoot {
    NSString *envRoot = [[[NSProcessInfo processInfo] environment] objectForKey:@"WIZARDRY_APPS_ROOT"];
    if (envRoot.length && [[NSFileManager defaultManager] fileExistsAtPath:envRoot]) {
        return envRoot;
    }

    NSString *rootFile = [[[self.appPath stringByDeletingLastPathComponent] stringByAppendingPathComponent:@"wizardry-apps-root.txt"] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    NSError *error = nil;
    NSString *rootFromFile = [[NSString stringWithContentsOfFile:rootFile encoding:NSUTF8StringEncoding error:&error] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (rootFromFile.length && [[NSFileManager defaultManager] fileExistsAtPath:rootFromFile]) {
        return rootFromFile;
    }

    NSString *bundleRootFile = [[[NSBundle mainBundle] resourcePath] stringByAppendingPathComponent:@"wizardry-apps-root.txt"];
    NSString *rootFromBundle = [[NSString stringWithContentsOfFile:bundleRootFile encoding:NSUTF8StringEncoding error:nil] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (rootFromBundle.length && [[NSFileManager defaultManager] fileExistsAtPath:rootFromBundle]) {
        return rootFromBundle;
    }

    return @"";
}

- (NSString *)resolvedSharedThemeFileForTheme:(NSString *)themeName {
    NSString *cleanTheme = [[themeName ?: @"" stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]] lowercaseString];
    if (!cleanTheme.length) {
        cleanTheme = @"psionic";
    }

    NSString *appThemePath = [[self.appPath stringByAppendingPathComponent:@"themes"] stringByAppendingPathComponent:[cleanTheme stringByAppendingString:@".css"]];
    if ([[NSFileManager defaultManager] fileExistsAtPath:appThemePath]) {
        return appThemePath;
    }

    NSString *repoRoot = [self resolvedWizardryAppsRoot];
    if (repoRoot.length) {
        NSArray<NSString *> *sharedThemeRoots = @[
            [repoRoot stringByAppendingPathComponent:@"templates/web/.themes"],
            [repoRoot stringByAppendingPathComponent:@"web/.themes"]
        ];
        for (NSString *themeRoot in sharedThemeRoots) {
            NSString *sharedThemePath = [[themeRoot stringByAppendingPathComponent:cleanTheme] stringByAppendingString:@".css"];
            if ([[NSFileManager defaultManager] fileExistsAtPath:sharedThemePath]) {
                return sharedThemePath;
            }
        }
    }

    return @"";
}

- (NSColor *)parseCSSColorToken:(NSString *)token {
    NSString *raw = [[token ?: @"" stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]] lowercaseString];
    if (!raw.length) {
        return nil;
    }

    if ([raw hasPrefix:@"#"]) {
        NSString *hex = [raw substringFromIndex:1];
        unsigned int value = 0;
        if (hex.length == 3) {
            NSString *expanded = [NSString stringWithFormat:@"%C%C%C%C%C%C",
                                  [hex characterAtIndex:0], [hex characterAtIndex:0],
                                  [hex characterAtIndex:1], [hex characterAtIndex:1],
                                  [hex characterAtIndex:2], [hex characterAtIndex:2]];
            hex = expanded;
        }
        if (hex.length == 6 && [[NSScanner scannerWithString:hex] scanHexInt:&value]) {
            CGFloat r = ((value >> 16) & 0xFF) / 255.0;
            CGFloat g = ((value >> 8) & 0xFF) / 255.0;
            CGFloat b = (value & 0xFF) / 255.0;
            return [NSColor colorWithSRGBRed:r green:g blue:b alpha:1.0];
        }
        return nil;
    }

    NSRange rgbOpen = [raw rangeOfString:@"rgb("];
    if (rgbOpen.location == 0 && [raw hasSuffix:@")"]) {
        NSString *inside = [raw substringWithRange:NSMakeRange(4, raw.length - 5)];
        NSArray<NSString *> *parts = [inside componentsSeparatedByString:@","];
        if (parts.count == 3) {
            CGFloat r = [[parts[0] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]] doubleValue] / 255.0;
            CGFloat g = [[parts[1] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]] doubleValue] / 255.0;
            CGFloat b = [[parts[2] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]] doubleValue] / 255.0;
            return [NSColor colorWithSRGBRed:MAX(0.0, MIN(1.0, r))
                                       green:MAX(0.0, MIN(1.0, g))
                                        blue:MAX(0.0, MIN(1.0, b))
                                       alpha:1.0];
        }
    }

    return nil;
}

- (NSDictionary<NSString *, NSString *> *)readThemeVariablesFromFile:(NSString *)themeFile {
    if (!themeFile.length) {
        return @{};
    }
    NSError *error = nil;
    NSString *css = [NSString stringWithContentsOfFile:themeFile encoding:NSUTF8StringEncoding error:&error];
    if (!css.length || error) {
        return @{};
    }

    NSRegularExpression *regex = [NSRegularExpression regularExpressionWithPattern:@"--([a-z0-9_-]+)\\s*:\\s*([^;]+);" options:NSRegularExpressionCaseInsensitive error:nil];
    NSArray<NSTextCheckingResult *> *matches = [regex matchesInString:css options:0 range:NSMakeRange(0, css.length)];
    NSMutableDictionary<NSString *, NSString *> *out = [NSMutableDictionary dictionaryWithCapacity:matches.count];
    for (NSTextCheckingResult *match in matches) {
        if (match.numberOfRanges < 3) {
            continue;
        }
        NSRange keyRange = [match rangeAtIndex:1];
        NSRange valueRange = [match rangeAtIndex:2];
        if (keyRange.location == NSNotFound || valueRange.location == NSNotFound) {
            continue;
        }
        NSString *key = [[css substringWithRange:keyRange] lowercaseString];
        NSString *value = [[css substringWithRange:valueRange] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        if (key.length && value.length) {
            out[key] = value;
        }
    }
    return out;
}

- (void)loadPrioritiesBootPalette {
    NSString *xdgConfig = [[[NSProcessInfo processInfo] environment] objectForKey:@"XDG_CONFIG_HOME"];
    NSString *configDir = xdgConfig.length
        ? [xdgConfig stringByAppendingPathComponent:@"wizardry-apps/priorities"]
        : [NSHomeDirectory() stringByAppendingPathComponent:@".config/wizardry-apps/priorities"];
    NSString *configFile = [configDir stringByAppendingPathComponent:@"config"];

    NSString *theme = [[self readConfigValueForKey:@"theme" fromFile:configFile] lowercaseString];
    if (!theme.length) {
        theme = @"psionic";
    }
    NSCharacterSet *allowed = [NSCharacterSet characterSetWithCharactersInString:@"abcdefghijklmnopqrstuvwxyz0123456789_-"];
    if ([[theme stringByTrimmingCharactersInSet:allowed] length] > 0) {
        theme = @"psionic";
    }

    NSString *themeFile = [self resolvedSharedThemeFileForTheme:theme];
    NSDictionary<NSString *, NSString *> *vars = [self readThemeVariablesFromFile:themeFile];
    NSColor *bg = [self parseCSSColorToken:vars[@"bg"]];
    NSColor *text = [self parseCSSColorToken:vars[@"text"]];
    NSColor *muted = [self parseCSSColorToken:vars[@"light-text"]];

    self.prioritiesBootBgColor = bg ?: [NSColor whiteColor];
    self.prioritiesBootTextColor = muted ?: text ?: [NSColor colorWithSRGBRed:0.42 green:0.45 blue:0.50 alpha:1.0];
}

- (void)loadForgeBootPalette {
    NSString *xdgConfig = [[[NSProcessInfo processInfo] environment] objectForKey:@"XDG_CONFIG_HOME"];
    NSString *configFile = xdgConfig.length
        ? [xdgConfig stringByAppendingPathComponent:@"wizardry-apps/forge-ui.conf"]
        : [NSHomeDirectory() stringByAppendingPathComponent:@".config/wizardry-apps/forge-ui.conf"];

    NSString *theme = [[self readConfigValueForKey:@"theme" fromFile:configFile] lowercaseString];
    if (!theme.length) {
        theme = @"psionic";
    }
    NSCharacterSet *allowed = [NSCharacterSet characterSetWithCharactersInString:@"abcdefghijklmnopqrstuvwxyz0123456789_-"];
    if ([[theme stringByTrimmingCharactersInSet:allowed] length] > 0) {
        theme = @"psionic";
    }

    NSString *themeFile = [self resolvedSharedThemeFileForTheme:theme];
    NSDictionary<NSString *, NSString *> *vars = [self readThemeVariablesFromFile:themeFile];
    NSColor *bg = [self parseCSSColorToken:vars[@"bg"]];
    NSColor *text = [self parseCSSColorToken:vars[@"text"]];
    NSColor *muted = [self parseCSSColorToken:vars[@"light-text"]];

    self.prioritiesBootBgColor = bg ?: [NSColor colorWithSRGBRed:0.925 green:0.918 blue:0.957 alpha:1.0];
    self.prioritiesBootTextColor = muted ?: text ?: [NSColor colorWithSRGBRed:0.42 green:0.45 blue:0.50 alpha:1.0];
}

- (void)loadArtificerBootPalette {
    NSString *xdgConfig = [[[NSProcessInfo processInfo] environment] objectForKey:@"XDG_CONFIG_HOME"];
    NSString *configFile = xdgConfig.length
        ? [xdgConfig stringByAppendingPathComponent:@"wizardry-apps/artificer-ui.conf"]
        : [NSHomeDirectory() stringByAppendingPathComponent:@".config/wizardry-apps/artificer-ui.conf"];

    NSString *theme = [[self readConfigValueForKey:@"theme" fromFile:configFile] lowercaseString];
    if (!theme.length) {
        theme = @"psionic";
    }
    NSCharacterSet *allowed = [NSCharacterSet characterSetWithCharactersInString:@"abcdefghijklmnopqrstuvwxyz0123456789_-"];
    if ([[theme stringByTrimmingCharactersInSet:allowed] length] > 0) {
        theme = @"psionic";
    }

    NSString *themeFile = @"";
    NSString *appThemePath = [[self.appPath stringByAppendingPathComponent:@"themes"] stringByAppendingPathComponent:[theme stringByAppendingString:@".css"]];
    if ([[NSFileManager defaultManager] fileExistsAtPath:appThemePath]) {
        themeFile = appThemePath;
    } else {
        NSString *repoRoot = [self.appPath stringByDeletingLastPathComponent];
        repoRoot = [repoRoot stringByDeletingLastPathComponent];
        NSString *repoThemePath = [[[repoRoot stringByAppendingPathComponent:@"web/artificer/static/themes"] stringByAppendingPathComponent:theme] stringByAppendingString:@".css"];
        if ([[NSFileManager defaultManager] fileExistsAtPath:repoThemePath]) {
            themeFile = repoThemePath;
        }
    }

    NSDictionary<NSString *, NSString *> *vars = [self readThemeVariablesFromFile:themeFile];
    NSColor *bg = [self parseCSSColorToken:vars[@"bg"]];
    NSColor *text = [self parseCSSColorToken:vars[@"text"]];
    NSColor *muted = [self parseCSSColorToken:vars[@"light-text"]];

    self.prioritiesBootBgColor = bg ?: [NSColor colorWithSRGBRed:0.925 green:0.918 blue:0.957 alpha:1.0];
    self.prioritiesBootTextColor = muted ?: text ?: [NSColor colorWithSRGBRed:0.365 green:0.392 blue:0.525 alpha:1.0];
}

- (void)loadSerenityBootPalette {
    NSString *theme = @"athenian";
    NSString *themeFile = [[self.appPath stringByAppendingPathComponent:@"themes"] stringByAppendingPathComponent:[theme stringByAppendingString:@".css"]];
    NSDictionary<NSString *, NSString *> *vars = [self readThemeVariablesFromFile:themeFile];
    NSColor *bg = [self parseCSSColorToken:vars[@"bg"]];
    NSColor *text = [self parseCSSColorToken:vars[@"text"]];
    NSColor *muted = [self parseCSSColorToken:vars[@"light-text"]];

    self.prioritiesBootBgColor = bg ?: [NSColor colorWithSRGBRed:0.949 green:0.965 blue:0.949 alpha:1.0];
    self.prioritiesBootTextColor = muted ?: text ?: [NSColor colorWithSRGBRed:0.361 green:0.431 blue:0.388 alpha:1.0];
}

- (void)loadCounterspellBootPalette {
    NSString *styleFile = [self.appPath stringByAppendingPathComponent:@"style.css"];
    NSDictionary<NSString *, NSString *> *vars = [self readThemeVariablesFromFile:styleFile];
    NSColor *bg = [self parseCSSColorToken:vars[@"bg"]];
    NSColor *text = [self parseCSSColorToken:vars[@"ink"]];
    NSColor *muted = [self parseCSSColorToken:vars[@"muted"]];

    self.prioritiesBootBgColor = bg ?: [NSColor colorWithSRGBRed:0.961 green:0.937 blue:0.890 alpha:1.0];
    self.prioritiesBootTextColor = muted ?: text ?: [NSColor colorWithSRGBRed:0.427 green:0.357 blue:0.314 alpha:1.0];
}

- (void)showNativeBootSplashInView:(NSView *)rootView {
    if (!rootView || self.nativeBootSplashView) {
        return;
    }

    NSView *overlay = [[NSView alloc] initWithFrame:rootView.bounds];
    overlay.autoresizingMask = (NSViewWidthSizable | NSViewHeightSizable);
    overlay.wantsLayer = YES;
    NSColor *bg = self.prioritiesBootBgColor ?: [NSColor whiteColor];
    overlay.layer.backgroundColor = [bg CGColor];

    NSImage *logoImage = self.appIconImage;
    WizardrySquircleImageView *logoView = [[WizardrySquircleImageView alloc] initWithFrame:NSZeroRect];
    logoView.imageAlignment = NSImageAlignCenter;
    logoView.imageScaling = NSImageScaleProportionallyUpOrDown;
    logoView.translatesAutoresizingMaskIntoConstraints = NO;
    logoView.wantsLayer = YES;
    logoView.layer.masksToBounds = YES;
    if (logoImage) {
        logoView.image = logoImage;
    } else {
        logoView.image = nil;
    }

    NSStackView *stack = [[NSStackView alloc] initWithFrame:NSZeroRect];
    stack.orientation = NSUserInterfaceLayoutOrientationHorizontal;
    stack.alignment = NSLayoutAttributeCenterY;
    stack.spacing = 0.0;
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    [stack addArrangedSubview:logoView];

    [overlay addSubview:stack];
    CGFloat logoSize = self.bootSplashLogoSize > 0.0 ? self.bootSplashLogoSize : 192.0;
    [NSLayoutConstraint activateConstraints:@[
        [logoView.widthAnchor constraintEqualToConstant:logoSize],
        [logoView.heightAnchor constraintEqualToConstant:logoSize],
        [stack.centerXAnchor constraintEqualToAnchor:overlay.centerXAnchor],
        [stack.centerYAnchor constraintEqualToAnchor:overlay.centerYAnchor]
    ]];

    [rootView addSubview:overlay];
    self.nativeBootSplashView = overlay;

    // Failsafe: never leave the native splash up forever if the web app cannot
    // notify readiness (for example when startup bridge bootstrap fails).
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(20.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        if (self.nativeBootSplashView == overlay) {
            [self hideNativeBootSplash];
        }
    });
}

- (void)hideNativeBootSplash {
    if (!self.nativeBootSplashView) {
        return;
    }
    NSView *overlay = self.nativeBootSplashView;
    self.nativeBootSplashView = nil;
    [overlay removeFromSuperview];
}

- (BOOL)isStonrApp {
    NSString *slug = [[[self.appSlug ?: @"" lowercaseString] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]] copy];
    if ([slug isEqualToString:@"stonr"] || [slug hasPrefix:@"stonr-"] || [slug hasPrefix:@"stonr_"]) {
        return YES;
    }
    return [self stonrBackendScriptPath].length > 0;
}

- (BOOL)isArtificerApp {
    NSString *slug = [[[self.appSlug ?: @"" lowercaseString] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]] copy];
    return [slug isEqualToString:@"artificer"] || [slug isEqualToString:@"artificer-native"];
}

- (BOOL)isOpenCodeDesktopApp {
    NSString *slug = [[[self.appSlug ?: @"" lowercaseString] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]] copy];
    return [slug isEqualToString:@"opencode-desktop"] || [slug isEqualToString:@"opencode"];
}

- (BOOL)isMatchbookApp {
    NSString *slug = [[[self.appSlug ?: @"" lowercaseString] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]] copy];
    return [slug isEqualToString:@"matchbook"];
}

- (BOOL)isBellheimApp {
    NSString *slug = [[[self.appSlug ?: @"" lowercaseString] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]] copy];
    return [slug isEqualToString:@"bellheim"];
}

- (BOOL)isHeadquartersApp {
    NSString *slug = [[[self.appSlug ?: @"" lowercaseString] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]] copy];
    return [slug isEqualToString:@"headquarters"];
}

- (BOOL)syncBellheimBackgroundModeFromConfig {
    if (![self isBellheimApp]) {
        return NO;
    }
    NSString *xdgConfig = [[[NSProcessInfo processInfo] environment] objectForKey:@"XDG_CONFIG_HOME"];
    NSString *configRoot = xdgConfig.length > 0 ? xdgConfig : [NSHomeDirectory() stringByAppendingPathComponent:@".config"];
    NSString *configPath = [[[configRoot stringByAppendingPathComponent:@"wizardry-apps"] stringByAppendingPathComponent:@"bellheim"] stringByAppendingPathComponent:@"config.json"];
    NSData *configData = [NSData dataWithContentsOfFile:configPath];
    if (configData.length <= 0) {
        return NO;
    }
    id parsedConfig = [NSJSONSerialization JSONObjectWithData:configData options:0 error:nil];
    NSDictionary *config = [parsedConfig isKindOfClass:[NSDictionary class]] ? parsedConfig : nil;
    NSDictionary *settings = [config[@"settings"] isKindOfClass:[NSDictionary class]] ? config[@"settings"] : nil;
    NSDictionary *desktop = [settings[@"desktop"] isKindOfClass:[NSDictionary class]] ? settings[@"desktop"] : nil;
    id backgroundMode = desktop[@"backgroundMode"];
    if ([backgroundMode respondsToSelector:@selector(boolValue)] && [backgroundMode boolValue]) {
        self.keepRunningInBackground = YES;
        self.showStatusItem = YES;
        return YES;
    }
    return NO;
}

- (BOOL)syncHeadquartersBackgroundModeFromConfig {
    if (![self isHeadquartersApp]) {
        return NO;
    }
    NSString *xdgConfig = [[[NSProcessInfo processInfo] environment] objectForKey:@"XDG_CONFIG_HOME"];
    NSString *configRoot = xdgConfig.length > 0 ? xdgConfig : [NSHomeDirectory() stringByAppendingPathComponent:@".config"];
    NSString *prefsPath = [[[[configRoot stringByAppendingPathComponent:@"wizardry-apps"] stringByAppendingPathComponent:@"headquarters"] stringByAppendingPathComponent:@"ui-prefs.tsv"] copy];
    NSString *content = [NSString stringWithContentsOfFile:prefsPath encoding:NSUTF8StringEncoding error:nil];
    if (!content.length) {
        return NO;
    }
    BOOL foundBackground = NO;
    BOOL foundStatusItem = NO;
    BOOL keepRunning = NO;
    BOOL showStatusItem = NO;
    NSArray<NSString *> *lines = [content componentsSeparatedByCharactersInSet:[NSCharacterSet newlineCharacterSet]];
    for (NSString *line in lines) {
        NSRange delimiter = [line rangeOfString:@"\t"];
        if (delimiter.location == NSNotFound || delimiter.location == 0) {
            continue;
        }
        NSString *key = [[line substringToIndex:delimiter.location] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        NSString *value = [[[line substringFromIndex:(delimiter.location + 1)] lowercaseString] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        BOOL truthy = [@[@"1", @"true", @"yes", @"on"] containsObject:value];
        if ([key isEqualToString:@"desktop_background_mode"]) {
            foundBackground = YES;
            keepRunning = truthy;
        } else if ([key isEqualToString:@"desktop_menu_bar_icon"]) {
            foundStatusItem = YES;
            showStatusItem = truthy;
        }
    }
    if (!foundBackground && !foundStatusItem) {
        return NO;
    }
    BOOL enabled = keepRunning || showStatusItem;
    self.keepRunningInBackground = enabled;
    self.showStatusItem = enabled;
    return enabled;
}

- (NSString *)stonrBackendScriptPath {
    if (!self.appPath.length) {
        return @"";
    }
    NSString *scriptPath = [[self.appPath stringByAppendingPathComponent:@"scripts"] stringByAppendingPathComponent:@"stonr-control-backend.sh"];
    if ([[NSFileManager defaultManager] fileExistsAtPath:scriptPath]) {
        return scriptPath;
    }
    return @"";
}

- (NSString *)matchbookPrefsPath {
    return wizardryMatchbookPrefsPath();
}

- (NSDictionary<NSString *, NSString *> *)dictionaryFromKeyValueBlob:(NSString *)blob {
    NSMutableDictionary<NSString *, NSString *> *result = [NSMutableDictionary dictionary];
    NSString *text = [NSString stringWithFormat:@"%@", blob ?: @""];
    NSArray<NSString *> *lines = [text componentsSeparatedByCharactersInSet:[NSCharacterSet newlineCharacterSet]];
    for (NSString *line in lines) {
        NSRange delimiter = [line rangeOfString:@"="];
        if (delimiter.location == NSNotFound || delimiter.location == 0) {
            continue;
        }
        NSString *key = [[line substringToIndex:delimiter.location] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        NSString *value = [line substringFromIndex:(delimiter.location + 1)];
        if (!key.length) {
            continue;
        }
        result[key] = value ?: @"";
    }
    return result;
}

- (int)runCommandWithLaunchPath:(NSString *)launchPath
                       arguments:(NSArray<NSString *> *)arguments
                          stdout:(NSString **)stdout
                          stderr:(NSString **)stderr
{
    if (stdout) {
        *stdout = @"";
    }
    if (stderr) {
        *stderr = @"";
    }
    if (!launchPath.length) {
        if (stderr) {
            *stderr = @"missing launch path";
        }
        return 1;
    }
    NSTask *task = [[NSTask alloc] init];
    task.launchPath = launchPath;
    task.arguments = arguments ?: @[];
    task.environment = [self resolvedCommandEnvironment];

    NSPipe *outPipe = [NSPipe pipe];
    NSPipe *errPipe = [NSPipe pipe];
    task.standardOutput = outPipe;
    task.standardError = errPipe;
    dispatch_semaphore_t doneSemaphore = dispatch_semaphore_create(0);
    task.terminationHandler = ^(NSTask *finishedTask) {
        (void)finishedTask;
        dispatch_semaphore_signal(doneSemaphore);
    };

    @try {
        [task launch];
    } @catch (NSException *exception) {
        if (stderr) {
            *stderr = [NSString stringWithFormat:@"failed to launch command: %@", exception.reason ?: @"unknown error"];
        }
        return 1;
    }

    dispatch_group_t streamGroup = dispatch_group_create();
    dispatch_queue_t streamQueue = dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0);
    __block NSData *outData = [NSData data];
    __block NSData *errData = [NSData data];
    dispatch_group_async(streamGroup, streamQueue, ^{
        NSData *captured = [[outPipe fileHandleForReading] readDataToEndOfFile];
        outData = captured ?: [NSData data];
    });
    dispatch_group_async(streamGroup, streamQueue, ^{
        NSData *captured = [[errPipe fileHandleForReading] readDataToEndOfFile];
        errData = captured ?: [NSData data];
    });

    dispatch_semaphore_wait(doneSemaphore, DISPATCH_TIME_FOREVER);
    dispatch_group_wait(streamGroup, DISPATCH_TIME_FOREVER);
    NSString *capturedStdout = [[NSString alloc] initWithData:outData encoding:NSUTF8StringEncoding] ?: @"";
    NSString *capturedStderr = [[NSString alloc] initWithData:errData encoding:NSUTF8StringEncoding] ?: @"";
    if (stdout) {
        *stdout = capturedStdout;
    }
    if (stderr) {
        *stderr = capturedStderr;
    }
    int status = [task terminationStatus];
    return status;
}

- (NSDictionary<NSString *, NSString *> *)stonrRelayStatusSnapshot {
    NSString *scriptPath = [self stonrBackendScriptPath];
    if (!scriptPath.length) {
        return @{};
    }
    NSString *stdout = @"";
    NSString *stderr = @"";
    int exitCode = [self runCommandWithLaunchPath:@"/bin/sh"
                                        arguments:@[scriptPath, @"relay-status"]
                                           stdout:&stdout
                                           stderr:&stderr];
    if (exitCode != 0) {
        if (stderr.length) {
            NSLog(@"Stonr status command failed: %@", stderr);
        }
        return @{};
    }
    NSDictionary<NSString *, NSString *> *parsed = [self dictionaryFromKeyValueBlob:stdout];
    return parsed ?: @{};
}

- (void)dispatchStonrMenuAction:(NSString *)actionName {
    if (![self isStonrApp] || !self.webView || !actionName.length) {
        return;
    }
    NSString *escapedAction = [[actionName stringByReplacingOccurrencesOfString:@"\\" withString:@"\\\\"]
        stringByReplacingOccurrencesOfString:@"'" withString:@"\\'"];
    NSString *js = [NSString stringWithFormat:@"if (window && typeof window.stonrHostAction === 'function') { window.stonrHostAction('%@'); }", escapedAction];
    [self.webView evaluateJavaScript:js completionHandler:^(id result, NSError *error) {
        (void)result;
        if (error) {
            NSLog(@"Stonr host action dispatch error: %@", error);
        }
    }];
}

- (void)dispatchArtificerMenuAction:(NSString *)actionName payload:(NSDictionary *)payload {
    if (![self isArtificerApp] || !self.webView || !actionName.length) {
        return;
    }
    NSString *escapedAction = [[actionName stringByReplacingOccurrencesOfString:@"\\" withString:@"\\\\"]
        stringByReplacingOccurrencesOfString:@"'" withString:@"\\'"];
    NSString *payloadJson = @"null";
    if ([payload isKindOfClass:[NSDictionary class]] && payload.count) {
        NSData *payloadData = [NSJSONSerialization dataWithJSONObject:payload options:0 error:nil];
        NSString *rawPayload = payloadData ? [[NSString alloc] initWithData:payloadData encoding:NSUTF8StringEncoding] : nil;
        if (rawPayload.length) {
            payloadJson = rawPayload;
        }
    }
    NSString *js = [NSString stringWithFormat:@"if (window && typeof window.artificerHostAction === 'function') { window.artificerHostAction('%@', %@); }", escapedAction, payloadJson];
    [self.webView evaluateJavaScript:js completionHandler:^(id result, NSError *error) {
        (void)result;
        if (error) {
            NSLog(@"Artificer host action dispatch error: %@", error);
        }
    }];
}

- (void)dispatchMatchbookMenuAction:(NSString *)actionName {
    if (![self isMatchbookApp] || !self.webView || !actionName.length) {
        return;
    }
    NSString *escapedAction = [[actionName stringByReplacingOccurrencesOfString:@"\\" withString:@"\\\\"]
        stringByReplacingOccurrencesOfString:@"'" withString:@"\\'"];
    NSString *js = [NSString stringWithFormat:@"if (window && typeof window.matchbookHostAction === 'function') { window.matchbookHostAction('%@'); }", escapedAction];
    [self.webView evaluateJavaScript:js completionHandler:^(id result, NSError *error) {
        (void)result;
        if (error) {
            NSLog(@"Matchbook host action dispatch error: %@", error);
        }
    }];
}

- (void)runStonrBackendCommandAsync:(NSString *)command actionLabel:(NSString *)actionLabel {
    if (![self isStonrApp] || !command.length) {
        return;
    }
    NSString *scriptPath = [self stonrBackendScriptPath];
    if (!scriptPath.length) {
        return;
    }
    self.stonrStatusCommandInFlight = YES;
    self.stonrStatusCommandLabel = actionLabel.length ? actionLabel : @"Running command...";
    [self updateStatusItemVisibility];

    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        NSString *stdout = @"";
        NSString *stderr = @"";
        int exitCode = [self runCommandWithLaunchPath:@"/bin/sh"
                                            arguments:@[scriptPath, command]
                                               stdout:&stdout
                                               stderr:&stderr];
        NSDictionary<NSString *, NSString *> *nextStatus = [self stonrRelayStatusSnapshot];
        dispatch_async(dispatch_get_main_queue(), ^{
            self.stonrStatusCommandInFlight = NO;
            self.stonrStatusCommandLabel = @"";
            if (nextStatus.count) {
                self.stonrStatusSnapshot = nextStatus;
            }
            [self updateStatusItemVisibility];
            [self dispatchStonrMenuAction:@"refresh"];
            if (exitCode != 0) {
                NSLog(@"Stonr tray command '%@' failed (exit %d): %@%@", command, exitCode, stderr ?: @"", stdout.length ? [NSString stringWithFormat:@"\n%@", stdout] : @"");
            }
        });
    });
}

- (void)nativeStonrToggleRelayFromStatusItem:(id)sender {
    (void)sender;
    NSString *statusValue = self.stonrStatusSnapshot[@"status"];
    NSString *status = [statusValue.length ? statusValue : @"" lowercaseString];
    BOOL running = [status isEqualToString:@"running"];
    [self runStonrBackendCommandAsync:(running ? @"relay-stop" : @"relay-start")
                          actionLabel:(running ? @"Stopping relay..." : @"Starting relay...")];
}

- (void)nativeStonrOpenStoreRootFromStatusItem:(id)sender {
    (void)sender;
    [self runStonrBackendCommandAsync:@"open-store-root" actionLabel:@"Opening relay folder..."];
}

- (void)nativeStonrOpenLogFromStatusItem:(id)sender {
    (void)sender;
    NSDictionary<NSString *, NSString *> *snapshot = self.stonrStatusSnapshot;
    if (!snapshot.count) {
        snapshot = [self stonrRelayStatusSnapshot];
    }
    NSString *logPath = [[snapshot[@"log_path"] ?: @"" stringByExpandingTildeInPath] stringByStandardizingPath];
    if (!logPath.length) {
        [self showMainWindow];
        return;
    }
    if (![[NSFileManager defaultManager] fileExistsAtPath:logPath]) {
        [self showMainWindow];
        return;
    }
    NSURL *logURL = [NSURL fileURLWithPath:logPath isDirectory:NO];
    [[NSWorkspace sharedWorkspace] openURL:logURL];
}

- (void)showMainWindow {
    if (!self.window) {
        return;
    }
    self.hostHiddenStartMode = NO;
    if ([self isStonrApp] || [self isArtificerApp] || [self isMatchbookApp] || [self isBellheimApp] || [self isHeadquartersApp]) {
        [NSApp setActivationPolicy:NSApplicationActivationPolicyRegular];
    }
    [self safelyShowMainWindowActivatingApp:YES orderRegardless:NO];
    [self syncStonrActivationPolicy];
    [self updateStatusItemVisibility];
}

- (void)safelyShowMainWindowActivatingApp:(BOOL)activateApp orderRegardless:(BOOL)orderRegardless {
    if (!self.window) {
        return;
    }
    @try {
        if ([self.window isMiniaturized]) {
            [self.window deminiaturize:nil];
        }
        [NSApp unhide:nil];
        [self.window makeKeyAndOrderFront:nil];
        if (orderRegardless) {
            [self.window orderFrontRegardless];
        }
        if (self.webView) {
            [self.window makeFirstResponder:self.webView];
        }
        if (activateApp) {
            NSRunningApplication *currentApp = [NSRunningApplication currentApplication];
            [currentApp activateWithOptions:(NSApplicationActivateIgnoringOtherApps | NSApplicationActivateAllWindows)];
            [NSApp activateIgnoringOtherApps:YES];
        }
    } @catch (NSException *exception) {
        NSLog(@"wizardry-host: skipped unsafe window activation for %@: %@", self.appSlug ?: @"app", exception.reason ?: @"unknown AppKit exception");
    }
}

- (void)syncStonrActivationPolicy {
    if (![self isStonrApp] && ![self isArtificerApp] && ![self isMatchbookApp] && ![self isBellheimApp] && ![self isHeadquartersApp]) {
        return;
    }
    BOOL keepBackground = (self.keepRunningInBackground || self.showStatusItem);
    BOOL hasVisibleMainWindow = (self.window && [self.window isVisible]);
    NSApplicationActivationPolicy targetPolicy = (self.hostHiddenStartMode || (keepBackground && !hasVisibleMainWindow))
                                                     ? NSApplicationActivationPolicyAccessory
                                                     : NSApplicationActivationPolicyRegular;
    if ([NSApp activationPolicy] != targetPolicy) {
        [NSApp setActivationPolicy:targetPolicy];
    }
}

- (BOOL)handleDuplicateLaunchByActivatingExistingInstance {
    NSString *bundleIdentifier = [[NSBundle mainBundle] bundleIdentifier];
    if (!bundleIdentifier.length) {
        return NO;
    }
    pid_t currentPid = [[NSProcessInfo processInfo] processIdentifier];
    NSArray<NSRunningApplication *> *runningApps = [NSRunningApplication runningApplicationsWithBundleIdentifier:bundleIdentifier];
    for (NSRunningApplication *runningApp in runningApps) {
        if (!runningApp || runningApp.processIdentifier == currentPid || runningApp.terminated) {
            continue;
        }
        NSMutableDictionary *userInfo = [NSMutableDictionary dictionary];
        if (self.appSlug.length) {
            userInfo[WizardryHostShowWindowSlugKey] = self.appSlug;
        }
        [[NSDistributedNotificationCenter defaultCenter] postNotificationName:WizardryHostShowWindowNotification
                                                                        object:nil
                                                                      userInfo:userInfo.count ? userInfo : nil
                                                            deliverImmediately:YES];
        [runningApp activateWithOptions:(NSApplicationActivateIgnoringOtherApps | NSApplicationActivateAllWindows)];
        self.explicitQuitRequested = YES;
        [NSApp terminate:nil];
        return YES;
    }
    return NO;
}

- (void)handleDistributedShowWindowRequest:(NSNotification *)notification {
    NSDictionary *info = [notification userInfo];
    NSString *slug = [info isKindOfClass:[NSDictionary class]] ? info[WizardryHostShowWindowSlugKey] : nil;
    if (slug.length > 0 && ![[slug lowercaseString] isEqualToString:[self.appSlug lowercaseString]]) {
        return;
    }
    [self showMainWindow];
}

- (void)openMainWindowFromStatusItem:(id)sender {
    (void)sender;
    [self showMainWindow];
}

- (void)toggleMainWindowFromStatusItem:(id)sender {
    (void)sender;
    if (!self.window) {
        return;
    }
    if ([self.window isVisible]) {
        [self.window orderOut:nil];
        [NSApp hide:nil];
        [self syncStonrActivationPolicy];
        [self updateStatusItemVisibility];
        return;
    }
    [self showMainWindow];
}

- (void)quitFromAppMenu:(id)sender {
    (void)sender;
    [self syncBellheimBackgroundModeFromConfig];
    [self syncHeadquartersBackgroundModeFromConfig];
    if ((self.keepRunningInBackground || self.showStatusItem) && ![self isSystemTerminationRequest]) {
        if (self.window) {
            [self.window orderOut:nil];
        }
        [NSApp hide:nil];
        [self syncStonrActivationPolicy];
        [self updateStatusItemVisibility];
        dispatch_async(dispatch_get_main_queue(), ^{
            if (self.window) {
                [self.window orderOut:nil];
            }
            [NSApp hide:nil];
            [self syncStonrActivationPolicy];
            [self updateStatusItemVisibility];
        });
        return;
    }
    [NSApp terminate:nil];
}

- (void)quitFromStatusItem:(id)sender {
    (void)sender;
    self.explicitQuitRequested = YES;
    [NSApp terminate:nil];
}

- (void)handleWorkspaceWillPowerOff:(NSNotification *)notification {
    (void)notification;
    self.systemTerminationRequested = YES;
}

- (BOOL)isSystemTerminationRequest {
    if (self.systemTerminationRequested) {
        return YES;
    }

    NSAppleEventDescriptor *event = [[NSAppleEventManager sharedAppleEventManager] currentAppleEvent];
    if (!event || event.eventClass != kCoreEventClass || event.eventID != kAEQuitApplication) {
        return NO;
    }

    NSAppleEventDescriptor *reasonDescriptor = [event paramDescriptorForKeyword:kAEQuitReason];
    if (!reasonDescriptor) {
        return NO;
    }

    OSType reason = reasonDescriptor.enumCodeValue;
    if (reason == 0) {
        reason = reasonDescriptor.typeCodeValue;
    }

    return reason == kAEQuitAll
        || reason == kAEShutDown
        || reason == kAERestart
        || reason == kAEReallyLogOut;
}

- (NSImage *)renderedStatusItemImageForRelayState:(NSString *)relayState busy:(BOOL)busy {
    CGFloat side = MAX(14.0, [NSStatusBar systemStatusBar].thickness - 4.0);
    NSImage *rendered = [[NSImage alloc] initWithSize:NSMakeSize(side, side)];
    [rendered lockFocus];
    NSRectFillUsingOperation(NSMakeRect(0.0, 0.0, side, side), NSCompositingOperationClear);
    if ([self isStonrApp]) {
        [[NSColor blackColor] setFill];
        CGFloat stoneWidth = floor(side * 0.70);
        CGFloat stoneHeight = floor(side * 0.44);
        NSRect stoneRect = NSMakeRect(floor((side - stoneWidth) / 2.0),
                                      floor((side - stoneHeight) / 2.0) + 0.5,
                                      stoneWidth,
                                      stoneHeight);
        NSBezierPath *stone = [NSBezierPath bezierPathWithOvalInRect:stoneRect];
        CGFloat outlineStrokeWidth = MAX(1.4, floor(side * 0.12));
        // Match running fill outer bounds to stopped outline outer bounds.
        NSRect runningRect = NSInsetRect(stoneRect, -outlineStrokeWidth * 0.5, -outlineStrokeWidth * 0.5);
        NSBezierPath *runningStone = [NSBezierPath bezierPathWithOvalInRect:runningRect];
        NSString *normalized = [[relayState ?: @"unknown" lowercaseString] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        if (busy) {
            BOOL relayStillRunning = [normalized isEqualToString:@"running"];
            if (relayStillRunning) {
                [runningStone fill];
                [[NSColor whiteColor] setFill];
            } else {
                [stone setLineWidth:outlineStrokeWidth];
                [stone stroke];
                [[NSColor blackColor] setFill];
            }
            CGFloat dotSide = MAX(2.0, floor(side * 0.16));
            NSRect dotRect = NSMakeRect(floor((side - dotSide) / 2.0), floor((side - dotSide) / 2.0), dotSide, dotSide);
            [[NSBezierPath bezierPathWithOvalInRect:dotRect] fill];
        } else if ([normalized isEqualToString:@"running"]) {
            [runningStone fill];
        } else if ([normalized isEqualToString:@"stopped"] || [normalized isEqualToString:@"not running"]) {
            [stone setLineWidth:outlineStrokeWidth];
            [stone stroke];
        } else {
            [runningStone fill];
            [[NSColor whiteColor] set];
            NSBezierPath *slash = [NSBezierPath bezierPath];
            [slash setLineWidth:MAX(1.4, floor(side * 0.10))];
            [slash moveToPoint:NSMakePoint(NSMinX(runningRect) + 2.0, NSMinY(runningRect) + 1.0)];
            [slash lineToPoint:NSMakePoint(NSMaxX(runningRect) - 2.0, NSMaxY(runningRect) - 1.0)];
            [slash stroke];
        }
    } else if ([self isMatchbookApp]) {
        NSDictionary<NSString *, id> *snapshot = [self.matchbookStatusSnapshot isKindOfClass:[NSDictionary class]] ? self.matchbookStatusSnapshot : @{};
        NSString *snapshotStatus = [snapshot[@"status"] isKindOfClass:[NSString class]] ? snapshot[@"status"] : @"disabled";
        NSString *resolvedState = relayState.length ? relayState : snapshotStatus;
        NSString *normalized = [[resolvedState lowercaseString]
            stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        CGFloat inset = MAX(1.0, floor(side * 0.08));
        CGFloat minX = inset;
        CGFloat maxX = side - inset;
        CGFloat minY = inset;
        CGFloat maxY = side - inset;
        CGFloat midX = floor(side * 0.5);
        CGFloat stemWidth = MAX(1.5, floor(side * 0.14));
        CGFloat stemBottom = minY + side * 0.10;
        CGFloat stemTop = minY + side * 0.42;
        CGFloat headRadius = MAX(1.5, floor(side * 0.12));
        CGFloat flameBottomY = stemTop + headRadius * 1.1;
        CGFloat flameTopY = maxY - side * 0.04;
        CGFloat flameHalfWidth = MAX(2.5, floor(side * 0.18));
        NSInteger unreadCount = 0;
        if ([snapshot[@"unread_count"] respondsToSelector:@selector(integerValue)]) {
            unreadCount = [snapshot[@"unread_count"] integerValue];
        }

        NSBezierPath *stem = [NSBezierPath bezierPathWithRoundedRect:NSMakeRect(floor(midX - stemWidth * 0.5), floor(stemBottom), stemWidth, floor(stemTop - stemBottom)) xRadius:stemWidth * 0.45 yRadius:stemWidth * 0.45];
        NSBezierPath *head = [NSBezierPath bezierPathWithOvalInRect:NSMakeRect(floor(midX - headRadius), floor(stemTop - headRadius), headRadius * 2.0, headRadius * 2.0)];
        NSBezierPath *flame = [NSBezierPath bezierPath];
        [flame moveToPoint:NSMakePoint(midX, flameTopY)];
        [flame curveToPoint:NSMakePoint(midX + flameHalfWidth, flameBottomY)
              controlPoint1:NSMakePoint(midX + flameHalfWidth * 0.92, flameTopY - side * 0.07)
              controlPoint2:NSMakePoint(midX + flameHalfWidth * 1.05, flameBottomY - side * 0.16)];
        [flame curveToPoint:NSMakePoint(midX, flameBottomY - side * 0.03)
              controlPoint1:NSMakePoint(midX + flameHalfWidth * 0.45, flameBottomY + side * 0.02)
              controlPoint2:NSMakePoint(midX + flameHalfWidth * 0.12, flameBottomY + side * 0.01)];
        [flame curveToPoint:NSMakePoint(midX - flameHalfWidth, flameBottomY)
              controlPoint1:NSMakePoint(midX - flameHalfWidth * 0.12, flameBottomY + side * 0.01)
              controlPoint2:NSMakePoint(midX - flameHalfWidth * 0.45, flameBottomY + side * 0.02)];
        [flame curveToPoint:NSMakePoint(midX, flameTopY)
              controlPoint1:NSMakePoint(midX - flameHalfWidth * 1.05, flameBottomY - side * 0.16)
              controlPoint2:NSMakePoint(midX - flameHalfWidth * 0.92, flameTopY - side * 0.07)];
        [flame closePath];

        void (^drawBadgeCircle)(CGFloat, CGFloat, CGFloat) = ^(CGFloat cx, CGFloat cy, CGFloat radius) {
            NSBezierPath *badge = [NSBezierPath bezierPathWithOvalInRect:NSMakeRect(cx - radius, cy - radius, radius * 2.0, radius * 2.0)];
            [[NSColor blackColor] setFill];
            [badge fill];
        };

        NSString *activeState = normalized.length ? normalized : @"disabled";
        BOOL lit = [@[@"active", @"running", @"matched"] containsObject:activeState];
        BOOL paused = [activeState isEqualToString:@"paused"];
        BOOL errored = [activeState isEqualToString:@"error"];
        BOOL disabled = [@[@"disabled", @"off", @"stopped"] containsObject:activeState];

        [[NSColor blackColor] setStroke];
        [[NSColor blackColor] setFill];
        [stem fill];
        [head fill];

        if (lit || paused || errored || busy) {
            [flame fill];
        } else {
            [flame setLineWidth:MAX(1.2, floor(side * 0.10))];
            [flame stroke];
        }

        if (disabled) {
            NSBezierPath *slash = [NSBezierPath bezierPath];
            [slash setLineWidth:MAX(1.2, floor(side * 0.09))];
            [slash moveToPoint:NSMakePoint(minX + side * 0.10, maxY - side * 0.08)];
            [slash lineToPoint:NSMakePoint(maxX - side * 0.10, minY + side * 0.08)];
            [slash stroke];
        }

        if (busy) {
            [[NSColor whiteColor] setFill];
            CGFloat dotSide = MAX(1.8, floor(side * 0.14));
            NSRect dotRect = NSMakeRect(floor(midX - dotSide * 0.5), floor(flameBottomY + dotSide * 0.1), dotSide, dotSide);
            [[NSBezierPath bezierPathWithOvalInRect:dotRect] fill];
        }

        if (paused || errored) {
            CGFloat badgeRadius = MAX(2.8, floor(side * 0.18));
            CGFloat badgeX = maxX - badgeRadius;
            CGFloat badgeY = maxY - badgeRadius * 0.85;
            drawBadgeCircle(badgeX, badgeY, badgeRadius);
            [[NSGraphicsContext currentContext] saveGraphicsState];
            [[NSColor clearColor] setFill];
            [[NSColor clearColor] setStroke];
            [NSGraphicsContext currentContext].compositingOperation = NSCompositingOperationClear;
            if (paused) {
                CGFloat barWidth = MAX(1.2, floor(side * 0.07));
                CGFloat barHeight = badgeRadius * 1.2;
                CGFloat gap = MAX(1.0, floor(side * 0.05));
                NSRect leftBar = NSMakeRect(floor(badgeX - gap - barWidth), floor(badgeY - barHeight * 0.5), barWidth, barHeight);
                NSRect rightBar = NSMakeRect(floor(badgeX + gap), floor(badgeY - barHeight * 0.5), barWidth, barHeight);
                [[NSBezierPath bezierPathWithRoundedRect:leftBar xRadius:barWidth * 0.45 yRadius:barWidth * 0.45] fill];
                [[NSBezierPath bezierPathWithRoundedRect:rightBar xRadius:barWidth * 0.45 yRadius:barWidth * 0.45] fill];
            } else {
                NSBezierPath *mark = [NSBezierPath bezierPath];
                [mark setLineWidth:MAX(1.2, floor(side * 0.08))];
                [mark moveToPoint:NSMakePoint(badgeX, badgeY - badgeRadius * 0.40)];
                [mark lineToPoint:NSMakePoint(badgeX, badgeY + badgeRadius * 0.32)];
                [mark stroke];
                [[NSBezierPath bezierPathWithOvalInRect:NSMakeRect(floor(badgeX - 0.8), floor(badgeY - badgeRadius * 0.72), 1.6, 1.6)] fill];
            }
            [[NSGraphicsContext currentContext] restoreGraphicsState];
        } else if (unreadCount > 0) {
            CGFloat badgeRadius = MAX(2.2, floor(side * 0.15));
            CGFloat badgeX = maxX - badgeRadius * 0.8;
            CGFloat badgeY = minY + badgeRadius * 0.95;
            drawBadgeCircle(badgeX, badgeY, badgeRadius);
        }
    } else if ([self isArtificerApp]) {
        NSString *normalized = [[relayState ?: @"idle" lowercaseString] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        CGFloat baseAlpha = [normalized isEqualToString:@"disabled"] ? 0.74 : 1.0;
        NSImage *assetImage = [self artificerStatusItemBaseImageForSide:side alpha:baseAlpha];
        if (assetImage) {
            [assetImage drawInRect:NSMakeRect(0.0, 0.0, side, side)
                          fromRect:NSZeroRect
                         operation:NSCompositingOperationSourceOver
                          fraction:1.0
                    respectFlipped:NO
                             hints:@{ NSImageHintInterpolation: @(NSImageInterpolationHigh) }];
        }
        CGFloat inset = MAX(0.0, floor(side * 0.02));
        NSRect glyphRect = NSInsetRect(NSMakeRect(0.0, 0.0, side, side), inset, inset);
        CGFloat minX = NSMinX(glyphRect);
        CGFloat maxX = NSMaxX(glyphRect);
        CGFloat minY = NSMinY(glyphRect);
        CGFloat maxY = NSMaxY(glyphRect);
        CGFloat midX = NSMidX(glyphRect);
        CGFloat strokeWidth = 2.0;
        CGFloat topPadding = MAX(2.0, floor(side * 0.14 * 2.0) / 2.0);
        CGFloat bottomPadding = MAX(0.5, floor(side * 0.02 * 2.0) / 2.0);
        CGFloat topY = ceil((maxY - topPadding) * 2.0) / 2.0;
        CGFloat maxSegmentByWidth = floor(MIN(midX - minX, maxX - midX) * 2.0) / 2.0;
        CGFloat maxSegmentByHeight = floor(((topY - (minY + bottomPadding)) / 5.0) * 2.0) / 2.0;
        CGFloat segment = MAX(1.5, MIN(maxSegmentByWidth, maxSegmentByHeight));
        CGFloat bottomFootY = topY - segment * 5.0;

        NSPoint upperTop = NSMakePoint(midX, topY);
        NSPoint upperLeft = NSMakePoint(midX - segment, topY - segment);
        NSPoint upperRight = NSMakePoint(midX + segment, topY - segment);
        NSPoint sharedUpperBottom = NSMakePoint(midX, topY - segment * 2.0);
        NSPoint lowerLeft = NSMakePoint(midX - segment, topY - segment * 3.0);
        NSPoint lowerRight = NSMakePoint(midX + segment, topY - segment * 3.0);
        NSPoint lowerBottom = NSMakePoint(midX, topY - segment * 4.0);
        NSPoint leftFoot = NSMakePoint(midX - segment, bottomFootY);
        NSPoint rightFoot = NSMakePoint(midX + segment, bottomFootY);

        NSBezierPath *capTip = [NSBezierPath bezierPath];
        [capTip moveToPoint:upperLeft];
        [capTip lineToPoint:upperTop];
        [capTip lineToPoint:upperRight];

        NSBezierPath *upperCross = [NSBezierPath bezierPath];
        [upperCross moveToPoint:upperLeft];
        [upperCross lineToPoint:sharedUpperBottom];
        [upperCross lineToPoint:lowerRight];

        NSBezierPath *upperCrossMirror = [NSBezierPath bezierPath];
        [upperCrossMirror moveToPoint:upperRight];
        [upperCrossMirror lineToPoint:sharedUpperBottom];
        [upperCrossMirror lineToPoint:lowerLeft];

        NSBezierPath *lowerCross = [NSBezierPath bezierPath];
        [lowerCross moveToPoint:lowerLeft];
        [lowerCross lineToPoint:lowerBottom];
        [lowerCross lineToPoint:rightFoot];

        NSBezierPath *lowerCrossMirror = [NSBezierPath bezierPath];
        [lowerCrossMirror moveToPoint:lowerRight];
        [lowerCrossMirror lineToPoint:lowerBottom];
        [lowerCrossMirror lineToPoint:leftFoot];

        NSArray<NSBezierPath *> *braidStrokes = @[capTip, upperCross, upperCrossMirror, lowerCross, lowerCrossMirror];
        void (^strokeGlyphWithColor)(NSColor *) = ^(NSColor *strokeColor) {
            NSColor *resolvedStrokeColor = strokeColor ? strokeColor : [NSColor blackColor];
            [resolvedStrokeColor setStroke];
            for (NSBezierPath *path in braidStrokes) {
                [path setLineWidth:strokeWidth];
                [path setLineJoinStyle:NSLineJoinStyleMiter];
                [path setLineCapStyle:NSLineCapStyleButt];
                [path setMiterLimit:12.0];
                [path stroke];
            }
        };
        void (^drawBadgeCircle)(CGFloat, CGFloat, CGFloat) = ^(CGFloat cx, CGFloat cy, CGFloat radius) {
            NSBezierPath *badge = [NSBezierPath bezierPathWithOvalInRect:NSMakeRect(cx - radius, cy - radius, radius * 2.0, radius * 2.0)];
            [[NSColor blackColor] setFill];
            [badge fill];
        };

        if (assetImage && ![normalized isEqualToString:@"paused"] && ![normalized isEqualToString:@"error"] && ![normalized isEqualToString:@"disabled"]) {
            // The bundled menu bar icon asset is more legible at real menu bar size
            // than the older stroke-only braid, so use it directly for normal states.
        } else if ([normalized isEqualToString:@"running"]) {
            strokeGlyphWithColor([NSColor blackColor]);
        } else if ([normalized isEqualToString:@"paused"]) {
            strokeGlyphWithColor([NSColor blackColor]);
            CGFloat badgeRadius = MAX(2.8, floor(side * 0.18));
            CGFloat badgeX = maxX - badgeRadius;
            CGFloat badgeY = maxY - badgeRadius * 0.85;
            drawBadgeCircle(badgeX, badgeY, badgeRadius);
            [[NSGraphicsContext currentContext] saveGraphicsState];
            [[NSColor clearColor] setFill];
            [NSGraphicsContext currentContext].compositingOperation = NSCompositingOperationClear;
            CGFloat barWidth = MAX(1.2, floor(side * 0.07));
            CGFloat barHeight = badgeRadius * 1.2;
            CGFloat gap = MAX(1.0, floor(side * 0.05));
            NSRect leftBar = NSMakeRect(floor(badgeX - gap - barWidth), floor(badgeY - barHeight * 0.5), barWidth, barHeight);
            NSRect rightBar = NSMakeRect(floor(badgeX + gap), floor(badgeY - barHeight * 0.5), barWidth, barHeight);
            [[NSBezierPath bezierPathWithRoundedRect:leftBar xRadius:barWidth * 0.45 yRadius:barWidth * 0.45] fill];
            [[NSBezierPath bezierPathWithRoundedRect:rightBar xRadius:barWidth * 0.45 yRadius:barWidth * 0.45] fill];
            [[NSGraphicsContext currentContext] restoreGraphicsState];
        } else if ([normalized isEqualToString:@"error"]) {
            strokeGlyphWithColor([NSColor blackColor]);
            CGFloat badgeRadius = MAX(2.8, floor(side * 0.18));
            CGFloat badgeX = maxX - badgeRadius;
            CGFloat badgeY = maxY - badgeRadius * 0.85;
            drawBadgeCircle(badgeX, badgeY, badgeRadius);
            [[NSGraphicsContext currentContext] saveGraphicsState];
            [[NSColor clearColor] setStroke];
            [[NSColor clearColor] setFill];
            [NSGraphicsContext currentContext].compositingOperation = NSCompositingOperationClear;
            NSBezierPath *mark = [NSBezierPath bezierPath];
            [mark setLineWidth:MAX(1.2, floor(side * 0.08))];
            [mark moveToPoint:NSMakePoint(badgeX, badgeY - badgeRadius * 0.40)];
            [mark lineToPoint:NSMakePoint(badgeX, badgeY + badgeRadius * 0.32)];
            [mark stroke];
            [[NSBezierPath bezierPathWithOvalInRect:NSMakeRect(floor(badgeX - 0.8), floor(badgeY - badgeRadius * 0.72), 1.6, 1.6)] fill];
            [[NSGraphicsContext currentContext] restoreGraphicsState];
        } else {
            NSColor *idleStroke = [normalized isEqualToString:@"disabled"]
                ? [[NSColor blackColor] colorWithAlphaComponent:0.70]
                : [[NSColor blackColor] colorWithAlphaComponent:0.82];
            strokeGlyphWithColor(idleStroke);
            if ([normalized isEqualToString:@"disabled"]) {
                NSBezierPath *slash = [NSBezierPath bezierPath];
                [slash setLineWidth:MAX(1.2, floor(side * 0.09))];
                [slash moveToPoint:NSMakePoint(minX + side * 0.06, maxY - side * 0.06)];
                [slash lineToPoint:NSMakePoint(maxX - side * 0.06, minY + side * 0.06)];
                [[NSColor blackColor] setStroke];
                [slash stroke];
            }
        }
    } else if ([self isHeadquartersApp]) {
        CGFloat inset = MAX(1.0, floor(side * 0.10));
        CGFloat boardSide = side - inset * 2.0;
        CGFloat boardMinX = inset;
        CGFloat boardMinY = inset;
        CGFloat boardMaxX = boardMinX + boardSide;
        CGFloat boardMaxY = boardMinY + boardSide;
        CGFloat cornerSquareSide = MAX(1.7, floor(side * 0.11));
        CGFloat pawnCenterX = floor(side * 0.5);
        CGFloat pawnHeadRadius = MAX(1.6, floor(side * 0.10));
        CGFloat pawnHeadCenterY = boardMinY + boardSide * 0.63;
        CGFloat pawnBodyTopY = pawnHeadCenterY - pawnHeadRadius * 0.92;
        CGFloat pawnShoulderY = boardMinY + boardSide * 0.42;
        CGFloat pawnBaseY = boardMinY + boardSide * 0.20;
        CGFloat pawnFootWidth = boardSide * 0.34;
        CGFloat pawnStemHalfWidth = MAX(1.0, floor(side * 0.06));

        [[NSColor blackColor] setStroke];
        [[NSColor blackColor] setFill];

        NSBezierPath *board = [NSBezierPath bezierPathWithRect:NSMakeRect(boardMinX, boardMinY, boardSide, boardSide)];
        [board setLineWidth:MAX(1.2, floor(side * 0.075))];
        [board stroke];

        NSArray<NSValue *> *cornerSquares = @[
            [NSValue valueWithRect:NSMakeRect(boardMinX - cornerSquareSide * 0.35, boardMaxY - cornerSquareSide * 0.65, cornerSquareSide, cornerSquareSide)],
            [NSValue valueWithRect:NSMakeRect(boardMaxX - cornerSquareSide * 0.65, boardMaxY - cornerSquareSide * 0.65, cornerSquareSide, cornerSquareSide)],
            [NSValue valueWithRect:NSMakeRect(boardMinX - cornerSquareSide * 0.35, boardMinY - cornerSquareSide * 0.35, cornerSquareSide, cornerSquareSide)],
            [NSValue valueWithRect:NSMakeRect(boardMaxX - cornerSquareSide * 0.65, boardMinY - cornerSquareSide * 0.35, cornerSquareSide, cornerSquareSide)]
        ];
        for (NSValue *value in cornerSquares) {
            [[NSBezierPath bezierPathWithRect:[value rectValue]] fill];
        }

        [[NSBezierPath bezierPathWithOvalInRect:NSMakeRect(pawnCenterX - pawnHeadRadius,
                                                           pawnHeadCenterY - pawnHeadRadius,
                                                           pawnHeadRadius * 2.0,
                                                           pawnHeadRadius * 2.0)] fill];

        NSBezierPath *pawn = [NSBezierPath bezierPath];
        [pawn moveToPoint:NSMakePoint(pawnCenterX, pawnBodyTopY)];
        [pawn curveToPoint:NSMakePoint(pawnCenterX + boardSide * 0.16, pawnShoulderY)
             controlPoint1:NSMakePoint(pawnCenterX + boardSide * 0.10, pawnBodyTopY - side * 0.03)
             controlPoint2:NSMakePoint(pawnCenterX + boardSide * 0.17, pawnBodyTopY - side * 0.10)];
        [pawn lineToPoint:NSMakePoint(pawnCenterX + pawnStemHalfWidth, pawnBaseY + side * 0.07)];
        [pawn lineToPoint:NSMakePoint(pawnCenterX + pawnFootWidth * 0.5, pawnBaseY)];
        [pawn lineToPoint:NSMakePoint(pawnCenterX - pawnFootWidth * 0.5, pawnBaseY)];
        [pawn lineToPoint:NSMakePoint(pawnCenterX - pawnStemHalfWidth, pawnBaseY + side * 0.07)];
        [pawn lineToPoint:NSMakePoint(pawnCenterX - boardSide * 0.16, pawnShoulderY)];
        [pawn curveToPoint:NSMakePoint(pawnCenterX, pawnBodyTopY)
             controlPoint1:NSMakePoint(pawnCenterX - boardSide * 0.17, pawnBodyTopY - side * 0.10)
             controlPoint2:NSMakePoint(pawnCenterX - boardSide * 0.10, pawnBodyTopY - side * 0.03)];
        [pawn closePath];
        [pawn fill];
    } else if ([self isBellheimApp]) {
        CGFloat inset = MAX(0.5, floor(side * 0.04));
        CGFloat minX = inset;
        CGFloat maxX = side - inset;
        CGFloat minY = inset + side * 0.01;
        CGFloat maxY = side - inset;
        CGFloat midX = floor(side * 0.5);
        CGFloat topY = maxY - side * 0.055;
        CGFloat shoulderY = minY + side * 0.58;
        CGFloat skirtY = minY + side * 0.30;
        CGFloat lipY = minY + side * 0.17;
        CGFloat clapperRadius = MAX(1.35, floor(side * 0.10));

        [[NSColor blackColor] setStroke];
        [[NSColor blackColor] setFill];

        NSBezierPath *bell = [NSBezierPath bezierPath];
        [bell moveToPoint:NSMakePoint(midX, topY)];
        [bell curveToPoint:NSMakePoint(maxX - side * 0.18, shoulderY)
             controlPoint1:NSMakePoint(midX + side * 0.10, topY - side * 0.02)
             controlPoint2:NSMakePoint(maxX - side * 0.19, topY - side * 0.18)];
        [bell curveToPoint:NSMakePoint(maxX - side * 0.07, skirtY)
             controlPoint1:NSMakePoint(maxX - side * 0.17, shoulderY - side * 0.10)
             controlPoint2:NSMakePoint(maxX - side * 0.10, shoulderY - side * 0.21)];
        [bell curveToPoint:NSMakePoint(maxX - side * 0.005, lipY)
             controlPoint1:NSMakePoint(maxX - side * 0.035, skirtY - side * 0.06)
             controlPoint2:NSMakePoint(maxX - side * 0.005, skirtY - side * 0.10)];
        [bell lineToPoint:NSMakePoint(minX + side * 0.005, lipY)];
        [bell curveToPoint:NSMakePoint(minX + side * 0.07, skirtY)
             controlPoint1:NSMakePoint(minX + side * 0.005, skirtY - side * 0.10)
             controlPoint2:NSMakePoint(minX + side * 0.035, skirtY - side * 0.06)];
        [bell curveToPoint:NSMakePoint(minX + side * 0.18, shoulderY)
             controlPoint1:NSMakePoint(minX + side * 0.10, shoulderY - side * 0.21)
             controlPoint2:NSMakePoint(minX + side * 0.17, shoulderY - side * 0.10)];
        [bell curveToPoint:NSMakePoint(midX, topY)
             controlPoint1:NSMakePoint(minX + side * 0.19, topY - side * 0.18)
             controlPoint2:NSMakePoint(midX - side * 0.10, topY - side * 0.02)];
        [bell closePath];
        [bell fill];

        [[NSColor blackColor] setFill];
        [[NSBezierPath bezierPathWithOvalInRect:NSMakeRect(midX - clapperRadius,
                                                           minY,
                                                           clapperRadius * 2.0,
                                                           clapperRadius * 2.0)] fill];
    } else {
        [[NSColor blackColor] set];
        CGFloat fontSize = MAX(11.0, side - 2.0);
        NSFont *font = [NSFont systemFontOfSize:fontSize weight:NSFontWeightSemibold];
        NSDictionary *attrs = @{
            NSFontAttributeName: font,
            NSForegroundColorAttributeName: [NSColor blackColor]
        };
        NSString *glyph = @"S";
        NSSize glyphSize = [glyph sizeWithAttributes:attrs];
        NSRect drawRect = NSMakeRect(floor((side - glyphSize.width) / 2.0),
                                     floor((side - glyphSize.height) / 2.0) - 0.5,
                                     glyphSize.width,
                                     glyphSize.height);
        [glyph drawInRect:drawRect withAttributes:attrs];
    }
    [rendered unlockFocus];
    [rendered setTemplate:YES];
    return rendered;
}

- (NSImage *)artificerStatusItemBaseImageForSide:(CGFloat)side alpha:(CGFloat)alpha {
    if (![self isArtificerApp] || !self.appPath.length) {
        return nil;
    }
    NSArray<NSString *> *candidatePaths = @[
        [self.appPath stringByAppendingPathComponent:@"assets/menu-bar-icon.png"],
        [self.appPath stringByAppendingPathComponent:@"generated/macos/Sources/App/Resources/menu-bar-icon.png"],
        [self.appPath stringByAppendingPathComponent:@"generated/macos/.build/arm64-apple-macosx/debug/artificer-native_App.bundle/menu-bar-icon.png"]
    ];
    for (NSString *candidatePath in candidatePaths) {
        if (!candidatePath.length || ![[NSFileManager defaultManager] fileExistsAtPath:candidatePath]) {
            continue;
        }
        NSImage *sourceImage = [[NSImage alloc] initWithContentsOfFile:candidatePath];
        if (!sourceImage) {
            continue;
        }
        NSImage *rendered = [[NSImage alloc] initWithSize:NSMakeSize(side, side)];
        [rendered lockFocus];
        NSRectFillUsingOperation(NSMakeRect(0.0, 0.0, side, side), NSCompositingOperationClear);
        NSSize sourceSize = sourceImage.size;
        CGFloat fitWidth = sourceSize.width > 0.0 ? sourceSize.width : side;
        CGFloat fitHeight = sourceSize.height > 0.0 ? sourceSize.height : side;
        CGFloat scale = MIN(side / fitWidth, side / fitHeight);
        CGFloat drawWidth = fitWidth * scale;
        CGFloat drawHeight = fitHeight * scale;
        NSRect drawRect = NSMakeRect(floor((side - drawWidth) * 0.5),
                                     floor((side - drawHeight) * 0.5),
                                     drawWidth,
                                     drawHeight);
        [sourceImage drawInRect:drawRect
                       fromRect:NSZeroRect
                      operation:NSCompositingOperationSourceOver
                       fraction:MAX(0.0, MIN(alpha, 1.0))
                 respectFlipped:NO
                          hints:@{ NSImageHintInterpolation: @(NSImageInterpolationHigh) }];
        [rendered unlockFocus];
        [rendered setTemplate:YES];
        return rendered;
    }
    return nil;
}

- (BOOL)isStatusItemRendered {
    if (!self.statusItem) {
        return NO;
    }
    NSStatusBarButton *button = self.statusItem.button;
    if (button && button.window) {
        return YES;
    }
    if ([self.statusItem respondsToSelector:@selector(isVisible)]) {
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
        return [self.statusItem isVisible];
#pragma clang diagnostic pop
    }
    return button != nil;
}

- (void)updateStatusItemVisibility {
    BOOL wantsStatusItem = self.showStatusItem;
    if (!wantsStatusItem) {
        self.statusItemRepairAttempts = 0;
        if (self.statusItem) {
            [[NSStatusBar systemStatusBar] removeStatusItem:self.statusItem];
            self.statusItem = nil;
        }
        return;
    }
    if (!self.statusItem) {
        self.statusItem = [[NSStatusBar systemStatusBar] statusItemWithLength:NSVariableStatusItemLength];
        if ([self.statusItem respondsToSelector:@selector(setVisible:)]) {
            [self.statusItem setVisible:YES];
        }
    }
    NSDictionary<NSString *, NSString *> *relayStatus = @{};
    NSDictionary<NSString *, id> *artificerStatus = @{};
    NSDictionary<NSString *, id> *matchbookStatus = @{};
    if ([self isStonrApp]) {
        relayStatus = [self stonrRelayStatusSnapshot];
        if (relayStatus.count) {
            self.stonrStatusSnapshot = relayStatus;
        } else if (self.stonrStatusSnapshot.count) {
            relayStatus = self.stonrStatusSnapshot;
        }
    } else if ([self isArtificerApp]) {
        if ([self.artificerStatusSnapshot isKindOfClass:[NSDictionary class]]) {
            artificerStatus = self.artificerStatusSnapshot;
        }
    } else if ([self isMatchbookApp]) {
        if ([self.matchbookStatusSnapshot isKindOfClass:[NSDictionary class]]) {
            matchbookStatus = self.matchbookStatusSnapshot;
        }
    }
    NSStatusBarButton *button = self.statusItem.button;
    if (button) {
        if ([self isStonrApp]) {
            NSString *relayState = relayStatus[@"status"] ?: @"unknown";
            button.title = @"";
            button.image = [self renderedStatusItemImageForRelayState:relayState busy:self.stonrStatusCommandInFlight];
            button.imagePosition = NSImageOnly;
        } else if ([self isArtificerApp]) {
            NSString *agentState = [artificerStatus[@"status"] isKindOfClass:[NSString class]] ? artificerStatus[@"status"] : @"idle";
            button.title = @"";
            button.image = [self renderedStatusItemImageForRelayState:agentState busy:NO];
            button.imagePosition = NSImageOnly;
        } else if ([self isMatchbookApp]) {
            NSString *matchState = [matchbookStatus[@"status"] isKindOfClass:[NSString class]] ? matchbookStatus[@"status"] : @"disabled";
            NSInteger unreadCount = [matchbookStatus[@"unread_count"] respondsToSelector:@selector(integerValue)] ? [matchbookStatus[@"unread_count"] integerValue] : 0;
            NSString *label = [matchbookStatus[@"label"] isKindOfClass:[NSString class]] ? matchbookStatus[@"label"] : @"";
            button.title = @"";
            button.image = [self renderedStatusItemImageForRelayState:matchState busy:NO];
            button.imagePosition = NSImageOnly;
            if (unreadCount > 0) {
                button.toolTip = [NSString stringWithFormat:@"Matchbook • %@ • %ld unread%@", matchState.length ? matchState : @"idle", (long)unreadCount, label.length ? [NSString stringWithFormat:@" • %@", label] : @""];
            } else {
                button.toolTip = [NSString stringWithFormat:@"Matchbook • %@%@", matchState.length ? matchState : @"idle", label.length ? [NSString stringWithFormat:@" • %@", label] : @""];
            }
        } else if ([self isBellheimApp]) {
            button.title = @"";
            button.image = [self renderedStatusItemImageForRelayState:@"running" busy:NO];
            button.imagePosition = NSImageOnly;
            button.toolTip = @"Bellheim is running in background";
        } else if ([self isHeadquartersApp]) {
            button.title = @"";
            button.image = [self renderedStatusItemImageForRelayState:@"running" busy:NO];
            button.imagePosition = NSImageOnly;
            button.toolTip = @"Headquarters is running in background";
        } else {
            button.image = nil;
            button.title = @"St";
            button.imagePosition = NSNoImage;
            button.toolTip = self.window ? self.window.title : @"Wizardry";
        }
    } else {
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
        self.statusItem.title = ([self isStonrApp] || [self isArtificerApp] || [self isMatchbookApp] || [self isBellheimApp] || [self isHeadquartersApp]) ? @"" : @"St";
#pragma clang diagnostic pop
    }

    NSMenu *menu = [[NSMenu alloc] initWithTitle:@"Relay"];
    if ([self isStonrApp]) {
        NSString *relayState = relayStatus[@"status"] ?: @"unknown";

        NSMenuItem *openStonrItem = [[NSMenuItem alloc] initWithTitle:@"Open Stonr"
                                                                action:@selector(openMainWindowFromStatusItem:)
                                                         keyEquivalent:@""];
        [openStonrItem setTarget:self];
        [menu addItem:openStonrItem];

        if (self.stonrStatusCommandInFlight && self.stonrStatusCommandLabel.length) {
            NSMenuItem *actionItem = [[NSMenuItem alloc] initWithTitle:self.stonrStatusCommandLabel
                                                                 action:nil
                                                          keyEquivalent:@""];
            actionItem.enabled = NO;
            [menu addItem:actionItem];
        }

        [menu addItem:[NSMenuItem separatorItem]];

        BOOL relayRunning = [[relayState lowercaseString] isEqualToString:@"running"];
        NSMenuItem *toggleRelayItem = [[NSMenuItem alloc] initWithTitle:(relayRunning ? @"Stop relay" : @"Start Relay")
                                                                  action:@selector(nativeStonrToggleRelayFromStatusItem:)
                                                           keyEquivalent:@""];
        [toggleRelayItem setTarget:self];
        toggleRelayItem.enabled = !self.stonrStatusCommandInFlight;
        [menu addItem:toggleRelayItem];

        NSMenuItem *openStoreRootItem = [[NSMenuItem alloc] initWithTitle:@"Open folder"
                                                                    action:@selector(nativeStonrOpenStoreRootFromStatusItem:)
                                                             keyEquivalent:@""];
        [openStoreRootItem setTarget:self];
        openStoreRootItem.enabled = !self.stonrStatusCommandInFlight;
        [menu addItem:openStoreRootItem];

        NSMenuItem *openLogItem = [[NSMenuItem alloc] initWithTitle:@"Open log"
                                                              action:@selector(nativeStonrOpenLogFromStatusItem:)
                                                       keyEquivalent:@""];
        [openLogItem setTarget:self];
        openLogItem.enabled = !self.stonrStatusCommandInFlight;
        [menu addItem:openLogItem];

        [menu addItem:[NSMenuItem separatorItem]];
    } else if ([self isArtificerApp]) {
        NSString *agentState = [artificerStatus[@"status"] isKindOfClass:[NSString class]] ? artificerStatus[@"status"] : @"idle";
        NSString *stateLabel = [agentState.capitalizedString stringByReplacingOccurrencesOfString:@"-" withString:@" "];
        NSMenuItem *openArtificerItem = [[NSMenuItem alloc] initWithTitle:@"Open Artificer"
                                                                    action:@selector(openMainWindowFromStatusItem:)
                                                             keyEquivalent:@""];
        [openArtificerItem setTarget:self];
        [menu addItem:openArtificerItem];

        NSMenuItem *statusItem = [[NSMenuItem alloc] initWithTitle:[NSString stringWithFormat:@"Agent: %@", stateLabel.length ? stateLabel : @"Idle"]
                                                             action:nil
                                                      keyEquivalent:@""];
        statusItem.enabled = NO;
        [menu addItem:statusItem];
        [menu addItem:[NSMenuItem separatorItem]];

        BOOL enabled = wizardryTruthyObject(artificerStatus[@"enabled"]);
        BOOL paused = wizardryTruthyObject(artificerStatus[@"paused"]);

        NSMenuItem *pauseResumeItem = [[NSMenuItem alloc] initWithTitle:(paused ? @"Resume agent" : @"Pause agent")
                                                                  action:@selector(nativeArtificerPauseResumeFromStatusItem:)
                                                           keyEquivalent:@""];
        [pauseResumeItem setTarget:self];
        pauseResumeItem.enabled = enabled;
        [menu addItem:pauseResumeItem];

        NSMenuItem *terminateItem = [[NSMenuItem alloc] initWithTitle:@"Terminate agent"
                                                                action:@selector(nativeArtificerTerminateFromStatusItem:)
                                                         keyEquivalent:@""];
        [terminateItem setTarget:self];
        terminateItem.enabled = enabled;
        [menu addItem:terminateItem];

        NSMenuItem *recentTasksItem = [[NSMenuItem alloc] initWithTitle:@"Recent tasks"
                                                                  action:nil
                                                           keyEquivalent:@""];
        NSMenu *recentTasksMenu = [[NSMenu alloc] initWithTitle:@"Recent tasks"];
        NSArray *recentTasks = [artificerStatus[@"recent_tasks"] isKindOfClass:[NSArray class]] ? artificerStatus[@"recent_tasks"] : @[];
        if (recentTasks.count) {
            for (NSDictionary *task in recentTasks) {
                if (![task isKindOfClass:[NSDictionary class]]) {
                    continue;
                }
                NSString *title = [task[@"title"] isKindOfClass:[NSString class]] ? task[@"title"] : @"Task";
                NSString *status = [task[@"status"] isKindOfClass:[NSString class]] ? task[@"status"] : @"pending";
                NSString *menuTitle = [NSString stringWithFormat:@"%@ · %@", title, [status isEqualToString:@"running"] ? @"Running" : @"Queued"];
                NSMenuItem *taskItem = [[NSMenuItem alloc] initWithTitle:menuTitle
                                                                  action:@selector(nativeArtificerOpenTaskFromStatusItem:)
                                                           keyEquivalent:@""];
                [taskItem setTarget:self];
                taskItem.representedObject = task;
                [recentTasksMenu addItem:taskItem];
            }
        } else {
            NSMenuItem *emptyItem = [[NSMenuItem alloc] initWithTitle:@"No recent tasks"
                                                               action:nil
                                                        keyEquivalent:@""];
            emptyItem.enabled = NO;
            [recentTasksMenu addItem:emptyItem];
        }
        recentTasksItem.submenu = recentTasksMenu;
        [menu addItem:recentTasksItem];

        NSMenuItem *openRecentTasksItem = [[NSMenuItem alloc] initWithTitle:@"Show task list"
                                                                      action:@selector(nativeArtificerOpenRecentTasksFromStatusItem:)
                                                               keyEquivalent:@""];
        [openRecentTasksItem setTarget:self];
        [menu addItem:openRecentTasksItem];

        NSMenuItem *openLogItem = [[NSMenuItem alloc] initWithTitle:@"Open logs"
                                                              action:@selector(nativeArtificerOpenLogFromStatusItem:)
                                                       keyEquivalent:@""];
        [openLogItem setTarget:self];
        [menu addItem:openLogItem];

        [menu addItem:[NSMenuItem separatorItem]];
    } else if ([self isMatchbookApp]) {
        NSString *matchState = [matchbookStatus[@"status"] isKindOfClass:[NSString class]] ? matchbookStatus[@"status"] : @"disabled";
        NSString *statusLabel = [matchState.capitalizedString stringByReplacingOccurrencesOfString:@"-" withString:@" "];
        BOOL enabled = wizardryTruthyObject(matchbookStatus[@"enabled"]);
        BOOL paused = wizardryTruthyObject(matchbookStatus[@"paused"]);
        NSInteger unreadCount = [matchbookStatus[@"unread_count"] respondsToSelector:@selector(integerValue)] ? [matchbookStatus[@"unread_count"] integerValue] : 0;
        NSString *logPath = [matchbookStatus[@"log_path"] isKindOfClass:[NSString class]] ? matchbookStatus[@"log_path"] : @"";

        NSMenuItem *openMatchbookItem = [[NSMenuItem alloc] initWithTitle:@"Open Matchbook"
                                                                    action:@selector(openMainWindowFromStatusItem:)
                                                             keyEquivalent:@""];
        [openMatchbookItem setTarget:self];
        [menu addItem:openMatchbookItem];

        NSMenuItem *statusItem = [[NSMenuItem alloc] initWithTitle:[NSString stringWithFormat:@"Matching: %@", statusLabel.length ? statusLabel : @"Disabled"]
                                                             action:nil
                                                      keyEquivalent:@""];
        statusItem.enabled = NO;
        [menu addItem:statusItem];
        if (unreadCount > 0) {
            NSMenuItem *unreadItem = [[NSMenuItem alloc] initWithTitle:[NSString stringWithFormat:@"%ld unread thread%@", (long)unreadCount, unreadCount == 1 ? @"" : @"s"]
                                                                 action:nil
                                                          keyEquivalent:@""];
            unreadItem.enabled = NO;
            [menu addItem:unreadItem];
        }
        [menu addItem:[NSMenuItem separatorItem]];

        NSMenuItem *toggleMatchingItem = [[NSMenuItem alloc] initWithTitle:(enabled ? @"Stop searching" : @"Start searching")
                                                                     action:@selector(nativeMatchbookToggleMatchingFromStatusItem:)
                                                              keyEquivalent:@""];
        [toggleMatchingItem setTarget:self];
        [menu addItem:toggleMatchingItem];

        NSMenuItem *pauseResumeItem = [[NSMenuItem alloc] initWithTitle:(paused ? @"Resume searching" : @"Pause searching")
                                                                  action:@selector(nativeMatchbookPauseResumeFromStatusItem:)
                                                           keyEquivalent:@""];
        [pauseResumeItem setTarget:self];
        pauseResumeItem.enabled = enabled;
        [menu addItem:pauseResumeItem];

        NSMenuItem *openLogItem = [[NSMenuItem alloc] initWithTitle:@"Open log"
                                                              action:@selector(nativeMatchbookOpenLogFromStatusItem:)
                                                       keyEquivalent:@""];
        [openLogItem setTarget:self];
        openLogItem.enabled = logPath.length > 0;
        [menu addItem:openLogItem];

        [menu addItem:[NSMenuItem separatorItem]];
    }

    if (![self isStonrApp] && ![self isArtificerApp] && ![self isMatchbookApp]) {
        NSString *toggleTitle = [self.window isVisible] ? @"Hide Window" : @"Show Window";
        if ([self isBellheimApp]) {
            toggleTitle = [self.window isVisible] ? @"Hide Bellheim" : @"Open Bellheim";
        } else if ([self isHeadquartersApp]) {
            toggleTitle = [self.window isVisible] ? @"Hide Headquarters" : @"Open Headquarters";
        }
        NSMenuItem *toggleItem = [[NSMenuItem alloc] initWithTitle:toggleTitle
                                                            action:@selector(toggleMainWindowFromStatusItem:)
                                                     keyEquivalent:@""];
        [toggleItem setTarget:self];
        [menu addItem:toggleItem];
        [menu addItem:[NSMenuItem separatorItem]];
    }
    NSMenuItem *quitItem = [[NSMenuItem alloc] initWithTitle:@"Quit"
                                                      action:@selector(quitFromStatusItem:)
                                               keyEquivalent:@""];
    [quitItem setTarget:self];
    [menu addItem:quitItem];
    self.statusItem.menu = menu;

    if ([self isStatusItemRendered]) {
        self.statusItemRepairAttempts = 0;
        return;
    }

    if (self.statusItemRepairAttempts >= 3) {
        return;
    }
    self.statusItemRepairAttempts += 1;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.18 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        if (!self.showStatusItem) {
            self.statusItemRepairAttempts = 0;
            return;
        }
        if (self.statusItem) {
            [[NSStatusBar systemStatusBar] removeStatusItem:self.statusItem];
            self.statusItem = nil;
        }
        [self updateStatusItemVisibility];
    });
}

- (void)applyBackgroundModeEnabled:(BOOL)enabled showStatusItem:(BOOL)showStatusItem {
    if (self.hostHiddenStartMode) {
        self.keepRunningInBackground = YES;
        self.showStatusItem = YES;
    } else {
        self.keepRunningInBackground = enabled || showStatusItem;
        self.showStatusItem = showStatusItem;
    }
    [self syncStonrActivationPolicy];
    [self updateStatusItemVisibility];
}

- (void)nativeArtificerPauseResumeFromStatusItem:(id)sender {
    (void)sender;
    NSDictionary<NSString *, id> *snapshot = [self.artificerStatusSnapshot isKindOfClass:[NSDictionary class]] ? self.artificerStatusSnapshot : @{};
    BOOL paused = wizardryTruthyObject(snapshot[@"paused"]);
    [self dispatchArtificerMenuAction:(paused ? @"resume" : @"pause") payload:nil];
}

- (void)nativeArtificerTerminateFromStatusItem:(id)sender {
    (void)sender;
    [self dispatchArtificerMenuAction:@"terminate" payload:nil];
}

- (void)nativeArtificerOpenRecentTasksFromStatusItem:(id)sender {
    (void)sender;
    [self showMainWindow];
    [self dispatchArtificerMenuAction:@"open-recent-tasks" payload:nil];
}

- (void)nativeArtificerOpenTaskFromStatusItem:(id)sender {
    NSMenuItem *menuItem = [sender isKindOfClass:[NSMenuItem class]] ? (NSMenuItem *)sender : nil;
    NSDictionary *task = [menuItem.representedObject isKindOfClass:[NSDictionary class]] ? menuItem.representedObject : nil;
    [self showMainWindow];
    if (task.count) {
        [self dispatchArtificerMenuAction:@"open-task" payload:task];
    }
}

- (void)nativeArtificerOpenLogFromStatusItem:(id)sender {
    (void)sender;
    NSDictionary<NSString *, id> *snapshot = [self.artificerStatusSnapshot isKindOfClass:[NSDictionary class]] ? self.artificerStatusSnapshot : @{};
    NSString *logPath = [snapshot[@"log_path"] isKindOfClass:[NSString class]] ? snapshot[@"log_path"] : @"";
    logPath = [[logPath stringByExpandingTildeInPath] stringByStandardizingPath];
    if (!logPath.length) {
        [self showMainWindow];
        return;
    }
    if (![[NSFileManager defaultManager] fileExistsAtPath:logPath]) {
        [[NSFileManager defaultManager] createFileAtPath:logPath contents:[NSData data] attributes:nil];
    }
    NSURL *logURL = [NSURL fileURLWithPath:logPath isDirectory:NO];
    [[NSWorkspace sharedWorkspace] openURL:logURL];
}

- (void)nativeMatchbookToggleMatchingFromStatusItem:(id)sender {
    (void)sender;
    [self dispatchMatchbookMenuAction:@"toggle-search"];
}

- (void)nativeMatchbookPauseResumeFromStatusItem:(id)sender {
    (void)sender;
    [self dispatchMatchbookMenuAction:@"pause-resume"];
}

- (void)nativeMatchbookOpenLogFromStatusItem:(id)sender {
    (void)sender;
    NSDictionary<NSString *, id> *snapshot = [self.matchbookStatusSnapshot isKindOfClass:[NSDictionary class]] ? self.matchbookStatusSnapshot : @{};
    NSString *logPath = [snapshot[@"log_path"] isKindOfClass:[NSString class]] ? snapshot[@"log_path"] : @"";
    logPath = [[logPath stringByExpandingTildeInPath] stringByStandardizingPath];
    if (!logPath.length) {
        [self showMainWindow];
        [self dispatchMatchbookMenuAction:@"open-log"];
        return;
    }
    if (![[NSFileManager defaultManager] fileExistsAtPath:logPath]) {
        [[NSFileManager defaultManager] createFileAtPath:logPath contents:[NSData data] attributes:nil];
    }
    NSURL *logURL = [NSURL fileURLWithPath:logPath isDirectory:NO];
    [[NSWorkspace sharedWorkspace] openURL:logURL];
}

- (void)setupMainMenuWithAppName:(NSString *)appName {
    NSMenu *mainMenu = [[NSMenu alloc] initWithTitle:@""];

    NSMenuItem *appMenuItem = [[NSMenuItem alloc] initWithTitle:@"" action:nil keyEquivalent:@""];
    [mainMenu addItem:appMenuItem];

    NSMenu *appMenu = [[NSMenu alloc] initWithTitle:appName];
    NSString *aboutTitle = [NSString stringWithFormat:@"About %@", appName];
    [appMenu addItemWithTitle:aboutTitle action:@selector(orderFrontStandardAboutPanel:) keyEquivalent:@""];
    [appMenu addItem:[NSMenuItem separatorItem]];

    if (self.enableForgeAppMenu || [self isOpenCodeDesktopApp]) {
        SEL prefsAction = [self isOpenCodeDesktopApp] ? @selector(nativeOpenCodePreferences:) : @selector(nativeForgeOpenSettings:);
        NSString *prefsTitle = [self isOpenCodeDesktopApp] ? @"Preferences…" : @"Settings…";
        NSMenuItem *prefs = [appMenu addItemWithTitle:prefsTitle
                                               action:prefsAction
                                        keyEquivalent:@","];
        [prefs setTarget:self];
        if ([self isOpenCodeDesktopApp] && !self.enableForgeAppMenu) {
            [appMenu addItem:[NSMenuItem separatorItem]];
        }
    }

    if (self.enableForgeAppMenu) {
        NSMenuItem *createMode = [appMenu addItemWithTitle:@"Create App Workflow"
                                                    action:@selector(nativeForgeOpenCreateWorkflow:)
                                             keyEquivalent:@"2"];
        [createMode setKeyEquivalentModifierMask:NSEventModifierFlagCommand];
        [createMode setTarget:self];

        NSMenuItem *pipelineMode = [appMenu addItemWithTitle:@"App Pipeline Workflow"
                                                      action:@selector(nativeForgeOpenPipelineWorkflow:)
                                               keyEquivalent:@"1"];
        [pipelineMode setKeyEquivalentModifierMask:NSEventModifierFlagCommand];
        [pipelineMode setTarget:self];
        [appMenu addItem:[NSMenuItem separatorItem]];
    }

    NSMenuItem *hideItem = [appMenu addItemWithTitle:[NSString stringWithFormat:@"Hide %@", appName]
                                             action:@selector(hide:)
                                      keyEquivalent:@"h"];
    (void)hideItem;

    NSMenuItem *hideOthers = [appMenu addItemWithTitle:@"Hide Others"
                                                action:@selector(hideOtherApplications:)
                                         keyEquivalent:@"h"];
    [hideOthers setKeyEquivalentModifierMask:(NSEventModifierFlagCommand | NSEventModifierFlagOption)];

    [appMenu addItemWithTitle:@"Show All" action:@selector(unhideAllApplications:) keyEquivalent:@""];
    [appMenu addItem:[NSMenuItem separatorItem]];

    NSString *quitTitle = [NSString stringWithFormat:@"Quit %@", appName];
    NSMenuItem *quitItem = [appMenu addItemWithTitle:quitTitle
                                              action:@selector(quitFromAppMenu:)
                                       keyEquivalent:@"q"];
    [quitItem setTarget:self];

    [appMenuItem setSubmenu:appMenu];

    NSMenuItem *editMenuItem = [[NSMenuItem alloc] initWithTitle:@"" action:nil keyEquivalent:@""];
    [mainMenu addItem:editMenuItem];
    NSMenu *editMenu = [[NSMenu alloc] initWithTitle:@"Edit"];

    NSMenuItem *undoItem = [editMenu addItemWithTitle:@"Undo"
                                               action:@selector(undo:)
                                        keyEquivalent:@"z"];
    [undoItem setTarget:nil];

    NSMenuItem *redoItem = [editMenu addItemWithTitle:@"Redo"
                                               action:@selector(redo:)
                                        keyEquivalent:@"Z"];
    [redoItem setKeyEquivalentModifierMask:(NSEventModifierFlagCommand | NSEventModifierFlagShift)];
    [redoItem setTarget:nil];

    [editMenu addItem:[NSMenuItem separatorItem]];

    NSMenuItem *cutItem = [editMenu addItemWithTitle:@"Cut"
                                              action:@selector(cut:)
                                       keyEquivalent:@"x"];
    [cutItem setTarget:nil];

    NSMenuItem *copyItem = [editMenu addItemWithTitle:@"Copy"
                                               action:@selector(copy:)
                                        keyEquivalent:@"c"];
    [copyItem setTarget:nil];

    NSMenuItem *pasteItem = [editMenu addItemWithTitle:@"Paste"
                                                action:@selector(paste:)
                                         keyEquivalent:@"v"];
    [pasteItem setTarget:nil];

    NSMenuItem *deleteItem = [editMenu addItemWithTitle:@"Delete"
                                                 action:@selector(delete:)
                                          keyEquivalent:@""];
    [deleteItem setTarget:nil];

    [editMenu addItem:[NSMenuItem separatorItem]];

    NSMenuItem *selectAllItem = [editMenu addItemWithTitle:@"Select All"
                                                    action:@selector(selectAll:)
                                             keyEquivalent:@"a"];
    [selectAllItem setTarget:nil];

    [editMenuItem setSubmenu:editMenu];

    if (self.enableForgeAppMenu) {
        NSMenuItem *projectMenuItem = [[NSMenuItem alloc] initWithTitle:@"" action:nil keyEquivalent:@""];
        [mainMenu addItem:projectMenuItem];
        NSMenu *projectMenu = [[NSMenu alloc] initWithTitle:@"Project"];

        NSMenuItem *runCurrent = [projectMenu addItemWithTitle:@"Run Current Project"
                                                         action:@selector(nativeForgeRunCurrentProject:)
                                                  keyEquivalent:@"r"];
        [runCurrent setKeyEquivalentModifierMask:NSEventModifierFlagCommand];
        [runCurrent setTarget:self];

        NSMenuItem *serveWebHost = [projectMenu addItemWithTitle:@"Serve Web Host"
                                                           action:@selector(nativeForgeServeWebHost:)
                                                    keyEquivalent:@"r"];
        [serveWebHost setKeyEquivalentModifierMask:(NSEventModifierFlagCommand | NSEventModifierFlagShift)];
        [serveWebHost setTarget:self];

        NSMenuItem *buildEnabled = [projectMenu addItemWithTitle:@"Build Enabled Targets"
                                                           action:@selector(nativeForgeBuildEnabledTargets:)
                                                    keyEquivalent:@"b"];
        [buildEnabled setKeyEquivalentModifierMask:NSEventModifierFlagCommand];
        [buildEnabled setTarget:self];

        [projectMenuItem setSubmenu:projectMenu];
    }

    NSMenuItem *windowMenuItem = [[NSMenuItem alloc] initWithTitle:@"" action:nil keyEquivalent:@""];
    [mainMenu addItem:windowMenuItem];
    NSMenu *windowMenu = [[NSMenu alloc] initWithTitle:@"Window"];
    [windowMenu addItemWithTitle:@"Minimize" action:@selector(performMiniaturize:) keyEquivalent:@"m"];
    [windowMenu addItemWithTitle:@"Zoom" action:@selector(performZoom:) keyEquivalent:@""];
    [windowMenu addItem:[NSMenuItem separatorItem]];
    [windowMenu addItemWithTitle:@"Close Window" action:@selector(performClose:) keyEquivalent:@"w"];
    [windowMenuItem setSubmenu:windowMenu];

    if (self.enableNativeViewMenu) {
        NSMenuItem *viewMenuItem = [[NSMenuItem alloc] initWithTitle:@"" action:nil keyEquivalent:@""];
        [mainMenu addItem:viewMenuItem];
        NSMenu *viewMenu = [[NSMenu alloc] initWithTitle:@"View"];

        NSMenuItem *increase = [viewMenu addItemWithTitle:@"Increase Text Size"
                                                    action:@selector(nativeIncreaseTextSize:)
                                             keyEquivalent:@"+"];
        [increase setKeyEquivalentModifierMask:NSEventModifierFlagCommand];

        NSMenuItem *decrease = [viewMenu addItemWithTitle:@"Decrease Text Size"
                                                    action:@selector(nativeDecreaseTextSize:)
                                             keyEquivalent:@"-"];
        [decrease setKeyEquivalentModifierMask:NSEventModifierFlagCommand];

        NSMenuItem *reset = [viewMenu addItemWithTitle:@"Actual Size"
                                                 action:@selector(nativeResetTextSize:)
                                          keyEquivalent:@"0"];
        [reset setKeyEquivalentModifierMask:NSEventModifierFlagCommand];

        [viewMenuItem setSubmenu:viewMenu];
    }

    [NSApp setWindowsMenu:windowMenu];
    [NSApp setMainMenu:mainMenu];
}

- (void)dispatchPrioritiesViewAction:(NSString *)actionName {
    if (!self.webView || !actionName) {
        return;
    }
    NSString *js = [NSString stringWithFormat:@"if (window && typeof window.prioritiesHostAction === 'function') { window.prioritiesHostAction('%@'); }", actionName];
    [self.webView evaluateJavaScript:js completionHandler:nil];
}

- (void)dispatchForgeMenuAction:(NSString *)actionName {
    if (!self.webView || !actionName.length) {
        return;
    }
    NSString *js = [NSString stringWithFormat:@"if (window && typeof window.forgeHostAction === 'function') { window.forgeHostAction('%@'); }", actionName];
    [self.webView evaluateJavaScript:js completionHandler:nil];
}

- (void)nativeIncreaseTextSize:(id)sender {
    (void)sender;
    [self dispatchPrioritiesViewAction:@"increase-text-size"];
}

- (void)nativeDecreaseTextSize:(id)sender {
    (void)sender;
    [self dispatchPrioritiesViewAction:@"decrease-text-size"];
}

- (void)nativeResetTextSize:(id)sender {
    (void)sender;
    [self dispatchPrioritiesViewAction:@"reset-text-size"];
}

- (void)nativeForgeRunCurrentProject:(id)sender {
    (void)sender;
    [self dispatchForgeMenuAction:@"run-current"];
}

- (void)nativeForgeBuildEnabledTargets:(id)sender {
    (void)sender;
    [self dispatchForgeMenuAction:@"build-enabled"];
}

- (void)nativeForgeServeWebHost:(id)sender {
    (void)sender;
    [self dispatchForgeMenuAction:@"serve-web-host"];
}

- (void)nativeForgeOpenSettings:(id)sender {
    (void)sender;
    [self dispatchForgeMenuAction:@"open-settings"];
}

- (void)nativeOpenCodePreferences:(id)sender {
    (void)sender;
    if (!self.appPath.length) {
        return;
    }
    NSString *preferencesPath = [[self.appPath stringByAppendingPathComponent:@"preferences.html"] stringByStandardizingPath];
    if (![[NSFileManager defaultManager] fileExistsAtPath:preferencesPath]) {
        NSLog(@"OpenCode preferences file not found at %@", preferencesPath);
        return;
    }
    NSURL *preferencesURL = [NSURL fileURLWithPath:preferencesPath];
    NSURLRequest *request = [NSURLRequest requestWithURL:preferencesURL];
    [self createAuxWindowWithConfiguration:nil
                                   request:request
                               windowTitle:@"OpenCode Preferences"
                                     width:920.0
                                    height:760.0];
}

- (void)nativeForgeOpenCreateWorkflow:(id)sender {
    (void)sender;
    [self dispatchForgeMenuAction:@"open-create-workflow"];
}

- (void)nativeForgeOpenPipelineWorkflow:(id)sender {
    (void)sender;
    [self dispatchForgeMenuAction:@"open-pipeline-workflow"];
}

- (void)applicationDidFinishLaunching:(NSNotification *)note {
    (void)note;
    [[[NSWorkspace sharedWorkspace] notificationCenter] addObserver:self
                                                           selector:@selector(handleWorkspaceWillPowerOff:)
                                                               name:NSWorkspaceWillPowerOffNotification
                                                             object:nil];

    // Get app directory from command line argument
    NSArray *args = [[NSProcessInfo processInfo] arguments];
    NSString *resolvedAppPath = @"";
    BOOL hiddenStartMode = [self hostStartHiddenModeEnabled] || [self hostArgumentsRequestStartHidden:args];
    self.hostHiddenStartMode = hiddenStartMode;
    [NSApp setActivationPolicy:(hiddenStartMode ? NSApplicationActivationPolicyAccessory : NSApplicationActivationPolicyRegular)];
    for (NSUInteger index = 1; index < args.count; index += 1) {
        NSString *arg = [[NSString stringWithFormat:@"%@", args[index] ?: @""] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        if (!arg.length || [arg isEqualToString:@"--wizardry-start-hidden"]) {
            continue;
        }
        resolvedAppPath = arg;
        break;
    }
    if (!resolvedAppPath.length) {
        NSString *envAppPath = [[[NSProcessInfo processInfo] environment] objectForKey:@"WIZARDRY_APP_ENTRY"];
        if (envAppPath.length) {
            resolvedAppPath = envAppPath;
        } else {
            NSString *plistAppPath = [[[NSBundle mainBundle] objectForInfoDictionaryKey:@"WizardryAppEntry"] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
            if (plistAppPath.length) {
                if ([plistAppPath hasPrefix:@"/"]) {
                    resolvedAppPath = plistAppPath;
                } else {
                    NSString *contentsPath = [[[NSBundle mainBundle] bundlePath] stringByAppendingPathComponent:@"Contents"];
                    resolvedAppPath = [contentsPath stringByAppendingPathComponent:plistAppPath];
                }
            }
        }
    }
    resolvedAppPath = [[resolvedAppPath stringByExpandingTildeInPath] stringByStandardizingPath];
    if (!resolvedAppPath.length) {
        NSLog(@"Usage: %@ <app-directory> (or set WIZARDRY_APP_ENTRY / WizardryAppEntry)", args[0]);
        [NSApp terminate:nil];
        return;
    }

    self.appPath = resolvedAppPath;
    NSString *indexPath = [self.appPath stringByAppendingPathComponent:@"index.html"];
    
    // Check if index.html exists
    if (![[NSFileManager defaultManager] fileExistsAtPath:indexPath]) {
        NSLog(@"Error: index.html not found at %@", indexPath);
        [NSApp terminate:nil];
        return;
    }
    
    // Get app name from directory
    NSString *appLeafComponent = [self.appPath lastPathComponent];
    BOOL isNestedWorkspaceApp = [[appLeafComponent lowercaseString] isEqualToString:@"app"];
    NSString *appComponent = appLeafComponent;
    if (isNestedWorkspaceApp) {
        NSString *parent = [[self.appPath stringByDeletingLastPathComponent] lastPathComponent];
        if (parent.length > 0) {
            appComponent = parent;
        }
    }
    NSString *appName = [appComponent stringByReplacingOccurrencesOfString:@"-" withString:@" "];
    appName = [appName capitalizedString];
    NSString *appSlug = [appComponent lowercaseString];
    self.appSlug = appSlug;
    if ([self isStonrApp]) {
        self.appSlug = @"stonr";
        appSlug = self.appSlug;
    } else if ([self isArtificerApp]) {
        // Native Artificer bundles stage the app under Resources/artificer-native,
        // but the host-level prefs, menu-bar behavior, and boot styling all key off
        // the canonical Artificer slug.
        self.appSlug = @"artificer";
        appSlug = self.appSlug;
    }
    [[NSDistributedNotificationCenter defaultCenter] addObserver:self
                                                        selector:@selector(handleDistributedShowWindowRequest:)
                                                            name:WizardryHostShowWindowNotification
                                                          object:nil];
    if ([self handleDuplicateLaunchByActivatingExistingInstance]) {
        return;
    }
    if ([appSlug isEqualToString:@"stonr"]) {
        NSString *xdgConfig = [[[NSProcessInfo processInfo] environment] objectForKey:@"XDG_CONFIG_HOME"];
        NSString *configRoot = xdgConfig.length > 0 ? xdgConfig : [NSHomeDirectory() stringByAppendingPathComponent:@".config"];
        NSString *prefsPath = [[configRoot stringByAppendingPathComponent:@"stonr-control"] stringByAppendingPathComponent:@"ui-prefs.env"];
        BOOL foundBackground = NO;
        BOOL foundStatusItem = NO;
        BOOL keepRunning = wizardryPrefBoolFromEnvFile(prefsPath, @"background_mode", &foundBackground);
        BOOL showStatusItem = wizardryPrefBoolFromEnvFile(prefsPath, @"menu_bar_icon", &foundStatusItem);
        if (foundBackground) {
            self.keepRunningInBackground = keepRunning;
        }
        if (foundStatusItem) {
            self.showStatusItem = showStatusItem;
        }
        // Backward-compatibility: older prefs files may only have menu_bar_icon.
        // If status-item is enabled, keep background mode enabled too so closing
        // the window does not terminate the app and remove the tray icon.
        if (!foundBackground && foundStatusItem && showStatusItem) {
            self.keepRunningInBackground = YES;
        }
    } else if ([appSlug isEqualToString:@"artificer"]) {
        NSString *xdgConfig = [[[NSProcessInfo processInfo] environment] objectForKey:@"XDG_CONFIG_HOME"];
        NSString *configRoot = xdgConfig.length > 0 ? xdgConfig : [NSHomeDirectory() stringByAppendingPathComponent:@".config"];
        NSString *prefsPath = [[configRoot stringByAppendingPathComponent:@"artificer"] stringByAppendingPathComponent:@"ui-prefs.env"];
        BOOL foundBackground = NO;
        BOOL foundStatusItem = NO;
        BOOL keepRunning = wizardryPrefBoolFromEnvFile(prefsPath, @"background_mode", &foundBackground);
        BOOL showStatusItem = wizardryPrefBoolFromEnvFile(prefsPath, @"menu_bar_icon", &foundStatusItem);
        if (foundBackground) {
            self.keepRunningInBackground = keepRunning;
        }
        if (foundStatusItem) {
            self.showStatusItem = showStatusItem;
        }
        if (!foundBackground && foundStatusItem && showStatusItem) {
            self.keepRunningInBackground = YES;
        }
    } else if ([appSlug isEqualToString:@"matchbook"]) {
        NSString *prefsPath = [self matchbookPrefsPath];
        BOOL foundBackground = NO;
        BOOL foundStatusItem = NO;
        BOOL keepRunning = wizardryPrefBoolFromEnvFile(prefsPath, @"background_mode", &foundBackground);
        BOOL showStatusItem = wizardryPrefBoolFromEnvFile(prefsPath, @"menu_bar_icon", &foundStatusItem);
        if (foundBackground) {
            self.keepRunningInBackground = keepRunning;
        }
        if (foundStatusItem) {
            self.showStatusItem = showStatusItem;
        }
        if (!foundBackground && foundStatusItem && showStatusItem) {
            self.keepRunningInBackground = YES;
        }
    } else if ([appSlug isEqualToString:@"bellheim"]) {
        [self syncBellheimBackgroundModeFromConfig];
    } else if ([appSlug isEqualToString:@"headquarters"]) {
        [self syncHeadquartersBackgroundModeFromConfig];
    }
    if (self.hostHiddenStartMode) {
        self.keepRunningInBackground = YES;
        self.showStatusItem = YES;
    }
    BOOL prefersNarrowTallLayout = [appSlug isEqualToString:@"owl"];
    BOOL prefersSideDragZones = [appSlug isEqualToString:@"owl"];
    BOOL prefersHeaderDragHoles = ([appSlug isEqualToString:@"headquarters"] || [appSlug isEqualToString:@"priorities"] || [appSlug isEqualToString:@"serenity"] || [appSlug isEqualToString:@"boycott"] || [appSlug isEqualToString:@"artificer"]);
    BOOL prefersLeftOnlyHeaderDragArea = [appSlug isEqualToString:@"boycott"];
    BOOL isForgeApp = [appSlug isEqualToString:@"forge"];
    BOOL isArtificerApp = [appSlug isEqualToString:@"artificer"];
    BOOL isCounterspellApp = [appSlug isEqualToString:@"counterspell"];
    BOOL isSerenityApp = [appSlug isEqualToString:@"serenity"];
    BOOL prefersMaxInitialFrame = [appSlug isEqualToString:@"binder"];
    BOOL prefersFullHeightInitialFrame = [appSlug isEqualToString:@"bellheim"];
    self.enableNativeViewMenu = [appSlug isEqualToString:@"priorities"];
    self.enableHeaderDragHoles = prefersHeaderDragHoles;
    self.prefersLeftOnlyHeaderDragArea = prefersLeftOnlyHeaderDragArea;
    self.enableForgeAppMenu = (isForgeApp || isArtificerApp);
    self.enableNativeBootSplash = self.enableNativeViewMenu || isForgeApp || isArtificerApp || isCounterspellApp || isSerenityApp;
    self.prefersWideDragStrip = [appSlug isEqualToString:@"virtual-redditor"];
    self.bootSplashLogoSize = isForgeApp ? 156.0 : ((isArtificerApp || isCounterspellApp || isSerenityApp) ? 96.0 : 192.0);
    if (self.enableNativeViewMenu) {
        [self loadPrioritiesBootPalette];
    } else if (isCounterspellApp) {
        [self loadCounterspellBootPalette];
    } else if (isArtificerApp) {
        [self loadArtificerBootPalette];
    } else if (isSerenityApp) {
        [self loadSerenityBootPalette];
    } else if (self.enableNativeBootSplash) {
        [self loadForgeBootPalette];
    }

    [self setupMainMenuWithAppName:appName];
    NSFileManager *fileManager = [NSFileManager defaultManager];
    NSImage *resolvedBundleIcon = nil;
    NSBundle *mainBundle = [NSBundle mainBundle];
    NSString *mainBundlePath = [mainBundle bundlePath];
    BOOL bundleLooksPackagedApp = [[[mainBundlePath pathExtension] lowercaseString] isEqualToString:@"app"];
    BOOL launchedFromPackagedBundle = bundleLooksPackagedApp && [fileManager fileExistsAtPath:[mainBundlePath stringByAppendingPathComponent:@"Contents/Info.plist"]];
    NSString *bundleIconFile = [[[mainBundle infoDictionary] objectForKey:@"CFBundleIconFile"] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (bundleIconFile.length > 0) {
        NSString *iconBase = [bundleIconFile stringByDeletingPathExtension];
        NSString *iconExt = [bundleIconFile pathExtension];
        if (iconExt.length == 0) {
            iconExt = @"icns";
        }
        NSString *bundleIconPath = [mainBundle pathForResource:iconBase ofType:iconExt];
        if (bundleIconPath.length > 0 && [fileManager fileExistsAtPath:bundleIconPath]) {
            resolvedBundleIcon = [[NSImage alloc] initWithContentsOfFile:bundleIconPath];
        }
    }
    if (!resolvedBundleIcon) {
        resolvedBundleIcon = [NSApp applicationIconImage];
    }
    NSString *resolvedRuntimeIconPath = nil;
    NSString *resolvedSplashIconPath = nil;
    NSMutableArray<NSString *> *runtimeIconCandidates = [NSMutableArray array];
    NSMutableArray<NSString *> *splashIconCandidates = [NSMutableArray array];
    NSMutableArray<NSString *> *iconRoots = [NSMutableArray arrayWithObject:self.appPath];
    if (isNestedWorkspaceApp) {
        [iconRoots addObject:[self.appPath stringByDeletingLastPathComponent]];
    }
    for (NSString *rootPath in iconRoots) {
        NSString *metaDir = [rootPath stringByAppendingPathComponent:@"assets/icons/meta"];
        [splashIconCandidates addObject:[metaDir stringByAppendingPathComponent:@"territory-master.png"]];
        [splashIconCandidates addObject:[metaDir stringByAppendingPathComponent:@"plain-master.png"]];
        NSArray<NSString *> *metaEntries = [fileManager contentsOfDirectoryAtPath:metaDir error:nil];
        for (NSString *entry in metaEntries) {
            if ([entry hasPrefix:@"original-source."]) {
                [splashIconCandidates addObject:[metaDir stringByAppendingPathComponent:entry]];
                break;
            }
        }
        [runtimeIconCandidates addObjectsFromArray:@[
            [rootPath stringByAppendingPathComponent:@"assets/forge-icon.png"],
            [rootPath stringByAppendingPathComponent:@"assets/icons/meta/apple-master.png"],
            [rootPath stringByAppendingPathComponent:@"assets/icons/macos/forge.icns"],
            [rootPath stringByAppendingPathComponent:@"assets/forge.icns"],
            [metaDir stringByAppendingPathComponent:@"territory-master.png"],
            [metaDir stringByAppendingPathComponent:@"plain-master.png"],
            [rootPath stringByAppendingPathComponent:@"assets/icons/web/icon-512.png"],
            [rootPath stringByAppendingPathComponent:@"assets/icons/web/icon-192.png"]
        ]];
        [splashIconCandidates addObjectsFromArray:@[
            [rootPath stringByAppendingPathComponent:@"assets/forge-icon.png"],
            [rootPath stringByAppendingPathComponent:@"assets/icons/meta/apple-master.png"],
            [rootPath stringByAppendingPathComponent:@"assets/icons/macos/forge.icns"],
            [rootPath stringByAppendingPathComponent:@"assets/forge.icns"],
            [rootPath stringByAppendingPathComponent:@"assets/icons/web/icon-512.png"],
            [rootPath stringByAppendingPathComponent:@"assets/icons/web/icon-192.png"]
        ]];
    }
    for (NSString *candidate in runtimeIconCandidates) {
        if ([fileManager fileExistsAtPath:candidate]) {
            resolvedRuntimeIconPath = candidate;
            break;
        }
    }
    for (NSString *candidate in splashIconCandidates) {
        if ([fileManager fileExistsAtPath:candidate]) {
            resolvedSplashIconPath = candidate;
            break;
        }
    }

    NSImage *resolvedFileIcon = nil;
    if (resolvedRuntimeIconPath && [fileManager fileExistsAtPath:resolvedRuntimeIconPath]) {
        resolvedFileIcon = [[NSImage alloc] initWithContentsOfFile:resolvedRuntimeIconPath];
    }

    NSImage *resolvedSplashIcon = nil;
    if (resolvedSplashIconPath && [fileManager fileExistsAtPath:resolvedSplashIconPath]) {
        resolvedSplashIcon = [[NSImage alloc] initWithContentsOfFile:resolvedSplashIconPath];
    }

    if (launchedFromPackagedBundle && resolvedBundleIcon) {
        // Leave packaged app icons under system control so Dock styling stays
        // aligned with the bundle icon metadata across open/closed states.
    } else if (resolvedFileIcon) {
        // Non-packaged launches do not have a stable bundle icon resource, so
        // prefer the app-local file icon when available.
        [NSApp setApplicationIconImage:resolvedFileIcon];
    } else if (resolvedBundleIcon) {
        [NSApp setApplicationIconImage:resolvedBundleIcon];
    }

    // Prefer a direct packaged/workspace icon file for the splash logo because
    // it is more reliable than bundle-icon lookup during early startup.
    self.appIconImage = resolvedSplashIcon ?: resolvedBundleIcon;
    if (!hiddenStartMode) {
        [NSApp unhide:nil];
    }
    
    // Create window
    NSRect frame = NSMakeRect(0, 0, 860, 620);
    NSSize minSize = NSMakeSize(860, 620);
    if (prefersFullHeightInitialFrame) {
        NSScreen *screen = [NSScreen mainScreen];
        if (screen) {
            NSRect visible = [screen visibleFrame];
            frame.size.height = visible.size.height;
            frame.origin.x = NSMinX(visible) + floor((visible.size.width - frame.size.width) / 2.0);
            frame.origin.y = NSMinY(visible);
        }
    }
    if (isSerenityApp) {
        NSScreen *screen = [NSScreen mainScreen];
        minSize = NSMakeSize(980, 560);
        if (screen) {
            NSRect visible = [screen visibleFrame];
            CGFloat targetHeight = floor(visible.size.height);
            CGFloat targetInnerWidth = MAX(1220.0, targetHeight * 1.48);
            CGFloat targetWidth = MIN(MAX(980.0, targetInnerWidth), floor(visible.size.width * 0.92));
            frame.size.width = targetWidth;
            frame.size.height = targetHeight;
            frame.origin.x = NSMinX(visible) + floor((visible.size.width - frame.size.width) / 2.0);
            frame.origin.y = NSMinY(visible);
        } else {
            frame.size.width = 1220.0;
            frame.size.height = 760.0;
        }
    }
    if (self.enableNativeViewMenu) {
        // Priorities starts narrow and should remain resizable down to a compact width.
        frame = NSMakeRect(0, 0, 420, 640);
        minSize = NSMakeSize(340, 260);
        NSScreen *screen = [NSScreen mainScreen];
        if (screen) {
            NSRect visible = [screen visibleFrame];
            frame.origin.x = NSMinX(visible) + floor((visible.size.width - frame.size.width) / 2.0);
            frame.origin.y = NSMaxY(visible) - frame.size.height;
        }
    } else if (prefersNarrowTallLayout) {
        minSize = NSMakeSize(360, 420);
        NSScreen *screen = [NSScreen mainScreen];
        if (screen) {
            NSRect visible = [screen visibleFrame];
            CGFloat width = floor(visible.size.width / 3.0);
            if (width < 420.0) {
                width = 420.0;
            } else if (width > 740.0) {
                width = 740.0;
            }
            frame.size.width = width;
            frame.size.height = visible.size.height;
            frame.origin.x = NSMinX(visible) + floor((visible.size.width - width) / 2.0);
            frame.origin.y = NSMinY(visible);
        }
    } else if (prefersMaxInitialFrame) {
        NSScreen *screen = [NSScreen mainScreen];
        if (screen) {
            NSRect visible = [screen visibleFrame];
            frame = visible;
            minSize = NSMakeSize(860, 620);
        }
    }
    NSDictionary *hostInfoDictionary = [[NSBundle mainBundle] infoDictionary];
    id configuredInitialWidth = hostInfoDictionary[@"WizardryInitialWidth"];
    id configuredInitialHeight = hostInfoDictionary[@"WizardryInitialHeight"];
    id configuredMinimumWidth = hostInfoDictionary[@"WizardryMinimumWidth"];
    id configuredMinimumHeight = hostInfoDictionary[@"WizardryMinimumHeight"];
    if ([configuredMinimumWidth respondsToSelector:@selector(doubleValue)]) {
        CGFloat width = [configuredMinimumWidth doubleValue];
        if (width >= 320.0) {
            minSize.width = width;
        }
    }
    if ([configuredMinimumHeight respondsToSelector:@selector(doubleValue)]) {
        CGFloat height = [configuredMinimumHeight doubleValue];
        if (height >= 260.0) {
            minSize.height = height;
        }
    }
    if ([configuredInitialWidth respondsToSelector:@selector(doubleValue)]) {
        CGFloat width = [configuredInitialWidth doubleValue];
        if (width >= minSize.width) {
            frame.size.width = width;
        }
    }
    if ([configuredInitialHeight respondsToSelector:@selector(doubleValue)]) {
        CGFloat height = [configuredInitialHeight doubleValue];
        if (height >= minSize.height) {
            frame.size.height = height;
        }
    }
    NSWindowStyleMask styleMask = NSWindowStyleMaskTitled |
                                   NSWindowStyleMaskClosable |
                                   NSWindowStyleMaskMiniaturizable |
                                   NSWindowStyleMaskResizable |
                                   NSWindowStyleMaskFullSizeContentView;
    
    self.window = [[NSWindow alloc] initWithContentRect:frame
                                              styleMask:styleMask
                                                backing:NSBackingStoreBuffered
                                                  defer:NO];
    self.window.delegate = self;
    [self.window setMinSize:minSize];
    if (!prefersNarrowTallLayout && !self.enableNativeViewMenu && !prefersMaxInitialFrame && !prefersFullHeightInitialFrame) {
        [self.window center];
    }
    [self.window setTitle:[NSString stringWithFormat:@"Wizardry - %@", appName]];
    [self.window setTitlebarAppearsTransparent:YES];
    [self.window setTitleVisibility:NSWindowTitleHidden];
    // Owl uses explicit side drag zones so tab clicks/drags never move the window.
    [self.window setMovableByWindowBackground:!prefersSideDragZones];
    if (self.enableNativeBootSplash && self.prioritiesBootBgColor) {
        [self.window setBackgroundColor:self.prioritiesBootBgColor];
    } else {
        [self.window setBackgroundColor:[NSColor colorWithSRGBRed:0.93 green:0.95 blue:0.98 alpha:1.0]];
    }
    if (@available(macOS 11.0, *)) {
        [self.window setToolbarStyle:NSWindowToolbarStyleUnified];
    }
    if (@available(macOS 11.0, *)) {
        [self.window setTitlebarSeparatorStyle:NSTitlebarSeparatorStyleNone];
    }
    // Create WebView with message handler
    WKWebViewConfiguration *config = [[WKWebViewConfiguration alloc] init];
    if (config.preferences) {
        config.preferences.javaScriptCanOpenWindowsAutomatically = YES;
    }
    WKUserContentController *contentController = [[WKUserContentController alloc] init];
    [contentController addScriptMessageHandler:self name:@"wizardry"];
    WKUserScript *bridgeBootstrap =
        [[WKUserScript alloc] initWithSource:[self desktopBridgeBootstrapSource]
                               injectionTime:WKUserScriptInjectionTimeAtDocumentStart
                            forMainFrameOnly:YES];
    [contentController addUserScript:bridgeBootstrap];
    config.userContentController = contentController;
    
    NSView *rootView = [[NSView alloc] initWithFrame:frame];
    self.hostRootView = rootView;
    [rootView setAutoresizesSubviews:YES];
    if (self.enableNativeBootSplash && self.prioritiesBootBgColor) {
        [rootView setWantsLayer:YES];
        rootView.layer.backgroundColor = [self.prioritiesBootBgColor CGColor];
    }

    CGFloat dragStripHeight = 44.0;
    NSRect webFrame = NSMakeRect(0, 0, frame.size.width, frame.size.height);
    if (isForgeApp || isArtificerApp) {
        WizardryForgeWebView *forgeWebView = [[WizardryForgeWebView alloc] initWithFrame:webFrame configuration:config];
        forgeWebView.appDelegate = self;
        NSMutableArray<NSPasteboardType> *dragTypes = [NSMutableArray arrayWithArray:[NSImage imagePasteboardTypes]];
        if (![dragTypes containsObject:NSPasteboardTypeFileURL]) {
            [dragTypes addObject:NSPasteboardTypeFileURL];
        }
        [forgeWebView registerForDraggedTypes:dragTypes];
        self.webView = forgeWebView;
    } else {
        self.webView = [[WKWebView alloc] initWithFrame:webFrame configuration:config];
    }
    self.webView.UIDelegate = self;
    @try {
        // Avoid white intermediate paint by letting the themed host window color
        // show through until page styles apply.
        [self.webView setValue:@NO forKey:@"drawsBackground"];
    } @catch (NSException *exception) {
        (void)exception;
    }
    if (@available(macOS 11.0, *)) {
        NSColor *pageBackingColor = self.prioritiesBootBgColor ?: self.window.backgroundColor ?: [NSColor colorWithSRGBRed:0.93 green:0.95 blue:0.98 alpha:1.0];
        self.webView.underPageBackgroundColor = pageBackingColor;
    }
    NSString *pageZoomEnv = [[[NSProcessInfo processInfo] environment] objectForKey:@"WIZARDRY_PAGE_ZOOM"];
    if (pageZoomEnv) {
        if (@available(macOS 11.0, *)) {
            double pageZoom = [pageZoomEnv doubleValue];
            if (pageZoom >= 0.50 && pageZoom <= 2.00) {
                self.webView.pageZoom = pageZoom;
            }
        }
    }
    [self.webView setAutoresizingMask:(NSViewWidthSizable | NSViewHeightSizable)];
    [rootView addSubview:self.webView];

    // Keep interactive controls clickable while exposing explicit drag-only areas.
    if (prefersSideDragZones) {
        // 1) Broad top strip: draggable above controls across the whole window.
        CGFloat topStripHeight = 24.0;
        NSRect topStripFrame = NSMakeRect(0.0,
                                          frame.size.height - topStripHeight,
                                          frame.size.width,
                                          topStripHeight);
        NSView *topStrip = [[WizardryDragStripView alloc] initWithFrame:topStripFrame];
        [topStrip setAutoresizingMask:(NSViewWidthSizable | NSViewMinYMargin)];
        [topStrip setWantsLayer:YES];
        topStrip.layer.backgroundColor = [[NSColor clearColor] CGColor];
        [rootView addSubview:topStrip];

        // 2) Left header gutter: draggable to the left of tabs.
        CGFloat headerBandHeight = dragStripHeight;
        CGFloat leftGutterWidth = 84.0;
        NSRect leftHeaderGutterFrame = NSMakeRect(0.0,
                                                  frame.size.height - headerBandHeight,
                                                  leftGutterWidth,
                                                  headerBandHeight);
        NSView *leftHeaderGutter = [[WizardryDragStripView alloc] initWithFrame:leftHeaderGutterFrame];
        [leftHeaderGutter setAutoresizingMask:(NSViewMaxXMargin | NSViewMinYMargin)];
        [leftHeaderGutter setWantsLayer:YES];
        leftHeaderGutter.layer.backgroundColor = [[NSColor clearColor] CGColor];
        [rootView addSubview:leftHeaderGutter];

        // 3) Header center gap: draggable between tabs and right-side controls.
        CGFloat tabsReservedWidth = 350.0;
        CGFloat rightControlsReservedWidth = 190.0;
        CGFloat centerGapX = leftGutterWidth + tabsReservedWidth;
        CGFloat centerGapWidth = frame.size.width - centerGapX - rightControlsReservedWidth;
        if (centerGapWidth < 72.0) {
            centerGapWidth = 72.0;
        }
        if (centerGapX + centerGapWidth > frame.size.width) {
            centerGapWidth = MAX(0.0, frame.size.width - centerGapX);
        }
        NSRect centerGapFrame = NSMakeRect(centerGapX,
                                           frame.size.height - headerBandHeight,
                                           centerGapWidth,
                                           headerBandHeight);
        NSView *centerGapStrip = [[WizardryDragStripView alloc] initWithFrame:centerGapFrame];
        [centerGapStrip setAutoresizingMask:(NSViewWidthSizable | NSViewMinYMargin)];
        [centerGapStrip setWantsLayer:YES];
        centerGapStrip.layer.backgroundColor = [[NSColor clearColor] CGColor];
        [rootView addSubview:centerGapStrip];
    } else if (self.enableHeaderDragHoles) {
        // Priorities and Headquarters need broad drag affordance in the top band,
        // but interactive controls (tabs + right controls) must remain clickable.
        if ([appSlug isEqualToString:@"headquarters"]) {
            self.prioritiesTitleHoleLeftWidth = 240.0;
            self.prioritiesTitleHoleRightWidth = 240.0;
            self.prioritiesRightControlsReservedWidth = 200.0;
        } else if ([appSlug isEqualToString:@"boycott"]) {
            CGFloat centerX = floor(frame.size.width / 2.0);
            self.prioritiesTitleHoleLeftWidth = MAX(0.0, centerX - 40.0);
            self.prioritiesTitleHoleRightWidth = MAX(0.0, frame.size.width - centerX);
            self.prioritiesRightControlsReservedWidth = 0.0;
        } else if ([appSlug isEqualToString:@"serenity"]) {
            self.prioritiesTitleHoleLeftWidth = 420.0;
            self.prioritiesTitleHoleRightWidth = 24.0;
            self.prioritiesRightControlsReservedWidth = 320.0;
        } else if ([appSlug isEqualToString:@"artificer"]) {
            self.prioritiesTitleHoleLeftWidth = 176.0;
            self.prioritiesTitleHoleRightWidth = 128.0;
            self.prioritiesRightControlsReservedWidth = 176.0;
        } else {
            self.prioritiesTitleHoleLeftWidth = 36.0;
            self.prioritiesTitleHoleRightWidth = 10.0;
            self.prioritiesRightControlsReservedWidth = 168.0;
        }

        self.prioritiesTopDragStrip = [[WizardryDragStripView alloc] initWithFrame:NSZeroRect];
        [self.prioritiesTopDragStrip setAutoresizingMask:(NSViewWidthSizable | NSViewMinYMargin)];
        [self.prioritiesTopDragStrip setWantsLayer:YES];
        self.prioritiesTopDragStrip.layer.backgroundColor = [[NSColor clearColor] CGColor];
        [rootView addSubview:self.prioritiesTopDragStrip];

        self.prioritiesLeftHeaderDragStrip = [[WizardryDragStripView alloc] initWithFrame:NSZeroRect];
        [self.prioritiesLeftHeaderDragStrip setAutoresizingMask:(NSViewMaxXMargin | NSViewMinYMargin)];
        [self.prioritiesLeftHeaderDragStrip setWantsLayer:YES];
        self.prioritiesLeftHeaderDragStrip.layer.backgroundColor = [[NSColor clearColor] CGColor];
        [rootView addSubview:self.prioritiesLeftHeaderDragStrip];

        self.prioritiesRightHeaderDragStrip = [[WizardryDragStripView alloc] initWithFrame:NSZeroRect];
        [self.prioritiesRightHeaderDragStrip setAutoresizingMask:(NSViewWidthSizable | NSViewMinYMargin)];
        [self.prioritiesRightHeaderDragStrip setWantsLayer:YES];
        self.prioritiesRightHeaderDragStrip.layer.backgroundColor = [[NSColor clearColor] CGColor];
        [rootView addSubview:self.prioritiesRightHeaderDragStrip];

        [self layoutPrioritiesDragStrips];
    } else {
        CGFloat stripX = 0.0;
        CGFloat dragStripWidth = self.enableNativeViewMenu ? 140.0 : 320.0;
        NSUInteger stripMask = (NSViewMinXMargin | NSViewMaxXMargin | NSViewMinYMargin);
        if (self.prefersWideDragStrip) {
            CGFloat leftReserved = 300.0;
            CGFloat rightReserved = 150.0;
            dragStripWidth = frame.size.width - leftReserved - rightReserved;
            if (dragStripWidth < 220.0) {
                dragStripWidth = frame.size.width * 0.36;
            }
            if (dragStripWidth > frame.size.width) {
                dragStripWidth = frame.size.width;
            }
            stripX = leftReserved;
            if (stripX + dragStripWidth > frame.size.width) {
                stripX = frame.size.width - dragStripWidth;
            }
            if (stripX < 0.0) {
                stripX = 0.0;
            }
            stripMask = (NSViewWidthSizable | NSViewMinYMargin);
        } else {
            if (dragStripWidth > frame.size.width) {
                dragStripWidth = frame.size.width;
            }
            stripX = (frame.size.width - dragStripWidth) / 2.0;
        }
        NSRect stripFrame = NSMakeRect(stripX,
                                       frame.size.height - dragStripHeight,
                                       dragStripWidth,
                                       dragStripHeight);
        NSView *dragStrip = [[WizardryDragStripView alloc] initWithFrame:stripFrame];
        [dragStrip setAutoresizingMask:stripMask];
        [dragStrip setWantsLayer:YES];
        dragStrip.layer.backgroundColor = [[NSColor clearColor] CGColor];
        [rootView addSubview:dragStrip];
    }

    if (self.enableNativeBootSplash) {
        [self showNativeBootSplashInView:rootView];
    }

    [self.window setContentView:rootView];
    if (self.webView) {
        [self.window makeFirstResponder:self.webView];
    }
    [self updateStatusItemVisibility];

    if (hiddenStartMode) {
        [self.window orderOut:nil];
        [NSApp hide:nil];
        [self syncStonrActivationPolicy];
        [self updateStatusItemVisibility];
    } else {
        // Re-activate after the window exists so workspace launches behave like
        // regular desktop apps (not hidden/background-only processes).
        [self safelyShowMainWindowActivatingApp:YES orderRegardless:YES];
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.08 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            // Start-at-login launches can switch into accessory/tray mode before
            // this delayed activation runs. Forcing main-window promotion after
            // that transition trips AppKit assertions on macOS 26.
            BOOL foregroundWindowReassertionAllowed =
                self.window &&
                [self.window isVisible] &&
                ![NSApp isHidden] &&
                [NSApp activationPolicy] == NSApplicationActivationPolicyRegular &&
                !self.keepRunningInBackground;
            if (!foregroundWindowReassertionAllowed) {
                return;
            }
            [self safelyShowMainWindowActivatingApp:YES orderRegardless:YES];
        });
    }
    
    // Load the app HTML
    NSURL *url = [NSURL fileURLWithPath:indexPath];
    NSString *hostTestQuery = [self hostTestQueryString];
    if (hostTestQuery.length > 0) {
        NSURLComponents *components = [NSURLComponents componentsWithURL:url resolvingAgainstBaseURL:NO];
        components.percentEncodedQuery = hostTestQuery;
        if (components.URL) {
            url = components.URL;
        }
    }
    // Forge renders app/workspace icons from absolute file paths (often outside the
    // current app folder), so read access must include the broader filesystem tree.
    NSURL *allowDir = [NSURL fileURLWithPath:@"/" isDirectory:YES];
    [self.webView loadFileURL:url allowingReadAccessToURL:allowDir];
    dispatch_async(dispatch_get_main_queue(), ^{
        if (self.webView) {
            [self.window makeFirstResponder:self.webView];
        }
    });
}

- (void)userContentController:(WKUserContentController *)userContentController
      didReceiveScriptMessage:(WKScriptMessage *)message
{
    // Expect: { command: ["spell-name", "arg1", "arg2"] }
    if (![message.body isKindOfClass:[NSDictionary class]]) {
        NSLog(@"Invalid message format: not a dictionary");
        return;
    }
    
    NSDictionary *body = (NSDictionary *)message.body;
    NSString *messageId = body[@"id"];
    NSArray *command = body[@"command"];
    
    if (![command isKindOfClass:[NSArray class]] || command.count == 0) {
        [self sendError:messageId message:@"Command must be a non-empty array"];
        return;
    }
    
    // Execute the command
    [self executeCommand:command withId:messageId fromWebView:(message.webView ?: self.webView)];
}

- (void)executeCommand:(NSArray *)command withId:(NSString *)messageId fromWebView:(WKWebView *)sourceWebView {
    NSArray *commandCopy = [command copy];
    NSString *messageIdCopy = [messageId copy];
    WKWebView *sourceWebViewCopy = sourceWebView ?: self.webView;

    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        NSString *program = commandCopy[0];
        NSArray *args = (commandCopy.count > 1) ? [commandCopy subarrayWithRange:NSMakeRange(1, commandCopy.count - 1)] : @[];

        if ([program isEqualToString:@"__wizardry_host_app_action"]) {
            for (id argument in args) {
                if (![argument isKindOfClass:[NSString class]]) {
                    dispatch_async(dispatch_get_main_queue(), ^{
                        [self sendResultToWebView:sourceWebViewCopy messageId:messageIdCopy stdout:@"" stderr:@"app action arguments must be strings" exitCode:64 error:nil];
                    });
                    return;
                }
            }
            char handler[PATH_MAX];
            const char *handlerError = NULL;
            int handlerStatus = wizardry_app_action_handler(self.appPath.fileSystemRepresentation, handler, &handlerError);
            if (handlerStatus != 0) {
                NSString *detail = [NSString stringWithUTF8String:handlerError];
                dispatch_async(dispatch_get_main_queue(), ^{
                    [self sendResultToWebView:sourceWebViewCopy messageId:messageIdCopy stdout:@"" stderr:detail exitCode:handlerStatus error:nil];
                });
                return;
            }
            program = @"/bin/sh";
            NSMutableArray *actionArgs = [NSMutableArray arrayWithObject:[NSString stringWithUTF8String:handler]];
            [actionArgs addObjectsFromArray:args];
            args = actionArgs;
        }

        if ([program isEqualToString:@"__wizardry_host_open_window"]) {
            NSString *urlString = @"";
            NSString *windowTitle = self.window ? self.window.title : @"Wizardry";
            CGFloat width = 980.0;
            CGFloat height = 720.0;
            if (args.count >= 1) {
                urlString = [NSString stringWithFormat:@"%@", args[0]];
            }
            if (args.count >= 2) {
                windowTitle = [NSString stringWithFormat:@"%@", args[1]];
            }
            if (args.count >= 3) {
                double parsedWidth = [[NSString stringWithFormat:@"%@", args[2]] doubleValue];
                width = MAX(420.0, parsedWidth);
            }
            if (args.count >= 4) {
                double parsedHeight = [[NSString stringWithFormat:@"%@", args[3]] doubleValue];
                height = MAX(320.0, parsedHeight);
            }
            if (urlString.length == 0) {
                dispatch_async(dispatch_get_main_queue(), ^{
                    [self sendResultToWebView:sourceWebViewCopy messageId:messageIdCopy stdout:@"" stderr:@"missing window URL" exitCode:1 error:nil];
                });
                return;
            }

            NSURL *url = [NSURL URLWithString:urlString];
            if (!url) {
                dispatch_async(dispatch_get_main_queue(), ^{
                    [self sendResultToWebView:sourceWebViewCopy messageId:messageIdCopy stdout:@"" stderr:@"invalid window URL" exitCode:1 error:nil];
                });
                return;
            }

            NSURLRequest *request = [NSURLRequest requestWithURL:url];
            dispatch_async(dispatch_get_main_queue(), ^{
                [self createAuxWindowWithConfiguration:nil
                                               request:request
                                           windowTitle:windowTitle
                                                 width:width
                                                height:height];
                [self sendResultToWebView:sourceWebViewCopy messageId:messageIdCopy stdout:@"ok" stderr:@"" exitCode:0 error:nil];
            });
            return;
        }

        if ([program isEqualToString:@"__wizardry_host_restart_self"]) {
            NSString *bundlePath = [[[NSBundle mainBundle] bundlePath] stringByStandardizingPath];
            NSString *stagedBundlePath = @"";
            if (args.count >= 1) {
                bundlePath = [[[NSString stringWithFormat:@"%@", args[0]] stringByExpandingTildeInPath] stringByStandardizingPath];
            }
            if (args.count >= 2) {
                stagedBundlePath = [[[NSString stringWithFormat:@"%@", args[1]] stringByExpandingTildeInPath] stringByStandardizingPath];
            }

            dispatch_async(dispatch_get_main_queue(), ^{
                NSFileManager *fm = [NSFileManager defaultManager];
                BOOL isDirectory = NO;
                if (bundlePath.length == 0 || ![fm fileExistsAtPath:bundlePath isDirectory:&isDirectory] || !isDirectory) {
                    [self sendResultToWebView:sourceWebViewCopy
                                     messageId:messageIdCopy
                                        stdout:@""
                                        stderr:@"restart bundle not found"
                                      exitCode:1
                                         error:nil];
                    return;
                }
                if (stagedBundlePath.length > 0) {
                    BOOL isStagedDirectory = NO;
                    if (![fm fileExistsAtPath:stagedBundlePath isDirectory:&isStagedDirectory] || !isStagedDirectory) {
                        [self sendResultToWebView:sourceWebViewCopy
                                         messageId:messageIdCopy
                                            stdout:@""
                                            stderr:@"staged restart bundle not found"
                                          exitCode:1
                                             error:nil];
                        return;
                    }
                }

                NSString *restartScript =
                    @"log_root=\"${XDG_STATE_HOME:-$HOME/.local/state}/wizardry-apps\"; "
                    @"log_file=\"$log_root/host-restart.log\"; "
                    @"mkdir -p \"$log_root\" || exit 1; "
                    @"timestamp() { /bin/date '+%Y-%m-%d %H:%M:%S'; }; "
                    @"printf '[%s] restart requested bundle=%s stage=%s pid=%s\\n' \"$(timestamp)\" \"$WIZARDRY_RESTART_BUNDLE\" \"$WIZARDRY_RESTART_STAGE\" \"$WIZARDRY_RESTART_PID\" >> \"$log_file\"; "
                    @"while /bin/kill -0 \"$WIZARDRY_RESTART_PID\" >/dev/null 2>&1; do /bin/sleep 0.1; done; "
                    @"backup_bundle=''; "
                    @"restore_original() { "
                    @"  if [ -n \"$backup_bundle\" ] && [ -d \"$backup_bundle\" ]; then "
                    @"    /bin/rm -rf \"$WIZARDRY_RESTART_BUNDLE\"; "
                    @"    /bin/mv \"$backup_bundle\" \"$WIZARDRY_RESTART_BUNDLE\" || true; "
                    @"  fi; "
                    @"}; "
                    @"if [ -n \"$WIZARDRY_RESTART_STAGE\" ]; then "
                    @"  backup_bundle=\"${WIZARDRY_RESTART_BUNDLE}.backup.$$\"; "
                    @"  /bin/rm -rf \"$backup_bundle\"; "
                    @"  if [ -d \"$WIZARDRY_RESTART_BUNDLE\" ]; then "
                    @"    /bin/mv \"$WIZARDRY_RESTART_BUNDLE\" \"$backup_bundle\" || { "
                    @"      printf '[%s] restart failed moving current bundle aside\\n' \"$(timestamp)\" >> \"$log_file\"; "
                    @"      exit 1; "
                    @"    }; "
                    @"  fi; "
                    @"  if ! /bin/mv \"$WIZARDRY_RESTART_STAGE\" \"$WIZARDRY_RESTART_BUNDLE\"; then "
                    @"    printf '[%s] restart failed activating staged bundle\\n' \"$(timestamp)\" >> \"$log_file\"; "
                    @"    restore_original; "
                    @"    exit 1; "
                    @"  fi; "
                    @"fi; "
                    @"if ! /usr/bin/open -n \"$WIZARDRY_RESTART_BUNDLE\"; then "
                    @"  printf '[%s] restart failed reopening bundle\\n' \"$(timestamp)\" >> \"$log_file\"; "
                    @"  restore_original; "
                    @"  exit 1; "
                    @"fi; "
                    @"if [ -n \"$backup_bundle\" ] && [ -d \"$backup_bundle\" ]; then "
                    @"  /bin/rm -rf \"$backup_bundle\"; "
                    @"fi; "
                    @"printf '[%s] restart reopened bundle=%s\\n' \"$(timestamp)\" \"$WIZARDRY_RESTART_BUNDLE\" >> \"$log_file\"";

                NSTask *task = [[NSTask alloc] init];
                task.launchPath = @"/bin/sh";
                task.arguments = @[ @"-c", restartScript ];
                NSMutableDictionary *env = [NSMutableDictionary dictionaryWithDictionary:[[NSProcessInfo processInfo] environment]];
                env[@"WIZARDRY_RESTART_BUNDLE"] = bundlePath;
                env[@"WIZARDRY_RESTART_STAGE"] = stagedBundlePath ?: @"";
                env[@"WIZARDRY_RESTART_PID"] = [NSString stringWithFormat:@"%d", (int)[[NSProcessInfo processInfo] processIdentifier]];
                task.environment = env;

                NSFileHandle *nullDevice = [NSFileHandle fileHandleWithNullDevice];
                task.standardOutput = nullDevice;
                task.standardError = nullDevice;
                task.standardInput = nullDevice;

                @try {
                    [task launch];
                } @catch (NSException *exception) {
                    NSString *err = [NSString stringWithFormat:@"failed to schedule restart: %@", exception.reason ?: @"unknown"];
                    [self sendResultToWebView:sourceWebViewCopy
                                     messageId:messageIdCopy
                                        stdout:@""
                                        stderr:err
                                      exitCode:1
                                         error:nil];
                    return;
                }

                [self sendResultToWebView:sourceWebViewCopy
                                 messageId:messageIdCopy
                                    stdout:@"scheduled"
                                    stderr:@""
                                  exitCode:0
                                     error:nil];

                dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.12 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
                    self.explicitQuitRequested = YES;
                    [NSApp terminate:nil];
                });
            });
            return;
        }

        if ([program isEqualToString:@"__wizardry_host_resize"]) {
            CGFloat width = 1060.0;
            CGFloat height = 860.0;
            if (args.count >= 1) {
                width = MAX(420.0, [args[0] doubleValue]);
            }
            if (args.count >= 2) {
                height = MAX(520.0, [args[1] doubleValue]);
            }

            dispatch_async(dispatch_get_main_queue(), ^{
                if (self.window) {
                    NSRect frame = [self.window frame];
                    NSRect newFrame = frame;
                    newFrame.origin.y = NSMaxY(frame) - height;
                    newFrame.size.width = width;
                    newFrame.size.height = height;
                    [self.window setFrame:newFrame display:YES animate:NO];
                    [self layoutPrioritiesDragStrips];
                }
                [self sendResultToWebView:sourceWebViewCopy messageId:messageIdCopy stdout:@"" stderr:@"" exitCode:0 error:nil];
            });
            return;
        }

        if ([program isEqualToString:@"__wizardry_host_center_x"]) {
            dispatch_async(dispatch_get_main_queue(), ^{
                if (self.window) {
                    NSScreen *screen = self.window.screen ?: [NSScreen mainScreen];
                    if (screen) {
                        NSRect visible = [screen visibleFrame];
                        NSRect frame = [self.window frame];
                        frame.origin.x = NSMinX(visible) + (visible.size.width - frame.size.width) / 2.0;
                        if (frame.origin.x < NSMinX(visible)) {
                            frame.origin.x = NSMinX(visible);
                        }
                        [self.window setFrame:frame display:YES animate:NO];
                    }
                }
                [self sendResultToWebView:sourceWebViewCopy messageId:messageIdCopy stdout:@"" stderr:@"" exitCode:0 error:nil];
            });
            return;
        }

        if ([program isEqualToString:@"__wizardry_host_pin_top"]) {
            dispatch_async(dispatch_get_main_queue(), ^{
                if (self.window) {
                    NSScreen *screen = self.window.screen ?: [NSScreen mainScreen];
                    if (screen) {
                        NSRect visible = [screen visibleFrame];
                        NSRect frame = [self.window frame];
                        frame.origin.y = NSMaxY(visible) - frame.size.height;
                        if (frame.origin.y < NSMinY(visible)) {
                            frame.origin.y = NSMinY(visible);
                        }
                        [self.window setFrame:frame display:YES animate:NO];
                    }
                }
                [self sendResultToWebView:sourceWebViewCopy messageId:messageIdCopy stdout:@"" stderr:@"" exitCode:0 error:nil];
            });
            return;
        }

        if ([program isEqualToString:@"__wizardry_host_snap_top_left"]) {
            dispatch_async(dispatch_get_main_queue(), ^{
                if (self.window) {
                    NSScreen *screen = self.window.screen ?: [NSScreen mainScreen];
                    if (screen) {
                        NSRect visible = [screen visibleFrame];
                        NSRect frame = [self.window frame];
                        frame.origin.x = NSMinX(visible);
                        frame.origin.y = NSMaxY(visible) - frame.size.height;
                        if (frame.origin.y < NSMinY(visible)) {
                            frame.origin.y = NSMinY(visible);
                        }
                        [self.window setFrame:frame display:YES animate:NO];
                    }
                }
                [self sendResultToWebView:sourceWebViewCopy messageId:messageIdCopy stdout:@"" stderr:@"" exitCode:0 error:nil];
            });
            return;
        }

        if ([program isEqualToString:@"__wizardry_host_snap_top_right"]) {
            dispatch_async(dispatch_get_main_queue(), ^{
                if (self.window) {
                    NSScreen *screen = self.window.screen ?: [NSScreen mainScreen];
                    if (screen) {
                        NSRect visible = [screen visibleFrame];
                        NSRect frame = [self.window frame];
                        frame.origin.x = NSMaxX(visible) - frame.size.width;
                        if (frame.origin.x < NSMinX(visible)) {
                            frame.origin.x = NSMinX(visible);
                        }
                        frame.origin.y = NSMaxY(visible) - frame.size.height;
                        if (frame.origin.y < NSMinY(visible)) {
                            frame.origin.y = NSMinY(visible);
                        }
                        [self.window setFrame:frame display:YES animate:NO];
                    }
                }
                [self sendResultToWebView:sourceWebViewCopy messageId:messageIdCopy stdout:@"" stderr:@"" exitCode:0 error:nil];
            });
            return;
        }

        if ([program isEqualToString:@"__wizardry_host_snap_state"]) {
            dispatch_async(dispatch_get_main_queue(), ^{
                NSString *snapState = @"none";
                if (self.window) {
                    NSScreen *screen = self.window.screen ?: [NSScreen mainScreen];
                    if (screen) {
                        NSRect visible = [screen visibleFrame];
                        NSRect frame = [self.window frame];
                        CGFloat tol = 2.0;
                        BOOL topAligned = fabs(NSMaxY(frame) - NSMaxY(visible)) <= tol;
                        if (topAligned) {
                            if (fabs(NSMinX(frame) - NSMinX(visible)) <= tol) {
                                snapState = @"left";
                            } else if (fabs(NSMaxX(frame) - NSMaxX(visible)) <= tol) {
                                snapState = @"right";
                            } else if (fabs(NSMidX(frame) - NSMidX(visible)) <= tol) {
                                snapState = @"center";
                            }
                        }
                    }
                }
                [self sendResultToWebView:sourceWebViewCopy messageId:messageIdCopy stdout:snapState stderr:@"" exitCode:0 error:nil];
            });
            return;
        }

        if ([program isEqualToString:@"__wizardry_host_boot_ready"]) {
            dispatch_async(dispatch_get_main_queue(), ^{
                [self hideNativeBootSplash];
                [self sendResultToWebView:sourceWebViewCopy messageId:messageIdCopy stdout:@"" stderr:@"" exitCode:0 error:nil];
            });
            return;
        }

        if ([program isEqualToString:@"__wizardry_host_set_background_mode"]) {
            BOOL enabled = NO;
            BOOL wantsStatusItem = NO;
            if (args.count >= 1) {
                NSString *raw = [NSString stringWithFormat:@"%@", args[0]];
                enabled = [@[@"1", @"true", @"yes", @"on"] containsObject:[raw lowercaseString]];
            }
            if (args.count >= 2) {
                NSString *raw = [NSString stringWithFormat:@"%@", args[1]];
                wantsStatusItem = [@[@"1", @"true", @"yes", @"on"] containsObject:[raw lowercaseString]];
            }
            dispatch_async(dispatch_get_main_queue(), ^{
                [self applyBackgroundModeEnabled:enabled showStatusItem:wantsStatusItem];
                [self sendResultToWebView:sourceWebViewCopy messageId:messageIdCopy stdout:@"" stderr:@"" exitCode:0 error:nil];
            });
            return;
        }

        if ([program isEqualToString:@"__wizardry_host_status_item_state"]) {
            dispatch_async(dispatch_get_main_queue(), ^{
                NSStatusBarButton *button = self.statusItem.button;
                BOOL buttonAttached = (button && button.window) ? YES : NO;
                NSString *stdout = [NSString stringWithFormat:@"background=%d\nshow_status_item=%d\nhas_status_item=%d\nstatus_item_rendered=%d\nbutton_attached=%d\nrepair_attempts=%ld\n",
                                    self.keepRunningInBackground ? 1 : 0,
                                    self.showStatusItem ? 1 : 0,
                                    self.statusItem ? 1 : 0,
                                    [self isStatusItemRendered] ? 1 : 0,
                                    buttonAttached ? 1 : 0,
                                    (long)self.statusItemRepairAttempts];
                [self sendResultToWebView:sourceWebViewCopy messageId:messageIdCopy stdout:stdout stderr:@"" exitCode:0 error:nil];
            });
            return;
        }

        if ([program isEqualToString:@"__wizardry_host_status_item_preview"]) {
            NSString *requestedState = args.count >= 1 ? [NSString stringWithFormat:@"%@", args[0]] : @"";
            NSString *preferredPath = args.count >= 2 ? [NSString stringWithFormat:@"%@", args[1]] : @"";
            dispatch_async(dispatch_get_main_queue(), ^{
                NSString *requestedStateText = requestedState ?: @"";
                NSString *relayState = [requestedStateText stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
                if (!relayState.length) {
                    if ([self isArtificerApp]) {
                        NSDictionary<NSString *, id> *snapshot = [self.artificerStatusSnapshot isKindOfClass:[NSDictionary class]] ? self.artificerStatusSnapshot : @{};
                        relayState = [snapshot[@"status"] isKindOfClass:[NSString class]] ? snapshot[@"status"] : @"idle";
                    } else if ([self isStonrApp]) {
                        NSDictionary<NSString *, NSString *> *snapshot = [self stonrRelayStatusSnapshot];
                        relayState = [snapshot[@"status"] isKindOfClass:[NSString class]] ? snapshot[@"status"] : @"unknown";
                    } else {
                        relayState = @"idle";
                    }
                }
                NSImage *preview = [self renderedStatusItemImageForRelayState:relayState busy:NO];
                NSString *previewPrefix = [self isArtificerApp] ? @"artificer-status-item" : ([self isMatchbookApp] ? @"matchbook-status-item" : @"wizardry-status-item");
                NSString *outputPath = [self writePNGPreviewForImage:preview prefix:previewPrefix preferredPath:preferredPath];
                if (!outputPath.length) {
                    [self sendResultToWebView:sourceWebViewCopy messageId:messageIdCopy stdout:@"" stderr:@"status item preview render failed" exitCode:1 error:nil];
                    return;
                }
                NSString *stdout = [NSString stringWithFormat:@"path=%@\nstate=%@\n", outputPath, relayState];
                [self sendResultToWebView:sourceWebViewCopy messageId:messageIdCopy stdout:stdout stderr:@"" exitCode:0 error:nil];
            });
            return;
        }

        if ([program isEqualToString:@"__wizardry_host_artificer_status_item_sync"]) {
            NSString *rawPayload = args.count >= 1 ? [NSString stringWithFormat:@"%@", args[0]] : @"{}";
            dispatch_async(dispatch_get_main_queue(), ^{
                NSDictionary *snapshot = @{};
                NSData *payloadData = [rawPayload dataUsingEncoding:NSUTF8StringEncoding];
                if (payloadData.length) {
                    id parsed = [NSJSONSerialization JSONObjectWithData:payloadData options:0 error:nil];
                    if ([parsed isKindOfClass:[NSDictionary class]]) {
                        snapshot = parsed;
                    }
                }
                self.artificerStatusSnapshot = snapshot;
                [self updateStatusItemVisibility];
                [self sendResultToWebView:sourceWebViewCopy messageId:messageIdCopy stdout:@"" stderr:@"" exitCode:0 error:nil];
            });
            return;
        }

        if ([program isEqualToString:@"__wizardry_host_matchbook_status_item_sync"]) {
            NSString *rawPayload = args.count >= 1 ? [NSString stringWithFormat:@"%@", args[0]] : @"{}";
            dispatch_async(dispatch_get_main_queue(), ^{
                NSDictionary *snapshot = @{};
                NSData *payloadData = [rawPayload dataUsingEncoding:NSUTF8StringEncoding];
                if (payloadData.length) {
                    id parsed = [NSJSONSerialization JSONObjectWithData:payloadData options:0 error:nil];
                    if ([parsed isKindOfClass:[NSDictionary class]]) {
                        snapshot = parsed;
                    }
                }
                self.matchbookStatusSnapshot = snapshot;
                [self updateStatusItemVisibility];
                [self sendResultToWebView:sourceWebViewCopy messageId:messageIdCopy stdout:@"" stderr:@"" exitCode:0 error:nil];
            });
            return;
        }

        if ([program isEqualToString:@"__wizardry_host_priorities_drag_hole"]) {
            CGFloat holeLeft = self.prioritiesTitleHoleLeftWidth;
            CGFloat holeRight = self.prioritiesTitleHoleRightWidth;
            CGFloat rightReserved = self.prioritiesRightControlsReservedWidth;
            if (args.count >= 1) {
                holeLeft = MAX(0.0, [args[0] doubleValue]);
            }
            if (args.count >= 2) {
                holeRight = MAX(0.0, [args[1] doubleValue]);
            }
            if (args.count >= 3) {
                rightReserved = MAX(0.0, [args[2] doubleValue]);
            }
            dispatch_async(dispatch_get_main_queue(), ^{
                self.prioritiesTitleHoleLeftWidth = holeLeft;
                self.prioritiesTitleHoleRightWidth = holeRight;
                self.prioritiesRightControlsReservedWidth = rightReserved;
                [self layoutPrioritiesDragStrips];
                [self sendResultToWebView:sourceWebViewCopy messageId:messageIdCopy stdout:@"" stderr:@"" exitCode:0 error:nil];
            });
            return;
        }

        if ([program isEqualToString:@"__wizardry_host_forge_workspace_drop_zone"]) {
            CGFloat left = 0.0;
            CGFloat top = 0.0;
            CGFloat right = 0.0;
            CGFloat bottom = 0.0;
            BOOL active = NO;
            if (args.count >= 4) {
                left = MAX(0.0, [args[0] doubleValue]);
                top = MAX(0.0, [args[1] doubleValue]);
                right = MAX(left, [args[2] doubleValue]);
                bottom = MAX(top, [args[3] doubleValue]);
                active = YES;
            }
            dispatch_async(dispatch_get_main_queue(), ^{
                self.forgeWorkspaceDropZoneLeft = left;
                self.forgeWorkspaceDropZoneTop = top;
                self.forgeWorkspaceDropZoneRight = right;
                self.forgeWorkspaceDropZoneBottom = bottom;
                self.forgeWorkspaceDropZoneActive = active;
                [self sendResultToWebView:sourceWebViewCopy messageId:messageIdCopy stdout:@"" stderr:@"" exitCode:0 error:nil];
            });
            return;
        }

        if ([program isEqualToString:@"__wizardry_host_forge_icon_drop_zone"]) {
            CGFloat left = 0.0;
            CGFloat top = 0.0;
            CGFloat right = 0.0;
            CGFloat bottom = 0.0;
            BOOL active = NO;
            if (args.count >= 4) {
                left = MAX(0.0, [args[0] doubleValue]);
                top = MAX(0.0, [args[1] doubleValue]);
                right = MAX(left, [args[2] doubleValue]);
                bottom = MAX(top, [args[3] doubleValue]);
                active = YES;
            }
            dispatch_async(dispatch_get_main_queue(), ^{
                self.forgeIconDropZoneLeft = left;
                self.forgeIconDropZoneTop = top;
                self.forgeIconDropZoneRight = right;
                self.forgeIconDropZoneBottom = bottom;
                self.forgeIconDropZoneActive = active;
                [self sendResultToWebView:sourceWebViewCopy messageId:messageIdCopy stdout:@"" stderr:@"" exitCode:0 error:nil];
            });
            return;
        }

        if ([program isEqualToString:@"__wizardry_host_test_simulate_file_drop"]) {
            NSString *phase = args.count >= 1 ? [NSString stringWithFormat:@"%@", args[0]] : @"";
            CGFloat domX = args.count >= 2 ? [[NSString stringWithFormat:@"%@", args[1]] doubleValue] : 0.0;
            CGFloat domY = args.count >= 3 ? [[NSString stringWithFormat:@"%@", args[2]] doubleValue] : 0.0;
            NSArray *pathArgs = args.count > 3 ? [args subarrayWithRange:NSMakeRange(3, args.count - 3)] : @[];
            dispatch_async(dispatch_get_main_queue(), ^{
                NSString *errorMessage = nil;
                BOOL ok = [self dispatchSimulatedFileDropPhase:phase domX:domX domY:domY paths:pathArgs errorMessage:&errorMessage];
                [self sendResultToWebView:sourceWebViewCopy
                                messageId:messageIdCopy
                                   stdout:(ok ? @"ok" : @"")
                                   stderr:(ok ? @"" : (errorMessage ?: @"simulated file drop failed"))
                                 exitCode:(ok ? 0 : 1)
                                    error:nil];
            });
            return;
        }

        if ([program isEqualToString:@"__wizardry_host_test_log"]) {
            NSString *tag = args.count >= 1 ? [NSString stringWithFormat:@"%@", args[0]] : @"host-test";
            NSArray *parts = args.count > 1 ? [args subarrayWithRange:NSMakeRange(1, args.count - 1)] : @[];
            NSMutableArray<NSString *> *resolvedParts = [NSMutableArray array];
            for (id value in parts) {
                [resolvedParts addObject:[NSString stringWithFormat:@"%@", value ?: @""]];
            }
            fprintf(stderr, "[%s] %s\n",
                    [[NSString stringWithFormat:@"%@", tag] UTF8String],
                    [[resolvedParts componentsJoinedByString:@" | "] UTF8String]);
            fflush(stderr);
            dispatch_async(dispatch_get_main_queue(), ^{
                [self sendResultToWebView:sourceWebViewCopy messageId:messageIdCopy stdout:@"" stderr:@"" exitCode:0 error:nil];
            });
            return;
        }

        if ([program isEqualToString:@"__wizardry_host_forge_icon_drop_target"]) {
            NSString *rootHint = @"";
            NSString *itemKey = @"";
            NSString *targetKind = @"";
            NSString *targetValue = @"";
            NSString *shapeMode = @"squircle";
            if (args.count >= 5) {
                rootHint = [NSString stringWithFormat:@"%@", args[0]];
                itemKey = [NSString stringWithFormat:@"%@", args[1]];
                targetKind = [NSString stringWithFormat:@"%@", args[2]];
                targetValue = [NSString stringWithFormat:@"%@", args[3]];
                shapeMode = [NSString stringWithFormat:@"%@", args[4]];
            }
            dispatch_async(dispatch_get_main_queue(), ^{
                self.forgeIconDropRootHint = rootHint;
                self.forgeIconDropItemKey = itemKey;
                self.forgeIconDropTargetKind = targetKind;
                self.forgeIconDropTargetValue = targetValue;
                self.forgeIconDropShapeMode = shapeMode;
                [self sendResultToWebView:sourceWebViewCopy messageId:messageIdCopy stdout:@"" stderr:@"" exitCode:0 error:nil];
            });
            return;
        }

        if ([program isEqualToString:@"__wizardry_host_set_global_hotkey"]) {
            NSString *hotkey = @"";
            if (args.count >= 1) {
                hotkey = [NSString stringWithString:[NSString stringWithFormat:@"%@", args[0]]];
            }
            dispatch_async(dispatch_get_main_queue(), ^{
                NSString *errorMessage = nil;
                BOOL ok = [self registerFavoriteTrackHotkey:hotkey errorMessage:&errorMessage];
                if (!ok) {
                    [self sendResultToWebView:sourceWebViewCopy messageId:messageIdCopy stdout:@"" stderr:(errorMessage ?: @"hotkey registration failed") exitCode:1 error:nil];
                    return;
                }
                [self sendResultToWebView:sourceWebViewCopy messageId:messageIdCopy stdout:hotkey stderr:@"" exitCode:0 error:nil];
            });
            return;
        }

        NSTask *task = [[NSTask alloc] init];
        task.launchPath = @"/usr/bin/env";
        task.environment = [self resolvedCommandEnvironment];

        // Build arguments: env program arg1 arg2 ...
        NSMutableArray *taskArgs = [NSMutableArray arrayWithObject:program];
        [taskArgs addObjectsFromArray:args];
        task.arguments = taskArgs;

        NSPipe *outPipe = [NSPipe pipe];
        NSPipe *errPipe = [NSPipe pipe];
        task.standardOutput = outPipe;
        task.standardError = errPipe;
        dispatch_semaphore_t doneSemaphore = dispatch_semaphore_create(0);
        task.terminationHandler = ^(NSTask *finishedTask) {
            (void)finishedTask;
            dispatch_semaphore_signal(doneSemaphore);
        };

        @try {
            [task launch];
        } @catch (NSException *exception) {
            dispatch_async(dispatch_get_main_queue(), ^{
                [self sendErrorToWebView:sourceWebViewCopy messageId:messageIdCopy message:[NSString stringWithFormat:@"Failed to launch: %@", exception.reason]];
            });
            return;
        }

        dispatch_group_t streamGroup = dispatch_group_create();
        dispatch_queue_t streamQueue = dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0);
        __block NSData *outData = [NSData data];
        __block NSData *errData = [NSData data];
        dispatch_group_async(streamGroup, streamQueue, ^{
            NSData *captured = [[outPipe fileHandleForReading] readDataToEndOfFile];
            outData = captured ?: [NSData data];
        });
        dispatch_group_async(streamGroup, streamQueue, ^{
            NSData *captured = [[errPipe fileHandleForReading] readDataToEndOfFile];
            errData = captured ?: [NSData data];
        });

        dispatch_semaphore_wait(doneSemaphore, DISPATCH_TIME_FOREVER);
        dispatch_group_wait(streamGroup, DISPATCH_TIME_FOREVER);

        NSString *stdout = [[NSString alloc] initWithData:outData encoding:NSUTF8StringEncoding] ?: @"";
        NSString *stderr = [[NSString alloc] initWithData:errData encoding:NSUTF8StringEncoding] ?: @"";
        int exitCode = [task terminationStatus];

        dispatch_async(dispatch_get_main_queue(), ^{
            [self sendResultToWebView:sourceWebViewCopy messageId:messageIdCopy stdout:stdout stderr:stderr exitCode:exitCode error:nil];
        });
    });
}

- (void)sendResultToWebView:(WKWebView *)targetWebView
                   messageId:(NSString *)messageId
                      stdout:(NSString *)stdout
                      stderr:(NSString *)stderr
                    exitCode:(int)exitCode
                       error:(NSString *)error
{
    WKWebView *resolvedTarget = targetWebView ?: self.webView;
    if (!resolvedTarget) {
        return;
    }
    // Escape strings for JSON
    NSString *escapedStdout = [self escapeJSON:stdout];
    NSString *escapedStderr = [self escapeJSON:stderr];
    NSString *escapedError = error ? [self escapeJSON:error] : @"null";
    
    NSString *js = [NSString stringWithFormat:
        @"if (window.__wizardry_callbacks && window.__wizardry_callbacks['%@']) { "
        @"  window.__wizardry_callbacks['%@']({ "
        @"    stdout: \"%@\", "
        @"    stderr: \"%@\", "
        @"    exit_code: %d, "
        @"    error: %@ "
        @"  }); "
        @"  delete window.__wizardry_callbacks['%@']; "
        @"}",
        messageId, messageId, escapedStdout, escapedStderr, exitCode, escapedError, messageId];
    
    [resolvedTarget evaluateJavaScript:js completionHandler:^(id result, NSError *error) {
        if (error) {
            NSLog(@"Error evaluating JavaScript: %@", error);
        }
    }];
}

- (void)sendResult:(NSString *)messageId
            stdout:(NSString *)stdout
            stderr:(NSString *)stderr
          exitCode:(int)exitCode
             error:(NSString *)error
{
    [self sendResultToWebView:self.webView messageId:messageId stdout:stdout stderr:stderr exitCode:exitCode error:error];
}

- (void)sendErrorToWebView:(WKWebView *)targetWebView messageId:(NSString *)messageId message:(NSString *)message {
    [self sendResultToWebView:targetWebView messageId:messageId stdout:@"" stderr:@"" exitCode:-1 error:message];
}

- (void)sendError:(NSString *)messageId message:(NSString *)message {
    [self sendErrorToWebView:self.webView messageId:messageId message:message];
}

- (NSString *)escapeJSON:(NSString *)string {
    string = [string stringByReplacingOccurrencesOfString:@"\\" withString:@"\\\\"];
    string = [string stringByReplacingOccurrencesOfString:@"\"" withString:@"\\\""];
    string = [string stringByReplacingOccurrencesOfString:@"\n" withString:@"\\n"];
    string = [string stringByReplacingOccurrencesOfString:@"\r" withString:@"\\r"];
    string = [string stringByReplacingOccurrencesOfString:@"\t" withString:@"\\t"];
    return string;
}

- (BOOL)applicationShouldTerminateAfterLastWindowClosed:(NSApplication *)sender {
    (void)sender;
    [self syncBellheimBackgroundModeFromConfig];
    [self syncHeadquartersBackgroundModeFromConfig];
    [self syncStonrActivationPolicy];
    return !(self.keepRunningInBackground || self.showStatusItem);
}

- (NSApplicationTerminateReply)applicationShouldTerminate:(NSApplication *)sender {
    (void)sender;
    [self syncBellheimBackgroundModeFromConfig];
    [self syncHeadquartersBackgroundModeFromConfig];
    if (self.explicitQuitRequested || [self isSystemTerminationRequest]) {
        return NSTerminateNow;
    }
    if (self.keepRunningInBackground || self.showStatusItem) {
        if (self.window) {
            [self.window orderOut:nil];
        }
        [NSApp hide:nil];
        [self syncStonrActivationPolicy];
        [self updateStatusItemVisibility];
        dispatch_async(dispatch_get_main_queue(), ^{
            if (self.window) {
                [self.window orderOut:nil];
            }
            [NSApp hide:nil];
            [self syncStonrActivationPolicy];
            [self updateStatusItemVisibility];
        });
        return NSTerminateCancel;
    }
    return NSTerminateNow;
}

- (BOOL)applicationShouldHandleReopen:(NSApplication *)sender hasVisibleWindows:(BOOL)flag {
    (void)sender;
    if (!flag || (self.window && [self.window isMiniaturized])) {
        [self showMainWindow];
    }
    return YES;
}

- (BOOL)windowShouldClose:(NSWindow *)sender {
    [self syncBellheimBackgroundModeFromConfig];
    [self syncHeadquartersBackgroundModeFromConfig];
    if ((self.keepRunningInBackground || self.showStatusItem) && sender == self.window) {
        [sender orderOut:nil];
        [NSApp hide:nil];
        [self syncStonrActivationPolicy];
        [self updateStatusItemVisibility];
        dispatch_async(dispatch_get_main_queue(), ^{
            if (self.window) {
                [self.window orderOut:nil];
            }
            [NSApp hide:nil];
            [self syncStonrActivationPolicy];
            [self updateStatusItemVisibility];
        });
        return NO;
    }
    return YES;
}

- (void)windowWillClose:(NSNotification *)notification {
    id object = notification.object;
    if (![object isKindOfClass:[NSWindow class]]) {
        return;
    }
    NSWindow *closingWindow = (NSWindow *)object;
    if (self.auxWindows && closingWindow != self.window) {
        [self.auxWindows removeObject:closingWindow];
    }
    [self updateStatusItemVisibility];
}

- (void)applicationWillTerminate:(NSNotification *)notification {
    (void)notification;
    [[[NSWorkspace sharedWorkspace] notificationCenter] removeObserver:self
                                                                  name:NSWorkspaceWillPowerOffNotification
                                                                object:nil];
    [[NSDistributedNotificationCenter defaultCenter] removeObserver:self
                                                               name:WizardryHostShowWindowNotification
                                                             object:nil];
    self.explicitQuitRequested = NO;
    [self clearFavoriteTrackHotkeyRegistration];
    if (self.favoriteTrackHotKeyHandlerRef) {
        RemoveEventHandler(self.favoriteTrackHotKeyHandlerRef);
        self.favoriteTrackHotKeyHandlerRef = NULL;
    }
}

@end

int main(int argc, const char *argv[]) {
    if (wizardry_monitor_worker_mode(argc, argv)) return wizardry_monitor_worker(argv[2], argv[3]);
    @autoreleasepool {
        NSApplication *app = [NSApplication sharedApplication];
        AppDelegate *delegate = [[AppDelegate alloc] init];
        app.delegate = delegate;
        [app run];
    }
    return 0;
}
