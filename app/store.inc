static void addImageName(void *target, const Slice *name) {
    [(__bridge NSMutableSet *)target addObject:stringOf(*name)];
}

// Snapshots share one write per capture. Only the serial writer clears data,
// after the atomic rename makes the file readable by the main thread.
@interface PendingImage : NSObject
@property (atomic, copy) NSData *data;
@end
@implementation PendingImage
@end

@interface HistoryStore : NSObject {
    NSString *directory, *path;
    dispatch_queue_t writer;
    NSMutableDictionary<NSString *, PendingImage *> *pendingImages;
    BOOL storageOK;
    void (^reportFailure)(void);
}
#ifdef SMOKE
@property (readonly) dispatch_queue_t writer;
@property (readonly) NSString *directory, *path;
#endif
@end

@implementation HistoryStore
#ifdef SMOKE
@synthesize writer, directory, path;
#endif

- (instancetype)initWithDirectory:(NSString *)root onFailure:(void (^)(void))failure {
    self = [super init];
    if (!self) return nil;
    directory = [root copy];
    reportFailure = [failure copy];
    writer = dispatch_queue_create("local.naon.minicap.writer",DISPATCH_QUEUE_SERIAL);
    pendingImages = [NSMutableDictionary dictionary];
    [self loadHistory];
    NSURL *folder = [NSURL fileURLWithPath:directory];
    [folder setResourceValue:@YES forKey:NSURLIsExcludedFromBackupKey error:nil];
    return self;
}

- (void)loadHistory {
    NSFileManager *fm = NSFileManager.defaultManager;
    path = [directory stringByAppendingPathComponent:@"history.json"];
    storageOK = [fm createDirectoryAtPath:directory withIntermediateDirectories:YES
                    attributes:@{NSFilePosixPermissions:@0700} error:nil]
        && (![fm fileExistsAtPath:path] || mc_load(path.fileSystemRepresentation));
    if (!storageOK) reportFailure();
}

- (void)flush {
    dispatch_sync(writer, ^{});
}

- (NSData *)imageData:(NSString *)name {
    NSString *file = [directory stringByAppendingPathComponent:name];
    return pendingImages[name].data ?: [NSData dataWithContentsOfFile:file options:NSDataReadingMappedIfSafe error:nil];
}

- (void)thumbnail:(NSString *)name completion:(void (^)(NSImage *))completion {
    NSData *data = pendingImages[name].data;
    NSURL *url = [NSURL fileURLWithPath:[directory stringByAppendingPathComponent:name]];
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
            completion(small);
        });
    });
}

- (void)save:(NSData *)image named:(NSString *)name {
    if (image) {
        PendingImage *pending = [PendingImage new];
        pending.data = image;
        pendingImages[name] = pending;
    }
    [self save];
}

- (void)save {
    NSMutableSet *keep = [NSMutableSet set];
    mc_images((__bridge void *)keep,addImageName);
    for (NSString *key in pendingImages.allKeys) {
        if (![keep containsObject:key]) [pendingImages removeObjectForKey:key];
    }
    if (!storageOK) { reportFailure(); return; }

    NSDictionary<NSString *, PendingImage *> *writes = [pendingImages copy];
    Snapshot *snapshot = mc_snapshot();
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
                dispatch_async(dispatch_get_main_queue(), self->reportFailure);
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
@end
