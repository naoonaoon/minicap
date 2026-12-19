- (void)registerOpen {
    if (openKey) UnregisterEventHotKey(openKey);
    openKey = NULL;
    if (RegisterEventHotKey(binding ? kVK_ANSI_B : kVK_ANSI_V,cmdKey|shiftKey,
        (EventHotKeyID){'mini',1},GetApplicationEventTarget(),0,&openKey)) status.button.title = @"!";
}
- (void)updateStatus {
    pauseItem.state = paused;
    skipItem.state = skip;
    status.button.image = [NSImage imageWithSystemSymbolName:paused ? @"pause.circle" : skip ? @"forward.end" : @"clipboard" accessibilityDescription:@"MiniCap"];
    if (!storageOK) status.button.title = @"!";
}
- (void)buildMenu {
    menu = [NSMenu new];
    [menu addItemWithTitle:@"Open history" action:@selector(show) keyEquivalent:@""];
    pauseItem = [menu addItemWithTitle:@"Pause recording" action:@selector(pauseRecording) keyEquivalent:@""];
    skipItem = [menu addItemWithTitle:@"Skip next copy" action:@selector(skipNext) keyEquivalent:@""];
    [menu addItemWithTitle:@"Cancel queue" action:@selector(cancelQueue) keyEquivalent:@""];
    [menu addItemWithTitle:@"Settings…" action:@selector(settings) keyEquivalent:@","];
    [menu addItemWithTitle:@"Clear history…" action:@selector(erase) keyEquivalent:@""];
    [menu addItemWithTitle:@"Quit MiniCap" action:@selector(quit) keyEquivalent:@"q"];
    for (NSMenuItem *item in menu.itemArray) item.target = self;
    [self updateStatus];
}
- (void)quit { [NSApp terminate:nil]; }
- (void)pauseRecording {
    change = board.changeCount;
    paused = !paused;
    [prefs setBool:paused forKey:@"paused"];
    [self updateStatus];
}
- (void)skipNext {
    BOOL enable = !skip;
    [self poll:nil];
    skip = enable;
    [self updateStatus];
}
- (void)statusClick:(id)sender {
    if (NSApp.currentEvent.type == NSEventTypeRightMouseUp || NSApp.currentEvent.modifierFlags & NSEventModifierFlagControl)
        [menu popUpMenuPositioningItem:nil atLocation:NSMakePoint(0,0) inView:status.button];
    else [self show];
}
- (void)erase {
    NSAlert *a = [NSAlert new];
    a.messageText = @"Clear all history, including pinned items and the queue?";
    [a addButtonWithTitle:@"Cancel"];
    [a addButtonWithTitle:@"Clear history"];
    if ([a runModal] == NSAlertSecondButtonReturn) {
        [self cancelQueue];
        mc_clear();
        [thumbs removeAllObjects];
        [self save:nil named:nil];
        [self refresh];
    }
}
- (void)settings {
    [panel orderOut:nil];
    NSAlert *a = [NSAlert new];
    a.messageText = @"MiniCap settings";
    a.informativeText = @"Lowering the limit removes older items. Pinned items are kept.";
    NSView *box = [[NSView alloc] initWithFrame:NSMakeRect(0,0,320,152)];
    NSTextField *limitLabel = [NSTextField labelWithString:@"History limit (1 to 5,000)"];
    limitLabel.frame = NSMakeRect(0,132,320,18);
    [box addSubview:limitLabel];
    NSTextField *limit = [[NSTextField alloc] initWithFrame:NSMakeRect(0,104,320,24)];
    limit.integerValue = [prefs integerForKey:@"limit"];
    NSTextField *appsLabel = [NSTextField labelWithString:@"Excluded apps (comma-separated bundle IDs)"];
    appsLabel.frame = NSMakeRect(0,68,320,18);
    [box addSubview:appsLabel];
    NSTextField *apps = [[NSTextField alloc] initWithFrame:NSMakeRect(0,40,320,24)];
    apps.placeholderString = @"com.apple.Safari, com.apple.Terminal";
    apps.stringValue = [prefs stringForKey:@"exclude"];
    NSPopUpButton *keys = [[NSPopUpButton alloc] initWithFrame:NSMakeRect(0,4,320,28)];
    [keys addItemsWithTitles:@[@"Open history with Cmd+Shift+V",@"Open history with Cmd+Shift+B"]];
    [keys selectItemAtIndex:binding];
    [box addSubview:limit]; [box addSubview:apps]; [box addSubview:keys];
    a.accessoryView = box;
    [a addButtonWithTitle:@"Save"];
    [a addButtonWithTitle:@"Cancel"];
    if ([a runModal] != NSAlertFirstButtonReturn) return;
    if (limit.integerValue < 1 || limit.integerValue > 5000) { NSBeep(); return; }
    [self cancelQueue];
    binding = keys.indexOfSelectedItem;
    [prefs setInteger:binding forKey:@"binding"];
    [prefs setInteger:limit.integerValue forKey:@"limit"];
    [prefs setObject:apps.stringValue forKey:@"exclude"];
    mc_limit(limit.integerValue);
    [self registerOpen];
    [self save:nil named:nil];
}
