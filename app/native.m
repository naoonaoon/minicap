#import <Cocoa/Cocoa.h>
#import <mach/mach.h>
#import <Carbon/Carbon.h>
#import "model.h"
#import <CommonCrypto/CommonDigest.h>
#import <ImageIO/ImageIO.h>

static NSString *stringOf(Slice s) {
    return [[NSString alloc] initWithBytes:s.bytes length:s.size encoding:NSUTF8StringEncoding] ?: @"";
}

#include "store.inc"
#include "clipboard.inc"
#include "delivery.inc"

@interface Panel : NSPanel
@end
@implementation Panel
- (BOOL)canBecomeKeyWindow { return YES; }
@end

@interface Controller : NSObject <NSApplicationDelegate,NSTableViewDataSource,NSTableViewDelegate,NSSearchFieldDelegate,NSWindowDelegate> {
    HistoryStore *store;
    Clipboard *clipboard;
    PasteDelivery *delivery;
    NSStatusItem *status;
    Panel *panel;
    NSSearchField *search;
    NSTableView *table;
    NSTextField *footer;
    NSInteger count;
    EventHotKeyRef openKey;
    id keyMonitor;
    NSPanel *hud;
    NSTextField *hint;
    NSScrollView *preview;
    NSTextView *previewText;
    NSRange searchSelection;
    NSSegmentedControl *separators;
    NSScrollView *scroll;
    NSUserDefaults *prefs;
    NSMenu *menu;
    NSMenuItem *pauseItem, *skipItem;
    NSSegmentedControl *filters;
    NSCache *icons, *thumbs;
    NSInteger binding;
}
- (void)show;
- (void)nextKeyDown:(BOOL)down;
- (void)cancelQueue;
@end

static OSStatus hotkey(EventHandlerCallRef handler, EventRef event, void *data) {
    Controller *c = (__bridge Controller *)data;
    EventHotKeyID key;
    if (GetEventParameter(event,kEventParamDirectObject,typeEventHotKeyID,NULL,sizeof key,NULL,&key) || key.signature != 'mini')
        return eventNotHandledErr;
    BOOL down = GetEventKind(event) == kEventHotKeyPressed;
    if (!down && key.id != 2) return noErr;
    switch (key.id) {
        case 1: [c show]; break;
        case 2: [c nextKeyDown:down]; break;
        case 3: [c cancelQueue]; break;
    }
    return noErr;
}

@implementation Controller
#include "menu.inc"
- (void)applicationDidFinishLaunching:(NSNotification *)note {
    status = [NSStatusBar.systemStatusBar statusItemWithLength:NSSquareStatusItemLength];
    status.button.image = [NSImage imageWithSystemSymbolName:@"clipboard" accessibilityDescription:@"MiniCap"];
    status.button.target = self;
    status.button.action = @selector(statusClick:);
    [status.button sendActionOn:NSEventMaskLeftMouseUp|NSEventMaskRightMouseUp];
    icons = [NSCache new];
    icons.countLimit = 40;
    thumbs = [NSCache new];
    thumbs.countLimit = 32;
#ifdef SMOKE
    NSPasteboard *board = [NSPasteboard pasteboardWithUniqueName];
    NSString *directory = [NSTemporaryDirectory() stringByAppendingPathComponent:NSUUID.UUID.UUIDString];
    prefs = [[NSUserDefaults alloc] initWithSuiteName:NSUUID.UUID.UUIDString];
    [prefs setInteger:1 forKey:@"binding"];
#else
    NSPasteboard *board = NSPasteboard.generalPasteboard;
    prefs = NSUserDefaults.standardUserDefaults;
    NSString *directory = [NSSearchPathForDirectoriesInDomains(NSApplicationSupportDirectory,NSUserDomainMask,YES).firstObject
        stringByAppendingPathComponent:@"MiniCap"];
#endif
    [prefs registerDefaults:@{@"limit":@500,@"exclude":@"",@"binding":@0}];
    delivery = [PasteDelivery new];
    binding = [prefs integerForKey:@"binding"];
    mc_limit([prefs integerForKey:@"limit"]);
    NSStatusItem *indicator = status;
    store = [[HistoryStore alloc] initWithDirectory:directory onFailure:^{ indicator.button.title = @"!"; }];
    clipboard = [[Clipboard alloc] initWithBoard:board paused:[prefs boolForKey:@"paused"]];
    [self buildMenu];
    NSTimer *timer = [NSTimer scheduledTimerWithTimeInterval:0.4 target:self selector:@selector(poll:) userInfo:nil repeats:YES];
    timer.tolerance = 0.08;
    EventTypeSpec events[] = {
        {kEventClassKeyboard,kEventHotKeyPressed},
        {kEventClassKeyboard,kEventHotKeyReleased},
    };
    InstallApplicationEventHandler(hotkey,2,events,(__bridge void *)self,NULL);
    [self registerOpen];
#ifdef SMOKE
    [self performSelector:@selector(idleTest) withObject:nil afterDelay:0.2];
#endif
    __weak Controller *controller = self;
    keyMonitor = [NSEvent addLocalMonitorForEventsMatchingMask:NSEventMaskKeyDown handler:^NSEvent *(NSEvent *e) {
        return [controller handle:e] ? nil : e;
    }];
}

- (void)applicationWillTerminate:(NSNotification *)note {
    if (keyMonitor) [NSEvent removeMonitor:keyMonitor];
    keyMonitor = nil;
    [store flush];
}
- (void)poll:(NSTimer *)timer {
    switch ([clipboard captureWithPreferences:prefs store:store]) {
        case CaptureSkipped: [self updateStatus]; break;
        case CaptureRecorded: if (panel.visible) [self refresh]; break;
        case CaptureIgnored: break;
    }
}

#include "panel.inc"

- (void)beginQueue {
    [self cancelQueue];
    if (![delivery canPaste]) {
        [self showMessage:@"Allow MiniCap to control your Mac in System Settings > Privacy & Security."];
        [delivery requestAccess];
        return;
    }
    if (![delivery registerQueueKeys]) {
        [self showMessage:@"Cannot start the queue. Cmd+V or Esc is already in use."];
        return;
    }
    mc_start();
    [panel orderOut:nil];
    [self showNext];
}
- (void)cancelQueue {
    [delivery cancelQueue];
    if (mc_advance(true)) [store save];
    [hud orderOut:nil];
    hint.stringValue = @"";
}
- (void)nextKeyDown:(BOOL)down {
    View item;
    if (![delivery consumeKeyDown:down] || !mc_next(&item)) return;
    [self put:stringOf(item.value) kind:item.kind mode:PasteQueued];
}
- (void)paste {
    [self putSelection:PasteOnce];
}
- (void)putSelection:(DeliveryMode)mode {
    View item;
    if (!mc_get(table.selectedRow,&item)) return;
    [self put:stringOf(item.value) kind:item.kind mode:mode];
}
- (void)put:(NSString *)text kind:(int)kind mode:(DeliveryMode)mode {
    if (delivery.busy) { NSBeep(); return; }
    [self poll:nil];
    if (![clipboard write:text kind:kind store:store]) { NSBeep(); return; }
    [panel orderOut:nil];
    if (mode == CopyOnly) return;
    if (![delivery canPaste]) {
        if (mode == PasteQueued) [self cancelQueue];
        status.button.toolTip = @"Copied. Allow MiniCap to control your Mac in Privacy & Security to paste directly.";
        [delivery requestAccess];
        return;
    }
    if (mode == PasteQueued) {
        [delivery sendPaste:clipboard queuedCompletion:^{
            if (mc_advance(false)) [self->store save];
            [self showNext];
        }];
    } else {
        [delivery sendPaste:clipboard queuedCompletion:nil];
    }
}

#ifdef SMOKE
#include "smoke.inc"
#endif
@end

void run_app(void) {
    @autoreleasepool {
        [NSApplication sharedApplication];
        [NSApp setActivationPolicy:NSApplicationActivationPolicyAccessory];
        __attribute__((objc_precise_lifetime)) Controller *controller = [Controller new];
        NSApp.delegate = controller;
        [NSApp run];
    }
}
