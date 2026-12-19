typedef NS_ENUM(NSInteger, DeliveryMode) { CopyOnly, PasteOnce, PasteQueued };

@interface PasteDelivery : NSObject {
    EventHotKeyRef nextKey, cancelKey;
    BOOL nextHeld, prompted;
    NSUInteger generation;
}
@property (readonly) BOOL busy;
#ifdef SMOKE
@property (nonatomic) BOOL simulateAccess;
@property (nonatomic) NSUInteger sentKeys;
#endif
@end

@implementation PasteDelivery
- (BOOL)canPaste {
#ifdef SMOKE
    return _simulateAccess;
#else
    return AXIsProcessTrusted() && CGPreflightPostEventAccess();
#endif
}
- (void)requestAccess {
#ifndef SMOKE
    if (prompted) return;
    prompted = YES;
    AXIsProcessTrustedWithOptions((__bridge CFDictionaryRef)@{(__bridge NSString *)kAXTrustedCheckOptionPrompt:@YES});
#endif
}

- (BOOL)registerQueueKeys {
    if (RegisterEventHotKey(kVK_ANSI_V,cmdKey,(EventHotKeyID){'mini',2},GetApplicationEventTarget(),kEventHotKeyExclusive,&nextKey) ||
        RegisterEventHotKey(kVK_Escape,0,(EventHotKeyID){'mini',3},GetApplicationEventTarget(),kEventHotKeyExclusive,&cancelKey)) {
        [self cancelQueue];
        return NO;
    }
    return YES;
}

- (void)cancelQueue {
    if (nextKey) UnregisterEventHotKey(nextKey);
    if (cancelKey) UnregisterEventHotKey(cancelKey);
    nextKey = cancelKey = NULL;
    nextHeld = NO;
    generation++;
}

- (BOOL)consumeKeyDown:(BOOL)down {
    // Carbon can repeat presses. Consume only the release paired with a press.
    if (down) {
        nextHeld = !_busy;
        return NO;
    }
    if (!nextHeld) return NO;
    nextHeld = NO;
    return !_busy;
}

- (void)sendPaste:(Clipboard *)clipboard queuedCompletion:(void (^)(void))advance {
    pid_t target = NSWorkspace.sharedWorkspace.frontmostApplication.processIdentifier;
    NSInteger expected = clipboard.change;
    NSUInteger token = generation;
    _busy = YES;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,60*NSEC_PER_MSEC),dispatch_get_main_queue(),^{
        self->_busy = NO;
        if (advance && token != self->generation) return;
        if (!target || target != NSWorkspace.sharedWorkspace.frontmostApplication.processIdentifier ||
            clipboard.board.changeCount != expected) return;
        for (int down=1; down>=0; --down) {
            CGEventRef key = CGEventCreateKeyboardEvent(NULL,kVK_ANSI_V,down);
            if (!key) return;
            CGEventSetFlags(key,kCGEventFlagMaskCommand);
#ifdef SMOKE
            assert(CGEventGetIntegerValueField(key,kCGKeyboardEventKeycode) == kVK_ANSI_V);
            assert(CGEventGetFlags(key) & kCGEventFlagMaskCommand);
            assert(CGEventGetType(key) == (down ? kCGEventKeyDown : kCGEventKeyUp));
            self->_sentKeys++;
#else
            // Send directly to the original app, outside the global hotkey path.
            CGEventPostToPid(target,key);
#endif
            CFRelease(key);
        }
        if (advance) advance();
    });
}
@end
