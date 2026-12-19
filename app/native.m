#import <Cocoa/Cocoa.h>
#import <mach/mach.h>
#import <Carbon/Carbon.h>
#import "model.h"
#import <CommonCrypto/CommonDigest.h>
#import <ImageIO/ImageIO.h>

static NSString *stringOf(Slice s) {
    return [[NSString alloc] initWithBytes:s.bytes length:s.size encoding:NSUTF8StringEncoding] ?: @"";
}

static void recordString(NSString *value, NSString *source, int kind, BOOL pinned) {
    NSData *data = [value dataUsingEncoding:NSUTF8StringEncoding];
    mc_record(data.bytes, data.length, source.UTF8String, kind, pinned);
}

// Snapshots share one write per capture. Only the serial writer clears data,
// after the atomic rename makes the file readable by the main thread.
@interface PendingImage : NSObject
@property (atomic, copy) NSData *data;
@end
@implementation PendingImage
@end

@interface Panel : NSPanel
@end
@implementation Panel
- (BOOL)canBecomeKeyWindow { return YES; }
@end

@interface Controller : NSObject <NSApplicationDelegate,NSTableViewDataSource,NSTableViewDelegate,NSSearchFieldDelegate,NSWindowDelegate> {
    NSStatusItem *status;
    Panel *panel;
    NSSearchField *search;
    NSTableView *table;
    NSTextField *footer;
    NSPasteboard *board;
    NSInteger change, count;
    EventHotKeyRef openKey, nextKey, cancelKey;
    id keyMonitor;
    NSPanel *hud;
    NSTextField *hint;
    NSScrollView *preview;
    NSTextView *previewText;
    NSRange searchSelection;
    NSSegmentedControl *separators;
    NSScrollView *scroll;
    BOOL nextHeld, busy, paused, skip, storageOK, prompted;
#ifdef SMOKE
    BOOL simulateAccess;
    NSUInteger sentKeys;
#endif
    NSUInteger generation;
    NSUserDefaults *prefs;
    NSMenu *menu;
    NSMenuItem *pauseItem, *skipItem;
    NSSegmentedControl *filters;
    NSString *directory, *path;
    dispatch_queue_t writer;
    NSMutableSet<NSString *> *queueImages;
    NSMutableDictionary<NSString *, PendingImage *> *pendingImages;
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
- (void)loadHistory {
    NSFileManager *fm = NSFileManager.defaultManager;
    path = [directory stringByAppendingPathComponent:@"history.json"];
    storageOK = [fm createDirectoryAtPath:directory withIntermediateDirectories:YES
                    attributes:@{NSFilePosixPermissions:@0700} error:nil]
        && (![fm fileExistsAtPath:path] || mc_load(path.fileSystemRepresentation));
}

- (void)applicationDidFinishLaunching:(NSNotification *)note {
    status = [NSStatusBar.systemStatusBar statusItemWithLength:NSSquareStatusItemLength];
    status.button.image = [NSImage imageWithSystemSymbolName:@"clipboard" accessibilityDescription:@"MiniCap"];
    status.button.target = self;
    status.button.action = @selector(statusClick:);
    [status.button sendActionOn:NSEventMaskLeftMouseUp|NSEventMaskRightMouseUp];
    writer = dispatch_queue_create("local.naon.minicap.writer",DISPATCH_QUEUE_SERIAL);
    icons = [NSCache new];
    icons.countLimit = 40;
    thumbs = [NSCache new];
    thumbs.countLimit = 32;
    queueImages = [NSMutableSet set];
    pendingImages = [NSMutableDictionary dictionary];
#ifdef SMOKE
    board = [NSPasteboard pasteboardWithUniqueName];
    directory = [NSTemporaryDirectory() stringByAppendingPathComponent:NSUUID.UUID.UUIDString];
    prefs = [[NSUserDefaults alloc] initWithSuiteName:NSUUID.UUID.UUIDString];
    [prefs setInteger:1 forKey:@"binding"];
#else
    board = NSPasteboard.generalPasteboard;
    prefs = NSUserDefaults.standardUserDefaults;
    directory = [NSSearchPathForDirectoriesInDomains(NSApplicationSupportDirectory,NSUserDomainMask,YES).firstObject
        stringByAppendingPathComponent:@"MiniCap"];
#endif
    [prefs registerDefaults:@{@"limit":@500,@"exclude":@"",@"binding":@0}];
    paused = [prefs boolForKey:@"paused"];
    binding = [prefs integerForKey:@"binding"];
    mc_limit([prefs integerForKey:@"limit"]);
    [self loadHistory];
    NSURL *folder = [NSURL fileURLWithPath:directory];
    [folder setResourceValue:@YES forKey:NSURLIsExcludedFromBackupKey error:nil];
    [self buildMenu];
    change = board.changeCount;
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
    dispatch_sync(writer, ^{});
}
- (void)save:(NSData *)image named:(NSString *)name {
    if (image) {
        PendingImage *pending = [PendingImage new];
        pending.data = image;
        pendingImages[name] = pending;
    }
    NSMutableSet *keep = [queueImages mutableCopy];
    for (long i=0; i<mc_count(); i++) {
        View clip;
        if (mc_get(i,false,&clip) && clip.kind == ImageClip) [keep addObject:stringOf(clip.value)];
    }
    for (NSString *key in pendingImages.allKeys) {
        if (![keep containsObject:key]) [pendingImages removeObjectForKey:key];
    }
    if (!storageOK) { status.button.title = @"!"; return; }

    NSDictionary<NSString *, PendingImage *> *writes = [pendingImages copy];
    void *snapshot = mc_snapshot();
    NSString *root = directory, *file = path;
    dispatch_async(writer, ^{
        @autoreleasepool {
            BOOL failed = NO;
            for (NSString *key in writes) {
                PendingImage *pending = writes[key];
                NSData *bytes = pending.data;
                if (!bytes) continue;
                if (![bytes writeToFile:[root stringByAppendingPathComponent:key] atomically:YES]) {
                    // Keep the bytes for paste and retry on the next save.
                    mc_omit_image(snapshot,key.UTF8String);
                    failed = YES;
                    continue;
                }
                pending.data = nil;
                dispatch_async(dispatch_get_main_queue(), ^{
                    if (self->pendingImages[key] == pending) [self->pendingImages removeObjectForKey:key];
                });
            }
            BOOL saved = mc_save(snapshot,file.fileSystemRepresentation);
            if (!saved || failed) {
                dispatch_async(dispatch_get_main_queue(), ^{ self->status.button.title = @"!"; });
            }
            if (!saved) return;
            NSFileManager *fm = NSFileManager.defaultManager;
            for (NSString *f in [fm contentsOfDirectoryAtPath:root error:nil]) {
                if (f.length == 68 && ( [f hasSuffix:@".png"] || [f hasSuffix:@".tif"]) && ![keep containsObject:f])
                    [fm removeItemAtPath:[root stringByAppendingPathComponent:f] error:nil];
            }
        }
    });
}
- (void)poll:(NSTimer *)timer {
    NSInteger current = board.changeCount;
    if (current == change) return;
    change = current;
    if (skip) { skip = NO; [self updateStatus]; return; }
    if (paused) return;
    for (NSString *type in board.types) {
        if ([@[@"org.nspasteboard.ConcealedType",@"org.nspasteboard.TransientType",
              @"org.nspasteboard.AutoGeneratedType",@"com.agilebits.onepassword",
              @"com.apple.is-remote-clipboard",@"de.petermaurer.TransientPasteboardType"] containsObject:type]) return;
    }
    NSString *front = NSWorkspace.sharedWorkspace.frontmostApplication.bundleIdentifier ?: @"";
    NSString *source = [board stringForType:@"org.nspasteboard.source"];
    if (!source.length) source = front;
    for (NSString *part in [[prefs stringForKey:@"exclude"] componentsSeparatedByString:@","]) {
        NSString *app = [part stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
        if (app.length && ([app caseInsensitiveCompare:source]==NSOrderedSame ||
                           [app caseInsensitiveCompare:front]==NSOrderedSame)) return;
    }
    NSString *type = [board availableTypeFromArray:@[NSPasteboardTypePNG,NSPasteboardTypeTIFF]];
    NSData *image = type ? [board dataForType:type] : nil;
    NSString *value;
    int kind;
    if (image.length && image.length <= UINT32_MAX) {
        unsigned char hash[CC_SHA256_DIGEST_LENGTH];
        CC_SHA256(image.bytes,(CC_LONG)image.length,hash);
        NSMutableString *name = [NSMutableString string];
        for (int i=0;i<sizeof hash;i++) [name appendFormat:@"%02x",hash[i]];
        value = [name stringByAppendingString:[type isEqual:NSPasteboardTypePNG] ? @".png" : @".tif"];
        kind = ImageClip;
    } else {
        image = nil;
        value = [board stringForType:NSPasteboardTypeURL] ?: [board stringForType:NSPasteboardTypeString];
        if (!value.length) return;
        NSURL *url = [NSURL URLWithString:value encodingInvalidCharacters:NO];
        kind = url.scheme.length && (url.host.length || [url.scheme isEqual:@"mailto"] || url.isFileURL) ? URLClip : TextClip;
    }
    if (board.changeCount != change) return;
    recordString(value,source,kind,NO);
    [self save:image named:value];
    if (panel.visible) [self refresh];
}

- (void)buildPanel {
    panel = [[Panel alloc] initWithContentRect:NSMakeRect(0,0,550,408)
        styleMask:NSWindowStyleMaskNonactivatingPanel|NSWindowStyleMaskTitled|NSWindowStyleMaskFullSizeContentView
        backing:NSBackingStoreBuffered defer:NO];
    panel.titleVisibility = NSWindowTitleHidden;
    panel.titlebarAppearsTransparent = YES;
    panel.floatingPanel = YES;
    panel.hidesOnDeactivate = NO;
    panel.collectionBehavior = NSWindowCollectionBehaviorMoveToActiveSpace|NSWindowCollectionBehaviorFullScreenAuxiliary;
    panel.delegate = self;
    search = [[NSSearchField alloc] initWithFrame:NSMakeRect(14,360,522,32)];
    search.controlSize = NSControlSizeLarge;
    search.placeholderString = @"Search clipboard...";
    search.delegate = self;
    [panel.contentView addSubview:search];
    filters = [NSSegmentedControl segmentedControlWithLabels:@[@"All",@"Text",@"URL",@"Images",@"Pinned"]
        trackingMode:NSSegmentSwitchTrackingSelectOne target:self action:@selector(refresh)];
    filters.frame = NSMakeRect(14,326,522,26);
    filters.selectedSegment = 0;
    [panel.contentView addSubview:filters];
    scroll = [[NSScrollView alloc] initWithFrame:NSMakeRect(8,8,534,310)];
    scroll.hasVerticalScroller = YES;
    scroll.drawsBackground = NO;
    table = [[NSTableView alloc] initWithFrame:scroll.bounds];
    NSTableColumn *column = [[NSTableColumn alloc] initWithIdentifier:@"clip"];
    column.width = 510;
    [table addTableColumn:column];
    table.headerView = nil;
    table.rowHeight = 32;
    table.style = NSTableViewStyleFullWidth;
    table.allowsTypeSelect = NO;
    table.backgroundColor = NSColor.clearColor;
    table.dataSource = self;
    table.delegate = self;
    table.target = self;
    table.doubleAction = @selector(paste);
    scroll.documentView = table;
    [panel.contentView addSubview:scroll];
    footer = [NSTextField labelWithString:@""];
    footer.frame = NSMakeRect(16,10,520,18);
    footer.textColor = NSColor.secondaryLabelColor;
    footer.font = [NSFont systemFontOfSize:12];
    [panel.contentView addSubview:footer];
    panel.initialFirstResponder = table;
    preview = [[NSScrollView alloc] initWithFrame:scroll.frame];
    preview.hasVerticalScroller = YES;
    previewText = [[NSTextView alloc] initWithFrame:preview.bounds];
    previewText.editable = NO;
    previewText.font = [NSFont systemFontOfSize:14];
    previewText.textContainerInset = NSMakeSize(10,8);
    previewText.autoresizingMask = NSViewWidthSizable;
    previewText.verticallyResizable = YES;
    preview.documentView = previewText;
    [panel.contentView addSubview:preview];
    separators = [NSSegmentedControl segmentedControlWithLabels:@[@"1 Newline",@"2 Comma",@"3 Space",@"4 Tab",@"5 None"]
        trackingMode:NSSegmentSwitchTrackingSelectOne target:self action:@selector(updateMerge)];
    separators.frame = search.frame;
    separators.selectedSegment = 0;
    [panel.contentView addSubview:separators];
    [self previewMode:NO];
}

- (void)show {
    if (panel.visible) { [panel orderOut:nil]; return; }
    if (!panel) [self buildPanel];
    [self poll:nil];
    mc_reset();
    [self previewMode:NO];
    search.stringValue = @"";
    [self refresh];
    [panel center];
    [panel makeKeyAndOrderFront:nil];
    [panel makeFirstResponder:table];
}

- (void)windowDidResignKey:(NSNotification *)note { [panel orderOut:nil]; }
- (void)controlTextDidChange:(NSNotification *)note { [self refresh]; }
- (NSInteger)numberOfRowsInTableView:(NSTableView *)sender { return count; }
- (void)select:(NSInteger)index {
    if (!count) return;
    index = MIN(MAX(0,index),count-1);
    [table selectRowIndexes:[NSIndexSet indexSetWithIndex:index] byExtendingSelection:NO];
    [table scrollRowToVisible:index];
}
- (void)refresh {
    count = mc_search(search.stringValue.UTF8String,(int)filters.selectedSegment);
    [table reloadData];
    [self select:0];
    if (!preview.hidden) {
        if (mc_selected() >= 2) { [self updateMerge]; return; }
        [self previewMode:NO];
    }
    [self showMessage:count ? @"" : (mc_count() ? @"No matching items" : @"Copy something to start your history")];
}
- (void)showMessage:(NSString *)message {
    footer.stringValue = message;
    footer.hidden = !message.length;
    NSRect area = preview.frame;
    if (!footer.hidden) area = NSMakeRect(area.origin.x, area.origin.y + 30, area.size.width, area.size.height - 30);
    scroll.frame = area;
}
- (NSView *)tableView:(NSTableView *)sender viewForTableColumn:(NSTableColumn *)col row:(NSInteger)row {
    View item;
    if (!mc_get(row,true,&item)) return nil;
    NSTableCellView *cell = [[NSTableCellView alloc] initWithFrame:NSMakeRect(0,0,510,32)];
    NSImageView *icon = [[NSImageView alloc] initWithFrame:NSMakeRect(6,6,20,20)];
    NSString *source = stringOf(item.source);
    icon.image = [icons objectForKey:source];
    if (!icon.image && source.length) {
        NSURL *url = [NSWorkspace.sharedWorkspace URLForApplicationWithBundleIdentifier:source];
        if (url) {
            icon.image = [NSWorkspace.sharedWorkspace iconForFile:url.path];
            if (icon.image) [icons setObject:icon.image forKey:source];
        }
    }
    icon.toolTip = source;
    [cell addSubview:icon];
    NSString *value = stringOf(item.value);
    BOOL image = item.kind == ImageClip;
    if (image) {
        NSImageView *thumb = [[NSImageView alloc] initWithFrame:NSMakeRect(34,1,46,30)];
        thumb.image = [thumbs objectForKey:value];
        [cell addSubview:thumb];
        if (!thumb.image) {
            NSData *data = pendingImages[value].data;
            NSURL *url = [NSURL fileURLWithPath:[directory stringByAppendingPathComponent:value]];
            dispatch_async(writer, ^{
                CGImageSourceRef src = data ? CGImageSourceCreateWithData((__bridge CFDataRef)data,NULL)
                                            : CGImageSourceCreateWithURL((__bridge CFURLRef)url,NULL);
                if (!src) return;
                NSDictionary *opts = @{(__bridge NSString *)kCGImageSourceCreateThumbnailFromImageAlways:@YES,
                    (__bridge NSString *)kCGImageSourceThumbnailMaxPixelSize:@92};
                CGImageRef cg = CGImageSourceCreateThumbnailAtIndex(src,0,(__bridge CFDictionaryRef)opts);
                CFRelease(src);
                if (!cg) return;
                dispatch_async(dispatch_get_main_queue(), ^{
                    NSImage *small = [[NSImage alloc] initWithCGImage:cg size:NSZeroSize];
                    CGImageRelease(cg);
                    [self->thumbs setObject:small forKey:value];
                    thumb.image = small;
                });
            });
        }
    }
    NSString *prefix = item.rank ? [NSString stringWithFormat:@"[%ld]  ",item.rank] : @"";
    if (item.pinned) prefix = [prefix stringByAppendingString:@"◆  "];
    NSString *line = image ? @"Image" : [value stringByReplacingOccurrencesOfString:@"\n" withString:@"  "];
    NSMutableAttributedString *title = [[NSMutableAttributedString alloc] initWithString:[prefix stringByAppendingString:line]];
    if (search.stringValue.length) {
        NSRange match = [line rangeOfString:search.stringValue options:NSCaseInsensitiveSearch];
        if (match.location != NSNotFound) {
            match.location += prefix.length;
            [title addAttribute:NSBackgroundColorAttributeName value:[NSColor.systemYellowColor colorWithAlphaComponent:0.45] range:match];
        }
    }
    NSTextField *label = [NSTextField labelWithString:@""];
    label.frame = NSMakeRect(image ? 88 : 34,6,image ? 410 : 470,20);
    label.attributedStringValue = title;
    label.lineBreakMode = NSLineBreakByTruncatingTail;
    cell.textField = label;
    [cell addSubview:label];
    return cell;

}

- (BOOL)handle:(NSEvent *)e {
    if (!panel.keyWindow || e.window != panel || [(NSTextView *)search.currentEditor hasMarkedText]) return NO;
    BOOL cmd = (e.modifierFlags & NSEventModifierFlagCommand) != 0;
    if (e.keyCode == kVK_Return && (cmd || (e.modifierFlags & NSEventModifierFlagControl))) return YES;
    if (!preview.hidden) {
        if (e.keyCode == kVK_Escape) {
            [self previewMode:NO];
            if (searchSelection.location != NSNotFound) {
                [panel makeFirstResponder:search];
                [search.currentEditor setSelectedRange:searchSelection];
            }
        }
        else if (e.keyCode == kVK_Return) {
            Slice result;
            if (mc_merge([self separator],&result)) [self put:stringOf(result) paste:YES];
        } else if ([@[@"1",@"2",@"3",@"4",@"5"] containsObject:e.charactersIgnoringModifiers]) {
            separators.selectedSegment = e.charactersIgnoringModifiers.integerValue - 1;
            [self updateMerge];
        } else return NO;
        return YES;
    }
    NSEventModifierFlags modifiers = e.modifierFlags & (NSEventModifierFlagCommand |
        NSEventModifierFlagOption | NSEventModifierFlagControl | NSEventModifierFlagShift);
    BOOL searching = search.currentEditor != nil;
    NSInteger row = table.selectedRow;
    if (!modifiers && searching && e.keyCode == kVK_Escape) {
        [panel makeFirstResponder:table];
        return YES;
    }
    if (!modifiers && !searching && e.keyCode == kVK_ANSI_Slash) {
        [panel makeFirstResponder:search];
        return YES;
    }
    if (modifiers == (searching ? NSEventModifierFlagControl : 0)) {
        switch (e.keyCode) {
            case kVK_ANSI_J: [self select:row + 1]; return YES;
            case kVK_ANSI_K: [self select:row - 1]; return YES;
            case kVK_ANSI_S:
                if (!e.isARepeat && row >= 0) {
                    mc_toggle(row);
                    [self refresh];
                    [self select:row];
                }
                return YES;
            case kVK_ANSI_M:
                if (mc_selected() < 2) {
                    [self showMessage:@"Select at least two items to merge."];
                } else {
                    searchSelection = searching ? search.currentEditor.selectedRange : NSMakeRange(NSNotFound,0);
                    [self updateMerge];
                }
                return YES;
        }
    }
    if (cmd && e.keyCode == kVK_ANSI_Comma) { [self settings]; return YES; }
    if (cmd && [@[@"1",@"2",@"3",@"4",@"5"] containsObject:e.charactersIgnoringModifiers]) {
        filters.selectedSegment = e.charactersIgnoringModifiers.integerValue - 1;
        [self refresh];
        return YES;
    }
    switch (e.keyCode) {
        case kVK_Escape: [panel orderOut:nil]; break;
        case kVK_UpArrow: [self select:table.selectedRow-1]; break;
        case kVK_DownArrow: [self select:table.selectedRow+1]; break;
        case kVK_ANSI_P:
        case kVK_ANSI_D:
            if (modifiers || search.currentEditor) return NO;
            if (row >= 0 && !e.isARepeat) {
                mc_edit(row,e.keyCode == kVK_ANSI_P);
                [self save:nil named:nil];
                [self refresh];
                [self select:row];
            }
            break;
        case kVK_Return:
            if (mc_selected()) [self beginQueue];
            else [self use:NO];
            break;
        default: return NO;
    }
    return YES;
}
- (void)previewMode:(BOOL)on {
    preview.hidden = separators.hidden = !on;
    scroll.hidden = search.hidden = filters.hidden = on;
    if (!on) previewText.string = @"";
    [panel makeFirstResponder:on ? (NSView *)previewText : table];
}
- (const char *)separator {
    return [@[@"\n",@",",@" ",@"\t",@""][separators.selectedSegment] UTF8String];
}
- (void)updateMerge {
    Slice result;
    if (!mc_merge([self separator],&result)) {
        if (!preview.hidden) [self previewMode:NO];
        [self showMessage:@"Only text and URLs can be merged."];
        return;
    }
    [self previewMode:YES];
    previewText.string = stringOf(result);
    [self showMessage:@""];
}
- (BOOL)canPaste {
#ifdef SMOKE
    return simulateAccess;
#else
    return AXIsProcessTrusted() && CGPreflightPostEventAccess();
#endif
}
- (void)requestAccess {
    if (prompted) return;
    prompted = YES;
    AXIsProcessTrustedWithOptions((__bridge CFDictionaryRef)@{(__bridge NSString *)kAXTrustedCheckOptionPrompt:@YES});
}
- (void)beginQueue {
    [self cancelQueue];
    if (![self canPaste]) {
        [self showMessage:@"Allow MiniCap to control your Mac in System Settings > Privacy & Security."];
        [self requestAccess];
        return;
    }
    if (RegisterEventHotKey(kVK_ANSI_V,cmdKey,(EventHotKeyID){'mini',2},GetApplicationEventTarget(),kEventHotKeyExclusive,&nextKey) ||
        RegisterEventHotKey(kVK_Escape,0,(EventHotKeyID){'mini',3},GetApplicationEventTarget(),kEventHotKeyExclusive,&cancelKey)) {
        [self cancelQueue];
        [self showMessage:@"Cannot start the queue. Cmd+V or Esc is already in use."];
        return;
    }
    for (long i=0;i<mc_count();i++) {
        View clip;
        if (mc_get(i,false,&clip) && clip.rank && clip.kind == ImageClip)
            [queueImages addObject:stringOf(clip.value)];
    }
    mc_start();
    [panel orderOut:nil];
    [self showNext];
}
- (void)cancelQueue {
    if (nextKey) UnregisterEventHotKey(nextKey);
    if (cancelKey) UnregisterEventHotKey(cancelKey);
    nextKey = cancelKey = NULL;
    nextHeld = NO;
    generation++;
    mc_advance(true);
    if (queueImages.count) {
        [queueImages removeAllObjects];
        [self save:nil named:nil];
    }
    [hud orderOut:nil];
    hint.stringValue = @"";
}
- (void)showNext {
    View item;
    long left = mc_next(&item);
    if (!left) { [self cancelQueue]; return; }
    if (!hud) {
        hud = [[NSPanel alloc] initWithContentRect:NSMakeRect(0,0,440,46)
            styleMask:NSWindowStyleMaskNonactivatingPanel|NSWindowStyleMaskBorderless
            backing:NSBackingStoreBuffered defer:NO];
        hud.level = NSFloatingWindowLevel;
        hud.hidesOnDeactivate = NO;
        hud.ignoresMouseEvents = YES;
        hud.collectionBehavior = NSWindowCollectionBehaviorCanJoinAllSpaces|NSWindowCollectionBehaviorFullScreenAuxiliary;
        hint = [NSTextField labelWithString:@""];
        hint.frame = NSMakeRect(10,12,420,20);
        hint.lineBreakMode = NSLineBreakByTruncatingTail;
        [hud.contentView addSubview:hint];
    }
    NSRect screen = NSScreen.mainScreen.visibleFrame;
    [hud setFrameOrigin:NSMakePoint(NSMaxX(screen)-460,NSMinY(screen)+24)];
    hint.stringValue = [NSString stringWithFormat:@"%ld left    %@",
        left,item.kind == ImageClip ? @"Image" : stringOf(item.value)];
    [hud orderFrontRegardless];
}
- (void)nextKeyDown:(BOOL)down {
    // Carbon can repeat presses. Consume only the release paired with a press.
    if (down) {
        nextHeld = !busy;
        return;
    }
    if (!nextHeld) return;
    nextHeld = NO;
    View item;
    if (busy || !mc_next(&item)) return;
    [self put:stringOf(item.value) kind:item.kind paste:YES queued:YES];
}
- (void)paste { [self use:YES]; }
- (void)use:(BOOL)paste {
    View item;
    if (!mc_get(table.selectedRow,true,&item)) return;
    [self put:stringOf(item.value) kind:item.kind paste:paste queued:NO];
}
- (void)put:(NSString *)text paste:(BOOL)paste {
    [self put:text kind:TextClip paste:paste queued:NO];
}
- (void)put:(NSString *)text kind:(int)kind paste:(BOOL)paste queued:(BOOL)queued {
    if (busy) { NSBeep(); return; }
    [self poll:nil];
    NSData *image;
    if (kind == ImageClip) {
        NSString *file = [directory stringByAppendingPathComponent:text];
        image = pendingImages[text].data ?: [NSData dataWithContentsOfFile:file options:NSDataReadingMappedIfSafe error:nil];
        if (!image) { NSBeep(); return; }
    }
    [board clearContents];
    BOOL ok = image ? [board setData:image forType:[text hasSuffix:@".png"] ? NSPasteboardTypePNG : NSPasteboardTypeTIFF]
                    : [board setString:text forType:NSPasteboardTypeString];
    if (kind == URLClip) [board setString:text forType:NSPasteboardTypeURL];
    change = board.changeCount;
    if (!ok) { NSBeep(); return; }
    [panel orderOut:nil];
    if (!paste) return;
    if (![self canPaste]) {
        if (queued) [self cancelQueue];
        status.button.toolTip = @"Copied. Allow MiniCap to control your Mac in Privacy & Security to paste directly.";
        [self requestAccess];
        return;
    }
    pid_t target = NSWorkspace.sharedWorkspace.frontmostApplication.processIdentifier;
    NSInteger expected = change;
    NSUInteger token = generation;
    busy = YES;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,60*NSEC_PER_MSEC),dispatch_get_main_queue(),^{
        self->busy = NO;
        if (queued && token != self->generation) return;
        if (!target || target != NSWorkspace.sharedWorkspace.frontmostApplication.processIdentifier ||
            self->board.changeCount != expected) return;
        for (int down=1; down>=0; --down) {
            CGEventRef key = CGEventCreateKeyboardEvent(NULL,kVK_ANSI_V,down);
            if (!key) return;
            CGEventSetFlags(key,kCGEventFlagMaskCommand);
#ifdef SMOKE
            assert(CGEventGetIntegerValueField(key,kCGKeyboardEventKeycode) == kVK_ANSI_V);
            assert(CGEventGetFlags(key) & kCGEventFlagMaskCommand);
            assert(CGEventGetType(key) == (down ? kCGEventKeyDown : kCGEventKeyUp));
            self->sentKeys++;
#else
            // Send directly to the original app, outside the global hotkey path.
            CGEventPostToPid(target,key);
#endif
            CFRelease(key);
        }
        if (queued) { mc_advance(false); [self showNext]; }
    });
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
