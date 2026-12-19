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
    if (!mc_get(row,&item)) return nil;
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
            [store thumbnail:value completion:^(NSImage *small) {
                [self->thumbs setObject:small forKey:value];
                thumb.image = small;
            }];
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
            [self put:[previewText.string copy] kind:TextClip mode:PasteOnce];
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
                [store save];
                [self refresh];
                [self select:row];
            }
            break;
        case kVK_Return:
            if (mc_selected()) [self beginQueue];
            else [self putSelection:CopyOnly];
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

static void setMergePreview(void *target, const Slice *value) {
    [(__bridge NSTextView *)target setString:stringOf(*value)];
}

- (void)updateMerge {
    if (!mc_merge([self separator],(__bridge void *)previewText,setMergePreview)) {
        if (!preview.hidden) [self previewMode:NO];
        [self showMessage:@"Only text and URLs can be merged."];
        return;
    }
    [self previewMode:YES];
    [self showMessage:@""];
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
