- (BOOL)keyAvailable:(UInt32)code modifiers:(UInt32)flags {
    EventHotKeyRef probe = NULL;
    OSStatus result = RegisterEventHotKey(code,flags,(EventHotKeyID){'test',9},GetApplicationEventTarget(),0,&probe);
    if (probe) UnregisterEventHotKey(probe);
    return result == noErr;
}

- (void)sendHotkey:(UInt32)identifier kind:(UInt32)kind {
    EventRef event = NULL;
    EventHotKeyID key = {'mini',identifier};
    assert(CreateEvent(NULL,kEventClassKeyboard,kind,GetCurrentEventTime(),kEventAttributeNone,&event)==noErr);
    assert(SetEventParameter(event,kEventParamDirectObject,typeEventHotKeyID,sizeof key,&key)==noErr);
    assert(SendEventToEventTarget(event,GetApplicationEventTarget())==noErr);
    ReleaseEvent(event);
}

- (BOOL)pressKey:(unsigned short)code text:(NSString *)text flags:(NSEventModifierFlags)flags {
    NSEvent *event = [NSEvent keyEventWithType:NSEventTypeKeyDown location:NSZeroPoint
        modifierFlags:flags timestamp:NSProcessInfo.processInfo.systemUptime
        windowNumber:panel.windowNumber context:nil characters:text
        charactersIgnoringModifiers:text isARepeat:NO keyCode:code];
    return [self handle:event];
}

- (void)pressEnter:(NSEventModifierFlags)flags {
    assert([self pressKey:kVK_Return text:@"\r" flags:flags]);
}

- (void)smoke {
    NSPasteboard *board = clipboard.board;
    assert(status.button.window && openKey);
    [board clearContents];
    [board setString:@"日本語ABC" forType:NSPasteboardTypeString];
    [self poll:nil];
    [self show];
    assert([search.placeholderString isEqual:@"Search clipboard..."]);
    assert([[filters labelForSegment:4] isEqual:@"Pinned"]);
    assert([pauseItem.title isEqual:@"Pause recording"]);
    assert(footer.hidden && NSMinY(scroll.frame)==8);
    assert(!search.currentEditor);
    assert([self pressKey:kVK_ANSI_Slash text:@"/" flags:0]);
    assert(search.currentEditor && !search.stringValue.length && footer.hidden);
    assert(![self pressKey:kVK_ANSI_J text:@"j" flags:0]);
    assert(![self pressKey:kVK_ANSI_K text:@"k" flags:0]);
    assert(![self pressKey:kVK_ANSI_Slash text:@"/" flags:0]);
    assert(![self pressKey:kVK_ANSI_P text:@"p" flags:0]);
    assert(![self pressKey:kVK_ANSI_D text:@"d" flags:0]);
    search.stringValue = @"語ab";
    [self refresh];
    [panel displayIfNeeded];
    assert(panel.visible && count == 1 && table.selectedRow == 0);
    assert([self pressKey:kVK_Escape text:@"\033" flags:0]);
    assert(panel.visible && !search.currentEditor && count == 1 && [search.stringValue isEqual:@"語ab"]);
    assert([self pressKey:kVK_ANSI_P text:@"p" flags:0]);
    View selected;
    assert(mc_get(0,&selected) && selected.pinned);
    assert([self pressKey:kVK_ANSI_P text:@"p" flags:0]);
    assert(mc_get(0,&selected) && !selected.pinned);
    delivery.simulateAccess = YES;
    NSInteger beforeCopy = board.changeCount;
    [self pressEnter:NSEventModifierFlagCommand];
    assert(panel.visible && board.changeCount == beforeCopy && !delivery.busy);
    [self pressEnter:0];
    assert(!panel.visible && board.changeCount != beforeCopy && !delivery.busy && !delivery.sentKeys);
    delivery.simulateAccess = NO;
    puts("Cmd+Enter inactive, Enter copies without pasting");
    assert([[board stringForType:NSPasteboardTypeString] isEqual:@"日本語ABC"]);
    [self poll:nil];
    assert(mc_count() == 1);
    printf("status, hotkey, panel, JP search, copy OK, AX=%d\n",AXIsProcessTrusted());
    recordString(@"B",@"",TextClip);
    [self show];
    assert([self pressKey:kVK_ANSI_Slash text:@"/" flags:0]);
    search.stringValue = @"b";
    [self refresh];
    assert(count==2 && table.selectedRow==0);
    assert([self pressKey:kVK_ANSI_J text:@"j" flags:NSEventModifierFlagControl]);
    assert(table.selectedRow==1 && search.currentEditor && [search.stringValue isEqual:@"b"]);
    assert([self pressKey:kVK_ANSI_K text:@"k" flags:NSEventModifierFlagControl]);
    assert(table.selectedRow==0 && search.currentEditor && [search.stringValue isEqual:@"b"]);
    assert(![self pressKey:kVK_ANSI_S text:@"s" flags:0]);
    assert(![self pressKey:kVK_ANSI_M text:@"m" flags:0]);
    assert([self pressKey:kVK_ANSI_S text:@"s" flags:NSEventModifierFlagControl]);
    assert(mc_selected()==1 && search.currentEditor);
    assert([self pressKey:kVK_ANSI_J text:@"j" flags:NSEventModifierFlagControl]);
    assert([self pressKey:kVK_ANSI_S text:@"s" flags:NSEventModifierFlagControl]);
    assert([self pressKey:kVK_ANSI_M text:@"m" flags:NSEventModifierFlagControl]);
    assert(!preview.hidden && [previewText.string isEqual:@"B\n日本語ABC"]);
    assert([self pressKey:kVK_Escape text:@"\033" flags:0]);
    assert(preview.hidden && search.currentEditor && table.selectedRow==1);
    assert([search.stringValue isEqual:@"b"] && mc_selected()==2);
    assert([self pressKey:kVK_ANSI_S text:@"s" flags:NSEventModifierFlagControl]);
    assert([self pressKey:kVK_ANSI_K text:@"k" flags:NSEventModifierFlagControl]);
    assert([self pressKey:kVK_ANSI_S text:@"s" flags:NSEventModifierFlagControl]);
    assert(mc_selected()==0);
    [search.currentEditor setSelectedRange:NSMakeRange(1,0)];
    [search.currentEditor insertText:@"c"];
    assert([search.stringValue isEqual:@"bc"] && count==1);
    search.stringValue = @"";
    [self refresh];
    assert([self pressKey:kVK_Escape text:@"\033" flags:0]);
    puts("Ctrl+J/K in search and continued typing OK");
    assert([self pressKey:kVK_ANSI_J text:@"j" flags:0] && table.selectedRow==1);
    assert([self pressKey:kVK_ANSI_K text:@"k" flags:0] && table.selectedRow==0);
    assert([self pressKey:kVK_ANSI_S text:@"s" flags:0]);
    assert([self pressKey:kVK_ANSI_J text:@"j" flags:0] && table.selectedRow==1);
    assert([self pressKey:kVK_ANSI_S text:@"s" flags:0]);
    assert(mc_selected()==2);
    assert(table.selectedRow==1);
    assert(footer.hidden && NSMinY(scroll.frame)==8);
    assert(![self pressKey:kVK_ANSI_J text:@"j" flags:NSEventModifierFlagCommand]);
    [self pressEnter:NSEventModifierFlagCommand | NSEventModifierFlagShift];
    assert(preview.hidden);
    assert([self pressKey:kVK_ANSI_M text:@"m" flags:0]);
    assert(footer.hidden && NSMinY(preview.frame)==8);
    assert([[separators labelForSegment:0] isEqual:@"1 Newline"]);
    assert([previewText.string isEqual:@"B\n日本語ABC"]);
    assert([self pressKey:kVK_ANSI_2 text:@"2" flags:0]);
    assert([previewText.string isEqual:@"B,日本語ABC"]);
    assert([self pressKey:kVK_Escape text:@"\033" flags:0]);
    assert(preview.hidden && !search.currentEditor && table.selectedRow==1);
    puts("j/k navigation, slash search, s/m and Ctrl+S/Ctrl+M OK");
    assert([self keyAvailable:kVK_ANSI_V modifiers:cmdKey]);
    assert([self keyAvailable:kVK_Escape modifiers:0]);
    View first;
    [self pressEnter:0];
    assert(!footer.hidden && [footer.stringValue containsString:@"Privacy & Security"]);
    assert(footer.intrinsicContentSize.width <= footer.frame.size.width);
    assert(!mc_next(&first) && mc_selected()==2 && [self keyAvailable:kVK_ANSI_V modifiers:cmdKey]);
    assert([self keyAvailable:kVK_Escape modifiers:0]);
    delivery.simulateAccess = YES;
    [self pressEnter:0];
    assert(![self keyAvailable:kVK_ANSI_V modifiers:cmdKey]);
    assert(![self keyAvailable:kVK_Escape modifiers:0]);
    assert(mc_next(&first)==2 && [stringOf(first.value) isEqual:@"B"] && hud.visible && !hud.keyWindow);
    assert([hint.stringValue isEqual:@"2 left    B"]);
    puts("No shortcut hints, expanded list and preview, permission message OK");
    [self testStep:0];
}

- (void)testStep:(int)i {
    View first;
    [self sendHotkey:2 kind:kEventHotKeyPressed];
    [self sendHotkey:2 kind:kEventHotKeyPressed];
    assert(mc_next(&first)==2-i && hud.visible);
    [self sendHotkey:2 kind:kEventHotKeyReleased];
    assert(delivery.busy);
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,150*NSEC_PER_MSEC),dispatch_get_main_queue(),^{
        [self checkStep:i];
    });
}

- (void)checkStep:(int)i {
    NSPasteboard *board = clipboard.board;
    View first;
    assert(!delivery.busy && delivery.sentKeys==2*(i+1));
    assert(mc_next(&first)==1-i && hud.visible==(i==0));
    assert([[board stringForType:NSPasteboardTypeString] isEqual:i ? @"日本語ABC" : @"B"]);
    if (!i) { [self testStep:1]; return; }
    assert([self keyAvailable:kVK_ANSI_V modifiers:cmdKey]);
    assert([self keyAvailable:kVK_Escape modifiers:0]);
    [self show];
    mc_toggle(0); mc_toggle(1);
    [self pressEnter:0];
    assert(mc_next(&first)==2 && hud.visible);
    [self sendHotkey:2 kind:kEventHotKeyPressed];
    [self sendHotkey:3 kind:kEventHotKeyPressed];
    [self sendHotkey:2 kind:kEventHotKeyReleased];
    assert(!hud.visible && !mc_next(&first) && !delivery.busy && delivery.sentKeys==4);
    assert([self keyAvailable:kVK_ANSI_V modifiers:cmdKey]);
    assert([self keyAvailable:kVK_Escape modifiers:0]);
    [self show];
    mc_toggle(0); mc_toggle(1);
    [self pressEnter:0];
    [self sendHotkey:2 kind:kEventHotKeyPressed];
    [self sendHotkey:2 kind:kEventHotKeyReleased];
    assert(delivery.busy);
    [self sendHotkey:3 kind:kEventHotKeyPressed];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,150*NSEC_PER_MSEC),dispatch_get_main_queue(),^{
        assert(!self->delivery.busy && self->delivery.sentKeys==4);
        [self checkHistory];
    });
}

- (void)checkHistory {
    NSPasteboard *board = clipboard.board;
    View first;
    assert(!mc_next(&first) && !hud.visible);
    delivery.simulateAccess = NO;
    [self show];
    mc_toggle(0); mc_toggle(1);
    assert([self pressKey:kVK_ANSI_M text:@"m" flags:0]);
    assert([self pressKey:kVK_ANSI_2 text:@"2" flags:0]);
    [self pressEnter:0];
    assert([[board stringForType:NSPasteboardTypeString] isEqual:@"B,日本語ABC"]);
    assert(!panel.visible && !delivery.busy && delivery.sentKeys==4);
    puts("Cmd+V/Esc registration, permission denial, repeat, finish, cancel OK (simulated delivery)");
    [self show];
    [self select:1];
    delivery.simulateAccess = YES;
    NSUInteger keysBefore = delivery.sentKeys;
    assert([table.target respondsToSelector:table.doubleAction]);
    assert([table sendAction:table.doubleAction to:table.target]);
    assert(!panel.visible && delivery.busy);
    assert([[board stringForType:NSPasteboardTypeString] isEqual:@"日本語ABC"]);
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,150*NSEC_PER_MSEC),dispatch_get_main_queue(),^{
        assert(!self->delivery.busy && self->delivery.sentKeys==keysBefore+2);
        puts("Double-click pastes the selected row once OK");
        [self checkStorage];
    });
}

- (void)checkStorage {
    NSPasteboard *board = clipboard.board;
    View first;
    delivery.simulateAccess = NO;
    [self show];
    assert(![self pressKey:kVK_Delete text:@"\177" flags:NSEventModifierFlagCommand]);
    assert(![self pressKey:kVK_ANSI_P text:@"p" flags:NSEventModifierFlagCommand]);
    assert([self pressKey:kVK_ANSI_D text:@"d" flags:0]);
    assert(mc_count()==1);
    assert([self pressKey:kVK_Escape text:@"\033" flags:0] && !panel.visible);
    puts("p pin, d delete, Esc search exit and close OK");
    [store flush];
    mc_clear();
    NSString *directory = store.directory, *path = store.path;
    assert(mc_load(path.fileSystemRepresentation) && mc_count()==1);
    [self skipNext];
    [board clearContents]; [board setString:@"excluded by skip" forType:NSPasteboardTypeString];
    [self poll:nil];
    [self pauseRecording];
    [board clearContents]; [board setString:@"excluded during pause" forType:NSPasteboardTypeString];
    [self poll:nil];
    [board clearContents]; [board setString:@"excluded before resume" forType:NSPasteboardTypeString];
    [self pauseRecording];
    [self poll:nil];
    [board clearContents]; [board setString:@"excluded by marker" forType:NSPasteboardTypeString];
    [board setString:@"true" forType:@"org.nspasteboard.ConcealedType"];
    [self poll:nil];
    assert(mc_count()==1);
    [prefs setObject:@"test.other, Test.Private " forKey:@"exclude"];
    [board clearContents]; [board setString:@"excluded by source" forType:NSPasteboardTypeString];
    assert([board setString:@"test.private" forType:@"org.nspasteboard.source"]);
    [self poll:nil];
    assert(mc_count()==1);
    [board clearContents]; [board setString:@"allowed after resume" forType:NSPasteboardTypeString];
    assert([board setString:@"test.public" forType:@"org.nspasteboard.source"]);
    [self poll:nil];
    assert(mc_search("allowed after resume",0)==1);

    NSString *front = NSWorkspace.sharedWorkspace.frontmostApplication.bundleIdentifier;
    assert(front.length && [front caseInsensitiveCompare:@"test.public"]!=NSOrderedSame);
    [prefs setObject:front forKey:@"exclude"];
    [board clearContents]; assert([board setString:@"excluded without source" forType:NSPasteboardTypeString]);
    assert(![board stringForType:@"org.nspasteboard.source"]);
    [self poll:nil];
    assert(mc_search("excluded without source",0)==0);
    [board clearContents]; assert([board setString:@"excluded despite allowed source" forType:NSPasteboardTypeString]);
    assert([board setString:@"test.public" forType:@"org.nspasteboard.source"]);
    [self poll:nil];
    assert(mc_search("excluded despite allowed source",0)==0);
    [prefs removeObjectForKey:@"exclude"];

    [board clearContents]; [board setString:@"earlier" forType:NSPasteboardTypeString];
    [self skipNext];
    [self poll:nil];
    [board clearContents]; [board setString:@"excluded first change" forType:NSPasteboardTypeString];
    [board clearContents]; [board setString:@"excluded last change" forType:NSPasteboardTypeString];
    [self poll:nil];
    [board clearContents]; [board setString:@"later" forType:NSPasteboardTypeString];
    [self poll:nil];
    [self skipNext];
    [board clearContents]; [board setString:@"excluded while disabling" forType:NSPasteboardTypeString];
    [self skipNext];
    [board clearContents]; [board setString:@"after disabling" forType:NSPasteboardTypeString];
    [self poll:nil];
    assert(mc_search("after disabling",0)==1);
    [store flush];
    BOOL skipOK = mc_search("earlier",0)==1 && mc_search("excluded",0)==0 && mc_search("later",0)==1;

    NSData *tiff = [NSImage imageNamed:NSImageNameApplicationIcon].TIFFRepresentation;
    dispatch_suspend(store.writer);
    [board clearContents]; [board setData:tiff forType:NSPasteboardTypeTIFF];
    [self poll:nil];
    [board clearContents]; [board setString:@"replacement" forType:NSPasteboardTypeString];
    [self poll:nil];
    [self show];
    [self select:1];
    [self pressEnter:0];
    BOOL pendingOK = [[board dataForType:NSPasteboardTypeTIFF] isEqual:tiff];
    [panel orderOut:nil];
    dispatch_resume(store.writer);
    [store flush];
    assert(mc_search("",3)==1);
    View imageClip;
    assert(mc_get(0,&imageClip));
    NSString *imagePath = [directory stringByAppendingPathComponent:stringOf(imageClip.value)];
    assert([[NSData dataWithContentsOfFile:imagePath] isEqual:tiff]);

    // Make the next image's output path unwritable while allowing history.json to succeed.
    NSData *png = [[[NSBitmapImageRep alloc] initWithData:tiff] representationUsingType:NSBitmapImageFileTypePNG properties:@{}];
    dispatch_suspend(store.writer);
    [board clearContents]; [board setData:png forType:NSPasteboardTypePNG];
    [self poll:nil];
    assert(mc_search("",3)==2 && mc_get(0,&imageClip) && imageClip.kind==ImageClip);
    NSString *failedName = stringOf(imageClip.value);
    NSString *blocked = [directory stringByAppendingPathComponent:failedName];
    NSFileManager *fm = NSFileManager.defaultManager;
    assert([fm createDirectoryAtPath:blocked withIntermediateDirectories:NO attributes:nil error:nil]);
    [board clearContents]; [board setString:@"after failure" forType:NSPasteboardTypeString];
    [self poll:nil];
    dispatch_resume(store.writer);
    [store flush];
    NSString *saved = [NSString stringWithContentsOfFile:path encoding:NSUTF8StringEncoding error:nil];
    BOOL failureOK = [saved containsString:@"after failure"] && ![saved containsString:failedName]
        && [saved containsString:imagePath.lastPathComponent];
    [self show];
    [self select:1];
    [self pressEnter:0];
    assert([[board dataForType:NSPasteboardTypePNG] isEqual:png]);
    printf("skip boundary=%d pending image=%d failed image excluded=%d\n",skipOK,pendingOK,failureOK);
    fflush(stdout);
    assert(skipOK && pendingOK && failureOK);
    if ([fm fileExistsAtPath:blocked]) assert([fm removeItemAtPath:blocked error:nil]);
    [board clearContents]; [board setString:@"retry" forType:NSPasteboardTypeString];
    [self poll:nil];
    [store flush];
    assert([[NSData dataWithContentsOfFile:blocked] isEqual:png]);
    mc_clear();
    assert(mc_load(path.fileSystemRepresentation) && mc_search("",3)==2);
    assert(mc_search("excluded",0)==0 && mc_search("allowed after resume",0)==1);
    assert(mc_search("earlier",0)==1 && mc_search("later",0)==1 && mc_search("after disabling",0)==1);
    assert(mc_search("after failure",0)==1);
    puts("disk restore, privacy, image retry OK");

    assert([fm removeItemAtPath:imagePath error:nil]);
    mc_clear();
    [store loadHistory];
    assert(mc_search("retry",0)==1 && mc_search("",3)==2);
    assert(mc_get(1,&imageClip) && [stringOf(imageClip.value) isEqual:imagePath.lastPathComponent]);
    NSInteger beforeMissing = board.changeCount;
    [self put:stringOf(imageClip.value) kind:imageClip.kind mode:PasteOnce];
    assert(board.changeCount==beforeMissing && !delivery.busy);
    [board clearContents]; [board setString:@"after missing image" forType:NSPasteboardTypeString];
    [self poll:nil];
    [store flush];
    mc_clear();
    [store loadHistory];
    assert(mc_search("after missing image",0)==1 && mc_search("retry",0)==1);
    assert([[NSData dataWithContentsOfFile:blocked] isEqual:png]);

    assert(mc_search("",3)==2);
    assert(mc_get(1,&imageClip) && [stringOf(imageClip.value) isEqual:imagePath.lastPathComponent]);

    status.button.title = @"";
    [board clearContents];
    assert([board setData:tiff forType:NSPasteboardTypeTIFF]);
    [self poll:nil];
    assert(mc_search("",3)==2);
    mc_toggle(0);
    delivery.simulateAccess = YES;
    [self beginQueue];
    assert(mc_next(&first)==1 && [stringOf(first.value) isEqual:imagePath.lastPathComponent]);
    mc_edit(0,false);
    [store save];
    [store flush];
    assert(mc_search("",3)==1 && [[NSData dataWithContentsOfFile:imagePath] isEqual:tiff]);
    [self sendHotkey:3 kind:kEventHotKeyPressed];
    [store flush];
    assert(!mc_next(&first) && ![fm fileExistsAtPath:imagePath]);
    delivery.simulateAccess = NO;
    puts("queued image survives history deletion until cancellation OK");

    NSData *history = [NSData dataWithContentsOfFile:path];
    assert(history.length>1);
    NSData *truncated = [history subdataWithRange:NSMakeRange(0,history.length-1)];
    assert([truncated writeToFile:path atomically:YES]);
    mc_clear();
    [store loadHistory];
    [board clearContents]; [board setString:@"memory only" forType:NSPasteboardTypeString];
    [self poll:nil];
    [store flush];
    assert(mc_search("memory only",0)==1 && [status.button.title isEqual:@"!"]);
    assert([[NSData dataWithContentsOfFile:path] isEqual:truncated]);
    assert([[NSData dataWithContentsOfFile:blocked] isEqual:png]);
    puts("missing image and truncated history recovery OK");
    mc_clear();
    for (int i=0;i<500;i++)
        recordString([NSString stringWithFormat:@"sample %d 日本語 %@",i,i%2 ? @"Odin" : @"macOS"],@"com.apple.Safari",TextClip);
    for (int n=0;n<5;n++) {
        double start = CFAbsoluteTimeGetCurrent();
        for (int k=0;k<100;k++) assert(mc_search(k%2 ? "語 odIN" : "語 MacOS",0)==250);
        double end = CFAbsoluteTimeGetCurrent();
        [self show];
        [panel displayIfNeeded];
        assert(panel.visible && count==500);
        printf("search=%.4f ms popup=%.3f ms\n",(end-start)*10,(CFAbsoluteTimeGetCurrent()-end)*1000);
        [panel orderOut:nil];
    }
    [NSFileManager.defaultManager removeItemAtPath:directory error:nil];
    [board releaseGlobally];
    [NSApp terminate:nil];
}

- (void)idleTest {
    for (int i=0;i<500;i++) recordString([NSString stringWithFormat:@"sample %d 日本語",i],@"com.apple.Safari",TextClip);
    clock_t cpu = clock();
    double start = CFAbsoluteTimeGetCurrent();
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 6*NSEC_PER_SEC),dispatch_get_main_queue(),^{
        double duration = CFAbsoluteTimeGetCurrent()-start;
        double usage = 100.0*(clock()-cpu)/CLOCKS_PER_SEC/duration;
        task_vm_info_data_t info = {};
        mach_msg_type_number_t size = TASK_VM_INFO_COUNT;
        assert(task_info(mach_task_self(),TASK_VM_INFO,(task_info_t)&info,&size)==KERN_SUCCESS);
        printf("idle %.2fs %.3f%% footprint %.2f MiB RSS %.2f MiB\n",duration,usage,info.phys_footprint/1048576.,info.resident_size/1048576.);
        mc_clear();
        [self smoke];
    });
}
