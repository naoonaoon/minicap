#include <stdbool.h>
// Main-thread calls borrow slices. Copy them before the next mutation.
// mc_get reads the last search. mc_next borrows from the queue.
// mc_merge and mc_images lend each slice only for the synchronous callback.
typedef struct { const void *bytes; long size; } Slice;
typedef void (*SliceConsumer)(void *target, const Slice *value);
typedef struct { Slice value, source; long rank; int kind; bool pinned; } View;
enum { TextClip, URLClip, ImageClip };
void mc_record(const void *, long, const char *, int);
long mc_search(const char *, int);
long mc_count(void);
bool mc_get(long, View *);
void mc_toggle(long);
long mc_selected(void);
void mc_reset(void);
void mc_start(void);
long mc_next(View *);
bool mc_advance(bool cancel); // True when queue images were released.
void mc_images(void *target, SliceConsumer add);
bool mc_merge(const char *, void *target, SliceConsumer consume);
bool mc_load(const char *);
void mc_limit(long);
void mc_clear(void);
void mc_edit(long, bool);

// Transfer the deep copy to the serial writer. mc_save consumes it even on failure.
typedef struct Snapshot Snapshot;
Snapshot *mc_snapshot(void);
void mc_omit_image(Snapshot *, const char *);
bool mc_save(Snapshot *, const char *);
